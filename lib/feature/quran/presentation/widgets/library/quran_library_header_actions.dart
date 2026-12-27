import 'dart:async';

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/quran_library_dialog.dart';
import 'package:tawaq/theme/theme.dart';

/// Header buttons: bookmark the page, and open bookmarks and khatmah.
///
/// The page button also marks a page that holds bookmarked ayat. The Mushaf
/// renderer highlights one selected ayah and has no way to mark several.
class QuranLibraryHeaderActions extends StatelessWidget {
  /// Creates the header buttons.
  const new({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.sm,
    children: [
      const _PageBookmarkButton(),
      AppTooltip(
        tipBuilder: (context, _) =>
            Text(context.l10n.quranBookmarkLibraryTitle),
        child: FButton.icon(
          variant: .ghost,
          semanticsLabel: context.l10n.quranBookmarkLibraryTitle,
          onPress: () => unawaited(showQuranLibrary(context)),
          child: const Icon(FLucideIcons.libraryBig, size: 18),
        ),
      ),
    ],
  );
}

class _PageBookmarkButton extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    final bookmarks =
        ref.watch(quranBookmarksStoreProvider).value ??
        const <String, QuranBookmark>{};
    return ListenableBuilder(
      listenable: controller.page,
      builder: (context, _) {
        final theme = context.theme;
        final l10n = context.l10n;
        final page = pageToBookmark(controller, bookmarks);
        final (first, second) = controller.currentPagesInfo;
        final spread = controller.pagesPerViewport == 2;
        final onPage =
            bookmarks[QuranBookmark.keyFor(QuranBookmarkKind.page, page)];
        final ayat = [
          for (final id in {
            ...?first?.ayahIds,
            if (spread) ...?second?.ayahIds,
          })
            ?bookmarks[QuranBookmark.keyFor(QuranBookmarkKind.ayah, id)],
        ];
        final action = onPage == null
            ? l10n.quranBookmarkPageAdd
            : l10n.quranBookmarkPageRemove;
        final label = ayat.isEmpty
            ? action
            : '$action\n${l10n.quranBookmarkPageHasAyat(ayat.length)}';
        return AppTooltip(
          tipBuilder: (_, _) => Text(label, textAlign: TextAlign.center),
          child: FButton.icon(
            variant: .ghost,
            semanticsLabel: label,
            selected: onPage != null,
            onPress: () => unawaited(
              toggleBookmark(context, ref, QuranBookmarkKind.page, page),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  onPage == null
                      ? FLucideIcons.bookmark
                      : FLucideIcons.bookmarkCheck,
                  size: 18,
                  color: onPage?.color.resolve(theme),
                ),
                if (ayat.isNotEmpty)
                  PositionedDirectional(
                    top: -3,
                    end: -3,
                    child: Container(
                      key: const ValueKey('page-has-bookmarked-ayat'),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: ayat.first.color.resolve(theme),
                        shape: BoxShape.circle,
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
