import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/today_card.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/theme/tawaq_icons.dart';
import 'package:tawaq/theme/theme.dart';

/// The adhkar that suit this time of day, one press from reading.
class TodayAdhkarCard extends ConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chapters = ref.watch(fortressRecommendedCategoriesProvider);
    final controller = ref.read(fortressScreenControllerProvider.notifier);

    void read(FortressCategory chapter) {
      controller
        ..openChapter(chapter.chapterId)
        ..startFocusReading();
      const MuslimFortressRoute().go(context);
    }

    return TodayCard(
      icon: TawaqIcons.fortress,
      title: l10n.muslimFortress,
      onPress: () => const MuslimFortressRoute().go(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          for (final (index, chapter) in chapters.take(2).indexed)
            Expanded(
              child: _Row(
                key: ValueKey('today-adhkar-$index'),
                icon: _iconOf(chapter),
                label: chapter.title,
                primary: index == 0,
                onPress: () => read(chapter),
              ),
            ),
          Expanded(
            child: _Row(
              key: const ValueKey('today-tasbih'),
              icon: FLucideIcons.circleDot,
              label: l10n.fortressTasbih,
              onPress: () => const TasbihRoute().go(context),
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconOf(FortressCategory chapter) => switch (chapter.title) {
    final title when title.contains(HisnFeaturedTitles.morning) =>
      FLucideIcons.sun,
    final title when title.contains(HisnFeaturedTitles.evening) =>
      FLucideIcons.sunset,
    final title when title.contains(HisnFeaturedTitles.sleep) =>
      FLucideIcons.moon,
    final title when title.contains(HisnFeaturedTitles.waking) =>
      FLucideIcons.sunrise,
    _ => FLucideIcons.bookOpen,
  };
}

/// One thing to recite. The first is what the hour calls for.
class _Row extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPress,
    this.primary = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPress;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      semanticsLabel: label,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: theme.radii.md,
              color: primary
                  ? colors.primary.withValues(alpha: hovered ? 0.2 : 0.13)
                  : colors.foreground.withValues(alpha: hovered ? 0.08 : 0.04),
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: primary ? colors.primary : colors.mutedForeground,
                ),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (primary
                                ? theme.typography.body.lg
                                : theme.typography.body.md)
                            .copyWith(
                              height: 1.4,
                              fontWeight: primary
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
