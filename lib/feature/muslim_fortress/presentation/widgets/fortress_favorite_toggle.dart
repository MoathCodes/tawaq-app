import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// Bookmark control shared by the browse sidebar and chapter detail header.
class FortressFavoriteToggle extends ConsumerWidget {
  /// Creates a chapter favorite toggle.
  const new({
    required this.chapterId,
    this.iconSize = 18,
    this.focusNode,
    super.key,
  });

  /// Hisn chapter id to favorite.
  final int chapterId;

  /// Icon size for sidebar vs detail header layouts.
  final double iconSize;

  /// The button's Tab stop, when its parent keeps one.
  final FocusNode? focusNode;

  /// Whether [chapterId] can be saved. The daily chapters are always at the top
  /// of the Fortress, so there is nothing to keep.
  static bool offeredFor(WidgetRef ref, int chapterId) => ref.watch(
    fortressDailyCategoriesProvider.select(
      (daily) => daily.every((chapter) => chapter.chapterId != chapterId),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final isFavorite = ref.watch(
      fortressScreenSettingsProvider.select(
        (v) => v.asData?.value.favoriteChapterIds.contains(chapterId) ?? false,
      ),
    );

    if (!offeredFor(ref, chapterId)) return const SizedBox.shrink();
    final label = isFavorite ? l10n.menuRemoveBookmark : l10n.menuAddBookmark;

    return MouseClick(
      onClick: () => ref
          .read(fortressScreenSettingsProvider.notifier)
          .toggleFavorite(chapterId),
      focusNode: focusNode,
      semanticsLabel: label,
      child: AppTooltip(
        tipBuilder: (_, _) => Text(label),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Icon(
              isFavorite ? FLucideIcons.bookmarkCheck : FLucideIcons.bookmark,
              size: iconSize,
              color: isFavorite
                  ? theme.colors.primary
                  : theme.colors.mutedForeground,
              fill: isFavorite ? 1.0 : 0.0,
            ),
          ),
        ),
      ),
    );
  }
}
