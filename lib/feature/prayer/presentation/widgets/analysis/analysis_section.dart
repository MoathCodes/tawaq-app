import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics/prayer_analytics_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/trend_analysis_card.dart';

/// How the chosen period went.
class AnalysisSection extends ConsumerWidget {
  /// Creates an [AnalysisSection].
  const new({this.fill = false, super.key});

  /// Whether the card fills the height it is given, and not only what it needs.
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysisState = ref.watch(prayerAnalysisSectionProvider);

    return analysisState.when(
      skipLoadingOnRefresh: false,
      data: (data) => data.isReady
          ? TrendAnalysisCard(fill: fill)
          : _AnalysisLoadingContent(fill: fill),
      loading: () => analysisState.value?.isReady ?? false
          ? TrendAnalysisCard(fill: fill)
          : _AnalysisLoadingContent(fill: fill),
      error: (_, _) => AppCard(
        child: ErrorStatePanel(
          message: context.l10n.prayerAnalyticsLoadFailed,
          retryLabel: context.l10n.retryAction,
          onRetry: () =>
              ref.read(prayerAnalysisSectionProvider.notifier).retry(),
        ),
      ),
    );
  }
}

class _AnalysisLoadingContent extends StatelessWidget {
  const new({required this.fill});

  final bool fill;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loadingAnalytics,
    child: FSkeletonizer(child: TrendAnalysisCard(fill: fill)),
  );
}
