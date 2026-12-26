import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_analytics_calculator.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics/prayer_analytics_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// Today at a glance: which prayers are logged, and the running streaks.
///
/// Read-only. The schedule beside it is the one place to log a prayer.
class DailyAchievementCard extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FTheme.of(context);
    final l10n = context.l10n;
    final analytics = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.periodAnalytics,
      ),
    );
    final statuses = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.todayPrayerStatuses,
      ),
    );

    if (analytics == null || statuses == null) {
      return const SizedBox.shrink();
    }

    final logged = statuses.values
        .where((status) => status != CompletionStatus.none)
        .length;

    return StaticCard(
      backgroundColor: theme.colors.card,
      borderColor: theme.surfaces.hairline,
      borderRadius: theme.radii.lg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.todayAchievement,
                  style: theme.typography.body.lg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                localizedDigits(
                  l10n,
                  l10n.prayersLogged(
                    '$logged',
                    '${PrayerAnalyticsCalculator.prayersPerDay}',
                  ),
                ),
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              for (final prayer in kObligatoryPrayers)
                Expanded(
                  child: _DayCell(
                    label: prayer.getLocaleName(l10n),
                    status: statuses[prayer] ?? CompletionStatus.none,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(height: 1, color: theme.surfaces.hairline),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: PrayerSemantics.streakSummary(
              l10n: l10n,
              currentStreak: analytics.currentStreak,
              bestStreak: analytics.bestStreak,
            ),
            readOnly: true,
            excludeSemantics: true,
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: _StreakHighlight(
                    icon: FLucideIcons.flame,
                    label: l10n.currentStreak,
                    value: localizedDigits(
                      l10n,
                      l10n.streakInDays(analytics.currentStreak),
                    ),
                    emphasized: analytics.currentStreak > 0,
                  ),
                ),
                Expanded(
                  child: _StreakHighlight(
                    icon: FLucideIcons.trophy,
                    label: l10n.bestStreak,
                    value: localizedDigits(
                      l10n,
                      l10n.streakInDays(analytics.bestStreak),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One prayer of today: filled with the logged status, or an empty outline.
class _DayCell extends StatelessWidget {
  const new({required this.label, required this.status});

  final String label;
  final CompletionStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final logged = status != CompletionStatus.none;
    final color = status.getBadgeColor(colors);

    return Semantics(
      label: logged ? '$label, ${status.getLocaleName(context.l10n)}' : label,
      excludeSemantics: true,
      child: Column(
        spacing: 6,
        children: [
          AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.normal,
            curve: Curves.easeOutCubic,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: logged ? color : colors.muted.withValues(alpha: 0.6),
              borderRadius: theme.radii.md,
              border: Border.all(color: logged ? color : colors.border),
            ),
            child: logged
                ? Icon(
                    status.getIcon(),
                    size: 16,
                    color: status == CompletionStatus.jamaah
                        ? colors.primaryForeground
                        : colors.foreground,
                  )
                : null,
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.xs.copyWith(
              color: logged ? colors.foreground : colors.mutedForeground,
              fontWeight: logged ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakHighlight extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Icon(
          icon,
          size: 20,
          color: emphasized ? colors.primary : colors.mutedForeground,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.md.copyWith(
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: emphasized ? colors.primary : colors.foreground,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.xs.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
