import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/fortress_layout.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_own_shortcuts.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/theme/theme.dart';

/// Home pane when no chapter is selected (time-based picks + bookmarks).
class MuslimFortressWelcomePane extends ConsumerWidget {
  /// Creates a welcome pane.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repositoryAsync = ref.watch(fortressRepositoryProvider);
    final allCategories =
        repositoryAsync.asData?.value.loadChapters() ??
        const <FortressCategory>[];
    final recommendedCategories = ref.watch(
      fortressRecommendedCategoriesProvider,
    );
    final favoriteChapterIds = ref.watch(
      fortressScreenSettingsProvider.select(
        (v) => v.asData?.value.favoriteChapterIds ?? const <int>[],
      ),
    );

    final categoriesByChapterId = {
      for (final category in allCategories) category.chapterId: category,
    };
    final bookmarkCategories = [
      for (final chapterId in favoriteChapterIds)
        if (categoriesByChapterId[chapterId] != null)
          categoriesByChapterId[chapterId]!,
    ];

    final favoritesPreview = bookmarkCategories.take(4).toList();
    final favoritesOverflow =
        bookmarkCategories.length - favoritesPreview.length;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kFortressReadingMaxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WelcomeHeading(l10n.fortressRecommendedNow),
              const SizedBox(height: AppSpacing.sm),
              if (repositoryAsync.hasValue && recommendedCategories.isEmpty)
                Text(
                  l10n.fortressNoRecommendations,
                  style: context.theme.typography.body.sm.copyWith(
                    color: context.theme.colors.mutedForeground,
                  ),
                ),
              for (final (index, category) in recommendedCategories.indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.sm),
                  child: _RecommendedChapter(
                    category: category,
                    primary: index == 0,
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              const FortressOwnShortcuts(),
              if (favoritesPreview.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                _WelcomeHeading(l10n.fortressFavorites),
                const SizedBox(height: AppSpacing.sm),
                FTileGroup(
                  children: _fortressCategoryTiles(
                    context,
                    ref,
                    categories: favoritesPreview,
                    prefixForIndex: (_) => FLucideIcons.bookmark,
                  ),
                ),
              ],
              if (favoritesOverflow > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FButton(
                    variant: .outline,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => ref
                        .read(fortressScreenSettingsProvider.notifier)
                        .setSidebarTab(FortressSidebarTab.favorites),
                    child: Text(
                      localizedDigits(
                        l10n,
                        l10n.fortressMoreFavoriteChapters(favoritesOverflow),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeading extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: context.theme.typography.body.md.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// A chapter that suits this time of day, one press from reading.
class _RecommendedChapter extends ConsumerWidget {
  const new({required this.category, required this.primary});

  final FortressCategory category;

  /// Whether this is the first suggestion, which takes the filled button.
  final bool primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final author = fortressChapterAuthor(category, l10n);
    final controller = ref.read(fortressScreenControllerProvider.notifier);
    return FTappable(
      semanticsLabel: FortressA11y.categoryCardLabel(
        l10n,
        title: category.title,
        recurrence: fortressChapterCaption(category, l10n),
        supplicationCount: category.supplicationCount,
      ),
      onPress: () => controller.selectCategory(category),
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: theme.colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(
              color: states.contains(FTappableVariant.hovered)
                  ? theme.colors.border
                  : theme.surfaces.hairline,
            ),
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.xl.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (author != null)
                        Text(
                          author,
                          style: theme.typography.body.sm.copyWith(
                            color: theme.colors.mutedForeground,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              FButton(
                variant: primary ? .primary : .outline,
                mainAxisSize: MainAxisSize.min,
                onPress: () {
                  controller
                    ..selectCategory(category)
                    ..startFocusReading();
                },
                child: Text(l10n.fortressStartReading),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<FTileMixin> _fortressCategoryTiles(
  BuildContext context,
  WidgetRef ref, {
  required List<FortressCategory> categories,
  required IconData Function(int index) prefixForIndex,
}) {
  final l10n = context.l10n;
  final theme = context.theme;

  return [
    for (var i = 0; i < categories.length; i++)
      FTileMixin.tile(
        prefix: Icon(
          prefixForIndex(i),
          size: theme.typography.body.md.fontSize,
          color: theme.colors.primary,
        ),
        title: Text(
          categories[i].title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: switch (fortressChapterAuthor(categories[i], l10n)) {
          null => null,
          final author => Text(
            author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        },
        suffix: Icon(
          FLucideIcons.chevronRight,
          size: theme.typography.body.sm.fontSize,
          color: theme.colors.mutedForeground,
        ),
        semanticsLabel: FortressA11y.categoryCardLabel(
          l10n,
          title: categories[i].title,
          recurrence: fortressChapterCaption(categories[i], l10n),
          supplicationCount: categories[i].supplicationCount,
        ),
        onPress: () => ref
            .read(fortressScreenControllerProvider.notifier)
            .selectCategory(categories[i]),
      ),
  ];
}
