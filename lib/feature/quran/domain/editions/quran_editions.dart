import 'package:json_annotation/json_annotation.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_enc_catalogue.dart';
import 'package:tawaq/feature/quran/domain/editions/tafsir_catalogue.dart';
import 'package:tawaq/feature/quran/domain/editions/translation_catalogue.dart';

export 'package:tawaq/feature/quran/domain/editions/tafsir_catalogue.dart'
    show kDefaultTafsir;
export 'package:tawaq/feature/quran/domain/editions/translation_catalogue.dart'
    show kDefaultTranslation;

/// Everything Tawaq can show beside the Quran text, and how it is looked up.
abstract final class QuranEditions {
  static const List<QuranEdition> tafsirs = tafsirCatalogue;

  static const List<QuranEdition> translations = [
    ...bundledTranslations,
    ...quranEncCatalogue,
  ];

  static final _byId = {
    for (final edition in tafsirs) edition.id: edition,
    for (final edition in translations) edition.id: edition,
  };

  /// The edition called [id], or null when this version does not know it.
  static QuranEdition? byId(String id) => _byId[id];

  /// The default edition of [kind].
  static QuranEdition defaultOf(QuranEditionKind kind) => switch (kind) {
    .tafsir => kDefaultTafsir,
    .translation => kDefaultTranslation,
  };
}

/// Names early versions saved, which are not ids.
const _legacyNames = {
  // Early versions shipped al-Baghawi's text under al-Tabari's name.
  'tabari': 'baghawi',
  'تفسير الطبري': 'baghawi',
  'Tafsir Al-Tabari': 'baghawi',
  'DEPAGIS': 'indonesian',
  'Fateh Muhammad Jalandhari': 'urdu',
};

QuranEdition _fromPersisted(Object? json, QuranEditionKind kind) {
  final fallback = QuranEditions.defaultOf(kind);
  if (json is! String) return fallback;
  final id = _legacyNames[json] ?? json;
  final exact = QuranEditions.byId(id);
  if (exact != null) return exact.kind == kind ? exact : fallback;
  final editions = kind == .tafsir
      ? QuranEditions.tafsirs
      : bundledTranslations;
  for (final edition in editions) {
    if (edition.arabicName == json || edition.englishName == json) {
      return edition;
    }
  }
  return fallback;
}

/// Saves the selected tafsir as its id.
class TafsirEditionConverter implements JsonConverter<QuranEdition, Object?> {
  /// Creates the converter.
  const new();

  @override
  QuranEdition fromJson(Object? json) => _fromPersisted(json, .tafsir);

  @override
  String toJson(QuranEdition object) => object.id;
}

/// Saves the selected translation as its id.
class TranslationEditionConverter
    implements JsonConverter<QuranEdition, Object?> {
  /// Creates the converter.
  const new();

  @override
  QuranEdition fromJson(Object? json) => _fromPersisted(json, .translation);

  @override
  String toJson(QuranEdition object) => object.id;
}
