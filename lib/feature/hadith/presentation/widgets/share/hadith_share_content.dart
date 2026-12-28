import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_share_include.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// [hadith] as a share card.
///
/// Its book, its ruling, who ruled on it and who narrated it are on every card
/// and cannot be left out.
ShareCardContent hadithShareContent({
  required DetailedHadith hadith,
  required Set<HadithShareInclude> includes,
  required AppLocalizations l10n,
  Sharh? sharh,
  UsulHadith? usul,
}) {
  final blocks = <ShareBlock>[
    ShareBlock(
      id: 'hadith',
      runs: [ShareRun(hadith.hadith)],
      role: ShareTextRole.hero,
      family: FontFamily.uthmanTN,
      lineHeight: 1.72,
    ),
  ];
  void add(String id, String text, {String heading = ''}) {
    if (!hasSourceValue(text)) return;
    blocks.add(
      ShareBlock(id: id, runs: [ShareRun(text.trim())], heading: heading),
    );
  }

  if (includes.contains(HadithShareInclude.takhrij)) {
    add('takhrij', hadith.takhrij ?? '', heading: l10n.hadithTakhrij);
  }
  if (sharh != null) {
    _addSharh(add, sharh, hadith, l10n);
  }
  if (usul != null) {
    for (final (index, source) in usul.sources.indexed) {
      final document = source.chainContent;
      final chain = document == null
          ? source.chain
          : documentParagraphs(document).map(_paragraphText).join('\n');
      add(
        'usul-$index',
        chain.replaceFirst(_loneColon, ''),
        heading: source.source,
      );
    }
  }

  return ShareCardContent(
    name: l10n.hadithShare,
    blocks: blocks,
    source: hadithShareSource(hadith, l10n),
    appName: includes.contains(HadithShareInclude.appName),
  );
}

/// The lines that say where [hadith] is from and how sound it is.
List<ShareSourceLine> hadithShareSource(
  DetailedHadith hadith,
  AppLocalizations l10n,
) => [
  if (hasSourceValue(hadith.book))
    ShareSourceLine(
      hasSourceValue(hadith.numberOrPage)
          ? l10n.hadithSourceCitation(hadith.book, hadith.numberOrPage)
          : hadith.book,
      tone: ShareSourceTone.strong,
    ),
  for (final ruling in hadith.rulings)
    ShareSourceLine(
      ruling.text,
      tone: switch (ruling.tone) {
        VerdictTone.positive => ShareSourceTone.positive,
        VerdictTone.negative => ShareSourceTone.negative,
        VerdictTone.unmarked => ShareSourceTone.unmarked,
      },
    ),
  if (hasSourceValue(hadith.mohdith))
    ShareSourceLine(
      hadith.mohdith,
      label: l10n.hadithFieldLabel(l10n.hadithMuhaddith),
    ),
  if (hasSourceValue(hadith.rawi))
    ShareSourceLine(
      hadith.rawi,
      label: l10n.hadithFieldLabel(l10n.hadithNarrator),
    ),
];

/// A first line with only a colon ends the source's name, which the heading
/// already has.
final _loneColon = RegExp(r'^[\s\u200e\u200f]*:[\s\u200e\u200f]*(\n|$)');

String _paragraphText(DocumentParagraph paragraph) =>
    paragraph.tokens.map((token) => token.text).join();

void _addSharh(
  void Function(String id, String text, {String heading}) add,
  Sharh sharh,
  DetailedHadith hadith,
  AppLocalizations l10n,
) {
  // An explanation written for another narration says which one.
  void record(String id, String heading, DetailedHadith other) => add(
    id,
    [
      for (final line in hadithShareSource(other, l10n))
        [?line.label, line.text].join(' '),
    ].join('\n'),
    heading: heading,
  );
  if (!hadith.hasSameContentAs(sharh.hadith)) {
    record('sharh-header', l10n.hadithExplanationHeader, sharh.hadith);
  }
  final embedded = sharh.embeddedHadith;
  if (embedded != null &&
      !sharh.hadith.hasSameContentAs(embedded) &&
      !hadith.hasSameContentAs(embedded)) {
    record('sharh-embedded', l10n.hadithExplanationCitation, embedded);
  }
  final document = sharh.document;
  if (document == null) {
    add('sharh', sharh.sharhText ?? '', heading: l10n.hadithSharh);
    return;
  }
  for (final (index, paragraph) in documentParagraphs(
    document,
    commentaryOnly: true,
  ).indexed) {
    add(
      'sharh-$index',
      _paragraphText(paragraph),
      heading: index == 0 ? l10n.hadithSharh : '',
    );
  }
}
