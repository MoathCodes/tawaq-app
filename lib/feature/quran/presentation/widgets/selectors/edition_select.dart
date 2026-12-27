import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/select_empty_content.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_study_routes.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_labels.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// Whether [edition] matches what the reader typed, in either language.
bool editionMatches(QuranEdition edition, String query) {
  final latin = query.toLowerCase().trim();
  if (latin.isEmpty) return true;
  bool arabic(String? text) =>
      text != null && arabicSearchContains(text, latin);
  bool english(String? text) => text?.toLowerCase().contains(latin) ?? false;
  return arabic(edition.arabicName) ||
      arabic(edition.arabicAuthor) ||
      arabic(edition.arabicLanguage) ||
      english(edition.englishName) ||
      english(edition.englishAuthor) ||
      english(edition.englishLanguage);
}

/// Searchable select over the editions that can be read now, with a button
/// that opens the library for the rest.
class EditionSelect extends ConsumerWidget {
  /// Creates an edition select.
  const new({
    required this.kind,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final QuranEditionKind kind;
  final QuranEdition selected;
  final ValueChanged<QuranEdition> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final (:colors, :typography) = (
      colors: theme.colors,
      typography: theme.typography,
    );
    final l10n = context.l10n;
    final isArabic = context.isArabic;
    final library =
        ref.watch(editionLibraryProvider).value ?? const EditionLibraryState();
    final isTafsir = kind == .tafsir;
    final available = [
      for (final edition
          in isTafsir ? QuranEditions.tafsirs : QuranEditions.translations)
        // A selection that is not downloaded yet must still show its name.
        if (library.isAvailable(edition) || edition == selected) edition,
    ];
    final moreLabel = isTafsir
        ? l10n.editionMoreTafsirs
        : l10n.editionMoreTranslations;

    FSelectItem<QuranEdition> item(QuranEdition edition) => FSelectItem(
      value: edition,
      title: Text(edition.label(isArabic: isArabic)),
      subtitle: switch (l10n.editionAuthor(edition)) {
        final author? => Text(
          author,
          style: typography.body.xs.copyWith(color: colors.mutedForeground),
        ),
        null => null,
      },
    );

    return NonSelectable(
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: QuranSemantics.labeledControl(
              name: isTafsir ? l10n.tafsir : l10n.translation,
              value: selected.label(isArabic: isArabic),
              enabled: true,
              child: FSelect<QuranEdition>.searchBuilder(
                contentConstraints: selectPopoverPortalConstraints(context),
                style: selectStyle(
                  colors: colors,
                  style: theme.style,
                  typography: typography,
                ),
                control: FSelectControl.lifted(
                  value: selected,
                  onChange: (value) {
                    if (value != null) onSelected(value);
                  },
                ),
                format: (edition) => edition.label(isArabic: isArabic),
                filter: (query) =>
                    available.where((e) => editionMatches(e, query)),
                contentBuilder: (_, _, editions) {
                  if (isTafsir) return [for (final e in editions) item(e)];
                  final byLanguage = <String, List<QuranEdition>>{};
                  for (final edition in editions) {
                    byLanguage
                        .putIfAbsent(
                          edition.language(isArabic: isArabic),
                          () => [],
                        )
                        .add(edition);
                  }
                  return [
                    for (final MapEntry(:key, :value) in byLanguage.entries)
                      FSelectSection<QuranEdition>.rich(
                        label: Text(key),
                        children: [for (final edition in value) item(edition)],
                      ),
                  ];
                },
                contentEmptyBuilder: (_, _) => const SelectEmptyContent(),
              ),
            ),
          ),
          AppTooltip(
            tipBuilder: (_, _) => Text(moreLabel),
            child: FButton.icon(
              variant: .secondary,
              onPress: () =>
                  openQuranStudyRoute(context, editionLibraryLocation(kind)),
              child: Icon(FLucideIcons.libraryBig, semanticLabel: moreLabel),
            ),
          ),
        ],
      ),
    );
  }
}
