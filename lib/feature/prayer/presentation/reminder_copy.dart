import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_planner.dart';
import 'package:tawaq/feature/prayer/presentation/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// What the notification for [reminder] says at [now]. Only fasting has a body.
({String title, String body}) reminderCopy(
  AppLocalizations l10n,
  PlannedReminder reminder,
  DateTime now,
) => switch (reminder) {
  BeforeAdhanReminder(:final prayer) => (
    title: l10n.reminderBeforeAdhanTitle(
      reminder.minutesLeft(now),
      prayer.getLocaleName(l10n),
      localizeDigits('${reminder.minutesLeft(now)}', l10n.localeName),
    ),
    body: '',
  ),
  AdhkarReminder(:final isMorning) => (
    title: isMorning ? l10n.reminderMorningAdhkar : l10n.reminderEveningAdhkar,
    body: '',
  ),
  KahfReminder() => (title: l10n.reminderKahf, body: ''),
  FastingReminder(:final reasons) => (
    title: l10n.reminderFastingTitle,
    body: reasons.map((reason) => _reason(l10n, reason)).join(' · '),
  ),
};

String _reason(AppLocalizations l10n, FastingReason reason) => switch (reason) {
  FastingReason.monday => l10n.reminderFastMonday,
  FastingReason.thursday => l10n.reminderFastThursday,
  FastingReason.whiteDay => l10n.reminderFastWhiteDay,
  FastingReason.tasua => l10n.reminderFastTasua,
  FastingReason.ashura => l10n.reminderFastAshura,
  FastingReason.arafah => l10n.reminderFastArafah,
};
