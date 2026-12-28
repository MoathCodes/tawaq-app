import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/schedule_selected_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/analysis_section.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/prayer_year_grid.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/analysis/streak_card.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_subpage.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_schedule_list.dart';
import 'package:tawaq/theme/theme.dart';

/// What was prayed: any day of the past week to complete, then how the weeks
/// and months went.
class PrayerLogScreen extends HookConsumerWidget {
  /// Creates the screen.
  const new({
    required this.onBack,
    required this.onSetLocation,
    required this.onSetMethod,
    this.day,
    super.key,
  });

  /// Returns to Today.
  final VoidCallback onBack;

  /// Opens the location settings.
  final VoidCallback onSetLocation;

  /// Opens the calculation method.
  final VoidCallback onSetMethod;

  /// Day to open on, as a `yyyymmdd` key. Null opens today.
  final int? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      final day = this.day;
      if (day == null) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref
            .read(scheduleSelectedDateProvider.notifier)
            .select(dateFromCalendarDayKey(day));
      });
      return null;
    }, [day]);
    // Keeps the chosen day while the list below it reloads.
    ref.listen(scheduleSelectedDateProvider, (_, _) {});
    // A polar day without times has no prayers to list. The history stays.
    final hasTimes = ref.watch(prayerTimesGapProvider) == null;

    return PrayerSubpage(
      title: context.l10n.prayerLog,
      onBack: onBack,
      onSetLocation: onSetLocation,
      onSetMethod: onSetMethod,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final split = canUseHorizontalSplit(
            containerWidth: constraints.maxWidth,
            sideMin: kStudyPanelMinExtent,
            mainMin: kMainPaneMinExtent,
            spacer: AppSpacing.lg,
          );
          const analysis = AnalysisSection();
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                if (split && hasTimes)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.lg,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.lg,
                          children: [PrayerScheduleList(), StreakCard()],
                        ),
                      ),
                      Expanded(flex: 5, child: analysis),
                    ],
                  )
                else ...[
                  if (hasTimes) const PrayerScheduleList(),
                  const StreakCard(),
                  analysis,
                ],
                const PrayerYearGrid(),
              ],
            ),
          );
        },
      ),
    );
  }
}
