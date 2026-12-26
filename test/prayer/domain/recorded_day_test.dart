import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/completion_dedup.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analytics.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_analytics_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

PrayerCompletion _row(DateTime time, {int? dayKey}) => PrayerCompletion(
  id: 1,
  prayer: Prayer.fajr,
  completionTime: time,
  status: CompletionStatus.onTime,
  dayKey: dayKey,
);

void main() {
  setUpAll(tz.initializeTimeZones);

  group('recordedDayKey', () {
    test('a stored day never moves with the timezone', () {
      final row = _row(
        TZDateTime(getLocation('Asia/Riyadh'), 2026, 10, 10),
        dayKey: 20261010,
      );
      for (final zone in [
        'Europe/London',
        'Pacific/Auckland',
        'Pacific/Honolulu',
      ]) {
        expect(recordedDayKey(row, getLocation(zone)), 20261010);
      }
    });

    test('older rows keep their day after travelling between any zones', () {
      const zones = [
        'Asia/Riyadh',
        'Europe/London',
        'America/New_York',
        'America/Los_Angeles',
        'Pacific/Honolulu',
        'Asia/Kolkata',
        'Asia/Kathmandu',
        'Asia/Jakarta',
        'Australia/Sydney',
        'Pacific/Auckland',
        'Pacific/Chatham',
        'Africa/Cairo',
        'America/St_Johns',
      ];
      for (final recorded in zones) {
        for (final viewed in zones) {
          for (final (month, day) in [(1, 15), (4, 24), (7, 1), (10, 10)]) {
            // Midnight is skipped in Cairo on 24 April; it resolves to 01:00.
            final row = _row(
              calendarDayFromKey(
                20260000 + month * 100 + day,
                getLocation(recorded),
              ),
            );
            expect(
              recordedDayKey(row, getLocation(viewed)),
              20260000 + month * 100 + day,
              reason: '$recorded seen from $viewed',
            );
          }
        }
      }
    });

    test('a real completion instant falls on its local day', () {
      final row = _row(DateTime.utc(2026, 10, 10, 22, 41, 7));
      expect(recordedDayKey(row, getLocation('Asia/Riyadh')), 20261011);
      expect(recordedDayKey(row, getLocation('Europe/London')), 20261010);
    });

    test('older rows serialize exactly as before', () {
      expect(_row(DateTime.utc(2026)).toJson().keys, [
        'id',
        'prayer',
        'completionTime',
        'status',
      ]);
    });
  });

  group('calendar steps in analytics', () {
    // Run under a daylight-saving device zone as well (TZ=Europe/London).
    test('a streak survives every day of the year', () {
      final days = [for (var i = 0; i < 365; i++) DateTime(2026, 1, 1 + i)];
      expect(
        PrayerAnalyticsCalculator.computeStreaks(
          fullyCompletedDays: days,
          today: days.last,
        ),
        (current: 365, best: 365),
      );
    });

    test('a two-day gap always ends the active streak', () {
      for (var i = 0; i < 365; i++) {
        final streak = PrayerAnalyticsCalculator.computeStreaks(
          fullyCompletedDays: [DateTime(2026, 1, 1 + i)],
          today: DateTime(2026, 1, 3 + i),
        );
        expect(streak.current, 0);
      }
    });

    test('week and month ranges cover whole calendar days', () {
      for (var i = 0; i < 365; i++) {
        final anchor = DateTime(2026, 1, 1 + i, 15);
        for (final (period, days) in [
          (PrayerAnalyticsPeriod.weekly, 7),
          (PrayerAnalyticsPeriod.monthly, 30),
        ]) {
          expect(
            PrayerAnalyticsCalculator.calendarDaysInPeriod(period, anchor),
            days,
          );
          final range = PrayerAnalyticsCalculator.periodCalendarRange(
            period,
            anchor,
          );
          final buckets = PrayerAnalyticsCalculator.initializeTrendBuckets(
            period: period,
            rangeStart: range.start,
            rangeEnd: range.end,
          );
          for (final bucket in buckets) {
            expect(bucket.start.hour, 0);
            expect(bucket.end.hour, 23);
          }
        }
      }
    });
  });
}
