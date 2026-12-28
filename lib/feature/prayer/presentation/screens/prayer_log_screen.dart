import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final int target = day ?? ref.read(prayerClockDayKeyProvider);
        if (target == 0) return;
        ref
            .read(scheduleSelectedDateProvider.notifier)
            .select(dateFromCalendarDayKey(target));
      });
      return null;
    }, [day]);
    // Keeps the chosen day while the list below it reloads.
    ref.listen(scheduleSelectedDateProvider, (_, _) {});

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
          return ScrollEdgeFade(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  if (split)
                    const _SideBySide()
                  else ...[
                    const PrayerScheduleList(),
                    const StreakCard(),
                    const AnalysisSection(),
                  ],
                  const PrayerYearGrid(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The day and its streak beside the statistics, ending at one height.
class _SideBySide extends StatelessWidget {
  const new();

  /// Least the statistics need above a chart that can still be read.
  static const _least = 440.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final free = constraints.maxWidth - AppSpacing.lg;
      final scale = (context.theme.typography.body.md.fontSize ?? 16) / 16;
      return Stack(
        children: [
          // The day sets the height, and the chart takes what that leaves it.
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: _least * scale),
            child: SizedBox(
              width: free * 6 / 11,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [PrayerScheduleList(), StreakCard()],
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            width: free * 5 / 11,
            child: const AnalysisSection(fill: true),
          ),
        ],
      );
    },
  );
}
