import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_topics.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_favorite_toggle.dart';
import 'package:tawaq/theme/theme.dart';

/// Narrowest a shelf stays readable.
const _shelfMinWidth = 300.0;

IconData _topicIcon(FortressTopic topic) => switch (topic) {
  FortressTopic.dayAndNight => FLucideIcons.sunMoon,
  FortressTopic.prayer => FLucideIcons.moonStar,
  FortressTopic.home => FLucideIcons.house,
  FortressTopic.hardship => FLucideIcons.lifeBuoy,
  FortressTopic.people => FLucideIcons.users,
  FortressTopic.food => FLucideIcons.utensils,
  FortressTopic.travel => FLucideIcons.map,
  FortressTopic.illness => FLucideIcons.heartPulse,
  FortressTopic.nature => FLucideIcons.cloudRain,
  FortressTopic.hajj => FLucideIcons.box,
  FortressTopic.anyTime => FLucideIcons.infinity,
};

/// Every chapter, on one shelf for each situation it is looked up in.
///
/// A sliver, so only the rows on the screen are built: laying out all of them
/// took a quarter of a second each time the page opened.
class FortressLibrary extends ConsumerWidget {
  /// Creates the library of [chapters].
  const new({required this.chapters, super.key});

  /// All chapters of every collection.
  final List<FortressCategory> chapters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final favoriteIds = ref.watch(
      fortressScreenSettingsProvider.select(
        (v) => v.value?.favoriteChapterIds ?? const <int>[],
      ),
    );
    // The chapters of the day are always at the top of the page, so Bookmarks
    // does not repeat them. Their shelf does: only a shelf opens the chapter
    // itself, where the top starts reading it.
    final daily = {
      for (final chapter in ref.watch(fortressDailyCategoriesProvider))
        chapter.chapterId,
    };
    final byId = {
      for (final chapter in chapters)
        if (!daily.contains(chapter.chapterId)) chapter.chapterId: chapter,
    };
    final favorites = [for (final id in favoriteIds) ?byId[id]];
    final shelves = [
      if (favorites.isNotEmpty)
        _Shelf(
          key: const ValueKey('fortress-shelf-favorites'),
          icon: FLucideIcons.bookmark,
          title: l10n.fortressFavorites,
          chapters: favorites,
        ),
      for (final topic in FortressTopic.values)
        _Shelf(
          key: ValueKey('fortress-shelf-${topic.name}'),
          icon: _topicIcon(topic),
          title: topic.label(l10n),
          chapters: [
            for (final chapter in chapters)
              if (FortressTopic.of(chapter) == topic) chapter,
          ],
        ),
      _Shelf(
        key: const ValueKey('fortress-shelf-collections'),
        icon: FLucideIcons.library,
        title: l10n.fortressCollections,
        chapters: [
          for (final chapter in chapters)
            if (chapter.collection != FortressCollection.hisn &&
                chapter.collection != FortressCollection.own)
              chapter,
        ],
      ),
    ];

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final scale = (context.theme.typography.body.md.fontSize ?? 16) / 16;
        final count =
            ((constraints.crossAxisExtent + AppSpacing.lg) /
                    (_shelfMinWidth * scale + AppSpacing.lg))
                .floor()
                .clamp(1, 3);
        final columns = [
          for (final (i, column) in _columns(shelves, count).indexed) ...[
            if (i > 0)
              const SliverConstrainedCrossAxis(
                maxExtent: AppSpacing.lg,
                sliver: SliverToBoxAdapter(),
              ),
            SliverCrossAxisExpanded(
              flex: 1,
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final (i, shelf) in column.indexed) ...[
                    if (i > 0)
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacing.lg),
                      ),
                    shelf,
                  ],
                ],
              ),
            ),
          ],
        ];
        return SliverCrossAxisGroup(
          // The group always lays its columns out from the left.
          slivers: Directionality.of(context) == TextDirection.rtl
              ? columns.reversed.toList()
              : columns,
        );
      },
    );
  }

  /// Puts each shelf in the column that is shortest so far.
  static List<List<_Shelf>> _columns(List<_Shelf> shelves, int count) {
    final columns = [for (var i = 0; i < count; i++) <_Shelf>[]];
    final heights = List.filled(count, 0);
    for (final shelf in shelves) {
      final shortest = heights.indexOf(heights.reduce(math.min));
      columns[shortest].add(shelf);
      // The heading and the gap under the card take about two rows.
      heights[shortest] += shelf.chapters.length + 2;
    }
    return columns;
  }
}

class _Shelf extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.chapters,
    super.key,
  });

  final IconData icon;
  final String title;
  final List<FortressCategory> chapters;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final heading = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Icon(icon, size: 18, color: theme.colors.mutedForeground),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.typography.body.md.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return DecoratedSliver(
      decoration: AppCard.decoration(theme),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        sliver: SliverList.builder(
          itemCount: chapters.length + 1,
          itemBuilder: (_, index) =>
              index == 0 ? heading : _ChapterRow(chapter: chapters[index - 1]),
        ),
      ),
    );
  }
}

/// One chapter. Its bookmark shows once it is saved, or under the pointer.
class _ChapterRow extends ConsumerStatefulWidget {
  const new({required this.chapter});

  final FortressCategory chapter;

  @override
  ConsumerState<_ChapterRow> createState() => _ChapterRowState();
}

class _ChapterRowState extends ConsumerState<_ChapterRow> {
  bool _near = false;

  /// Whether the bookmark exists yet. One for every chapter made the page open
  /// late, for buttons nobody could see.
  bool _hasBookmark = false;

  /// The bookmark's place among the Tab stops, also before it exists. Focus
  /// brings the row near, and the button takes this node over.
  final _bookmarkFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    SemanticsBinding.instance.addSemanticsEnabledListener(_readerChanged);
  }

  @override
  void dispose() {
    SemanticsBinding.instance.removeSemanticsEnabledListener(_readerChanged);
    _bookmarkFocus.dispose();
    super.dispose();
  }

  /// A screen reader started on the open page needs every bookmark.
  void _readerChanged() => setState(() {});

  void _setNear(bool near) => setState(() {
    _near = near;
    _hasBookmark |= near;
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final chapter = widget.chapter;
    final id = chapter.chapterId;
    final saved = ref.watch(
      fortressScreenSettingsProvider.select(
        (v) => v.value?.favoriteChapterIds.contains(id) ?? false,
      ),
    );
    final done = ref.watch(
      chapterProgressProvider(id).select((p) => p?.done ?? false),
    );
    final author = fortressChapterAuthor(chapter, l10n);

    return MouseRegion(
      onEnter: (_) => _setNear(true),
      onExit: (_) => _setNear(false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: _setNear,
        child: Stack(
          children: [
            FTappable(
              semanticsLabel: [
                FortressA11y.categoryCardLabel(
                  l10n,
                  title: chapter.title,
                  recurrence: fortressChapterCaption(chapter, l10n),
                  supplicationCount: chapter.supplicationCount,
                ),
                if (done) l10n.fortressDoneToday,
              ].join('. '),
              excludeSemantics: true,
              onPress: () => ref
                  .read(fortressScreenControllerProvider.notifier)
                  .openChapter(id),
              builder: (context, states, _) => FFocusedOutline(
                focused: states.contains(FTappableVariant.primaryFocused),
                child: AnimatedBox(
                  duration: theme.durations.instant,
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.sm,
                    6,
                    36,
                    6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: theme.radii.md,
                    color: colors.foreground.withValues(
                      alpha: _near ? 0.05 : 0,
                    ),
                  ),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              chapter.title,
                              style: theme.typography.body.sm.copyWith(
                                height: 1.6,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (author != null)
                              Text(
                                author,
                                style: theme.typography.body.xs.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (done)
                        Icon(
                          FLucideIcons.check,
                          size: 16,
                          color: colors.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: AppSpacing.xs,
              top: 0,
              bottom: 0,
              child: Center(
                child: AnimatedOpacity(
                  opacity: saved || _near ? 1 : 0,
                  duration: reduceMotion(context)
                      ? Duration.zero
                      : theme.durations.instant,
                  // A screen reader finds the button without a pointer.
                  child:
                      saved ||
                          _hasBookmark ||
                          SemanticsBinding.instance.semanticsEnabled
                      ? FortressFavoriteToggle(
                          chapterId: id,
                          iconSize: 16,
                          focusNode: _bookmarkFocus,
                        )
                      : Focus(
                          focusNode: _bookmarkFocus,
                          child: const SizedBox.square(dimension: 16),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
