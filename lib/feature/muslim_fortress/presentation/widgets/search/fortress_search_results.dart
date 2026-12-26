import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/fortress_layout.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_category_row.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Displays global Hisn search results for titles and dhikr contents.
class FortressSearchResultsPane extends ConsumerWidget {
  /// Creates a search results pane.
  const new({this.onSelected, super.key});

  /// Opens the chosen chapter in a compact reading destination.
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(
      fortressScreenControllerProvider.select((s) => s.query),
    );
    final searchAsync = ref.watch(fortressSearchResultsProvider(query));
    final l10n = context.l10n;

    return searchAsync.when(
      data: (results) => _FortressSearchResultsBody(
        results: results,
        query: query,
        onSelected: onSelected,
      ),
      loading: () => const Center(child: FCircularProgress.loader()),
      error: (_, _) => Center(
        child: ErrorStatePanel(
          message: l10n.fortressLoadError,
          retryLabel: l10n.fortressRetry,
          onRetry: () => ref.invalidate(fortressSearchResultsProvider(query)),
        ),
      ),
    );
  }
}

class _FortressSearchResultsBody extends StatelessWidget {
  const new({required this.results, required this.query, this.onSelected});

  final FortressSearchResults results;
  final String query;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (results.isEmpty) {
      return EmptyStatePanel(
        icon: FLucideIcons.searchX,
        title: l10n.fortressNoSearchResults,
        hint: '"$query"',
        iconSize: 48,
        padding: const EdgeInsets.all(AppSpacing.xl),
        semanticsLabel: FortressA11y.searchEmptyLabel(l10n, query),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kFortressReadingMaxWidth),
        child: _FortressSearchResultsList(
          results: results,
          l10n: l10n,
          onSelected: onSelected,
        ),
      ),
    );
  }
}

class _FortressSearchResultsList extends StatelessWidget {
  const new({required this.results, required this.l10n, this.onSelected});

  final FortressSearchResults results;
  final AppLocalizations l10n;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        if (results.titles.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              icon: FLucideIcons.folderOpen,
              title: l10n.fortressSearchTitles,
              count: results.totalTitles,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.xl,
            ),
            sliver: SliverList.separated(
              itemCount: results.titles.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, index) => _TitleResultTile(
                category: results.titles[index],
                onSelected: onSelected,
              ),
            ),
          ),
        ],
        if (results.contents.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              icon: FLucideIcons.textSearch,
              title: l10n.fortressSearchContents,
              count: results.totalContents,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            sliver: SliverList.separated(
              itemCount: results.contents.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, index) =>
                  _ContentResultTile(hit: results.contents[index]),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const new({required this.icon, required this.title, required this.count});

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Semantics(
      header: true,
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FBadge(child: Text(localizedDigits(context.l10n, '$count'))),
        ],
      ),
    );
  }
}

class _TitleResultTile extends ConsumerWidget {
  const new({required this.category, this.onSelected});

  final FortressCategory category;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;

    return MouseClick(
      onClick: () {
        ref
            .read(fortressScreenControllerProvider.notifier)
            .selectSearchTitle(category);
        onSelected?.call();
      },
      semanticsLabel: category.title,
      child: ExcludeSemantics(
        child: StaticCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          borderRadius: theme.radii.md,
          backgroundColor: theme.colors.secondary.withAlpha(80),
          borderColor: theme.colors.border,
          child: FortressCategoryRow(
            category: category,
            l10n: l10n,
            // Mirrors itself in right-to-left layouts.
            trailing: Icon(
              FLucideIcons.chevronRight,
              size: 16,
              color: theme.colors.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _ContentResultTile extends ConsumerWidget {
  const new({required this.hit});

  final FortressSearchContentHit hit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final item = hit.item;

    return MouseClick(
      onClick: () => ref
          .read(fortressScreenControllerProvider.notifier)
          .selectSearchContent(hit),
      semanticsLabel: '${hit.categoryTitle}. ${item.text}',
      child: ExcludeSemantics(
        child: StaticCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          borderRadius: theme.radii.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      switch (item.collection) {
                        FortressCollection.hisn => hit.categoryTitle,
                        final other =>
                          '${hit.categoryTitle} · ${other.author(l10n)}',
                      },
                      style: theme.typography.body.xs.copyWith(
                        color: theme.colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (item.hasCommentary)
                    FBadge(
                      variant: .secondary,
                      child: Text(l10n.fortressSharh),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                item.text,
                style: theme.typography.body.sm.copyWith(height: 1.6),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
