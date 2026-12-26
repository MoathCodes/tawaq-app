import 'dart:async';

import 'package:local_notifier/local_notifier.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_readiness.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_planner.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/domain/services/adhan_time_utils.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/reminder_copy.dart';
import 'package:tawaq/l10n/app_localizations.dart';

part 'reminder_scheduler_provider.g.dart';

/// Al-Kahf starts on this page of the mushaf.
const _kahfPage = 293;

/// Shows one reminder. Its [openLabel] button opens the app on [location].
typedef ShowReminder = Future<void> Function({
  required String title,
  required String body,
  required String openLabel,
  required String location,
});

/// Shows reminders as silent system notifications.
///
/// The button is there because Linux reports no click on the notification
/// itself.
@Riverpod(keepAlive: true)
ShowReminder showReminder(Ref ref) =>
    ({required title, required body, required openLabel, required location}) {
      void open() {
        ref.read(appRouterProvider).go(location);
        unawaited(ref.read(desktopWindowControllerProvider).showMainWindow());
      }

      final notification = LocalNotification(
        title: title,
        body: body,
        silent: true,
        actions: [LocalNotificationAction(text: openLabel)],
      );
      notification
        ..onClick = open
        ..onClickAction = (_) => open();
      return notification.show();
    };

/// Shows the reminders the user turned on when their time comes.
///
/// Runs on the same clock as the prayer alerts. A reminder that came due while
/// the computer slept is shown late, until it stops being useful.
@Riverpod(keepAlive: true)
void reminderScheduler(Ref ref) {
  if (!isDesktopPlatform) return;

  DateTime? previous;
  Object? plannedFor;
  var plan = <PlannedReminder>[];

  // Loads the saved choices before the first minute that needs them.
  ref.listen(reminderSettingsProvider, (_, _) {});
  ref.listen(prayerDayProvider, (_, next) {
    final day = next.asData?.value;
    final settings = ref.read(reminderSettingsProvider).value;
    final prayer = ref.read(effectivePrayerSettingsProvider);
    if (day == null ||
        settings == null ||
        prayer == null ||
        !ref.read(prayerAlertsReadyProvider)) {
      previous = null;
      return;
    }
    // The first tick only marks the time, so opening the app is quiet.
    final since = previous;
    previous = day.now;
    if (since == null || settings == ReminderSettings.defaults()) return;
    if (ref.read(adhanSettingsProvider).value?.muteAll ?? true) return;

    final key = (day.calendarDayKey, day.bundle, settings);
    if (plannedFor != key) {
      plannedFor = key;
      plan = planReminders(
        day: day,
        settings: settings,
        hijriAdjustmentDays: prayer.hijriAdjustmentDays,
      );
    }
    final l10n = lookupAppLocalizations(
      Locale(ref.read(localeProvider).value ?? 'en'),
    );
    for (final reminder in plan) {
      if (!didCrossPrayerTime(
        previous: since,
        now: day.now,
        target: reminder.due,
        window: reminder.expires.difference(reminder.due),
        cutoff: reminder.expires,
      )) {
        continue;
      }
      final (:title, :body) = reminderCopy(l10n, reminder, day.now);
      unawaited(
        ref
            .read(showReminderProvider)(
              title: title,
              body: body,
              openLabel: l10n.reminderOpen,
              location: _locationOf(reminder),
            )
            .onError(
              (error, stack) => ref
                  .read(loggerProvider)
                  .w('Reminder failed', error: error, stackTrace: stack),
            ),
      );
    }
  });
}

String _locationOf(PlannedReminder reminder) => switch (reminder) {
  AdhkarReminder() => const MuslimFortressRoute().location,
  KahfReminder() => const QuranRoute(page: _kahfPage).location,
  FastingReminder() => const PrayerCalendarRoute().location,
  BeforeAdhanReminder() => const PrayerRoute().location,
};
