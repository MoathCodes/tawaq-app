import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/alerts/muted_prayers_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_readiness.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/services/adhan_time_utils.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_alert_resolver.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_alert_copy.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/l10n/app_localizations.dart';

part 'prayer_alert_scheduler_provider.g.dart';

/// How long before an alert with sound the sound engine starts, so the adhan
/// does not wait for it.
const _soundLead = Duration(seconds: 30);

/// Keeps prayer alert scheduling alive for the desktop app lifetime.
///
/// Watches the 1 Hz [prayerDayProvider] clock and fires an alert when the tick
/// crosses a scheduled time. The day's alert targets are memoized so the
/// per-second tick only re-checks cached times instead of recomputing them.
@Riverpod(keepAlive: true)
void prayerAlertScheduler(Ref ref) {
  if (!isDesktopPlatform) return;

  final log = ref.read(loggerProvider);

  var previousNow = DateTime.fromMillisecondsSinceEpoch(0);
  var bootstrapped = false;

  // A fired alert is remembered until its prayer day leaves the watched
  // yesterday/today pair, so re-evaluation (or a settings change) never
  // re-fires it.
  var firedDayKey = 0;
  final firedKeys =
      <({int prayerDayKey, PrayerAlertKind kind, Prayer prayer})>{};

  // Memoized targets for the current (day, prayer settings) pair.
  int? cachedDayKey;
  PrayerSettings? cachedSettings;
  var cachedTargets = <PrayerAlertTarget>[];

  ref.listen(prayerAlertsReadyProvider, (_, ready) {
    if (!ready) bootstrapped = false;
  });

  ref.listen(prayerDayProvider, (previous, next) {
    if (!ref.read(prayerAlertsReadyProvider)) {
      bootstrapped = false;
      return;
    }
    // Use asData so AsyncLoading/AsyncError (which may still expose a previous
    // `.value`) count as a gap and force re-bootstrap — no stale catch-up.
    final snapshot = next.asData?.value;
    if (snapshot == null) {
      bootstrapped = false;
      return;
    }

    final now = snapshot.now;
    final dayKey = snapshot.calendarDayKey;

    if (firedDayKey != dayKey) {
      firedDayKey = dayKey;
      final yesterdayKey = completionDayKey(
        snapshot.yesterday.date,
        snapshot.location,
      );
      firedKeys.removeWhere((fired) => fired.prayerDayKey < yesterdayKey);
    }

    final prayerSettings = ref.read(effectivePrayerSettingsProvider);
    final adhanSettings = ref.read(adhanSettingsProvider).value;

    // Not ready to evaluate — freeze previousNow and clear bootstrap so the
    // first ready tick is a no-fire anchor (same gap pattern as null prayerDay).
    if (prayerSettings == null || adhanSettings == null) {
      bootstrapped = false;
      return;
    }

    // Advance the tick reference only on evaluable ticks. Mute still advances
    // so unmute does not fire crossings that happened while muted.
    final lastNow = previousNow;
    previousNow = now;

    if (!bootstrapped) {
      bootstrapped = true;
      return;
    }

    if (adhanSettings.muteAll) return;

    assert(() {
      if (snapshot.location != prayerSettings.location) {
        throw FlutterError(
          'prayerAlertScheduler: snapshot location ${snapshot.location.name} '
          '!= effective settings ${prayerSettings.location.name}',
        );
      }
      final coords = prayerSettings.coordinates;
      final snapCoords = snapshot.today.coordinates;
      if (coords.latitude != snapCoords.latitude ||
          coords.longitude != snapCoords.longitude) {
        throw FlutterError(
          'prayerAlertScheduler: snapshot coords '
          '(${snapCoords.latitude},${snapCoords.longitude}) != '
          'effective (${coords.latitude},${coords.longitude})',
        );
      }
      return true;
    }());

    if (cachedDayKey != dayKey || cachedSettings != prayerSettings) {
      cachedDayKey = dayKey;
      cachedSettings = prayerSettings;
      cachedTargets = scheduledPrayerAlertTargets(
        snapshot: snapshot,
        prayerSettings: prayerSettings,
      );
      final summary = cachedTargets
          .map(
            (t) =>
                '${t.kind.name}/${t.prayer.name}@${t.scheduledTime}'
                '${t.windowEnd != null ? '(cutoff ${t.windowEnd})' : ''}',
          )
          .join(', ');
      log.i(
        'prayerAlertScheduler: targets day=$dayKey now=$now :: $summary',
      );
    }

    final catchUpWindow = Duration(minutes: adhanSettings.catchUpWindowMinutes);

    for (final target in cachedTargets) {
      final mode = adhanSettingsModeFor(
        adhanSettings,
        target.kind,
        target.prayer,
      );
      if (mode == ScheduleAlertMode.off) continue;

      final left = target.scheduledTime.difference(now);
      if (mode == ScheduleAlertMode.sound &&
          !left.isNegative &&
          left <= _soundLead) {
        try {
          ref.read(tawaqAudioServiceProvider).prepare();
        } on Object catch (error, stack) {
          log.w(
            'Sound engine did not start early',
            error: error,
            stackTrace: stack,
          );
        }
      }

      if (!didCrossPrayerTime(
        previous: lastNow,
        now: now,
        target: target.scheduledTime,
        window: catchUpWindow,
        cutoff: target.windowEnd,
      )) {
        continue;
      }

      if (!firedKeys.add(prayerAlertFireKey(target))) continue;

      final muted =
          mode == ScheduleAlertMode.sound &&
          ref.read(mutedPrayersProvider).contains((
            prayer: target.prayer,
            dayKey: target.prayerDayKey,
          ));
      final delivery = resolvePrayerAlertDelivery(
        mode: muted ? ScheduleAlertMode.notifyOnly : mode,
        kind: target.kind,
        settings: adhanSettings,
        prayer: target.prayer,
      );
      if (!delivery.hasAnyEffect) continue;

      log.i(
        'prayerAlertScheduler: FIRE ${target.kind.name}/${target.prayer.name} '
        'scheduled=${target.scheduledTime} now=$now lastNow=$lastNow '
        'lateBy=${now.difference(target.scheduledTime).inSeconds}s '
        'window=${catchUpWindow.inMinutes}min cutoff=${target.windowEnd}',
      );

      final event = _buildPrayerAlertEvent(
        target: target,
        delivery: delivery,
        settings: adhanSettings,
        l10n: lookupAppLocalizations(
          Locale(ref.read(localeProvider).value ?? 'en'),
        ),
      );

      // The dispatcher serializes deliveries, so firing several crossings in
      // the same tick is safe — they queue rather than interleave.
      unawaited(
        ref.read(prayerAlertDispatcherProvider.notifier).dispatch(event),
      );
    }
  });
}

/// Resolves the localized strings for [target] once, at fire time.
PrayerAlertEvent _buildPrayerAlertEvent({
  required PrayerAlertTarget target,
  required PrayerAlertDelivery delivery,
  required AdhanSettings settings,
  required AppLocalizations l10n,
}) {
  final prayerName = target.prayer.getLocaleName(l10n);

  return PrayerAlertEvent(
    kind: target.kind,
    prayer: target.prayer,
    scheduledTime: target.scheduledTime,
    playSound: delivery.playSound,
    showInApp: delivery.showInApp,
    showOsNotification: delivery.showOsNotification,
    volume: settings.volume,
    soundAssetPath: delivery.soundAssetPath,
    soundTitle: prayerAlertSoundTitle(l10n, target.kind, prayerName),
    soundSubtitle: prayerName,
    osTitle: prayerAlertTitle(l10n, target.kind, prayerName),
    osBody: prayerAlertOsBody(l10n, target.kind),
    osActionLabel: delivery.playSound ? l10n.adhanStop : null,
  );
}
