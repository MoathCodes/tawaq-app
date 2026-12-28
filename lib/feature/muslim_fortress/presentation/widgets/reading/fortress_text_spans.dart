import 'package:material_ui/material_ui.dart';
import 'package:tawaq/gen/fonts.gen.dart';

final _arabicLetter = RegExp('[\u0621-\u064A]');

/// Bundled texts are Arabic. The user's own text may not be.
TextDirection dhikrDirection(String text) => _arabicLetter.hasMatch(text)
    ? TextDirection.rtl
    : TextDirection.ltr;

/// Keeps supplied Quran quotations in their own Arabic font; source strings
/// stay untouched. The bundled Quran font owns the supplied ayah-number glyphs.
TextSpan fortressDhikrSpan(String text, TextStyle dhikrStyle) {
  // The dhikr font has no Latin letters.
  final style = dhikrStyle.copyWith(
    fontFamilyFallback: const [FontFamily.iBMPlexSansArabic],
  );
  final spans = <InlineSpan>[];
  var cursor = 0;
  for (final quote in RegExp(r'﴿([^﴾]+)﴾', dotAll: true).allMatches(text)) {
    if (quote.start > cursor)
      spans.add(TextSpan(text: text.substring(cursor, quote.start)));
    // The brackets are not drawn, so neither is the space inside them.
    final body = fortressQuranDisplayText(quote.group(1)!).trim();
    spans.add(
      TextSpan(
        text: body,
        semanticsLabel: quote.group(0),
        style: style.copyWith(
          fontFamily: FontFamily.uthmanicHafs,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
    cursor = quote.end;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return TextSpan(style: style, children: spans);
}

/// [text] without the empty lines and edge spaces its source has, for a card.
/// Only white space changes.
String fortressCardText(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
].join('\n');

String fortressQuranDisplayText(String source) =>
    source.replaceAll('﴿', '').replaceAll('﴾', '');
