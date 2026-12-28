import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/progress_mark.dart';
import 'package:tawaq/core/widgets/today_card.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_chapter_icon.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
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
      const MuslimFortressRoute(fromToday: true).go(context);
    }

    return TodayCard(
      icon: TawaqIcons.fortress,
      title: l10n.muslimFortress,
      onPress: () => const MuslimFortressRoute().go(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          // Keeps the room of the chapter until it is known.
          if (chapters.isEmpty) const Spacer(),
          for (final (index, chapter) in chapters.take(2).indexed)
            Expanded(
              child: _ChapterRow(
                key: ValueKey('today-adhkar-$index'),
                chapter: chapter,
                primary: index == 0,
                onPress: () => read(chapter),
              ),
            ),
          Expanded(
            child: _Row(
              key: const ValueKey('today-tasbih'),
              icon: FLucideIcons.circleDot,
              label: l10n.fortressTasbih,
              onPress: () => const TasbihRoute(fromToday: true).go(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// A chapter, and how far its reading is today.
class _ChapterRow extends ConsumerWidget {
  const new({
    required this.chapter,
    required this.primary,
    required this.onPress,
    super.key,
  });

  final FortressCategory chapter;
  final bool primary;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(chapterProgressProvider(chapter.chapterId));
    final done = progress?.done ?? false;
    return _Row(
      icon: fortressChapterIcon(chapter),
      label: chapter.title,
      progress: done
          ? 1
          : progress != null && progress.isUnderWay
          ? progress.finished / progress.remaining.length
          : null,
      spoken: [
        chapter.title,
        if (done) context.l10n.fortressDoneToday,
      ].join('. '),
      primary: primary,
      onPress: onPress,
    );
  }
}

/// One thing to recite. The first is what the hour calls for.
class _Row extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPress,
    this.primary = false,
    this.progress,
    this.spoken,
    super.key,
  });

  /// How much of it was read today, or null when none was.
  final double? progress;

  /// What a screen reader says, when it is more than [label].
  final String? spoken;

  final IconData icon;
  final String label;
  final VoidCallback onPress;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      semanticsLabel: spoken ?? label,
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
                  ? colors.primary.withValues(alpha: hovered ? 0.2 : 0.12)
                  : colors.foreground.withValues(alpha: hovered ? 0.08 : 0.04),
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                SizedBox.square(
                  dimension: 28,
                  child: switch (progress) {
                    final progress? => ProgressMark(
                      value: progress,
                      icon: icon,
                      size: 28,
                      emphasized: primary,
                    ),
                    null => Icon(
                      icon,
                      size: 18,
                      color: primary ? colors.primary : colors.mutedForeground,
                    ),
                  },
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
