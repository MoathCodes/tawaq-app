import 'dart:math' as math;

import 'package:tawaq/core/utils/date_extensions.dart';
import 'package:tawaq/feature/prayer/domain/completion_dedup.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analysis_section.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analytics.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:timezone/timezone.dart';

/// Pure functions for prayer analytics and trend aggregation.
///
/// Days are stepped by calendar parts. Adding 24 hours lands on the wrong day
/// around daylight-saving changes.
class PrayerAnalyticsCalculator {
  const new _();

  /// Number of obligatory prayers per day.
  static const int prayersPerDay = 5;

  /// Inclusive calendar-day bounds for a period (matches trend chart buckets).
  static ({DateTime start, DateTime end}) periodCalendarRange(
    PrayerAnalyticsPeriod period,
    DateTime anchor,
  ) {
    final todayStart = DateTime(anchor.year, anchor.month, anchor.day);
    final todayEnd = endOfDay(anchor);

    final start = switch (period) {
      PrayerAnalyticsPeriod.weekly => _addDays(todayStart, -6),
      PrayerAnalyticsPeriod.monthly => _addDays(todayStart, -29),
      PrayerAnalyticsPeriod.yearly => DateTime(
        todayStart.year,
        todayStart.month - 11,
      ),
    };

    return (start: start, end: todayEnd);
  }

  /// Number of inclusive calendar days in [periodCalendarRange].
  static int calendarDaysInPeriod(
    PrayerAnalyticsPeriod period,
    DateTime anchor,
  ) {
    final range = periodCalendarRange(period, anchor);
    return _daysBetween(range.start, range.end) + 1;
  }

  /// Weighted performance score from 0.0 to 1.0 for today's counts.
  ///
  /// Jamaah = 1.0, OnTime = 0.85, Late = 0.5, Missed = 0.
  static double calculatePerformanceScore(Map<CompletionStatus, int> counts) {
    final jamaah = counts[CompletionStatus.jamaah] ?? 0;
    final onTime = counts[CompletionStatus.onTime] ?? 0;
    final late = counts[CompletionStatus.late] ?? 0;
    if (prayersPerDay == 0) return 0;

    final totalScore = (jamaah * 1.0) + (onTime * 0.85) + (late * 0.5);
    return (totalScore / prayersPerDay).clamp(0.0, 1.0);
  }

  /// Empty status counts for trend buckets.
  static Map<CompletionStatus, int> emptyStatusCounts() {
    return {for (final status in CompletionStatus.values) status: 0};
  }

  /// Initializes empty trend buckets for [period] over [rangeStart, rangeEnd].
  static List<PrayerTrendBucket> initializeTrendBuckets({
    required PrayerAnalyticsPeriod period,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final buckets = <PrayerTrendBucket>[];

    switch (period) {
      case PrayerAnalyticsPeriod.weekly:
        for (var i = 0; i < 7; i++) {
          final dayStart = _addDays(rangeStart, i);
          final dayEnd = endOfDay(dayStart);
          buckets.add(
            PrayerTrendBucket(
              start: dayStart,
              end: dayEnd,
              statusCounts: emptyStatusCounts(),
            ),
          );
        }
      case PrayerAnalyticsPeriod.monthly:
        var cursor = rangeStart;
        while (cursor.isBefore(rangeEnd) || cursor.isSameDate(rangeEnd)) {
          final lastDay = _addDays(cursor, 6);
          final bucketEnd = lastDay.isBefore(rangeEnd)
              ? endOfDay(lastDay)
              : rangeEnd;
          buckets.add(
            PrayerTrendBucket(
              start: cursor,
              end: bucketEnd,
              statusCounts: emptyStatusCounts(),
            ),
          );
          cursor = bucketEnd.add(const Duration(milliseconds: 1));
        }
      case PrayerAnalyticsPeriod.yearly:
        for (var i = 11; i >= 0; i--) {
          final monthStart = DateTime(rangeEnd.year, rangeEnd.month - i);
          final monthEnd = DateTime(
            monthStart.year,
            monthStart.month + 1,
          ).subtract(const Duration(milliseconds: 1));
          buckets.add(
            PrayerTrendBucket(
              start: monthStart,
              end: monthEnd,
              statusCounts: emptyStatusCounts(),
            ),
          );
        }
    }

    return buckets;
  }

  /// Fills trend buckets from deduped [completions] in [location].
  static List<PrayerTrendBucket> buildTrendBuckets({
    required PrayerAnalyticsPeriod period,
    required List<PrayerCompletion> completions,
    required Location location,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final buckets = initializeTrendBuckets(
      period: period,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );

    for (var i = 0; i < buckets.length; i++) {
      final bucket = buckets[i];
      final bucketCompletions = completions
          .where(
            (c) =>
                dateFromCalendarDayKey(recordedDayKey(c, location))
                    .isBetween(bucket.start, bucket.end),
          )
          .toList();
      buckets[i] = PrayerTrendBucket(
        start: bucket.start,
        end: bucket.end,
        statusCounts: countDedupedStatuses(bucketCompletions, location),
        prayer: bucket.prayer,
      );
    }

    return buckets;
  }

  /// Calculates the completion percentage for a period.
  ///
  /// Only counts [CompletionStatus.jamaah] and [CompletionStatus.onTime]
  /// as "completed" prayers.
  ///
  /// Returns a value between 0.0 and 1.0.
  static double calculateCompletionPercentage({
    required Map<CompletionStatus, int> statusCounts,
    required int expectedPrayers,
  }) {
    if (expectedPrayers <= 0) return 0;

    final jamaahCount = statusCounts[CompletionStatus.jamaah] ?? 0;
    final onTimeCount = statusCounts[CompletionStatus.onTime] ?? 0;
    final completedCount = jamaahCount + onTimeCount;

    return (completedCount / expectedPrayers).clamp(0.0, 1.0);
  }

  /// Calculates the percentage for a specific completion status.
  ///
  /// Returns a value between 0.0 and 1.0.
  static double calculateStatusPercentage({
    required int count,
    required int expectedPrayers,
  }) {
    if (expectedPrayers <= 0) return 0;
    return (count / expectedPrayers).clamp(0.0, 1.0);
  }

  /// Calculates the expected number of prayers for a given period.
  ///
  /// Clamps to the number of days since the first recorded prayer if that
  /// is less than the period duration. This prevents inflated expected counts
  /// for new users.
  ///
  /// Returns 0 if [firstRecordedDate] is null (no prayers recorded yet).
  static int calculateExpectedPrayers({
    required PrayerAnalyticsPeriod period,
    required DateTime? firstRecordedDate,
    required DateTime now,
  }) {
    if (firstRecordedDate == null) return 0;

    final daysSinceFirst = _daysBetween(firstRecordedDate, now) + 1;
    final periodDays = calendarDaysInPeriod(period, now);

    final effectiveDays = math.min(periodDays, daysSinceFirst);

    return effectiveDays * prayersPerDay;
  }

  /// Computes current and best prayer streaks from fully completed days.
  ///
  /// A day is considered "fully completed" if all 5 obligatory prayers
  /// were performed with a positive status (jamaah, onTime, or late).
  ///
  static ({int current, int best}) computeStreaks({
    required List<DateTime> fullyCompletedDays,
    required DateTime today,
  }) {
    if (fullyCompletedDays.isEmpty) {
      return (current: 0, best: 0);
    }

    final completedDays = [...fullyCompletedDays]..sort();
    var bestStreak = 0;
    var currentStreak = 0;
    DateTime? previousDay;

    for (final day in completedDays) {
      if (previousDay == null) {
        currentStreak = 1;
      } else if (_daysBetween(previousDay, day) == 1) {
        currentStreak++;
      } else {
        if (currentStreak > bestStreak) {
          bestStreak = currentStreak;
        }
        currentStreak = 1;
      }
      previousDay = day;
    }

    if (currentStreak > bestStreak) {
      bestStreak = currentStreak;
    }

    var activeStreak = 0;
    if (previousDay != null) {
      final daysDiff = _daysBetween(previousDay, today);

      if (daysDiff >= 0 && daysDiff <= 1) {
        activeStreak = currentStreak;
      }
    }

    return (current: activeStreak, best: bestStreak);
  }

  /// Calculates period rates among recorded completions (jamaah/on-time/late).
  /// Unrecorded days and legacy missed/none rows never enter the denominator.
  static PrayerAnalytics calculateAnalytics({
    required PrayerAnalyticsPeriod period,
    required Map<CompletionStatus, int> statusCounts,
    required int currentStreak,
    required int bestStreak,
  }) {
    final jamaahCount = statusCounts[CompletionStatus.jamaah] ?? 0;
    final onTimeCount = statusCounts[CompletionStatus.onTime] ?? 0;
    final lateCount = statusCounts[CompletionStatus.late] ?? 0;
    final recorded = jamaahCount + onTimeCount + lateCount;

    final completionPct = calculateCompletionPercentage(
      statusCounts: statusCounts,
      expectedPrayers: recorded,
    );

    return PrayerAnalytics(
      period: period,
      completionPercentage: _formatPercentage(completionPct),
      jamaahPercentage: _formatPercentage(
        calculateStatusPercentage(
          count: jamaahCount,
          expectedPrayers: recorded,
        ),
      ),
      onTimePercentage: _formatPercentage(
        calculateStatusPercentage(
          count: onTimeCount,
          expectedPrayers: recorded,
        ),
      ),
      latePercentage: _formatPercentage(
        calculateStatusPercentage(count: lateCount, expectedPrayers: recorded),
      ),
      currentStreak: currentStreak,
      bestStreak: bestStreak,
    );
  }

  static double _formatPercentage(double value) {
    return value;
  }

  /// Last millisecond of [day]'s calendar day.
  static DateTime endOfDay(DateTime day) =>
      _addDays(day, 1).subtract(const Duration(milliseconds: 1));

  static DateTime _addDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}
