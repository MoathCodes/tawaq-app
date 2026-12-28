import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:timezone/timezone.dart';

/// Localized prayer boundaries for the cached today / yesterday pair.
@immutable
class PrayerDayTimeline {
  /// Creates a timeline snapshot.
  const new({
    required this.fajrToday,
    required this.sunriseToday,
    required this.dhuhrToday,
    required this.asrToday,
    required this.maghribToday,
    required this.ishaToday,
    required this.asrYesterday,
    required this.maghribYesterday,
    required this.ishaYesterday,
    required this.middleOfNightToday,
    required this.middleOfNightYesterday,
    required this.lastThirdToday,
    required this.lastThirdYesterday,
    required this.fajrTomorrow,
  });

  final TZDateTime fajrToday;
  final TZDateTime sunriseToday;
  final TZDateTime dhuhrToday;
  final TZDateTime asrToday;
  final TZDateTime maghribToday;
  final TZDateTime ishaToday;
  final TZDateTime asrYesterday;

  /// At high latitudes this and [ishaYesterday] can fall after midnight.
  final TZDateTime maghribYesterday;
  final TZDateTime ishaYesterday;
  final TZDateTime middleOfNightToday;
  final TZDateTime middleOfNightYesterday;
  final TZDateTime lastThirdToday;
  final TZDateTime lastThirdYesterday;

  /// The real next fajr. Adding 24 hours to [fajrToday] is an hour off when
  /// the clocks change overnight.
  final TZDateTime fajrTomorrow;
}

/// Live prayer-day context: clock + today's/yesterday's schedules.
@immutable
class PrayerDaySnapshot {
  /// Creates a snapshot.
  const new({required this.now, required this.location, required this.bundle});

  final TZDateTime now;
  final Location location;
  final PrayerDayBundle bundle;

  PrayerTimes get today => bundle.today;
  PrayerTimes get yesterday => bundle.yesterday;
  SunnahTimes get todaySunnah => bundle.todaySunnah;
  SunnahTimes get yesterdaySunnah => bundle.yesterdaySunnah;
  PrayerDayTimeline get timeline => bundle.timeline;

  /// Stable key for providers that only care about the calendar day.
  int get calendarDayKey => completionDayKey(now, location);

  /// Whether [date] falls on the same local calendar day as [now].
  bool isSameCalendarDay(DateTime date) =>
      date.year == now.year && date.month == now.month && date.day == now.day;
}

/// Prayer times and sunnah night windows of one calendar day.
@immutable
class PrayerDaySchedule {
  /// Creates a [PrayerDaySchedule].
  const new({required this.times, required this.sunnah});

  /// Adhan times with the user's per-prayer adjustments applied.
  final PrayerTimes times;

  /// Middle and last third of the night that follows this day's Maghrib.
  final SunnahTimes sunnah;
}

/// Prayer times, sunnah windows, and timeline for a today/yesterday pair.
@immutable
class PrayerDayBundle {
  /// Creates a [PrayerDayBundle].
  const new({
    required this.today,
    required this.yesterday,
    required this.todaySunnah,
    required this.yesterdaySunnah,
    required this.timeline,
  });

  final PrayerTimes today;
  final PrayerTimes yesterday;
  final SunnahTimes todaySunnah;
  final SunnahTimes yesterdaySunnah;
  final PrayerDayTimeline timeline;
}
