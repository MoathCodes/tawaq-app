import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/context_menu_action.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/fortress_layout.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_chapter_sky.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_favorite_toggle.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_progress_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/own/own_adhkar_actions.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_dua_content.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_reading_tap_region.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_dialog.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_dua_insights.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_study_panel.dart';
import 'package:tawaq/theme/sky_theme.dart';
import 'package:tawaq/theme/theme.dart';

const _barHeight = 56.0;
/// Width from which the sun or the moon has room beside the text.
const _bodyMinWidth = 560.0;
const _duneHeight = 40.0;

/// One chapter: its header under the sky, and every dhikr in it.
class FortressCategoryDetailView extends ConsumerWidget {
  /// Creates the page of one chapter.
  const new({required this.chapterId, super.key});

  /// Chapter to show.
  final int chapterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(fortressChapterProvider(chapterId));
    if (category == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final repositoryAsync = ref.watch(fortressRepositoryProvider);
    // The bundled chapters still open when the user's own cannot be read.
    if (category.collection == FortressCollection.own &&
        ref.watch(ownAdhkarStoreProvider.select((own) => own.hasError))) {
      return Center(
        child: ErrorStatePanel(
          message: l10n.fortressOwnLoadFailed,
          retryLabel: l10n.fortressRetry,
          onRetry: () => ref
            ..invalidate(ownAdhkarBoxProvider)
            ..invalidate(ownAdhkarStoreProvider),
        ),
      );
    }

    return repositoryAsync.when(
      data: (repository) => _FortressCategoryDetailBody(
        category: category,
        duas: repository.loadDuas(category.chapterId),
      ),
      loading: () => _FortressCategoryDetailBody(
        category: category,
        duas: const [],
        isLoading: true,
      ),
      error: (_, _) => Center(
        child: ErrorStatePanel(
          message: l10n.fortressLoadError,
          retryLabel: l10n.fortressRetry,
          onRetry: () => reloadFortress(ref),
        ),
      ),
    );
  }
}

/// What the chapter is called, under the sky of its hour, and the way into
/// reading it.
class FortressCategoryDetailHeader extends StatelessWidget {
  /// Creates the header.
  const new({
    required this.category,
    required this.duaCount,
    required this.onStartReading,
    this.progress,
    super.key,
  });

  /// Chapter the page shows.
  final FortressCategory category;

  /// How many adhkar it has.
  final int duaCount;

  /// Starts focus reading, or is null while the chapter has no content.
  final VoidCallback? onStartReading;

  /// How far today's reading is.
  final ChapterProgress? progress;

  @override
  Widget build(BuildContext context) {
    final base = context.theme;
    final l10n = context.l10n;
    final sky = fortressChapterSky(category, base.surfaces);
    final own = category.collection == FortressCollection.own;
    final started = progress?.isUnderWay ?? false;
    return FTheme(
      data: buildSkyTheme(
        base,
        touch: context.platformVariant.touch,
        tone: sky.tone,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final theme = context.theme;
          final meta = theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
            height: 1.5,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: SkyScene(
                  tone: sky.tone,
                  // Text reaches across a narrow header, where the sun would
                  // stand behind it.
                  body: box.maxWidth < _bodyMinWidth ? .none : sky.body,
                  at: sky.at,
                  ground: base.colors.background,
                  duneHeight: _duneHeight,
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: kFortressReadingMaxWidth + AppSpacing.lg * 2,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      _barHeight,
                      AppSpacing.lg,
                      _duneHeight + AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            category.title,
                            style: theme.typography.body.xl4.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.5,
                            ),
                          ),
                        ),
                        // The user's own list has no book to name.
                        if (!own)
                          Text(
                            '${category.collection.book(l10n)} · '
                            '${category.collection.author(l10n)}',
                            style: meta,
                          ),
                        if (category.chapterId == kLongRuqyahChapterId)
                          Text(l10n.fortressRuqyahLeftOut, style: meta),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          children: [
                            // One main action at a time: with nothing to read,
                            // it is adding.
                            if (duaCount > 0 || !own)
                              FButton(
                                mainAxisSize: MainAxisSize.min,
                                onPress: onStartReading,
                                child: Text(
                                  (progress?.done ?? false)
                                      ? l10n.fortressReadAgain
                                      : started
                                      ? l10n.fortressContinueReading
                                      : l10n.fortressStartReading,
                                ),
                              ),
                            if (own) AddOwnDhikrButton(primary: duaCount == 0),
                            if (started) FortressProgressCount(progress!),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The way back and what can be done with the chapter. It stays while the page
/// scrolls, and names the chapter once the header is gone.
class _ChapterBar extends ConsumerWidget {
  const new({
    required this.category,
    required this.onSky,
    required this.onShare,
  });

  final FortressCategory category;

  /// Whether the header is still behind it.
  final bool onSky;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = context.theme;
    final l10n = context.l10n;
    final tone = fortressChapterSky(category, base.surfaces).tone;
    return AnimatedContainer(
      duration: reduceMotion(context) ? Duration.zero : base.durations.fast,
      height: _barHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: base.colors.background.withValues(alpha: onSky ? 0 : 1),
        border: Border(
          bottom: BorderSide(
            color: base.surfaces.hairline.withValues(
              alpha: onSky ? 0 : base.surfaces.hairline.a,
            ),
          ),
        ),
      ),
      child: FTheme(
        data: onSky
            ? buildSkyTheme(
                base,
                touch: context.platformVariant.touch,
                tone: tone,
              )
            : base,
        child: Builder(
          builder: (context) => Row(
            spacing: AppSpacing.sm,
            children: [
              FButton.icon(
                key: const ValueKey('fortress-chapter-back'),
                variant: .ghost,
                semanticsLabel: l10n.back,
                onPress: ref
                    .read(fortressScreenControllerProvider.notifier)
                    .closeChapter,
                child: const Icon(FLucideIcons.arrowLeft),
              ),
              Expanded(
                child: onSky
                    ? const SizedBox.shrink()
                    : ExcludeSemantics(
                        child: Text(
                          category.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: base.typography.body.md.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
              FortressFavoriteToggle(chapterId: category.chapterId),
              if (onShare != null)
                AppTooltip(
                  tipBuilder: (_, _) => Text(l10n.fortressShareChapter),
                  child: FButton.icon(
                    variant: .ghost,
                    semanticsLabel: l10n.fortressShareChapter,
                    onPress: onShare,
                    child: const Icon(FLucideIcons.share2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FortressCategoryDetailBody extends HookConsumerWidget {
  const new({
    required this.category,
    required this.duas,
    this.isLoading = false,
  });

  final FortressCategory category;
  final List<FortressDuaItem> duas;
  final bool isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteChapterIds = ref.watch(
      fortressScreenSettingsProvider.select(
        (v) => v.asData?.value.favoriteChapterIds ?? const [],
      ),
    );
    final isFavorite = favoriteChapterIds.contains(category.chapterId);
    final controller = ref.read(fortressScreenControllerProvider.notifier);
    final theme = context.theme;
    final l10n = context.l10n;
    final expandedContentId = useState<int?>(null);
    useEffect(() {
      // Keep disclosure local to the selected chapter even if the detail body
      // is reused while the repository publishes a refreshed snapshot.
      expandedContentId.value = null;
      return null;
    }, [category.chapterId]);

    final scroll = useScrollController();
    final header = useMemoized(GlobalKey.new);
    final onSky = useState(true);
    useEffect(() {
      void place() {
        final height = header.currentContext?.size?.height;
        if (height == null || !scroll.hasClients) return;
        onSky.value = scroll.offset < height - _barHeight - _duneHeight;
      }

      scroll.addListener(place);
      return () => scroll.removeListener(place);
    }, [scroll]);

    void toggleFavorite() => ref
        .read(fortressScreenSettingsProvider.notifier)
        .toggleFavorite(category.chapterId);

    final list = FSkeletonizer(
      enabled: isLoading,
      child: duas.isEmpty && !isLoading
          ? category.collection == FortressCollection.own
                ? EmptyStatePanel(
                    icon: FLucideIcons.notebookPen,
                    title: l10n.fortressOwnEmptyTitle,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxl,
                      ),
                      child: Text(
                        l10n.noResultsFound,
                        style: theme.typography.body.md.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: List.generate(isLoading ? 4 : duas.length, (
                      index,
                    ) {
                      if (isLoading) {
                        return FortressDuaPreviewPlaceholder(index: index);
                      }
                      final dua = duas[index];
                      final isExpanded =
                          expandedContentId.value == dua.contentId;

                      return FContextMenu(
                        menuBuilder: (context, menuController, _) => [
                          FItemGroup(
                            children: [
                              contextMenuAction(
                                controller: menuController,
                                icon: FLucideIcons.copy,
                                label: l10n.menuCopyText,
                                onPressed: () {
                                  unawaited(
                                    Clipboard.setData(
                                      ClipboardData(text: dua.text.trim()),
                                    ),
                                  );
                                  showFToast(
                                    context: context,
                                    title: Text(l10n.fortressDhikrCopied),
                                  );
                                },
                              ),
                              contextMenuAction(
                                controller: menuController,
                                icon: isFavorite
                                    ? FLucideIcons.bookmarkX
                                    : FLucideIcons.bookmark,
                                label: isFavorite
                                    ? l10n.menuRemoveFavorite
                                    : l10n.menuAddFavorite,
                                onPressed: toggleFavorite,
                              ),
                              if (dua.isOwn)
                                contextMenuAction(
                                  controller: menuController,
                                  icon: FLucideIcons.trash2,
                                  label: l10n.fortressOwnDelete,
                                  onPressed: () => unawaited(
                                    deleteOwnDhikr(context, dua.contentId),
                                  ),
                                ),
                              contextMenuAction(
                                controller: menuController,
                                icon: FLucideIcons.bookOpen,
                                label: l10n.fortressStartReading,
                                onPressed: () => controller.startFocusReading(
                                  initialIndex: index,
                                ),
                              ),
                            ],
                          ),
                        ],
                        child: OwnContextMenu(
                          child: FortressDuaPreviewCard(
                            key: ValueKey(dua.contentId),
                            index: index,
                            dua: dua,
                            isExpanded: isExpanded,
                            actions: dua.isOwn
                                ? OwnDhikrActions(
                                    id: dua.contentId,
                                    index: index,
                                    total: duas.length,
                                  )
                                : null,
                            onToggleExpanded: () {
                              expandedContentId.value = isExpanded
                                  ? null
                                  : dua.contentId;
                            },
                          ),
                        ),
                      );
                    }),
                  ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            controller: scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FortressCategoryDetailHeader(
                  key: header,
                  category: category,
                  duaCount: duas.length,
                  progress: ref.watch(
                    chapterProgressProvider(category.chapterId),
                  ),
                  onStartReading: duas.isEmpty
                      ? null
                      : controller.startFocusReading,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kFortressReadingMaxWidth + AppSpacing.lg * 2,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xxl,
                      ),
                      child: list,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _ChapterBar(
            category: category,
            onSky: onSky.value,
            onShare: duas.isEmpty
                ? null
                : () => unawaited(
                    showFortressShareDialog(
                      context,
                      duas.first,
                      chapter: duas,
                      entireChapter: true,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class FortressDuaPreviewCard extends StatelessWidget {
  const new({
    required this.index,
    required this.dua,
    required this.isExpanded,
    required this.onToggleExpanded,
    this.actions,
    super.key,
  });

  /// Extra buttons for this item.
  final Widget? actions;

  final int index;
  final FortressDuaItem dua;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;

  Widget _expandedCard(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    return Semantics(
      container: true,
      expanded: true,
      explicitChildNodes: true,
      label: FortressA11y.previewRowLabel(
        l10n,
        oneBasedIndex: index + 1,
        isExpanded: true,
        targetCount: dua.targetCount,
        text: dua.text,
      ),
      child: FortressReadingTapRegion(
        onTap: onToggleExpanded,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(color: theme.colors.primary),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizedDigits(context.l10n, '${index + 1}'),
                      style: theme.typography.body.sm.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: FortressDuaContent(
                        dua: dua,
                        mode: .previewExpanded,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Text(
                      localizedDigits(context.l10n, '×${dua.targetCount}'),
                      style: theme.typography.body.sm.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FortressReadingTapControl(
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final kind in FortressDetailKind.available(dua))
                        if (kind != FortressDetailKind.virtue &&
                            kind != FortressDetailKind.source)
                          FButton(
                            mainAxisSize: MainAxisSize.min,
                            variant: .outline,
                            size: .sm,
                            onPress: () => unawaited(
                              showFortressStudySheet(context, dua, kind: kind),
                            ),
                            child: Text(kind.label(l10n)),
                          ),
                      FButton(
                        mainAxisSize: MainAxisSize.min,
                        variant: .outline,
                        size: .sm,
                        semanticsLabel: l10n.fortressShare,
                        prefix: const Icon(FLucideIcons.share2, size: 16),
                        onPress: () => showFortressShareDialog(context, dua),
                        child: Text(l10n.fortressShare),
                      ),
                      ?actions,
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FortressReadingTapControl(
                    child: FButton(
                      mainAxisSize: MainAxisSize.min,
                      variant: .ghost,
                      size: .sm,
                      semanticsLabel: FortressA11y.previewCollapseLabel(
                        l10n,
                        oneBasedIndex: index + 1,
                      ),
                      onPress: onToggleExpanded,
                      child: Text(l10n.fortressShowLess),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    final colors = theme.colors;
    if (isExpanded) return _expandedCard(context);

    final footerStyle = theme.typography.body.sm.copyWith(
      color: colors.mutedForeground,
      fontWeight: FontWeight.w500,
      height: 1.3,
    );
    return FTappable(
      semanticsLabel: FortressA11y.previewRowLabel(
        l10n,
        oneBasedIndex: index + 1,
        isExpanded: false,
        targetCount: dua.targetCount,
        text: [
          dua.text,
          if (dua.hasDistinctVirtue) '${l10n.fortressVirtue}: ${dua.virtue}',
        ].join('\n'),
      ),
      semanticsExpanded: false,
      onPress: onToggleExpanded,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 10),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(
              color: states.contains(FTappableVariant.hovered)
                  ? colors.border
                  : theme.surfaces.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: FortressDuaContent(dua: dua, mode: .previewCollapsed),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                spacing: AppSpacing.md,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      localizedDigits(context.l10n, '${index + 1}'),
                      style: footerStyle,
                    ),
                  ),
                  // Once is the ordinary case, so only a repeat is called out.
                  if (dua.targetCount > 1)
                    ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: theme.radii.full,
                        ),
                        child: Text(
                          localizedDigits(context.l10n, '×${dua.targetCount}'),
                          style: footerStyle.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  ?actions,
                  AppTooltip(
                    tipBuilder: (_, _) => Text(l10n.fortressShare),
                    child: FButton.icon(
                      size: .sm,
                      variant: .ghost,
                      semanticsLabel: l10n.fortressShare,
                      onPress: () => showFortressShareDialog(context, dua),
                      child: Icon(
                        FLucideIcons.share2,
                        size: 16,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(
                      FLucideIcons.chevronDown,
                      size: 16,
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FortressDuaPreviewPlaceholder extends StatelessWidget {
  const new({required this.index, super.key});

  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    Widget bar({double? width}) => Container(
      width: width,
      height: 16,
      decoration: BoxDecoration(
        color: theme.colors.muted,
        borderRadius: theme.radii.sm,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.lg,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          bar(),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: bar(width: 220),
          ),
        ],
      ),
    );
  }
}
