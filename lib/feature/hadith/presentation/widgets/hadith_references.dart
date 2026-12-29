import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderBase;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/app_search_field.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/loading_bones.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_meta_field.dart';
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

    Widget section<T>(
      ProviderBase<AsyncValue<List<T>>> provider, {
      String? note,
      required String Function(T) searchText,
      required Widget Function(T) card,
    }) => HadithAsyncDetailsSection<List<T>>(
      page: true,
      loading: _LoadingReferences(note: note),
      value: ref.watch(provider),
      onRetry: () {
        ref
            .read(hadithSessionControllerProvider.notifier)
            .retryInitialization();
        ref.invalidate(provider);
      },
      dataBuilder: (items) => _ReferenceList<T>(
        note: note,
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
        PageColumn(
          child: PageHeader(
            title: l10n.hadithReferences,
            search: AppSearchField(
              controller: search,
              hint: l10n.hadithReferencesSearch,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PageColumn(
          child: SegmentedChoice<int>(
            value: tab.value,
            onChange: (index) => tab.value = index,
            options: [
              for (final (index, label) in [
                l10n.hadithEditions,
                l10n.hadithExplanationSources,
                l10n.hadithReferenceScholars,
              ].indexed)
                SegmentedOption(value: index, label: label),
            ],
          ),
        ),
        Expanded(
          child: switch (tab.value) {
            2 => section(
              hadithScholarBiographiesProvider,
              searchText: (scholar) => scholar.name,
              card: (scholar) => _ReferenceCard(
                title: scholar.name,
                prose: true,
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
              note: index == 0 ? l10n.hadithEditionsHint : null,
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
    this.note,
    super.key,
  });

  /// What the list is, where its name does not say it.
  final String? note;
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
    final first = note == null ? 0 : 1;
    return ScrollEdgeFade(
      child: ArrivingList(child: ListView.separated(
        key: ValueKey(needle),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        itemCount: shown.length + first,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) => PageColumn(
          child: index < first ? _Note(note!) : card(shown[index - first]),
        ),
      ),),
    );
  }
}

/// What a list is, in one line above it.
class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.theme.typography.body.sm.copyWith(
      color: context.theme.colors.mutedForeground,
    ),
  );
}

/// Books or scholars that are on their way.
class _LoadingReferences extends StatelessWidget {
  const _LoadingReferences({this.note});

  /// Shown already, so the list does not move down when it arrives.
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (note case final note?)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: PageColumn(child: _Note(note)),
        ),
      Expanded(
        child: LoadingBones(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            itemCount: 6,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, _) => const PageColumn(
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.md,
                  children: [
                    LoadingBone(width: 220, height: 20),
                    LoadingBone(width: 420),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ReferenceCard extends StatelessWidget {
  const _ReferenceCard({
    required this.title,
    required this.children,
    this.prose = false,
  });
  final String title;

  /// Whether Arabic prose follows. The name then starts where it does.
  final bool prose;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          title,
          textDirection: TextDirection.rtl,
          // A name, so it starts where the interface does.
          textAlign: !prose && Directionality.of(context) == TextDirection.ltr
              ? TextAlign.left
              : TextAlign.right,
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
