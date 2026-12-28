import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/sky_backdrop.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_chapter_icon.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_a11y.dart';
import 'package:tawaq/l10n/app_localizations.dart';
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

    final now = recommendedCategories.firstOrNull;
    // The other chapters of the day, in the order the day brings them.
    final daily = [
      for (final fragment in const [
        HisnFeaturedTitles.waking,
        HisnFeaturedTitles.morning,
        HisnFeaturedTitles.evening,
        HisnFeaturedTitles.sleep,
      ])
        ?allCategories
            .where((c) => c != now && c.title.contains(fragment))
            .firstOrNull,
    ];
    final favorites = [
      for (final category in bookmarkCategories)
        if (category != now && !daily.contains(category)) category,
    ];
    final controller = ref.read(fortressScreenControllerProvider.notifier);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              if (now != null) _NowChapter(category: now),
              _TileGrid(
                children: [
                  for (final category in daily)
                    _HomeTile(
                      icon: fortressChapterIcon(category),
                      label: category.title,
                      semanticsLabel: _spoken(category, l10n),
                      onPress: () => controller.openChapter(category.chapterId),
                    ),
                  _HomeTile(
                    icon: FLucideIcons.circleDotDashed,
                    label: l10n.fortressTasbih,
                    onPress: () => context.go(kTasbihPath),
                  ),
                  _HomeTile(
                    icon: FLucideIcons.notebookPen,
                    label: l10n.fortressOwnAdhkar,
                    onPress: () => controller.openChapter(kOwnAdhkarChapterId),
                  ),
                ],
              ),
              if (favorites.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                _WelcomeHeading(l10n.fortressFavorites),
                _TileGrid(
                  children: [
                    for (final category in favorites)
                      _HomeTile(
                        icon: fortressChapterIcon(category),
                        label: category.title,
                        semanticsLabel: _spoken(category, l10n),
                        onPress: () =>
                            controller.openChapter(category.chapterId),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _spoken(FortressCategory category, AppLocalizations l10n) =>
      FortressA11y.categoryCardLabel(
        l10n,
        title: category.title,
        recurrence: fortressChapterCaption(category, l10n),
        supplicationCount: category.supplicationCount,
      );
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

/// The chapter that suits this time of day, one press from reading.
class _NowChapter extends ConsumerWidget {
  const new({required this.category});

  final FortressCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final l10n = context.l10n;
    final controller = ref.read(fortressScreenControllerProvider.notifier);
    return SkyBackdrop(
      light: AlignmentDirectional.centerEnd,
      child: Stack(
        children: [
          PositionedDirectional(
            end: AppSpacing.xxl,
            top: 0,
            bottom: 0,
            child: Icon(
              fortressChapterIcon(category),
              size: 104,
              color: surfaces.skyAccent.withValues(alpha: 0.9),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.fortressRecommendedNow,
                  style: theme.typography.body.sm.copyWith(
                    color: surfaces.skyInkMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 140),
                  child: Semantics(
                    header: true,
                    child: Text(
                      category.title,
                      style: theme.typography.body.xl4.copyWith(
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: surfaces.skyInk,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FButton(
                  // The card is a dark sky in light themes too.
                  style: .delta(
                    decoration: .delta([
                      .base(.boxDelta(color: surfaces.skyAccent)),
                    ]),
                    contentStyle: .delta(
                      textStyle: .delta([
                        .base(.delta(color: surfaces.skyTop)),
                      ]),
                    ),
                  ),
                  mainAxisSize: MainAxisSize.min,
                  onPress: () => controller
                    ..openChapter(category.chapterId)
                    ..startFocusReading(),
                  child: Text(l10n.fortressStartReading),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiles in as many equal columns as fit.
class _TileGrid extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = (context.theme.typography.body.md.fontSize ?? 16) / 16;
      final columns = (constraints.maxWidth / (240 * scale)).floor().clamp(
        1,
        3,
      );
      final width =
          (constraints.maxWidth - (columns - 1) * AppSpacing.md) / columns;
      return Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _HomeTile extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPress,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final String? semanticsLabel;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      semanticsLabel: semanticsLabel ?? label,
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
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: theme.radii.lg,
              border: Border.all(
                color: hovered ? colors.primary : theme.surfaces.hairline,
              ),
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Icon(icon, size: 20, color: colors.primary),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.md.copyWith(
                      height: 1.5,
                      fontWeight: FontWeight.w600,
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
