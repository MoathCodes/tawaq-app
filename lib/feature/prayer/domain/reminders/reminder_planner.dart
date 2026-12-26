import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:timezone/timezone.dart';

/// How long after Fajr, Asr, sunrise or Maghrib a reminder waits, so it does
/// not arrive during the prayer.
const kReminderDelay = Duration(minutes: 30);

/// A reason to fast tomorrow.
enum FastingReason { monday, thursday, whiteDay, tasua, ashura, arafah }

/// One quiet reminder and when it is due.
@immutable
sealed class PlannedReminder {
  const new({required this.due, required this.expires});

  /// When to show it.
  final TZDateTime due;

  /// When it is no longer worth showing, for a computer that was asleep.
  final TZDateTime expires;
}

/// The adhan of [prayer] is close.
class BeforeAdhanReminder extends PlannedReminder {
  /// Creates the reminder.
  const new({required this.prayer, required super.due, required super.expires});

  final Prayer prayer;

  /// Whole minutes from [now] until the adhan, which is when this expires.
  int minutesLeft(DateTime now) =>
      (expires.difference(now).inSeconds / Duration.secondsPerMinute).ceil();
}

/// Morning or evening adhkar.
class AdhkarReminder extends PlannedReminder {
  /// Creates the reminder.
  const new({
    required this.isMorning,
    required super.due,
    required super.expires,
  });

  final bool isMorning;
}

/// Surat al-Kahf on Friday.
class KahfReminder extends PlannedReminder {
  /// Creates the reminder.
  const new({required super.due, required super.expires});
}

/// Tomorrow is a day for voluntary fasting.
class FastingReminder extends PlannedReminder {
  /// Creates the reminder.
  const new({
    required this.reasons,
    required super.due,
    required super.expires,
  });

  final List<FastingReason> reasons;
}

/// The reminders that fall on the calendar day of [day].
List<PlannedReminder> planReminders({
  required PrayerDaySnapshot day,
  required ReminderSettings settings,
  required int hijriAdjustmentDays,
}) {
  final timeline = day.timeline;
  final before = Duration(minutes: settings.beforeAdhanMinutes);
  return [
    if (settings.beforeAdhanMinutes > 0)
      for (final (prayer, adhan) in [
        // In a northern summer Isha can come after midnight.
        (Prayer.isha, timeline.ishaYesterday),
        (Prayer.fajr, timeline.fajrToday),
        (Prayer.dhuhr, timeline.dhuhrToday),
        (Prayer.asr, timeline.asrToday),
        (Prayer.maghrib, timeline.maghribToday),
        (Prayer.isha, timeline.ishaToday),
        // Fajr just after midnight is announced the evening before.
        (Prayer.fajr, timeline.fajrTomorrow),
      ])
        BeforeAdhanReminder(
          prayer: prayer,
          due: adhan.subtract(before),
          expires: adhan,
        ),
    if (settings.morningAdhkar)
      AdhkarReminder(
        isMorning: true,
        due: timeline.fajrToday.add(kReminderDelay),
        expires: timeline.dhuhrToday,
      ),
    if (settings.eveningAdhkar)
      AdhkarReminder(
        isMorning: false,
        due: timeline.asrToday.add(kReminderDelay),
        expires: timeline.ishaToday,
      ),
    if (settings.fridayKahf && day.now.weekday == DateTime.friday)
      KahfReminder(
        due: timeline.sunriseToday.add(kReminderDelay),
        expires: timeline.maghribToday,
      ),
    if (_fastingReasons(day.now, settings, hijriAdjustmentDays)
        case final reasons when reasons.isNotEmpty)
      FastingReminder(
        reasons: reasons,
        due: _fastingDue(day),
        expires: timeline.fajrTomorrow,
      ),
  ];
}

/// Half an hour after Maghrib, but still on the evening before the fast: far
/// north, Maghrib can come after midnight.
TZDateTime _fastingDue(PrayerDaySnapshot day) {
  final now = day.now;
  final latest = TZDateTime(day.location, now.year, now.month, now.day, 23);
  final due = day.timeline.maghribToday.add(kReminderDelay);
  return due.isAfter(latest) ? latest : due;
}

/// Why the day after [today] is a day for fasting, by the user's choices.
///
/// Empty in Ramadan, on both Eids and on the days of Tashriq.
List<FastingReason> _fastingReasons(
  DateTime today,
  ReminderSettings settings,
  int hijriAdjustmentDays,
) {
  final tomorrow = DateTime.utc(today.year, today.month, today.day + 1);
  final hijri = HijriFormat.resolve(
    tomorrow,
    adjustmentDays: hijriAdjustmentDays,
  );
  final occasions = occasionsOn(hijriMonth: hijri.hMonth, hijriDay: hijri.hDay);
  if (occasions.any((o) => o.kind != DatedOccasionKind.voluntaryFast)) {
    return const [];
  }
  final ids = {for (final occasion in occasions) occasion.id};
  return [
    if (settings.fastArafah && ids.contains(DatedOccasionId.arafah))
      FastingReason.arafah,
    if (settings.fastAshura && ids.contains(DatedOccasionId.tasua))
      FastingReason.tasua,
    if (settings.fastAshura && ids.contains(DatedOccasionId.ashura))
      FastingReason.ashura,
    if (settings.fastWhiteDays && ids.contains(DatedOccasionId.whiteDays))
      FastingReason.whiteDay,
    if (settings.fastMondayThursday && tomorrow.weekday == DateTime.monday)
      FastingReason.monday,
    if (settings.fastMondayThursday && tomorrow.weekday == DateTime.thursday)
      FastingReason.thursday,
  ];
}
