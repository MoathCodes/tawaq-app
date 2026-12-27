import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/commentary/commentary_inline_spans.dart';
import 'package:tawaq/core/commentary/commentary_text_styles.dart';
import 'package:tawaq/core/hooks/hooks.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_study_routes.dart';
import 'package:tawaq/feature/quran/presentation/models/study_panel_text_styles.dart';
import 'package:tawaq/feature/quran/presentation/providers/tafsir_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_download_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/tafsir_source_selector.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/study_content_section.dart';
import 'package:tawaq/theme/theme.dart';

/// Characters of commentary the study panel lays out before it offers the full
/// view. Al-Tabari on 2:196 runs to 158,000.
const _panelCharacters = 6000;

/// Tafsir accordion body: source selector, fetch, and parsed commentary.
class TafsirStudySection extends ConsumerWidget {
  /// Creates a tafsir study section.
  const new({
    required this.sura,
    required this.aya,
    required this.source,
    required this.enabled,
    required this.narrowPanel,
    super.key,
  });

  final int sura;
  final int aya;
  final QuranEdition source;
  final bool enabled;

  /// Whether the study panel is narrower than the small breakpoint.
  final bool narrowPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final documents = enabled
        ? ref.watch(tafsirForAyahProvider(source, sura, aya))
        : const AsyncData<List<TafsirDocument>?>([]);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: narrowPanel ? 72 : 120),
      child: LayoutBuilder(
        builder: (context, constraints) => StudyContentSection(
          asyncValue: documents,
          contentKey: '${source.id}-$sura-$aya',
          errorMessage: l10n.errorLoadingTafsir,
          emptyMessage: l10n.noTafsirAvailable,
          isEmpty: (documents) => documents.isEmpty,
          sourceSelector: const TafsirSourceSelector(),
          missingBuilder: () => EditionDownloadPrompt(edition: source),
          contentBuilder: (documents) => TafsirExcerpt(
            documents: documents,
            baseStyle: StudyPanelTextStyles.tafsirBase(
              context: context,
              typography: theme.typography,
              colors: theme.colors,
              containerWidth: constraints.maxWidth,
            ),
            onOpenReader: () => openQuranStudyRoute(
              context,
              tafsirReaderLocation(sura: sura, aya: aya),
            ),
          ),
        ),
      ),
    );
  }
}

/// The start of a commentary, whole when it is short.
class TafsirExcerpt extends HookWidget {
  /// Creates an excerpt of [documents].
  const new({
    required this.documents,
    required this.baseStyle,
    required this.onOpenReader,
    this.characters = _panelCharacters,
    super.key,
  });

  final List<TafsirDocument> documents;
  final TextStyle baseStyle;
  final VoidCallback onOpenReader;
  final int characters;

  @override
  Widget build(BuildContext context) {
    final parts = useMemoized(() => tafsirParts(documents), [documents]);
    var budget = characters;
    final shown = parts.takeWhile((part) {
      final fits = budget > 0;
      budget -= part.length;
      return fits;
    }).toList();
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TafsirTheme(
          baseStyle: baseStyle,
          child: DesktopSelectionDocument(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final part in shown) TafsirPartView(part)],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        NonSelectable(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FButton(
              size: .sm,
              variant: shown.length < parts.length ? .secondary : .outline,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.maximize2),
              onPress: onOpenReader,
              child: Text(
                shown.length < parts.length
                    ? l10n.tafsirContinueReading
                    : l10n.tafsirOpenReader,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One separately laid out piece of a commentary.
///
/// Long books reach hundreds of paragraphs on one ayah, so a list builds only
/// the parts on screen.
sealed class TafsirPart {
  const new();

  /// Characters of text, for deciding how much fits the study panel.
  int get length;
}

/// Which ayat a passage covers and where it is printed.
class TafsirPlacePart extends TafsirPart {
  /// Creates a place line.
  const new(this.document);

  final TafsirDocument document;

  @override
  int get length => 0;
}

/// A paragraph, heading or poem.
class TafsirBlockPart extends TafsirPart {
  /// Creates a block.
  const new(this.block);

  final TafsirBlock block;

  @override
  int get length => switch (block) {
    TafsirParagraph(:final runs) => runs.fold(0, (n, r) => n + r.text.length),
    TafsirPoem(:final lines) =>
      lines.expand((line) => line).fold(0, (n, text) => n + text.length),
  };
}

/// The editor's footnotes under a passage.
class TafsirFootnotesPart extends TafsirPart {
  /// Creates footnotes.
  const new(this.notes);

  final List<TafsirParagraph> notes;

  @override
  int get length => 0;
}

/// Lists what is to be laid out for [documents], in reading order.
List<TafsirPart> tafsirParts(List<TafsirDocument> documents) => [
  for (final document in documents) ...[
    if (document.coversSeveralAyat || document.page != null)
      TafsirPlacePart(document),
    for (final block in document.blocks) TafsirBlockPart(block),
    if (document.footnotes.isNotEmpty) TafsirFootnotesPart(document.footnotes),
  ],
];

/// Gives the parts below their text styles and reading direction.
class TafsirTheme extends HookWidget {
  /// Creates the theme from [baseStyle].
  const new({required this.baseStyle, required this.child, super.key});

  final TextStyle baseStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) => CommentaryStyleScope(
    styles: useCommentaryTextStyles(
      baseStyle: baseStyle,
      colors: context.theme.colors,
      isDark: context.theme.isDark,
      useUthmanTnProse: true,
    ),
    child: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

/// Shows one [TafsirPart]. Must be below a [TafsirTheme].
class TafsirPartView extends StatelessWidget {
  /// Creates a part.
  const new(this.part, {super.key});

  final TafsirPart part;

  @override
  Widget build(BuildContext context) => switch (part) {
    TafsirPlacePart(:final document) => _PlaceLine(document),
    TafsirBlockPart(block: final TafsirParagraph paragraph) => Padding(
      padding: EdgeInsets.only(
        top: paragraph.isHeading ? AppSpacing.md : 0,
        bottom: AppSpacing.sm,
      ),
      child: _ParagraphText(paragraph),
    ),
    TafsirBlockPart(block: final TafsirPoem poem) => _PoemBlock(poem.lines),
    TafsirFootnotesPart(:final notes) => _Footnotes(notes),
  };
}

class _ParagraphText extends StatelessWidget {
  const new(this.paragraph, {this.small = false});

  final TafsirParagraph paragraph;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final styles = CommentaryStyleScope.of(context);
    final base = paragraph.isHeading
        ? styles.sectionLead
        : small
        ? styles.citation
        : styles.prose;
    return ScopedSelectableRichText(
      TextSpan(
        style: base,
        children: [
          for (final run in paragraph.runs)
            if (run.kind == .prose && !paragraph.isHeading && !small)
              ..._prose(context, run.text)
            else
              TextSpan(
                text: run.text,
                style: switch (run.kind) {
                  .prose => base,
                  .ayah => styles.ayah,
                  .reference => styles.verseRef,
                  .emphasis => small ? base : styles.quote,
                  .footnoteMark => styles.verseRef,
                },
              ),
        ],
      ),
      textAlign: TextAlign.start,
      strutStyle: small ? null : styles.selectionStrut,
    );
  }

  /// The shared tokenizer trims its input, so the spaces that separate a run
  /// from its neighbours are put back.
  static List<InlineSpan> _prose(BuildContext context, String text) => [
    if (text.startsWith(' ')) const TextSpan(text: ' '),
    ...CommentaryInlineSpans.build(context, text),
    if (text.endsWith(' ') && text.trim().isNotEmpty) const TextSpan(text: ' '),
  ];
}

class _PlaceLine extends StatelessWidget {
  const new(this.document);

  final TafsirDocument document;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.theme;
    final (volume, page) = (document.volume, document.page);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Directionality(
        textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Text(
          [
            if (document.coversSeveralAyat)
              l10n.tafsirCoversAyat(document.firstAya!, document.lastAya!),
            if (page != null)
              localizedDigits(
                l10n,
                volume == null
                    ? l10n.tafsirPrintedPage(page)
                    : l10n.tafsirPrintedPlace(volume, page),
              ),
          ].join(' · '),
          style: theme.typography.body.xs.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
      ),
    );
  }
}

class _PoemBlock extends StatelessWidget {
  const new(this.lines);

  final List<List<String>> lines;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final style = CommentaryStyleScope.of(context).prose;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondary.withAlpha(theme.isDark ? 40 : 55),
          borderRadius: theme.radii.sm,
          border: Border.all(color: colors.border.faded(0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Two hemistichs side by side need about 420 pixels to not wrap.
              final sideBySide = constraints.maxWidth >= 420;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in lines)
                    if (sideBySide && line.length == 2)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.lg,
                        children: [
                          for (final hemistich in line)
                            Expanded(
                              child: Text(
                                hemistich,
                                style: style,
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      )
                    else
                      for (final hemistich in line)
                        Text(
                          hemistich,
                          style: style,
                          textAlign: TextAlign.center,
                        ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Footnotes start closed: a page of commentary can carry a hundred.
class _Footnotes extends HookWidget {
  const new(this.notes);

  final List<TafsirParagraph> notes;

  @override
  Widget build(BuildContext context) {
    final open = useState(false);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NonSelectable(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Directionality(
              textDirection: context.isArabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: Semantics(
                expanded: open.value,
                child: FButton(
                  size: .sm,
                  variant: .ghost,
                  mainAxisSize: .min,
                  suffix: Icon(
                    open.value
                        ? FLucideIcons.chevronUp
                        : FLucideIcons.chevronDown,
                  ),
                  onPress: () => open.value = !open.value,
                  child: Text(l10n.tafsirFootnotes),
                ),
              ),
            ),
          ),
        ),
        if (open.value)
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _ParagraphText(note, small: true),
            ),
      ],
    );
  }
}
