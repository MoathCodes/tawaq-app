import 'package:desktop_tray/desktop_tray.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/alerts/muted_prayers_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/tray_actions.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/today/today_quran_card.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/about/data/new_version_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/onboarding/presentation/providers/onboarding_state_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_alert_resolver.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/next_prayer_copy.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_alert_copy.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/l10n/app_localizations.dart';

part 'tray_menu.g.dart';

/// Between the parts of one line, in the menu and in the tooltip.
const _dot = ' · ';

/// The texts of the tray, which has no widget to find them from.
@riverpod
AppLocalizations trayTexts(Ref ref) =>
    lookupAppLocalizations(Locale(ref.watch(localeProvider).value ?? 'en'));

/// The one line that matters now: the alert that is on, else the next prayer.
///
/// Null while there are no prayer times.
@riverpod
String? trayStatus(Ref ref) {
  final l10n = ref.watch(trayTextsProvider);
  final alert = _alert(ref);
  if (alert != null) {
    final prayer = alert.prayer.getLocaleName(l10n, date: alert.scheduledTime);
    return prayerAlertTitle(l10n, alert.kind, prayer);
  }

  final day = ref.watch(prayerMinuteSnapshotProvider);
  final next = day == null ? null : resolveNextAdhanGlance(day);
  if (day == null || next == null) return null;
  return [
    next.prayer.getLocaleName(l10n, date: next.adhanTime),
    ref.watch(timeFormatterProvider).format(next.adhanTime),
    l10n.durationIn(
      compactDuration(l10n, next.adhanTime.difference(day.now)),
    ),
  ].join(_dot);
}

/// Today's five prayers in one line, the next one in bold, for tooltips.
@riverpod
String trayTimes(Ref ref) {
  final l10n = ref.watch(trayTextsProvider);
  final day = ref.watch(prayerMinuteSnapshotProvider);
  if (day == null) return '';
  final next = resolveNextAdhanGlance(day)?.adhanTime;
  return [
    for (final row in ref.watch(prayerScheduleProvider(day.calendarDayKey)))
      if (_rowLabel(l10n, row, ' ') case final label)
        if (next != null && row.prayerTime.isAtSameMomentAs(next))
          '<b>$label</b>'
        else
          label,
  ].join(_dot);
}

/// The whole tray menu as it should be now.
@riverpod
TrayMenu trayMenu(Ref ref) {
  final l10n = ref.watch(trayTextsProvider);
  // Until setup is done every page leads back to it.
  final ready = !ref.watch(onboardingNeededProvider);
  final alert = _alert(ref);
  final groups = [
    if (ready) _prayerRows(ref, l10n, alert),
    if (ready && alert == null) _openRows(ref, l10n),
    _appRows(ref, l10n),
  ].where((group) => group.isNotEmpty);

  return TrayMenu(
    rtl: l10n.localeName == 'ar',
    items: [
      for (final (index, group) in groups.indexed) ...[
        if (index > 0) TrayMenuItem.separator(key: 'line-$index'),
        ...group,
      ],
    ],
  );
}

PrayerAlertEvent? _alert(Ref ref) =>
    ref.watch(prayerAlertSessionStateProvider.select((it) => it?.event));

String _rowLabel(AppLocalizations l10n, PrayerScheduleRow row, String gap) =>
    '${row.prayer.getLocaleName(l10n, date: row.prayerTime)}$gap'
    '${row.formattedAdhanTime}';

/// The next prayer with today's times under it, then what can be done about
/// the prayer that is in.
List<TrayMenuItem> _prayerRows(
  Ref ref,
  AppLocalizations l10n,
  PrayerAlertEvent? alert,
) {
  final actions = ref.read(trayActionsProvider);
  final day = ref.watch(prayerMinuteSnapshotProvider);
  final status = ref.watch(trayStatusProvider);
  final today = const PrayerRoute().location;

  final times = <TrayMenuItem>[
    if (day != null)
      for (final row in ref.watch(prayerScheduleProvider(day.calendarDayKey)))
        TrayMenuItem(
          key: 'time-${row.prayer.name}',
          label: _rowLabel(l10n, row, _dot),
          disabled: !row.prayerTime.isAfter(day.now),
          onSelected: () => actions.open(today),
        ),
    if (alert == null) ..._muteRow(ref, l10n),
  ];

  return [
    if (status != null)
      TrayMenuItem.submenu(key: 'status', label: status, children: times)
    else if (ref.watch(prayerSetupNeededProvider) case final step?)
      TrayMenuItem(
        key: 'setup',
        label: switch (step) {
          PrayerSetupStep.location => l10n.prayerLocationRequiredTitle,
          PrayerSetupStep.method => l10n.prayerMethodRequiredTitle,
        },
        onSelected: () => actions.open(
          SettingsRoute(
            tab: switch (step) {
              PrayerSetupStep.location => kSettingsLocationTabKey,
              PrayerSetupStep.method => kSettingsPrayerTimesTabKey,
            },
          ).location,
        ),
      ),
    if (alert != null)
      TrayMenuItem(
        key: 'stop',
        label: switch (alert.kind) {
          _ when !alert.playSound => l10n.prayerAlertDismiss,
          PrayerAlertKind.adhan => l10n.trayStopAdhan,
          _ => l10n.adhanStop,
        },
        onSelected: actions.stopAlert,
      )
    else
      ..._logRow(ref, l10n),
  ];
}

/// The key of a row that acts on [prayer].
///
/// An open menu can still show the last prayer when the next one begins. A
/// press there must find no row, not the same row for another prayer.
String _keyOf(String row, PrayerOnDay prayer) =>
    '$row-${prayer.prayer.name}-${prayer.dayKey}';

/// Silences the next prayer this once. Absent when it would not sound anyway.
List<TrayMenuItem> _muteRow(Ref ref, AppLocalizations l10n) {
  final day = ref.watch(prayerMinuteSnapshotProvider);
  final next = day == null ? null : resolveNextAdhanGlance(day);
  final alerts = ref.watch(adhanSettingsProvider).value;
  if (next == null || alerts == null) return const [];
  final delivery = resolvePrayerAlertDelivery(
    mode: adhanSettingsModeFor(alerts, PrayerAlertKind.adhan, next.prayer),
    kind: PrayerAlertKind.adhan,
    settings: alerts,
    prayer: next.prayer,
  );
  if (!delivery.playSound) return const [];

  final prayer = (prayer: next.prayer, dayKey: next.dayKey);
  final actions = ref.read(trayActionsProvider);
  return [
    TrayMenuItem.separator(key: 'mute-line'),
    TrayMenuItem.checkbox(
      key: _keyOf('mute', prayer),
      label: l10n.trayMuteAlerts(
        next.prayer.getLocaleName(l10n, date: next.adhanTime),
      ),
      checked: ref.watch(mutedPrayersProvider).contains(prayer),
      onSelected: () => actions.toggleMuted(prayer),
    ),
  ];
}

/// The choices for the prayer that is in, until it is logged.
List<TrayMenuItem> _logRow(Ref ref, AppLocalizations l10n) {
  final day = ref.watch(prayerMinuteSnapshotProvider);
  if (day == null) return const [];
  final latest = resolveLatestPrayer(day);
  final status = ref.watch(
    completionStatusProvider(latest.prayer, latest.dayKey),
  );
  if (status != CompletionStatus.none) return const [];
  final actions = ref.read(trayActionsProvider);
  final prayer = (prayer: latest.prayer, dayKey: latest.dayKey);
  return [
    TrayMenuItem.submenu(
      key: 'log',
      label: l10n.trayLogPrayer(
        latest.prayer.getLocaleName(l10n, date: latest.time),
      ),
      children: [
        for (final choice in kTrackerCycleStatuses)
          TrayMenuItem(
            key: _keyOf('log-${choice.name}', prayer),
            label: choice.getLocaleName(l10n),
            onSelected: () => actions.log(prayer, choice),
          ),
      ],
    ),
  ];
}

/// What to go on with: the Quran, the adhkar of the hour, the recitation.
List<TrayMenuItem> _openRows(Ref ref, AppLocalizations l10n) {
  final actions = ref.read(trayActionsProvider);
  final lastPage = ref.watch(
    quranScreenSettingsProvider.select((s) => s.value?.lastPageNumber),
  );
  final adhkar = ref.watch(fortressRecommendedCategoriesProvider).firstOrNull;
  final recitation = ref.watch(
    recitationViewProvider.select(
      (view) => (
        surah: view.canPlay ? view.session.surah : null,
        playing: view.isPlaying && !view.isEnded,
      ),
    ),
  );
  final surah = switch (recitation.surah) {
    null => '',
    final number => AyahReferenceLogic.surahName(
      ref.read(quranMushafControllerProvider).getSurahSync(number),
      number,
      preferArabic: l10n.localeName == 'ar',
      fallbackName: '',
    ),
  };

  return [
    if (lastPage != null)
      if (todayQuranPage(
            lastPage: lastPage,
            portion: ref.watch(khatmahStatusProvider)?.portion,
          )
          case final page)
        TrayMenuItem(
          key: 'quran',
          label: [
            if (page == 1)
              l10n.fortressStartReading
            else
              l10n.tafsirContinueReading,
            localizedDigits(l10n, l10n.pageLabel(page)),
          ].join(_dot),
          onSelected: () => actions.readQuran(page),
        ),
    if (adhkar != null)
      TrayMenuItem(
        key: 'adhkar',
        // Keeps an Arabic title on the reading side of an English menu.
        label: l10n.localeName == 'ar' ? adhkar.title : '\u200e${adhkar.title}',
        onSelected: () => actions.readAdhkar(adhkar),
      ),
    if (surah.isNotEmpty)
      TrayMenuItem(
        key: 'recitation',
        label: recitation.playing
            ? l10n.trayPauseRecitation(surah)
            : l10n.trayPlayRecitation(surah),
        onSelected: actions.toggleRecitation,
      ),
  ];
}

List<TrayMenuItem> _appRows(Ref ref, AppLocalizations l10n) {
  final actions = ref.read(trayActionsProvider);
  final visible = ref.watch(
    nativeWindowStateProvider.select((window) => window.value?.visible ?? true),
  );
  final newVersion = ref.watch(newVersionProvider).value?.name;
  return [
    TrayMenuItem(
      key: 'window',
      label: visible ? l10n.trayHideApp : l10n.trayShowApp,
      onSelected: actions.toggleWindow,
    ),
    if (newVersion != null)
      TrayMenuItem(
        key: 'new-version',
        label: l10n.trayNewVersion(newVersion),
        onSelected: actions.getNewVersion,
      ),
    TrayMenuItem(key: 'quit', label: l10n.trayQuit, onSelected: actions.quit),
  ];
}
