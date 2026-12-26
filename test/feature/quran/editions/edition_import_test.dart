import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/data/editions/quran_enc_csv.dart';
import 'package:tawaq/feature/quran/data/editions/quranpedia_dump.dart';
import 'package:tawaq/feature/quran/domain/services/translation_display.dart';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('edition import'));
  tearDown(() => temp.deleteSync(recursive: true));

  test('ayah numbers may count from the surah or the whole Quran', () {
    expect(quranpediaAyahRange('262', 2, 255), (255, 255));
    expect(quranpediaAyahRange('8,9,10', 2, 2), (1, 3));
    expect(quranpediaAyahRange('1,2,3,4', 1, 2), (1, 4));
    expect(quranpediaAyahRange('3-5', 112, 4), (4, 4));
    expect(quranpediaAyahRange('', 3, 7), (7, 7));
    // A range outside the surah is a data error, not information.
    expect(quranpediaAyahRange('4,900', 2, 4), (4, 4));
  });

  test('a Quranpedia book keeps one copy of a shared passage', () async {
    final dump = File(p.join(temp.path, 'book.json.gz'))
      ..writeAsBytesSync(
        gzip.encode(
          utf8.encode(
            jsonEncode({
              'license': {'version': '1'},
              'ayahs': [
                for (final aya in [1, 2, 3])
                  {
                    'surah': 112,
                    'ayah': aya,
                    'content': [
                      {
                        'text': 'نص } مشترك " [',
                        'part': '4',
                        'page': 77,
                        'ayahs': '1,2,3',
                      },
                      if (aya == 2)
                        {'text': 'زيادة', 'part': 'x', 'page': 0, 'ayahs': '2'},
                      {'text': ' ', 'ayahs': '1'},
                    ],
                  },
              ],
            }),
          ),
        ),
      );
    final path = p.join(temp.path, 'x.db');
    await convertQuranpediaDump(
      dumpPath: dump.path,
      packPath: path,
      id: 'x',
      version: '7',
    );
    expect(validateEditionPack(path, expectedId: 'x').version, '7');
    expect(
      () => validateEditionPack(path, expectedId: 'y'),
      throwsFormatException,
    );
    expect(
      () => validateEditionPack(path, expectedId: 'x', minimumAyat: 4),
      throwsFormatException,
    );
    final pack = EditionPack.open(path);
    addTearDown(pack.close);
    final passages = pack.read(112, 2);
    expect(passages.map((e) => e.text), ['نص } مشترك " [', 'زيادة']);
    expect((passages.first.firstAya, passages.first.lastAya), (1, 3));
    expect((passages.first.volume, passages.first.page), (4, 77));
    expect((passages.last.volume, passages.last.page), (null, null));
    expect(pack.read(112, 4), isEmpty);
  });

  test('a cut off Quranpedia book is refused', () async {
    final whole = gzip.encode(
      utf8.encode('{"ayahs": [{"surah": 1, "ayah": 1, "content": []}, '),
    );
    final dump = File(p.join(temp.path, 'cut.gz'))..writeAsBytesSync(whole);
    await expectLater(
      convertQuranpediaDump(
        dumpPath: dump.path,
        packPath: p.join(temp.path, 'cut.db'),
        id: 'x',
        version: '1',
      ),
      throwsFormatException,
    );
  });

  test('QuranEnc text and footnotes are stored exactly as published', () {
    final csv = File(p.join(temp.path, 'a.csv'))
      ..writeAsStringSync(
        '\uFEFF"Translation Info:\n# (v1.0)",,,,\r\n'
        'id,sura,aya,translation,footnotes\r\n'
        '1,1,1,"1. In the ""name"", of Allah,\nthe Merciful","[1] A note"\r\n'
        '2,1,2,<br />Praise,\r\n',
      );
    final path = p.join(temp.path, 'en.db');
    convertQuranEncCsv(
      csvPath: csv.path,
      packPath: path,
      id: 'en',
      version: '1.0',
    );
    final pack = EditionPack.open(path);
    addTearDown(pack.close);
    final first = pack.read(1, 1).single;
    expect(first.text, '1. In the "name", of Allah,\nthe Merciful');
    expect(first.notes, '[1] A note');
    expect(pack.read(1, 2).single.notes, isNull);
  });

  test('display drops only this ayah’s own number and HTML breaks', () {
    expect(TranslationDisplay.text('12. Text', 12), 'Text');
    expect(TranslationDisplay.text('(12) Text', 12), 'Text');
    expect(TranslationDisplay.text('12 months', 12), '12 months');
    expect(TranslationDisplay.text('12. Text', 13), '12. Text');
    expect(TranslationDisplay.text('A<br />B', 1), 'A\nB');
  });
}
