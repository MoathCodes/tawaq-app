import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/progress_mark.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_chapter_icon.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_chapter_sky.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_progress_count.dart';
import 'package:tawaq/theme/sky_theme.dart';
import 'package:tawaq/theme/theme.dart';

const _groundHeight = 44.0;

/// The adhkar of the day: what suits this hour under its own sky, and the four
/// chapters in the order the day brings them.
class FortressDayCard extends ConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final daily = ref.watch(fortressDailyCategoriesProvider);
    final now = ref.watch(fortressRecommendedCategoriesProvider).firstOrNull;
    if (daily.isEmpty || now == null) return const SizedBox.shrink();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.xl,
        boxShadow: theme.surfaces.cardShadow,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: theme.radii.xl,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Now(chapter: now),
          _DayPath(chapters: daily, now: now),
        ],
      ),
    );
  }
}

/// The chapter for this hour, one press from reading.
class _Now extends ConsumerWidget {
  const new({required this.chapter});

  final FortressCategory chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = context.theme;
    final l10n = context.l10n;
    final sky = fortressChapterSky(chapter, base.surfaces);
    final progress = ref.watch(chapterProgressProvider(chapter.chapterId));
    final started = progress?.isUnderWay ?? false;
    final short = MediaQuery.sizeOf(context).height <= 700;
    return FTheme(
      data: buildSkyTheme(
        base,
        touch: context.platformVariant.touch,
        tone: sky.tone,
      ),
      child: Builder(
        builder: (context) {
          final theme = context.theme;
          return Stack(
            children: [
              Positioned.fill(
                child: SkyScene(
                  tone: sky.tone,
                  body: sky.body,
                  at: sky.at,
                  ground: base.colors.card,
                  duneHeight: _groundHeight,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  short ? AppSpacing.lg : AppSpacing.xl,
                  AppSpacing.xl,
                  _groundHeight + AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        chapter.title,
                        style: theme.typography.body.xl5.copyWith(
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(height: short ? AppSpacing.sm : AppSpacing.md),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.lg,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FButton(
                          key: const ValueKey('fortress-now'),
                          mainAxisSize: MainAxisSize.min,
                          onPress: () => ref
                              .read(fortressScreenControllerProvider.notifier)
                              .readFromHome(chapter.chapterId),
                          child: Text(
                            (progress?.done ?? false)
                                ? l10n.fortressReadAgain
                                : started
                                ? l10n.fortressContinueReading
                                : l10n.fortressStartReading,
                          ),
                        ),
                        if (started)
                          FortressProgressCount(progress!),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The four chapters as stops of one path.
class _DayPath extends ConsumerWidget {
  const new({required this.chapters, required this.now});

  final List<FortressCategory> chapters;
  final FortressCategory now;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = (context.theme.typography.body.sm.fontSize ?? 14) / 14;
      final across = constraints.maxWidth >= 150 * scale * chapters.length;
      final stops = [
        for (final (i, chapter) in chapters.indexed)
          _Stop(
            key: ValueKey('fortress-day-$i'),
            chapter: chapter,
            isNow: chapter == now,
            across: across,
            first: i == 0,
            last: i == chapters.length - 1,
          ),
      ];
      return across
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final stop in stops) Expanded(child: stop)],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: stops,
            );
    },
  );
}

class _Stop extends ConsumerWidget {
  const new({
    required this.chapter,
    required this.isNow,
    required this.across,
    required this.first,
    required this.last,
    super.key,
  });

  final FortressCategory chapter;
  final bool isNow;

  /// Whether the path runs across the card, and not down it.
  final bool across;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final progress = ref.watch(chapterProgressProvider(chapter.chapterId));
    final done = progress?.done ?? false;

    Widget line({required bool shown}) => Expanded(
      child: SizedBox(
        height: across ? 2 : null,
        width: across ? null : 2,
        child: ColoredBox(
          color: shown ? theme.surfaces.hairline : Colors.transparent,
        ),
      ),
    );
    final mark = ProgressMark(
      value: done
          ? 1
          : progress == null || progress.remaining.isEmpty
          ? 0
          : progress.finished / progress.remaining.length,
      icon: fortressChapterIcon(chapter),
      emphasized: isNow,
    );
    final label = Text(
      chapter.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: across ? TextAlign.center : TextAlign.start,
      style: theme.typography.body.sm.copyWith(
        height: 1.5,
        fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
        color: isNow ? colors.primary : colors.foreground,
      ),
    );

    return FTappable(
      semanticsLabel: [
        chapter.title,
        if (done)
          l10n.fortressDoneToday
        else if (progress?.isUnderWay ?? false)
          l10n.fortressChapterProgress(
            progress!.finished,
            progress.remaining.length,
          ),
      ].join('. '),
      excludeSemantics: true,
      onPress: () => ref
          .read(fortressScreenControllerProvider.notifier)
          .readFromHome(chapter.chapterId),
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: across
              ? const EdgeInsets.symmetric(vertical: AppSpacing.md)
              : const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          color: colors.foreground.withValues(
            alpha: states.contains(FTappableVariant.hovered) ? 0.04 : 0,
          ),
          child: across
              ? Column(
                  spacing: AppSpacing.sm,
                  children: [
                    Row(
                      children: [
                        line(shown: !first),
                        mark,
                        line(shown: !last),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: label,
                    ),
                  ],
                )
              : SizedBox(
                  height: 56,
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      Column(
                        children: [
                          line(shown: !first),
                          mark,
                          line(shown: !last),
                        ],
                      ),
                      Expanded(child: label),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
