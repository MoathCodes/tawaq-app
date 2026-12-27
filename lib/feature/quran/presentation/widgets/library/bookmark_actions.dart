import 'dart:async';

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/extensions/ayah_reference_formatter.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_editor.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Display helpers for [QuranBookmarkColor].
extension QuranBookmarkColorUi on QuranBookmarkColor {
  /// The color on the active theme.
  ///
  /// Hues are fixed so each keeps its name on every palette. Lightness follows
  /// the theme, which keeps the mark readable on light and dark surfaces.
  Color resolve(FThemeData theme) {
    final lightness = theme.isDark ? 0.70 : 0.34;
    Color tuned(double hue) =>
        HSLColor.fromAHSL(1, hue, 0.45, lightness).toColor();
    return switch (this) {
      QuranBookmarkColor.accent => theme.colors.primary,
      QuranBookmarkColor.green => tuned(150),
      QuranBookmarkColor.blue => tuned(215),
      QuranBookmarkColor.rose => tuned(345),
    };
  }

  /// Localized color name.
  String localizedName(AppLocalizations l10n) => switch (this) {
    QuranBookmarkColor.accent => l10n.quranBookmarkColorAccent,
    QuranBookmarkColor.green => l10n.quranBookmarkColorGreen,
    QuranBookmarkColor.blue => l10n.quranBookmarkColorBlue,
    QuranBookmarkColor.rose => l10n.quranBookmarkColorRose,
  };
}

/// Toggles the bookmark on the selected ayah, or on the page without one.
Future<void> toggleReadingBookmark(BuildContext context, WidgetRef ref) async {
  final ayahId = ref.read(quranSelectedAyahIdProvider);
  if (ayahId != null) {
    await toggleBookmark(context, ref, QuranBookmarkKind.ayah, ayahId);
    return;
  }
  final page = pageToBookmark(
    ref.read(quranMushafControllerProvider),
    ref.read(quranBookmarksStoreProvider).value ?? const {},
  );
  await toggleBookmark(context, ref, QuranBookmarkKind.page, page);
}

/// The page that a page bookmark toggles.
///
/// With two pages open, a bookmark on either one is the one to remove.
int pageToBookmark(
  MushafReaderController controller,
  Map<String, QuranBookmark> bookmarks,
) {
  final page = controller.currentPage;
  if (controller.pagesPerViewport != 2) return page;
  final (first, second) = controller.currentPages;
  return [page, first, second].firstWhere(
    (page) => bookmarks.containsKey(
      QuranBookmark.keyFor(QuranBookmarkKind.page, page),
    ),
    orElse: () => page,
  );
}

/// Toggles one bookmark and reports it, with an undo or an edit action.
Future<void> toggleBookmark(
  BuildContext context,
  WidgetRef ref,
  QuranBookmarkKind kind,
  int target,
) async {
  final l10n = context.l10n;
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final controller = ref.read(quranMushafControllerProvider);
  final log = ref.read(loggerProvider);
  // The ayah actions popover may close before the user answers the toast.
  final host = Navigator.of(context).context;
  try {
    final result = await ref
        .read(quranBookmarksStoreProvider.notifier)
        .toggle(kind, target);
    final place = kind == QuranBookmarkKind.page
        ? l10n.pageLabel(target)
        : localizedAyahReference(
            ayah: await controller.getAyah(target),
            controller: controller,
            l10n: l10n,
            isArabic: isArabic,
          );
    if (!host.mounted) return;
    if (!result.added) {
      showBookmarkRemovedToast(host, result.bookmark, place);
      return;
    }
    showFToast(
      context: host,
      icon: const Icon(FLucideIcons.bookmarkCheck),
      title: Text(l10n.quranBookmarkAdded(place)),
      suffixBuilder: (toastContext, entry) => FButton(
        variant: .outline,
        onPress: () {
          entry.dismiss();
          if (!host.mounted) return;
          unawaited(showBookmarkEditor(host, result.bookmark, place));
        },
        child: Text(l10n.quranBookmarkEdit),
      ),
    );
  } on Object catch (error, stack) {
    log.e('Bookmark toggle failed', error: error, stackTrace: stack);
    if (host.mounted) showBookmarkSaveFailedToast(host);
  }
}

/// Offers to put back [bookmark] after its removal.
void showBookmarkRemovedToast(
  BuildContext context,
  QuranBookmark bookmark,
  String place,
) {
  final l10n = context.l10n;
  // The list or the ayah actions may be closed before the user presses Undo.
  final store = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(quranBookmarksStoreProvider.notifier);
  showFToast(
    context: context,
    icon: const Icon(FLucideIcons.bookmarkX),
    title: Text(l10n.quranBookmarkRemoved(place)),
    suffixBuilder: (toastContext, entry) => FButton(
      variant: .outline,
      onPress: () async {
        entry.dismiss();
        try {
          await store.save(bookmark);
        } on Object {
          if (context.mounted) showBookmarkSaveFailedToast(context);
        }
      },
      child: Text(l10n.quranBookmarkUndo),
    ),
  );
}

/// Reports a bookmark write that did not reach the disk.
void showBookmarkSaveFailedToast(BuildContext context) => showFToast(
  context: context,
  variant: .destructive,
  icon: const Icon(FLucideIcons.triangleAlert),
  title: Text(context.l10n.quranBookmarkSaveFailed),
);

/// Bookmark toggle for the ayah actions.
///
/// An icon alone, so the actions still fit one row.
class AyahBookmarkButton extends ConsumerWidget {
  /// Creates an [AyahBookmarkButton].
  const new({required this.ayah, this.variant = .outline, super.key});

  /// The selected ayah.
  final Ayah ayah;

  /// Matches the buttons beside it.
  final FButtonVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final bookmark = ref.watch(
      quranBookmarkAtProvider(QuranBookmarkKind.ayah, ayah.ayahId),
    );
    final label = bookmark == null
        ? l10n.quranBookmarkAdd
        : l10n.quranBookmarkRemove;
    return AppTooltip(
      tipBuilder: (_, _) => Text(label),
      child: FButton.icon(
        variant: variant,
        semanticsLabel: label,
        onPress: () => unawaited(
          toggleBookmark(context, ref, QuranBookmarkKind.ayah, ayah.ayahId),
        ),
        child: Icon(
          bookmark == null ? FLucideIcons.bookmark : FLucideIcons.bookmarkCheck,
          size: 18,
          color: bookmark?.color.resolve(context.theme),
        ),
      ),
    );
  }
}
