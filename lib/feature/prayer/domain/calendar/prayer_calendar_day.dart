import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:timezone/timezone.dart';

/// The times shown in a calendar row, in order.
const kPrayerCalendarTimes = <Prayer>[
  Prayer.fajr,
  Prayer.sunrise,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];

/// One day of the prayer calendar.
@immutable
class PrayerCalendarDay {
  /// Creates a [PrayerCalendarDay].
  const new({
    required this.date,
    required this.hijriYear,
    required this.hijriMonth,
    required this.hijriDay,
    required this.location,
    required this.schedule,
    required this.occasions,
  });

  /// Calendar day. Only year, month, day and weekday are meaningful.
  final DateTime date;

  /// Hijri year with the user's adjustment applied.
  final int hijriYear;

  /// Hijri month (1-12) with the user's adjustment applied.
  final int hijriMonth;

  /// Hijri day with the user's adjustment applied.
  final int hijriDay;

  /// Timezone the times are shown in.
  final Location location;

  /// Prayer times, or null when the sun gives no usable times that day. This
  /// happens beyond the polar circles, around the start and end of the polar
  /// day and night.
  final PrayerDaySchedule? schedule;

  /// Occasions on this Hijri day.
  final List<DatedOccasion> occasions;

  /// Stable `yyyymmdd` key.
  int get key => calendarDayKeyFromDate(date);

  /// Whether this day is a Friday.
  bool get isFriday => date.weekday == DateTime.friday;

  /// Adhan time of [prayer] in [location], or null when there is none.
  DateTime? timeOf(Prayer prayer) =>
      schedule?.times.getTimesForPrayer(prayer, location);

  /// Middle of the night that follows this day's Maghrib.
  DateTime? get middleOfNight => switch (schedule) {
    null => null,
    final day => TZDateTime.from(day.sunnah.middleOfTheNight, location),
  };

  /// Start of the last third of the night that follows this day's Maghrib.
  DateTime? get lastThirdOfNight => switch (schedule) {
    null => null,
    final day => TZDateTime.from(day.sunnah.lastThirdOfTheNight, location),
  };

  /// Times that were estimated because the sun never reached the angle the
  /// calculation method needs (high latitudes).
  Set<Prayer> get estimated =>
      schedule?.times.estimatedPrayers.intersection(
        kPrayerCalendarTimes.toSet(),
      ) ??
      const {};

  /// Length of the fast, Fajr to Maghrib, between the minutes on display.
  Duration? get fastingDuration {
    final fajr = timeOf(Prayer.fajr);
    final maghrib = timeOf(Prayer.maghrib);
    if (fajr == null || maghrib == null) return null;
    return Duration(minutes: _epochMinute(maghrib) - _epochMinute(fajr));
  }
}

int _epochMinute(DateTime time) => time.millisecondsSinceEpoch ~/ 60000;

/// Computes every day of [month] with the same per-day computation the Prayer
/// screen uses.
List<PrayerCalendarDay> computePrayerCalendarMonth({
  required PrayerTimeInputs inputs,
  required PrayerCalendarMonth month,
}) => [
  for (final day in month.days(hijriAdjustmentDays: inputs.hijriAdjustmentDays))
    computePrayerCalendarDay(inputs: inputs, day: day),
];

/// Computes one calendar [day].
PrayerCalendarDay computePrayerCalendarDay({
  required PrayerTimeInputs inputs,
  required DateTime day,
}) {
  final hijri = HijriFormat.resolve(
    day,
    adjustmentDays: inputs.hijriAdjustmentDays,
  );
  return PrayerCalendarDay(
    date: day,
    hijriYear: hijri.hYear,
    hijriMonth: hijri.hMonth,
    hijriDay: hijri.hDay,
    location: inputs.location,
    schedule: _scheduleOrNull(inputs, day),
    occasions: occasionsOn(
      hijriMonth: hijri.hMonth,
      hijriDay: hijri.hDay,
    ),
  );
}

PrayerDaySchedule? _scheduleOrNull(PrayerTimeInputs inputs, DateTime day) {
  try {
    return computePrayerDaySchedule(inputs: inputs, day: day);
    // adhan_dart rounds a NaN hour when the sun does not rise or set on a
    // neighbouring day, and Dart reports that as UnsupportedError. Every other
    // failure is a real fault and reaches the screen's error state.
    // ignore: avoid_catching_errors
  } on UnsupportedError {
    return null;
  }
}
