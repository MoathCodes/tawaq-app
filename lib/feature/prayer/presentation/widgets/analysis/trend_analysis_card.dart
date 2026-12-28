import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_analytics.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics/prayer_analytics_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/trend_chart.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Card showing period trends, rates, and a stacked activity chart.
class TrendAnalysisCard extends ConsumerWidget {
  /// Creates a [TrendAnalysisCard].
  const new({this.fill = false, super.key});

  /// Whether the chart takes the height the card is given.
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FTheme.of(context);
    final l10n = context.l10n;
    final selectedPeriod = ref.watch(
      prayerAnalyticsSettingsProvider.select(
        (value) => value.value?.period ?? PrayerAnalyticsPeriod.weekly,
      ),
    );
    final dataPeriod = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.period ?? PrayerAnalyticsPeriod.weekly,
      ),
    );
    final enabled = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.asData?.value != null || !state.isLoading,
      ),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.playerAnalytics,
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedChoice<PrayerAnalyticsPeriod>(
            value: selectedPeriod,
            onChange: (period) {
              if (!enabled) return;
              ref
                  .read(prayerAnalyticsSettingsProvider.notifier)
                  .setPeriod(period);
            },
            options: [
              for (final period in PrayerAnalyticsPeriod.values)
                SegmentedOption(
                  value: period,
                  label: period.getLocaleName(l10n),
                ),
            ],
          ),
          if (dataPeriod == selectedPeriod)
            fill
                ? const Expanded(child: _PeriodTrendBody(fill: true))
                : const _PeriodTrendBody(),
        ],
      ),
    );
  }
}

class _PeriodTrendBody extends ConsumerWidget {
  const new({this.fill = false});

  final bool fill;

  String _periodSubtitle(AppLocalizations l10n, PrayerAnalyticsPeriod period) {
    return switch (period) {
      PrayerAnalyticsPeriod.weekly => l10n.onTimePrayersLast7Days,
      PrayerAnalyticsPeriod.monthly => l10n.onTimePrayersLast30Days,
      PrayerAnalyticsPeriod.yearly => l10n.onTimePrayersLast365Days,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final period = ref.watch(
      prayerAnalyticsSettingsProvider.select(
        (value) => value.value?.period ?? PrayerAnalyticsPeriod.weekly,
      ),
    );
    final analytics = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.periodAnalytics,
      ),
    );
    final isReady = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.isReady ?? false,
      ),
    );
    final hasRecordedData = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.hasRecordedData ?? false,
      ),
    );

    if (analytics == null || !isReady) {
      return const SizedBox.shrink();
    }

    if (!hasRecordedData) {
      return Center(
        heightFactor: fill ? null : 1,
        child: _NoPrayerRecordsState(
          title: l10n.prayerAnalyticsNoRecords,
          hint: l10n.prayerAnalyticsNoRecordsHint,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        _PeriodCompletionSummary(
          completionPercentage: analytics.completionPercentage,
          subtitle: localizedDigits(l10n, _periodSubtitle(l10n, period)),
        ),
        const SizedBox(height: AppSpacing.md),
        _StatusShares(analytics: analytics),
        const SizedBox(height: AppSpacing.lg),
        if (fill)
          const Expanded(child: TrendChart(fill: true))
        else
          const TrendChart(),
      ],
    );
  }
}

class _NoPrayerRecordsState extends StatelessWidget {
  const new({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            FLucideIcons.calendarDays,
            size: 24,
            color: theme.colors.mutedForeground,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.typography.body.md.copyWith(
              color: theme.colors.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodCompletionSummary extends StatelessWidget {
  const new({required this.completionPercentage, required this.subtitle});

  final double completionPercentage;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    final colors = theme.colors;
    final percent = (completionPercentage * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              localizedDigits(context.l10n, '$percent%'),
              style: theme.typography.body.xl3.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.foreground,
                height: 1,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  subtitle,
                  style: theme.typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// How the logged prayers were prayed: one bar, then what each colour means.
class _StatusShares extends StatelessWidget {
  const new({required this.analytics});

  final PrayerAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final shares = [
      (CompletionStatus.jamaah, l10n.jamaahRate, analytics.jamaahPercentage),
      (CompletionStatus.onTime, l10n.onTimeRate, analytics.onTimePercentage),
      (CompletionStatus.late, l10n.lateRate, analytics.latePercentage),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ClipRRect(
          borderRadius: theme.radii.full,
          child: SizedBox(
            height: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                for (final (status, _, share) in shares)
                  if (share > 0)
                    Expanded(
                      flex: (share * 1000).round(),
                      child: ColoredBox(color: status.getBadgeColor(colors)),
                    ),
                if (shares.every((share) => share.$3 == 0))
                  Expanded(
                    child: ColoredBox(
                      color: colors.foreground.withValues(alpha: 0.08),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Row(
          spacing: AppSpacing.sm,
          children: [
            for (final (status, label, share) in shares)
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: status.getBadgeColor(colors),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.xs.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        localizedDigits(l10n, '${(share * 100).round()}%'),
                        style: theme.typography.body.md.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
