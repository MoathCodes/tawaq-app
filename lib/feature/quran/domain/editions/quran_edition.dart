import 'package:flutter/foundation.dart';

/// What a Quran text edition contains.
enum QuranEditionKind {
  /// Commentary on the ayat.
  tafsir,

  /// The meaning of the ayat in another language.
  translation,
}

/// Who publishes the digital text, which also decides how it is fetched.
enum EditionPublisher {
  /// King Fahd Glorious Quran Printing Complex.
  kingFahdComplex('https://qurancomplex.gov.sa'),

  /// Tafsir Center for Quranic Studies, CC BY 4.0.
  tafsirCenter('https://tafsir.net'),

  /// Quranpedia, which publishes one file per classical book.
  quranpedia('https://quranpedia.net'),

  /// QuranEnc, which publishes and versions translations.
  quranEnc('https://quranenc.com'),

  /// Tanzil, for translations QuranEnc does not carry.
  tanzil('https://tanzil.net/trans/');

  const new(this.url);

  /// The publisher's site, which every licence asks us to link.
  final String url;
}

/// Groups the tafsir list the way a student of tafsir looks for a book.
enum TafsirCategory {
  /// Short modern explanations.
  brief,

  /// Tafsir through narrations from the Prophet ﷺ, Companions and Tabi'in.
  narrated,

  /// Longer works that also discuss rulings, language and opinions.
  comprehensive,

  /// Meanings of rare words, grammar and occasions of revelation.
  sciences,
}

/// A tafsir or translation the app can show, installed or not.
@immutable
class QuranEdition {
  /// Creates an edition description.
  const new({
    required this.id,
    required this.kind,
    required this.publisher,
    required this.arabicName,
    required this.englishName,
    required this.languageCode,
    required this.bytes,
    this.isBundled = false,
    this.category,
    this.arabicLanguage = 'العربية',
    this.englishLanguage = 'Arabic',
    this.arabicAuthor,
    this.englishAuthor,
    this.arabicCredit,
    this.englishCredit,
    this.authorDeathHijri,
    this.isRtl = true,
    this.sourceKey,
    this.hostedVersion,
    this.sha256,
  });

  /// Stable id: the persisted selection and the file name.
  final String id;

  final QuranEditionKind kind;
  final EditionPublisher publisher;

  /// Shipped inside the app, so it always works offline.
  final bool isBundled;

  final TafsirCategory? category;

  /// Name of the book or of the translator.
  final String arabicName;
  final String englishName;

  final String arabicLanguage;
  final String englishLanguage;
  final String? arabicAuthor;
  final String? englishAuthor;

  /// Who translated and issued the text, in its publisher's own words.
  final String? arabicCredit;
  final String? englishCredit;

  /// Hijri year in which a classical author died.
  final int? authorDeathHijri;

  /// Code of the text's own language.
  final String languageCode;
  final bool isRtl;

  /// Approximate download size, or the bundled size.
  final int bytes;

  /// The publisher's own key for this text; null when it cannot be updated.
  final String? sourceKey;

  /// Version and digest of a pack Tawaq hosts, because the publisher offers
  /// the book only inside a database of several gigabytes.
  final String? hostedVersion;
  final String? sha256;

  /// Whether the app can fetch this edition or a newer version of it.
  bool get canDownload => sourceKey != null || hostedVersion != null;

  /// Name in the interface language.
  String label({required bool isArabic}) => isArabic ? arabicName : englishName;

  /// Language name in the interface language.
  String language({required bool isArabic}) =>
      isArabic ? arabicLanguage : englishLanguage;

  /// Credit in the interface language.
  String? credit({required bool isArabic}) =>
      isArabic ? arabicCredit : englishCredit;

  /// Author in the interface language.
  String? author({required bool isArabic}) =>
      isArabic ? arabicAuthor : englishAuthor;

  @override
  bool operator ==(Object other) => other is QuranEdition && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
