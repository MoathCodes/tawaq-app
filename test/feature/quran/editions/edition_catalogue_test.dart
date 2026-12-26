import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/tafsir_markup_parser.dart';

String _plain(TafsirDocument document) => [
  for (final block in document.blocks)
    switch (block) {
      TafsirParagraph(:final runs) => runs.map((run) => run.text).join(),
      TafsirPoem(:final lines) => lines.expand((line) => line).join(' '),
    },
].join('\n');

void main() {
  final all = [...QuranEditions.tafsirs, ...QuranEditions.translations];

  test('ids are unique and every edition can be opened or downloaded', () {
    expect({for (final e in all) e.id}, hasLength(all.length));
    for (final edition in all) {
      expect(edition.isBundled || edition.canDownload, isTrue);
      expect(QuranEditions.byId(edition.id), same(edition));
      if (edition.hostedVersion != null) expect(edition.sha256, hasLength(64));
    }
  });

  test('the asset folder holds exactly the bundled editions', () {
    final files = {
      for (final entity in Directory('assets/database/quran').listSync())
        entity.uri.pathSegments.last,
    };
    expect(files, {
      for (final edition in all)
        if (edition.isBundled) '${edition.id}.db',
    });
  });

  for (final edition in all.where((edition) => edition.isBundled)) {
    test('${edition.id} explains all 6,236 ayat', () {
      final path = 'assets/database/quran/${edition.id}.db';
      final info = validateEditionPack(
        path,
        expectedId: edition.id,
        minimumAyat: quranAyahCount,
      );
      expect(info.version, isNotEmpty);
      expect(File(path).lengthSync(), edition.bytes);

      final pack = EditionPack.open(path);
      addTearDown(pack.close);
      for (final (sura, aya) in [(1, 1), (2, 255), (2, 282), (114, 6)]) {
        final passage = pack.read(sura, aya).first;
        expect(passage.firstAya, lessThanOrEqualTo(aya));
        expect(passage.lastAya, greaterThanOrEqualTo(aya));
        if (edition.kind == QuranEditionKind.tafsir) {
          final text = _plain(TafsirMarkupParser.parse(passage.text));
          expect(text, isNotEmpty);
          expect(text, isNot(contains(RegExp('[<>{}¬¥]'))));
        }
      }
    });
  }

  group('saved selections', () {
    const tafsir = TafsirEditionConverter();
    const translation = TranslationEditionConverter();

    test('keep pointing at the text the reader chose', () {
      for (final edition in QuranEditions.tafsirs) {
        expect(tafsir.fromJson(tafsir.toJson(edition)), edition);
      }
      for (final id in ['bengali', 'urdu', 'chinese', 'saheehInternational']) {
        expect(translation.fromJson(id).id, id);
      }
      // Older versions showed al-Baghawi's text under al-Tabari's name.
      expect(tafsir.fromJson('tabari').id, 'baghawi');
      expect(tafsir.fromJson('تفسير ابن كثير').id, 'ibnKathir');
      expect(translation.fromJson('Fateh Muhammad Jalandhari').id, 'urdu');
    });

    test('fall back to the default when unknown or of the other kind', () {
      expect(tafsir.fromJson('gone'), kDefaultTafsir);
      expect(tafsir.fromJson(null), kDefaultTafsir);
      expect(tafsir.fromJson('urdu'), kDefaultTafsir);
      expect(translation.fromJson('ibnKathir'), kDefaultTranslation);
    });
  });
}
