import 'dart:io';

import 'package:crypto/crypto.dart';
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

  // Their publisher says the author left the other ayat without an explanation.
  const explained = {'ibnKathir': 6220, 'asSadi': 6122};

  for (final edition in all.where((edition) => edition.isBundled)) {
    test('${edition.id} explains every ayah its author did', () {
      final path = 'assets/database/quran/${edition.id}.db';
      final info = validateEditionPack(
        path,
        expectedId: edition.id,
        minimumAyat: explained[edition.id] ?? quranAyahCount,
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

  test('hosted books are the files the app expects', () async {
    for (final edition in all.where((e) => e.hostedVersion != null)) {
      final path = 'content/editions/${edition.id}-${edition.hostedVersion}.db';
      final bytes = File(path).readAsBytesSync();
      expect('${sha256.convert(bytes)}', edition.sha256, reason: path);
      expect(bytes, hasLength(edition.bytes));
      final pack = EditionPack.open(path);
      addTearDown(pack.close);
      expect(pack.version, edition.hostedVersion);
    }
  });

  test('the grammar of one ayah never shows on another', () {
    final edition = QuranEditions.byId('irab')!;
    final pack = EditionPack.open(
      'content/editions/irab-${edition.hostedVersion}.db',
    );
    addTearDown(pack.close);
    // The publisher's file repeats the text of 36:70 at 36:69.
    expect(pack.read(36, 69), isEmpty);
    final next = pack.read(36, 70).single;
    expect((next.firstAya, next.lastAya), (70, 70));
    expect(next.text, contains('(70)'));
  });

  test('a QuranEnc translation names who issued it, as its terms ask', () {
    for (final edition in all.where((e) => e.publisher == .quranEnc)) {
      for (final isArabic in [true, false]) {
        expect(
          edition.credit(isArabic: isArabic)?.trim(),
          isNotEmpty,
          reason: edition.id,
        );
      }
    }
  });

  test('a publisher note never shows as the words of the author', () {
    List<EditionPassage> read(String id, int sura, int aya) {
      final pack = EditionPack.open('assets/database/quran/$id.db');
      addTearDown(pack.close);
      return pack.read(sura, aya);
    }

    // Ibn Kathir explains 113:4 and 113:5 together.
    final last = read('ibnKathir', 113, 5).single;
    expect((last.firstAya, last.lastAya), (4, 5));
    expect(read('ibnKathir', 96, 13), isEmpty);
    expect(read('asSadi', 3, 70), isEmpty);
    expect(read('asSadi', 2, 103), isEmpty);

    final notice = RegExp('لم يفسر(ها)? *(ابن كثير|المفسر|الشيخ)');
    for (final id in ['ibnKathir', 'asSadi', 'baghawi', 'mukhtasar']) {
      final pack = EditionPack.open('assets/database/quran/$id.db');
      addTearDown(pack.close);
      for (var sura = 1; sura <= 114; sura++) {
        for (var aya = 1; aya <= 286; aya++) {
          for (final passage in pack.read(sura, aya)) {
            if (passage.text.length > 600) continue;
            expect(
              passage.text.replaceAll(RegExp('[\u064b-\u0652]'), ''),
              isNot(contains(notice)),
              reason: '$id $sura:$aya',
            );
          }
        }
      }
    }
  });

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
