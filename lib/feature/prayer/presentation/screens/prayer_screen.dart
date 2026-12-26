import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/analysis_section.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_header.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_tools_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_schedule_list.dart';
import 'package:tawaq/theme/theme.dart';

class _PrayerSetupScreen extends StatelessWidget {
  const new({required this.step, required this.onOpenSettings});
  final PrayerSetupStep step;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.all(AppSpacing.md);
        final minHeight = constraints.maxHeight - padding.vertical;

        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: PrayerSetupAlert(
                step: step,
                onOpenSettings: onOpenSettings,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Takes the place of the live times on the few polar days without them.
class _NoLiveTimes extends StatelessWidget {
  const new({required this.gap, required this.onOpenCalendar});
  final PrayerTimesGap gap;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, body) = switch (gap) {
      .today => (l10n.prayerCalendarNoTimes, l10n.prayerCalendarNoTimesHint),
      .lastNight => (l10n.prayerNoLiveTimes, l10n.prayerNoLiveTimesHint),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        FAlert(
          icon: const Icon(FLucideIcons.sunDim),
          title: Text(title),
          subtitle: Text(body),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: onOpenCalendar,
            prefix: const Icon(FLucideIcons.calendarDays),
            child: Text(l10n.prayerCalendarOpen),
          ),
        ),
      ],
    );
  }
}

/// Whether the prayer page uses a horizontal hero/schedule vs analysis split.
bool prayerPageUsesSplit(double containerWidth) {
  return canUseHorizontalSplit(
    containerWidth: containerWidth,
    sideMin: kStudyPanelMinExtent,
    mainMin: kMainPaneMinExtent,
    spacer: AppSpacing.lg,
  );
}

/// Width available to the analysis column for the given page layout.
double prayerAnalysisColumnWidth({
  required double containerWidth,
  required bool pageSplit,
}) {
  if (!pageSplit) return containerWidth;
  return (containerWidth - AppSpacing.lg) * 4 / 10;
}

/// Whether daily and trend analysis cards render side-by-side.
bool prayerAnalysisCardsSideBySide(BuildContext context, double analysisWidth) {
  final lg = context.theme.breakpoints.lg;
  return analysisWidth >= 2 * kMainPaneMinExtent || analysisWidth >= lg;
}

/// Screen that displays prayer times with hero header, schedule, and stats.
class PrayerScreen extends ConsumerWidget {
  /// Creates a [PrayerScreen] instance.
  const new({
    this.onSetLocation,
    this.onSetMethod,
    this.onOpenCalendar,
    this.onOpenQibla,
    super.key,
  });

  /// Focused location recovery, supplied by the app router.
  final VoidCallback? onSetLocation;

  /// Opens the calculation method, supplied by the app router.
  final VoidCallback? onSetMethod;

  /// Opens the prayer times calendar, supplied by the app router.
  final VoidCallback? onOpenCalendar;

  /// Opens the Qibla page, supplied by the app router.
  final VoidCallback? onOpenQibla;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(prayerSetupNeededProvider) case final step?) {
      return _PrayerSetupScreen(
        step: step,
        onOpenSettings: switch (step) {
          PrayerSetupStep.location => onSetLocation,
          PrayerSetupStep.method => onSetMethod,
        },
      );
    }

    final gap = ref.watch(prayerTimesGapProvider);
    final maxContentWidth = responsiveValue<double>(
      context,
      belowSm: double.infinity,
      lg: 1200,
      xl2: 1400,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pageSplit = prayerPageUsesSplit(constraints.maxWidth);
              final analysisWidth = prayerAnalysisColumnWidth(
                containerWidth: constraints.maxWidth,
                pageSplit: pageSplit,
              );
              final analysisSideBySide = prayerAnalysisCardsSideBySide(
                context,
                analysisWidth,
              );

              return _PrayerMainContent(
                pageSplit: pageSplit,
                analysisSideBySide: analysisSideBySide,
                notice: gap == null
                    ? null
                    : _NoLiveTimes(gap: gap, onOpenCalendar: onOpenCalendar),
                // Wider windows list both pages in the sidebar.
                tools: isAtLeast(context, FBreakpoint.sm)
                    ? null
                    : PrayerToolsRow(
                        onOpenCalendar: onOpenCalendar,
                        onOpenQibla: onOpenQibla,
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PrayerMainContent extends StatelessWidget {
  const new({
    required this.pageSplit,
    required this.analysisSideBySide,
    required this.notice,
    required this.tools,
  });

  final bool pageSplit;
  final bool analysisSideBySide;

  /// Shown instead of the live times and today's schedule.
  final Widget? notice;
  final Widget? tools;

  static const _hero = AnimationEntry(
    delay: Duration(milliseconds: 100),
    animateOnce: true,
    child: PrayerHeroHeader(key: ValueKey('prayer_hero_header')),
  );

  static const _schedule = AnimationEntry(
    delay: Duration(milliseconds: 250),
    animateOnce: true,
    child: PrayerScheduleList(key: ValueKey('prayer_schedule_list')),
  );

  @override
  Widget build(BuildContext context) {
    final analysis = AnimationEntry(
      delay: const Duration(milliseconds: 400),
      animateOnce: true,
      child: AnalysisSection(
        key: const ValueKey('prayer_analysis_section'),
        sideBySide: analysisSideBySide,
      ),
    );

    if (pageSplit) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              spacing: AppSpacing.lg,
              children: [
                notice ?? _hero,
                ?tools,
                if (notice == null) _schedule,
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(flex: 4, child: analysis),
        ],
      );
    }

    return Column(
      spacing: AppSpacing.md,
      children: [
        notice ?? _hero,
        ?tools,
        if (notice == null)
          PrayerScheduleList(compact: MediaQuery.sizeOf(context).height <= 700),
        analysis,
      ],
    );
  }
}
