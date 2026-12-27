import 'package:adhan_dart/adhan_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/completion_dedup.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analysis_section.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analytics.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_analytics_calculator.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_repair_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:timezone/timezone.dart';

part 'prayer_analytics_provider.g.dart';

/// Async notifier for the prayer analysis section (today's gauge + trend
/// chart).
@riverpod
class PrayerAnalysisSectionNotifier extends _$PrayerAnalysisSectionNotifier {
  @override
  FutureOr<PrayerAnalysisSectionData> build() {
    ref.watch(prayerCalendarDayKeyProvider);
    final period =
        ref.watch(prayerAnalyticsSettingsProvider).value?.period ??
        PrayerAnalyticsPeriod.weekly;
    final store = ref.watch(prayerCompletionStoreProvider);
    // Without a wait there is no loading state, which would flash on every log.
    if (store case AsyncData(value: final index)) {
      return _computeSection(period, index);
    }
    return ref
        .watch(prayerCompletionStoreProvider.future)
        .then((index) => _computeSection(period, index));
  }

  /// Retries failed history dependencies before rebuilding the analysis.
  void retry() {
    if (ref.read(prayerCompletionsRepairProvider).hasError) {
      ref.invalidate(prayerCompletionsRepairProvider);
    }
    if (ref.read(prayerCompletionStoreProvider).hasError) {
      ref.invalidate(prayerCompletionStoreProvider);
    }
    ref.invalidateSelf();
  }

  PrayerAnalysisSectionData _computeSection(
    PrayerAnalyticsPeriod period,
    Map<int, List<PrayerCompletion>> index,
  ) {
    if (!ref.mounted) {
      return PrayerAnalysisSectionData.empty(period);
    }

    final calendarDayKey = ref.read(prayerCalendarDayKeyProvider);
    final settings = ref.read(effectivePrayerSettingsProvider);
    if (settings == null) {
      return PrayerAnalysisSectionData.empty(period);
    }

    final location = settings.location;
    final instant =
        ref.read(prayerDayProvider).value?.now ??
        ref.read(appClockProvider).value;
    if (instant == null) {
      return PrayerAnalysisSectionData.empty(period);
    }
    final now = TZDateTime.from(instant, location);
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = PrayerAnalyticsCalculator.endOfDay(todayStart);
    final todayDayKey = calendarDayKey != 0
        ? calendarDayKey
        : calendarDayKeyFromDate(todayStart);

    final todayCompletions = index[todayDayKey] ?? const [];
    final todayCounts = countDedupedStatuses(todayCompletions, location);
    final todayPrayerStatuses = mapPrayerStatuses(
      todayCompletions,
      location,
      todayDayKey,
    );
    final performanceScore =
        PrayerAnalyticsCalculator.calculatePerformanceScore(todayCounts);

    final range = PrayerAnalyticsCalculator.periodCalendarRange(period, now);
    final rangeStartKey = calendarDayKeyFromDate(range.start);
    final rangeEndKey = calendarDayKeyFromDate(range.end);
    final periodCompletions = <PrayerCompletion>[
      for (final entry in index.entries)
        if (entry.key >= rangeStartKey && entry.key <= rangeEndKey)
          ...entry.value,
    ];
    final periodCounts = countDedupedStatuses(periodCompletions, location);
    final hasRecordedData = periodCounts.values.any((count) => count > 0);
    final completedDays = <DateTime>[
      for (final entry in index.entries)
        if (_isFullyCompleted(entry.key, entry.value, location))
          calendarDayFromKey(entry.key, location),
    ]..sort();
    final streaks = PrayerAnalyticsCalculator.computeStreaks(
      fullyCompletedDays: completedDays,
      today: todayStart,
    );
    final periodAnalytics = PrayerAnalyticsCalculator.calculateAnalytics(
      period: period,
      statusCounts: periodCounts,
      currentStreak: streaks.current,
      bestStreak: streaks.best,
    );

    final rangeStart = PrayerAnalyticsCalculator.periodCalendarRange(
      period,
      todayStart,
    ).start;

    final trendBuckets = PrayerAnalyticsCalculator.buildTrendBuckets(
      period: period,
      completions: periodCompletions,
      location: location,
      rangeStart: rangeStart,
      rangeEnd: todayEnd,
    );

    return PrayerAnalysisSectionData(
      period: period,
      isReady: true,
      hasRecordedData: hasRecordedData,
      todayStatusCounts: todayCounts,
      todayPrayerStatuses: todayPrayerStatuses,
      todayPerformanceScore: performanceScore,
      periodAnalytics: periodAnalytics,
      trendBuckets: trendBuckets,
    );
  }

  bool _isFullyCompleted(
    int dayKey,
    List<PrayerCompletion> completions,
    Location location,
  ) {
    final statuses = mapPrayerStatuses(completions, location, dayKey);
    return Prayer.obligatoryPrayers.every((prayer) {
      final status = statuses[prayer] ?? CompletionStatus.none;
      return status != CompletionStatus.none &&
          status != CompletionStatus.missed;
    });
  }
}
