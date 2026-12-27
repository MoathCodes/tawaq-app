import 'package:adhan_dart/adhan_dart.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';

/// A schedulable prayer alert event.
class PrayerAlertTarget {
  /// Creates [PrayerAlertTarget].
  const new({
    required this.kind,
    required this.prayer,
    required this.prayerDayKey,
    required this.scheduledTime,
    this.windowEnd,
  });

  /// Alert category.
  final PrayerAlertKind kind;

  /// Prayer this alert belongs to.
  final Prayer prayer;

  /// Calendar day (`yyyymmdd`) whose schedule this alert belongs to. Differs
  /// from the day of [scheduledTime] when isha falls after midnight.
  final int prayerDayKey;

  /// Local scheduled time for the event.
  final DateTime scheduledTime;

  /// Onset of the next obligatory prayer, past which a late catch-up of this
  /// alert is stale and must be dropped (so maghrib is never announced once
  /// isha has begun). Null when there is no near boundary — the day's last
  /// prayer (isha), sunnah alerts, or iqamah scheduled at/after the next
  /// obligatory onset — leaving only the flat catch-up window.
  final DateTime? windowEnd;
}

/// Resolved delivery channels for a fired alert.
class PrayerAlertDelivery {
  /// Creates [PrayerAlertDelivery].
  const new({
    required this.playSound,
    required this.showInApp,
    required this.showOsNotification,
    this.soundAssetPath,
  });

  /// Whether bundled audio should play.
  final bool playSound;

  /// Whether the in-app overlay / compact morph should show.
  final bool showInApp;

  /// Whether an OS notification should show.
  final bool showOsNotification;

  /// Asset path when [playSound] is true.
  final String? soundAssetPath;

  /// Whether any channel is active.
  bool get hasAnyEffect => playSound || showInApp || showOsNotification;
}

/// Builds all watchable alert targets for [snapshot] and [prayerSettings].
///
/// Adhan times come from the already-adjusted day bundle/timeline; do not
/// re-apply adhan adjustments here.
List<PrayerAlertTarget> scheduledPrayerAlertTargets({
  required PrayerDaySnapshot snapshot,
  required PrayerSettings prayerSettings,
}) {
  final targets = <PrayerAlertTarget>[];
  final location = snapshot.location;
  final timeline = snapshot.timeline;

  void addAdhanAndIqamah({
    required Prayer prayer,
    required int prayerDayKey,
    required DateTime scheduled,
    DateTime? nextAdhan,
  }) {
    // Under the middle-of-the-night rule isha or its iqamah can meet fajr.
    // Neither is announced once fajr has begun.
    bool meetsFajr(DateTime alertTime) =>
        prayer == Prayer.isha &&
        nextAdhan != null &&
        !alertTime.isBefore(nextAdhan);

    if (meetsFajr(scheduled)) return;

    // Cap the catch-up at the next obligatory prayer's onset, unless the alert
    // itself falls at or after it, as a long iqamah offset can. That one keeps
    // the flat catch-up window.
    PrayerAlertTarget target(PrayerAlertKind kind, DateTime alertTime) =>
        PrayerAlertTarget(
          kind: kind,
          prayer: prayer,
          prayerDayKey: prayerDayKey,
          scheduledTime: alertTime,
          windowEnd: nextAdhan != null && alertTime.isBefore(nextAdhan)
              ? nextAdhan
              : null,
        );

    targets.add(target(PrayerAlertKind.adhan, scheduled));
    final iqamahMinutes = prayerSettings.iqamahSettings[prayer] ?? 0;
    final iqamah = scheduled.add(Duration(minutes: iqamahMinutes));
    if (iqamahMinutes > 0 && !meetsFajr(iqamah)) {
      targets.add(target(PrayerAlertKind.iqamah, iqamah));
    }
  }

  // Both schedules stay watchable. Yesterday's isha (at high latitudes also its
  // maghrib), its iqamah and its night times can land after midnight, while
  // today's middle of the night can land before it. Times already past never
  // fire, because a crossing needs an earlier tick.
  for (final (times, middleOfNight, lastThird, nextFajr) in [
    (
      snapshot.yesterday,
      timeline.middleOfNightYesterday,
      timeline.lastThirdYesterday,
      timeline.fajrToday,
    ),
    (
      snapshot.today,
      timeline.middleOfNightToday,
      timeline.lastThirdToday,
      timeline.fajrTomorrow,
    ),
  ]) {
    final prayerDayKey = completionDayKey(times.date, location);
    for (var i = 0; i < Prayer.obligatoryPrayers.length; i++) {
      final prayer = Prayer.obligatoryPrayers[i];
      final scheduled = times.getTimesForPrayer(prayer, location);
      addAdhanAndIqamah(
        prayer: prayer,
        prayerDayKey: prayerDayKey,
        scheduled: scheduled,
        nextAdhan: i + 1 < Prayer.obligatoryPrayers.length
            ? times.getTimesForPrayer(Prayer.obligatoryPrayers[i + 1], location)
            : nextFajr,
      );
    }

    for (final prayer in sunnahAlertPrayers) {
      targets.add(
        PrayerAlertTarget(
          kind: PrayerAlertKind.sunnah,
          prayer: prayer,
          prayerDayKey: prayerDayKey,
          scheduledTime: switch (prayer) {
            Prayer.fajrAfter => middleOfNight,
            Prayer.ishaBefore => lastThird,
            _ => times.getTimesForPrayer(prayer, location),
          },
        ),
      );
    }
  }

  // Near the polar circle tomorrow's fajr can fall before midnight, while its
  // own schedule is loaded only at midnight.
  final fajrTomorrow = timeline.fajrTomorrow;
  final todayKey = completionDayKey(snapshot.today.date, location);
  if (completionDayKey(fajrTomorrow, location) == todayKey) {
    addAdhanAndIqamah(
      prayer: Prayer.fajr,
      prayerDayKey: nextCalendarDayKey(todayKey),
      scheduled: fajrTomorrow,
    );
  }

  return targets;
}

/// Resolves which delivery channels to use for [mode] and [kind].
PrayerAlertDelivery resolvePrayerAlertDelivery({
  required ScheduleAlertMode mode,
  required PrayerAlertKind kind,
  required AdhanSettings settings,
  required Prayer prayer,
}) {
  if (mode == ScheduleAlertMode.off || settings.muteAll) {
    return const PrayerAlertDelivery(
      playSound: false,
      showInApp: false,
      showOsNotification: false,
    );
  }

  final playSound =
      mode == ScheduleAlertMode.sound && kind != PrayerAlertKind.sunnah;
  final soundAssetPath = playSound
      ? switch (kind) {
          PrayerAlertKind.adhan => settings.sound.assetPathFor(prayer),
          PrayerAlertKind.iqamah => settings.iqamahSound.assetPathFor(prayer),
          PrayerAlertKind.sunnah => null,
        }
      : null;

  return PrayerAlertDelivery(
    playSound: playSound,
    showInApp: settings.showAdhanAlert,
    showOsNotification: settings.showOsNotification,
    soundAssetPath: soundAssetPath,
  );
}

/// Identity of one alert, stable when settings move its scheduled time.
({int prayerDayKey, PrayerAlertKind kind, Prayer prayer}) prayerAlertFireKey(
  PrayerAlertTarget target,
) => (
  prayerDayKey: target.prayerDayKey,
  kind: target.kind,
  prayer: target.prayer,
);
