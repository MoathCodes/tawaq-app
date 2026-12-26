import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/services/translation_display.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';

part 'translation_provider.g.dart';

/// One ayah in another language.
@immutable
class AyahTranslation {
  /// Creates a translated ayah.
  const new({required this.text, this.notes});

  final String text;

  /// The translator's footnotes, which the text refers to by number.
  final String? notes;
}

/// The translation of one ayah.
///
/// Null when the edition has not been downloaded.
@riverpod
Future<AyahTranslation?> ayahTranslation(
  Ref ref,
  QuranEdition edition,
  int sura,
  int aya,
) async {
  final passages = await ref.watch(
    editionPassagesProvider(edition, sura, aya).future,
  );
  final passage = passages?.firstOrNull;
  if (passage == null) return null;
  final notes = passage.notes;
  return AyahTranslation(
    text: TranslationDisplay.text(passage.text, aya),
    notes: notes == null ? null : TranslationDisplay.notes(notes),
  );
}
