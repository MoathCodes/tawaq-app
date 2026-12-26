import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_reading_tap_region.dart';
import 'package:tawaq/core/layout/centered_viewport_shell.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/context_menu_action.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/fortress_layout.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/own/own_adhkar_actions.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_dua_content.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_dialog.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_dua_insights.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_study_panel.dart';
import 'package:tawaq/theme/theme.dart';

class FortressCategoryDetailView extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(fortressSelectedCategoryProvider);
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

/// Compact chapter header shared by the browse detail route.
class FortressCategoryDetailHeader extends StatelessWidget {
  /// Creates a compact chapter header.
  const new({
    required this.category,
    required this.duaCount,
    required this.onStartReading,
    this.onShareChapter,
    super.key,
  });

  /// Chapter metadata shown in the header.
  final FortressCategory category;

  /// Number of sourced adhkar in the chapter.
  final int duaCount;

  /// Starts focus reading, or is null while the chapter has no content.
  final VoidCallback? onStartReading;
  final VoidCallback? onShareChapter;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;

    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: theme.radii.lg,
      backgroundColor: theme.colors.secondary.withAlpha(80),
      borderColor: theme.colors.border.withAlpha(100),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final titleAndMeta = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category.title,
                style: theme.typography.body.xl2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  if (category.recurrence case final recurrence?)
                    _FortressHeaderMeta(
                      icon: FLucideIcons.repeat,
                      label: fortressRecurrenceLabel(recurrence, l10n),
                    ),
                  _FortressHeaderMeta(
                    icon: FLucideIcons.list,
                    label: l10n.fortressSupplicationsInSection(duaCount),
                  ),
                  _FortressHeaderMeta(
                    icon: category.collection == FortressCollection.own
                        ? FLucideIcons.notebookPen
                        : FLucideIcons.bookText,
                    label: category.collection == FortressCollection.own
                        ? l10n.fortressOwnNotice
                        : '${category.collection.book(l10n)} · '
                              '${category.collection.author(l10n)}',
                  ),
                  if (category.chapterId == kLongRuqyahChapterId)
                    _FortressHeaderMeta(
                      icon: FLucideIcons.info,
                      label: l10n.fortressRuqyahLeftOut,
                    ),
                ],
              ),
            ],
          );
          final startButton = FButton(
            // One main action at a time: with nothing to read, it is adding.
            variant: onStartReading == null ? .outline : .primary,
            onPress: onStartReading,
            prefix: const Icon(FLucideIcons.bookOpen),
            child: Text(l10n.fortressStartReading),
          );

          final addButton = category.collection == FortressCollection.own
              ? AddOwnDhikrButton(primary: duaCount == 0)
              : null;

          // Keep the action in the header on wide panes, but let it take a
          // natural second line when localized titles need the room.
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleAndMeta,
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      startButton,
                      ?addButton,
                      if (onShareChapter != null)
                        FButton.icon(
                          variant: .ghost,
                          semanticsLabel: l10n.fortressShareChapter,
                          onPress: onShareChapter,
                          child: const Icon(FLucideIcons.share2),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: titleAndMeta),
              const SizedBox(width: AppSpacing.lg),
              startButton,
              if (addButton != null) ...[
                const SizedBox(width: AppSpacing.sm),
                addButton,
              ],
              if (onShareChapter != null) const SizedBox(width: AppSpacing.sm),
              if (onShareChapter != null)
                FButton.icon(
                  variant: .ghost,
                  semanticsLabel: l10n.fortressShareChapter,
                  onPress: onShareChapter,
                  child: const Icon(FLucideIcons.share2),
                ),
            ],
          );
        },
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

    void toggleFavorite() => ref
        .read(fortressScreenSettingsProvider.notifier)
        .toggleFavorite(category.chapterId);

    return CenteredViewportShell(
      maxContentWidth: kFortressReadingMaxWidth,
      header: FortressCategoryDetailHeader(
        category: category,
        duaCount: duas.length,
        onShareChapter: duas.isEmpty
            ? null
            : () => unawaited(
                showFortressShareDialog(
                  context,
                  duas.first,
                  chapter: duas,
                  entireChapter: true,
                ),
              ),
        onStartReading: duas.isEmpty && !isLoading
            ? null
            : controller.startFocusReading,
      ),
      body: CenteredViewportShell.scrollTab(
        maxContentWidth: kFortressReadingMaxWidth,
        child: Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxl,
          ),
          child: FSkeletonizer(
            enabled: isLoading,
            child: duas.isEmpty && !isLoading
                ? category.collection == FortressCollection.own
                      ? EmptyStatePanel(
                          icon: FLucideIcons.notebookPen,
                          title: l10n.fortressOwnEmptyTitle,
                          hint: l10n.fortressOwnEmptyHint,
                          padding: const EdgeInsets.all(AppSpacing.xl),
                        )
                      : Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxl,
                      ),
                      child: Text(
                        context.l10n.noResultsFound,
                        style: theme.typography.body.md.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                  )
                : FTileGroup.builder(
                    divider: FItemDivider.full,
                    count: isLoading ? 4 : duas.length,
                    tileBuilder: (context, index) {
                      if (index >= (isLoading ? 4 : duas.length)) {
                        return null;
                      }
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
                                onPressed: controller.startFocusReading,
                              ),
                            ],
                          ),
                        ],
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
                      );
                    },
                  ),
          ),
        ),
      ),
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
        child: FCard(
          style: .delta(
            decoration: .shapeDelta(
              shape: RoundedSuperellipseBorder(
                side: BorderSide(color: theme.colors.border),
                borderRadius: BorderRadius.only(
                  topLeft: theme.radii.lg.topLeft,
                  topRight: theme.radii.lg.topRight,
                ),
              ),
            ),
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
                      '${index + 1}',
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
                      '×${dua.targetCount}',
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

    final content = FortressDuaContent(dua: dua, mode: .previewCollapsed);
    final disclosure = ExcludeSemantics(
      child: GestureDetector(
        onTap: onToggleExpanded,
        child: _FortressDuaPreviewFooter(
          targetCount: dua.targetCount,
          isExpanded: false,
          colors: colors,
          typography: theme.typography,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FTile(
          prefix: ExcludeSemantics(
            child: Text(
              '${index + 1}.',
              style: theme.typography.body.sm.copyWith(
                color: colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          title: ExcludeSemantics(child: content),
          semanticsLabel: FortressA11y.previewRowLabel(
            l10n,
            oneBasedIndex: index + 1,
            isExpanded: false,
            targetCount: dua.targetCount,
            text: [
              dua.text,
              if (dua.hasDistinctVirtue)
                '${l10n.fortressVirtue}: ${dua.virtue}',
            ].join('\n'),
          ),
          semanticsExpanded: false,
          onPress: onToggleExpanded,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              FTooltip(
                tipBuilder: (_, _) => Text(l10n.fortressShare),
                child: FButton.icon(
                  size: .sm,
                  variant: .ghost,
                  semanticsLabel: l10n.fortressShare,
                  onPress: () => showFortressShareDialog(context, dua),
                  child: const Icon(FLucideIcons.share2, size: 16),
                ),
              ),
              ?actions,
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: disclosure,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _FortressDuaPreviewFooter extends StatelessWidget {
  const new({
    required this.targetCount,
    required this.isExpanded,
    required this.colors,
    required this.typography,
  });

  final int targetCount;
  final bool isExpanded;
  final FColors colors;
  final FTypography typography;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '×$targetCount',
              style: typography.body.xs.copyWith(
                color: colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              isExpanded ? l10n.fortressShowLess : l10n.fortressShowMore,
              style: typography.body.xs.copyWith(
                color: colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              isExpanded ? FLucideIcons.chevronUp : FLucideIcons.chevronDown,
              size: 14,
              color: colors.mutedForeground,
            ),
          ],
        ),
      ],
    );
  }
}

class _FortressHeaderMeta extends StatelessWidget {
  const new({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colors.mutedForeground),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class FortressDuaPreviewPlaceholder extends StatelessWidget {
  const new({required this.index, super.key});

  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return FTile(
      prefix: Text(
        '${index + 1}.',
        style: theme.typography.body.sm.copyWith(
          color: theme.colors.mutedForeground,
          fontWeight: FontWeight.w600,
        ),
      ),
      title: Container(
        height: 14,
        decoration: BoxDecoration(
          color: theme.colors.muted,
          borderRadius: theme.radii.sm,
        ),
      ),
      suffix: Container(
        width: 28,
        height: 14,
        decoration: BoxDecoration(
          color: theme.colors.muted,
          borderRadius: theme.radii.sm,
        ),
      ),
    );
  }
}
