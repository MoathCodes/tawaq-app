import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderBase;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_meta_field.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card_layout.dart';
import 'package:tawaq/theme/theme.dart';

/// The printed editions, explanation books and scholars Dorar relies on.
///
/// Each list is one download, so it starts only when its tab is opened.
class HadithReferences extends HookConsumerWidget {
  const HadithReferences({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final tab = useState(0);
    final search = useTextEditingController();
    final query = useValueListenable(search).text.trim();
    final hint = [
      l10n.hadithEditionsHint,
      l10n.hadithExplanationSourcesHint,
      l10n.hadithScholarBiographiesHint,
    ][tab.value];

    Widget section<T>(
      ProviderBase<AsyncValue<List<T>>> provider, {
      required String Function(T) searchText,
      required Widget Function(T) card,
    }) => HadithAsyncDetailsSection<List<T>>(
      value: ref.watch(provider),
      onRetry: () {
        ref
            .read(hadithSessionControllerProvider.notifier)
            .retryInitialization();
        ref.invalidate(provider);
      },
      dataBuilder: (items) => _ReferenceList<T>(
        key: ValueKey(tab.value),
        items: items,
        query: query,
        searchText: searchText,
        card: card,
        onClear: search.clear,
      ),
    );
    String editionText(SourceEdition edition) =>
        '${edition.title}\n${edition.author}\n${edition.editor}\n'
        '${edition.publisher}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.hadithReferences,
            style: theme.typography.body.lg.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FTabs(
          control: .lifted(
            index: tab.value,
            onChange: (index) => tab.value = index,
          ),
          children: [
            for (final label in [
              l10n.hadithEditions,
              l10n.hadithExplanationSources,
              l10n.hadithReferenceScholars,
            ])
              FTabEntry(label: Text(label), child: const SizedBox.shrink()),
          ],
        ),
        FTextField(
          contextMenuBuilder: TextMenu.field,
          control: .managed(controller: search),
          hint: l10n.hadithReferencesSearch,
          clearable: (value) => value.text.isNotEmpty,
          prefixBuilder: (_, _, _) => const Padding(
            padding: EdgeInsetsDirectional.only(start: AppSpacing.md),
            child: Icon(FLucideIcons.search, size: 16),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          hint,
          style: theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: switch (tab.value) {
            2 => section(
              hadithScholarBiographiesProvider,
              searchText: (scholar) => scholar.name,
              card: (scholar) => _ReferenceCard(
                title: scholar.name,
                children: [
                  Text(
                    scholar.biography,
                    textDirection: TextDirection.rtl,
                    style: theme.typography.body.md.copyWith(height: 1.8),
                  ),
                ],
              ),
            ),
            final index => section(
              index == 0
                  ? hadithEditionsProvider
                  : hadithExplanationSourcesProvider,
              searchText: editionText,
              card: (edition) => _ReferenceCard(
                title: edition.title,
                children: [
                  HadithEditionFields(
                    author: edition.author,
                    editor: edition.editor,
                    publisher: edition.publisher,
                    edition: edition.edition,
                    year: edition.year.raw,
                    compact: true,
                  ),
                ],
              ),
            ),
          },
        ),
      ],
    );
  }
}

/// The searchable list under a tab.
class _ReferenceList<T> extends HookWidget {
  const _ReferenceList({
    required this.items,
    required this.query,
    required this.searchText,
    required this.card,
    required this.onClear,
    super.key,
  });
  final List<T> items;
  final String query;
  final String Function(T) searchText;
  final Widget Function(T) card;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The lists hold hundreds of entries; fold their text once, not per key.
    final folded = useMemoized(
      () => [
        for (final item in items)
          normalizeArabicForSearch(searchText(item)).toLowerCase(),
      ],
      [items],
    );
    final needle = normalizeArabicForSearch(query).toLowerCase();
    final shown = [
      for (final (index, item) in items.indexed)
        if (folded[index].contains(needle)) item,
    ];
    if (shown.isEmpty)
      return Center(
        child: SingleChildScrollView(
          child: EmptyStatePanel(
            icon: FLucideIcons.search,
            title: l10n.noResults,
            action: query.isEmpty
                ? null
                : FButton(
                    variant: .outline,
                    mainAxisSize: MainAxisSize.min,
                    onPress: onClear,
                    child: Text(l10n.clearSearchAction),
                  ),
          ),
        ),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          localizedDigits(l10n, l10n.hadithResultsCount(shown.length)),
          style: context.theme.typography.body.sm,
        ),
        Expanded(
          child: ListView.separated(
            key: ValueKey(needle),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, index) => card(shown[index]),
          ),
        ),
      ],
    );
  }
}

class _ReferenceCard extends StatelessWidget {
  const _ReferenceCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HadithCardFrame(
    border: context.theme.surfaces.hairline,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          title,
          textDirection: TextDirection.rtl,
          style: context.theme.typography.body.lg.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// The publication details of one printed book, in Dorar's words.
class HadithEditionFields extends StatelessWidget {
  const HadithEditionFields({
    required this.author,
    required this.editor,
    required this.publisher,
    required this.edition,
    required this.year,
    this.compact = false,
    super.key,
  });
  final String author;
  final String editor;
  final String publisher;
  final String edition;
  final String year;

  /// Runs the fields together, for a list of many books.
  final bool compact;

  /// Dorar writes "without" where a book records no such detail.
  static const _none = 'بدون';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fields = [
      for (final (label, value) in [
        (l10n.hadithBookAuthor, author),
        (l10n.hadithBookEditor, editor),
        (l10n.hadithBookPublisher, publisher),
        (l10n.hadithBookEdition, edition),
        (l10n.hadithBookYear, year),
      ])
        if (hasSourceValue(value) && value.trim() != _none)
          HadithMetaField(
            label: label,
            // Isolated right to left, so "1418هـ" keeps its order in English.
            // Only here: the marks would hide an empty value from the check.
            value: '\u2067$value\u2069',
            layout: compact
                ? HadithMetaFieldLayout.inline
                : HadithMetaFieldLayout.row,
          ),
    ];
    return compact
        ? Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.xs,
            children: fields,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: fields,
          );
  }
}
