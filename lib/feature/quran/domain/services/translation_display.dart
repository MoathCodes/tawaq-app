/// How a published translation is laid out, without changing what it says.
abstract final class TranslationDisplay {
  static final _lineBreak = RegExp(r'\s*<br\s*/?>\s*', caseSensitive: false);

  /// The text of an ayah as shown beside its own number.
  ///
  /// QuranEnc's files carry HTML line breaks and, in some editions, the number
  /// of [aya] before its text. Both are dropped here and kept in storage.
  static String text(String published, int aya) => _withBreaks(published)
      .replaceFirst(RegExp('^(?:\\(\\s*$aya\\s*\\)|$aya\\s*[.\\-])\\s*'), '')
      .trim();

  /// Footnotes as shown below the text.
  static String notes(String published) => _withBreaks(published);

  static String _withBreaks(String text) =>
      text.trim().replaceAll(_lineBreak, '\n');
}
