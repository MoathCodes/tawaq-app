import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/loading_bones.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_category_row.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Displays global Hisn search results for titles and dhikr contents.
class FortressSearchResultsPane extends ConsumerWidget {
  /// Creates a search results pane.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(
      fortressScreenControllerProvider.select((s) => s.query),
    );
    final searchAsync = ref.watch(fortressSearchResultsProvider(query));
    final l10n = context.l10n;

    return searchAsync.when(
      data: (results) =>
          _FortressSearchResultsBody(results: results, query: query),
      skipLoadingOnReload: true,
      loading: () => const _LoadingResults(),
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

class _LoadingResults extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => LoadingBones(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: PageColumn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: LoadingBone(width: 140, height: 20),
            ),
            for (var i = 0; i < 5; i++)
              const AppCard(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LoadingBone(width: 260, height: 18),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _FortressSearchResultsBody extends StatelessWidget {
  const new({required this.results, required this.query});

  final FortressSearchResults results;
  final String query;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (results.isEmpty) {
      return Center(
        child: EmptyStatePanel(
          icon: FLucideIcons.searchX,
          title: l10n.fortressNoSearchResults,
          hint: '"$query"',
          padding: const EdgeInsets.all(AppSpacing.xl),
          semanticsLabel: FortressA11y.searchEmptyLabel(l10n, query),
        ),
      );
    }

    return ScrollEdgeFade(
      child: _FortressSearchResultsList(results: results, l10n: l10n),
    );
  }
}

class _FortressSearchResultsList extends StatelessWidget {
  const new({required this.results, required this.l10n});

  final FortressSearchResults results;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        if (results.titles.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: PageColumn(
              child: _SectionHeader(
                icon: FLucideIcons.folderOpen,
                title: l10n.fortressSearchTitles,
                count: results.totalTitles,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.xl,
            ),
            sliver: SliverList.separated(
              itemCount: results.titles.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, index) => PageColumn(
                child: _TitleResultTile(category: results.titles[index]),
              ),
            ),
          ),
        ],
        if (results.contents.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: PageColumn(
              child: _SectionHeader(
                icon: FLucideIcons.textSearch,
                title: l10n.fortressSearchContents,
                count: results.totalContents,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            sliver: SliverList.separated(
              itemCount: results.contents.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, index) => PageColumn(
                child: _ContentResultTile(hit: results.contents[index]),
              ),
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
          Icon(icon, size: 18, color: theme.colors.mutedForeground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            localizedDigits(context.l10n, '$count'),
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleResultTile extends ConsumerWidget {
  const new({required this.category});

  final FortressCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;

    return AppCard(
      excludeSemantics: true,
      onPress: () {
        ref
            .read(fortressScreenControllerProvider.notifier)
            .openChapter(category.chapterId);
      },
      semanticsLabel: category.title,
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

    return AppCard(
      excludeSemantics: true,
      onPress: () => ref
          .read(fortressScreenControllerProvider.notifier)
          .selectSearchContent(hit),
      semanticsLabel: '${hit.categoryTitle}. ${item.text}',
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
    );
  }
}
