import 'dart:isolate';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/tafsir_markup_parser.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';

part 'tafsir_provider.g.dart';

/// The commentary of [edition] on one ayah, ready to display.
///
/// Null when the edition has not been downloaded; empty when the book does not
/// comment on this ayah.
@riverpod
Future<List<TafsirDocument>?> tafsirForAyah(
  Ref ref,
  QuranEdition edition,
  int sura,
  int aya,
) async {
  final passages = await ref.watch(
    editionPassagesProvider(edition, sura, aya).future,
  );
  if (passages == null) return null;
  final length = passages.fold(0, (sum, passage) => sum + passage.text.length);
  return length < _backgroundLength
      ? _parse(passages)
      : Isolate.run(() => _parse(passages));
}

/// Text long enough that parsing it could drop a frame. Few ayat reach this.
const _backgroundLength = 20000;

List<TafsirDocument> _parse(List<EditionPassage> passages) => [
  for (final passage in passages)
    TafsirMarkupParser.parse(
      passage.text,
      firstAya: passage.firstAya,
      lastAya: passage.lastAya,
      volume: passage.volume,
      page: passage.page,
    ),
];
