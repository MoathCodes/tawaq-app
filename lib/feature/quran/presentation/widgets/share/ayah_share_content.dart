import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/l10n/app_localizations.dart';

const _package = 'mushaf_reader';

/// What some ayat mean in one published translation.
class AyahShareTranslation {
  /// Creates it.
  const new({
    required this.texts,
    required this.credit,
    required this.label,
    required this.direction,
  });

  /// Each ayah in order, with the translator's footnotes, as published.
  final List<({String text, String? notes})> texts;

  /// The edition.
  final String credit;

  /// Stands before [credit].
  final String label;

  /// Reading direction of the edition.
  final TextDirection direction;
}

/// [ayat] as a share card: the mushaf's own glyphs, set as large as they fit.
///
/// [surahs] holds every surah that [ayat] come from. The surah and the ayah
/// numbers are always at the foot of the card. [basmalah] is drawn with its
/// glyphs and copied as its text.
ShareCardContent ayahShareContent({
  required List<Ayah> ayat,
  required Map<int, Surah> surahs,
  required ({String glyphs, String text}) basmalah,
  required AppLocalizations l10n,
  required bool showSurahName,
  required bool showBasmalah,
  required bool showAppName,
  AyahShareTranslation? translation,
}) => _content(
  ayat: ayat,
  surahs: surahs,
  basmalah: basmalah,
  l10n: l10n,
  showSurahName: showSurahName,
  showBasmalah: showBasmalah,
  showAppName: showAppName,
  translation: translation,
  first: 0,
  last: ayat.length - 1,
);

/// The ayat from [first] to [last] of [ayat].
ShareCardContent _content({
  required List<Ayah> ayat,
  required Map<int, Surah> surahs,
  required ({String glyphs, String text}) basmalah,
  required AppLocalizations l10n,
  required bool showSurahName,
  required bool showBasmalah,
  required bool showAppName,
  required AyahShareTranslation? translation,
  required int first,
  required int last,
}) {
  final passages = <List<Ayah>>[];
  for (final ayah in ayat.getRange(first, last + 1)) {
    if (passages.isEmpty ||
        passages.last.last.surahNumber != ayah.surahNumber) {
      passages.add([]);
    }
    passages.last.add(ayah);
  }
  // A set of several surahs names each above its ayat, on every card.
  final several = ayat.first.surahNumber != ayat.last.surahNumber;
  final arabic = l10n.localeName == 'ar';
  String reference(List<Ayah> passage) {
    final (first, last) = (passage.first, passage.last);
    final name = surahs[first.surahNumber]!.localizedName(arabic: arabic);
    return localizedDigits(
      l10n,
      first == last
          ? l10n.surahAyahInfo(name, first.numberInSurah)
          : l10n.shareAyahRange(name, first.numberInSurah, last.numberInSurah),
    );
  }

  ShareRun nameOf(List<Ayah> passage) => ShareRun(
    surahs[passage.first.surahNumber]!.glyph,
    family: MushafFonts.basmalahFamily,
    package: _package,
  );

  return ShareCardContent(
    name: passages.map(reference).join('\n'),
    title: showSurahName && !several ? nameOf(passages.single) : null,
    titleHeight: 1.6,
    appName: showAppName,
    parts: last - first + 1,
    part: (from, to) => _content(
      ayat: ayat,
      surahs: surahs,
      basmalah: basmalah,
      l10n: l10n,
      showSurahName: showSurahName,
      showBasmalah: showBasmalah,
      showAppName: showAppName,
      translation: translation,
      first: first + from,
      last: first + to,
    ),
    source: [
      for (final passage in passages)
        ShareSourceLine(reference(passage), tone: ShareSourceTone.strong),
      if (translation != null)
        ShareSourceLine(translation.credit, label: translation.label),
    ],
    blocks: [
      for (final passage in passages) ...[
        if (showSurahName && several)
          ShareBlock(
            id: 'surah-${passage.first.surahNumber}',
            runs: [nameOf(passage)],
            role: ShareTextRole.title,
            centered: true,
            lineHeight: 1.6,
          ),
        if (showBasmalah && opensWithBasmalah(passage.first))
          ShareBlock(
            id: 'basmalah-${passage.first.surahNumber}',
            runs: [
              ShareRun(
                basmalah.glyphs,
                family: MushafFonts.basmalahFamily,
                package: _package,
                scale: 0.82,
              ),
            ],
            role: ShareTextRole.hero,
            centered: true,
            lineHeight: 1.5,
            plain: basmalah.text,
          ),
        _passage(passage),
        if (translation != null)
          for (final index in [
            for (var i = first; i <= last; i++)
              if (ayat[i].surahNumber == passage.first.surahNumber) i,
          ]) ...[
            ShareBlock(
              id: 'translation-${ayat[index].ayahId}',
              runs: [
                ShareRun(
                  ayat.length == 1
                      ? translation.texts[index].text
                      : '${ayat[index].numberInSurah}. '
                            '${translation.texts[index].text}',
                ),
              ],
              // Numbered lines are easier to find when they begin at one edge.
              centered: ayat.length == 1 ? null : false,
              direction: translation.direction,
              lineHeight: 1.6,
            ),
            if (translation.texts[index].notes case final notes?)
              ShareBlock(
                id: 'notes-${ayat[index].ayahId}',
                runs: [ShareRun(notes)],
                role: ShareTextRole.source,
                direction: translation.direction,
                centered: ayat.length == 1 ? null : false,
                lineHeight: 1.6,
              ),
          ],
      ],
    ],
  );
}

/// Whether the mushaf has a basmalah line of its own before [ayah].
bool opensWithBasmalah(Ayah ayah) =>
    ayah.numberInSurah == 1 && ayah.surahNumber != 1 && ayah.surahNumber != 9;

ShareBlock _passage(List<Ayah> passage) {
  final runs = <ShareRun>[];
  final stops = <int>[];
  var end = 0;
  for (final ayah in passage) {
    final text = ayah.codeV4.replaceAll('\n', '');
    runs.add(
      ShareRun(text, family: MushafFonts.forPage(ayah.page), package: _package),
    );
    stops.add(end += text.length);
  }
  return ShareBlock(
    id: 'ayat-${passage.first.ayahId}',
    runs: runs,
    role: ShareTextRole.hero,
    centered: true,
    lineHeight: 1.72,
    stops: stops,
    plain: [
      for (final ayah in passage)
        if (ayah.textPlain?.trim() case final text? when text.isNotEmpty)
          passage.length == 1 ? text : '$text (${ayah.numberInSurah})',
    ].join(' '),
  );
}
