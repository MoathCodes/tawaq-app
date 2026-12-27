import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/shortcuts/shortcut_display.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_editor.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_search_result_item.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// Every bookmark, by Mushaf order or newest first.
class BookmarksView extends HookConsumerWidget {
  /// Creates a [BookmarksView].
  const new({required this.onOpened, super.key});

  /// Called after a bookmark opens in the reader.
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final newestFirst = useState(false);
    final entries = ref.watch(quranBookmarkEntriesProvider);

    if (entries.hasError && !entries.hasValue) {
      return Center(
        child: ErrorStatePanel(
          message: l10n.quranBookmarkLoadFailed,
          retryLabel: l10n.retryAction,
          onRetry: () => ref
            ..invalidate(quranBookmarksStoreProvider)
            ..invalidate(quranBookmarkEntriesProvider),
        ),
      );
    }
    // Keep the list on screen while a change reloads the ayah text.
    final all = entries.value;
    if (all == null) return const Center(child: FCircularProgress());
    if (all.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyStatePanel(
            icon: FLucideIcons.bookmark,
            title: l10n.quranBookmarkEmptyTitle,
            hint: l10n.quranBookmarkEmptyHint(
              // Isolated so "Ctrl+B" keeps its order inside Arabic text.
              '\u2066${activatorDisplayTokens(AppShortcut.quranBookmark.activators.first).join('+')}\u2069',
            ),
            padding: const EdgeInsets.all(AppSpacing.xl),
          ),
        ),
      );
    }
    final shown = newestFirst.value
        ? ([...all]..sort(
            (a, b) => b.bookmark.createdAt.compareTo(a.bookmark.createdAt),
          ))
        : all;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TawaqDialogShell.gutter,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Text(
                l10n.quranBookmarkCount(all.length),
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
              NonSelectable(
                child: IntrinsicWidth(
                  child: FTabs(
                    style: theme.tabs.compact,
                    control: FTabControl.lifted(
                      index: newestFirst.value ? 1 : 0,
                      onChange: (index) => newestFirst.value = index == 1,
                    ),
                    children: [
                      FTabEntry(
                        label: Text(l10n.quranBookmarkOrderMushaf),
                        child: const SizedBox.shrink(),
                      ),
                      FTabEntry(
                        label: Text(l10n.quranBookmarkOrderNewest),
                        child: const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: hoverCardListPadding(
              horizontal: TawaqDialogShell.gutter,
              bottom: AppSpacing.sm,
            ),
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => _BookmarkCard(
              key: ValueKey(shown[index].bookmark.key),
              entry: shown[index],
              onOpened: onOpened,
            ),
          ),
        ),
      ],
    );
  }
}

class _BookmarkCard extends ConsumerWidget {
  const new({required this.entry, required this.onOpened, super.key});

  final QuranBookmarkEntry entry;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = ref.watch(quranMushafControllerProvider);
    final QuranBookmarkEntry(:bookmark, :ayah, :page) = entry;
    final isPage = bookmark.kind == QuranBookmarkKind.page;
    final surah = AyahReferenceLogic.surahName(
      controller.getSurahSync(ayah.surahNumber),
      ayah.surahNumber,
      preferArabic: isArabic,
      fallbackName: '',
    );
    final pageText = l10n.pageLabel(page);
    final ayahText = localizedDigits(
      l10n,
      '${l10n.ayahLabel} ${ayah.numberInSurah}',
    );
    final place = isPage ? pageText : '$surah • $ayahText';
    final preview = ayahSearchPreviewText(ayah);
    final label = bookmark.label;

    Future<void> open() async {
      try {
        if (isPage) {
          setQuranSelectedAyah(ref, null);
          controller.jumpToPage(page);
        } else {
          await jumpToQuranAyah(ref, ayah);
        }
        onOpened();
      } on Object {
        if (!context.mounted) return;
        showFToast(
          context: context,
          variant: .destructive,
          title: Text(l10n.quranBookmarkOpenFailed),
        );
      }
    }

    Future<void> remove() async {
      // The card leaves the list with the bookmark; the toast must not.
      final host = Navigator.of(context).context;
      try {
        await ref.read(quranBookmarksStoreProvider.notifier).remove(bookmark);
        if (host.mounted) showBookmarkRemovedToast(host, bookmark, place);
      } on Object {
        if (host.mounted) showBookmarkSaveFailedToast(host);
      }
    }

    return HoverCard(
      onPress: () => unawaited(open()),
      semanticsLabel: [
        place,
        if (!isPage) pageText,
        ?label,
        l10n.quranBookmarkOpen,
      ].join(', '),
      padding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: colors.background,
      borderColor: theme.surfaces.hairline,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Icon(
              isPage ? FLucideIcons.bookOpen : FLucideIcons.bookmark,
              size: 20,
              color: bookmark.color.resolve(theme),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isPage) ...[
                            Text(
                              pageText,
                              style: typography.body.md.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SurahNameText(
                              surah,
                              style: typography.body.sm.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ] else ...[
                            SurahNameWithSuffix(
                              surahName: surah,
                              suffix: ' • $ayahText',
                              style: typography.body.md.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              pageText,
                              style: typography.body.sm.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    AppTooltip(
                      tipBuilder: (_, _) => Text(l10n.quranBookmarkEdit),
                      child: FButton.icon(
                        variant: .ghost,
                        semanticsLabel: l10n.quranBookmarkEdit,
                        onPress: () => unawaited(
                          showBookmarkEditor(context, bookmark, place),
                        ),
                        child: const Icon(FLucideIcons.pencil, size: 16),
                      ),
                    ),
                    AppTooltip(
                      tipBuilder: (_, _) => Text(l10n.quranBookmarkRemove),
                      child: FButton.icon(
                        variant: .ghost,
                        semanticsLabel: l10n.quranBookmarkRemove,
                        onPress: () => unawaited(remove()),
                        child: const Icon(FLucideIcons.trash2, size: 16),
                      ),
                    ),
                  ],
                ),
                if (label != null)
                  Text(
                    label,
                    style: typography.body.sm.copyWith(
                      color: bookmark.color.resolve(theme),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (preview.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      // Uthmani marks need the extra size and line height.
                      style: typography.body.lg.copyWith(
                        fontFamily: FontFamily.uthmanicHafs,
                        height: 1.9,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
