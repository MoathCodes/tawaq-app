/// What may be left out of shared ayat. The surah and the ayah numbers at the
/// foot of the card are no choice.
enum AyahShareInclude {
  /// The surah's name at the top, as the mushaf writes it.
  surahHeader,

  /// The basmalah before the first ayah of a surah.
  basmalah,

  /// The meaning, in the translation the reader chose.
  translation,

  /// The app's mark.
  appName,
}
