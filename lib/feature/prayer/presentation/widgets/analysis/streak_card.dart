import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics/prayer_analytics_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// The running streak and the best one.
class StreakCard extends ConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final analytics = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.periodAnalytics,
      ),
    );
    if (analytics == null) return const SizedBox.shrink();

    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Semantics(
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
