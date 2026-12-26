import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:test/test.dart';

void main() {
  group('QuranTextParser', () {
    test('parses single ayah marker', () {
      final ranges = QuranTextParser.parseLine('QuranText[(2:152:152)]');
      expect(ranges, hasLength(1));
      expect(ranges.first.surah, 2);
      expect(ranges.first.startAyah, 152);
      expect(ranges.first.endAyah, 152);
    });

    test('parses multiple ranges in one marker', () {
      final ranges = QuranTextParser.parseLine(
        'QuranText[(2:1:3),(3:190:200)]',
      );
      expect(ranges, hasLength(2));
      expect(ranges.first.surah, 2);
      expect(ranges.last.surah, 3);
      expect(ranges.last.endAyah, 200);
    });

    test('splits mixed content into lines', () {
      final lines = QuranTextParser.parseContent(
        'QuranText[(2:152:152)]\nبعدها نص',
      );
      expect(lines, hasLength(2));
      expect(lines.first, isA<HisnQuranLine>());
      expect(lines.last, isA<HisnPlainLine>());
    });
  });

  group('QuranPresentationClassifier', () {
    test('classifies single ayah as HisnQuranSingleAyah', () {
      final presentation = QuranTextParser.classifyLine(
        'QuranText[(2:255:255)]',
      );
      expect(presentation, isA<HisnQuranSingleAyah>());
      expect(
        (presentation as HisnQuranSingleAyah).range.surah,
        2,
      );
    });

    test('classifies Muawwidhat as HisnQuranMushafPages', () {
      final presentation = QuranTextParser.classifyLine(
        'QuranText[(112:1:4),(113:1:5),(114:1:6)]',
      );
      expect(presentation, isA<HisnQuranMushafPages>());
      final pages = (presentation as HisnQuranMushafPages).pages;
      expect(pages, isNotEmpty);
    });

    test('classifies full surah range as HisnQuranMushafPages', () {
      final presentation = QuranTextParser.classifyLine(
        'QuranText[(32:1:30)]',
      );
      expect(presentation, isA<HisnQuranMushafPages>());
    });

    test('classifies partial surah as HisnQuranPassage', () {
      final presentation = QuranTextParser.classifyLine(
        'QuranText[(2:1:3)]',
      );
      expect(presentation, isA<HisnQuranPassage>());
    });

    test('HisnQuranLine stores classified presentation', () {
      final lines = QuranTextParser.parseContent(
        'QuranText[(112:1:4),(113:1:5),(114:1:6)]',
      );
      final line = lines.single as HisnQuranLine;
      expect(line.presentation, isA<HisnQuranMushafPages>());
    });
  });

  group('HisnClient integration', () {
    late HisnClient client;

    setUp(() async {
      client = await HisnClient.open();
    });

    tearDown(() {
      client.close();
    });

    test('use() opens and closes client automatically', () async {
      final count = await HisnClient.use((c) async => c.titles.all().length);
      expect(count, greaterThan(0));
    });

    test('use() closes client when callback throws', () async {
      HisnClient? captured;

      await expectLater(
        HisnClient.use((c) async {
          captured = c;
          throw StateError('boom');
        }),
        throwsA(isA<StateError>()),
      );

      expect(() => captured!.titles.all(), throwsA(anything));
    });

    test('loads expected row counts from lock expectations', () {
      final titles = client.titles
          .all()
          .where((title) => title.collection == 'hisn');
      final chapters = {for (final title in titles) title.id};
      final contents = client.contents
          .all()
          .where((item) => chapters.contains(item.titleId));
      final fakeHadiths = client.fakeHadith.all();

      expect(titles.length, 135);
      expect(contents.length, 335);
      expect(fakeHadiths.length, 20);
    });

    test('finds featured titles by name fragment', () {
      for (final fragment in HisnFeaturedTitles.fragments) {
        final matches = client.titles.byNameFragments([fragment]);
        expect(matches, isNotEmpty, reason: 'Missing title for $fragment');
      }
    });

    test('parses Quranic content with verse ranges', () {
      final quranic = client.contents
          .all()
          .where((item) => item.isQuranic)
          .toList();
      expect(quranic, isNotEmpty);

      final firstRange = quranic.first.quranRanges.first;
      expect(firstRange.surah, inInclusiveRange(1, 114));
      expect(firstRange.startAyah, greaterThan(0));
    });

    test('batch flags lookup matches single-id lookup', () {
      final single = client.commentary.flagsForContentId(15);
      final batch = client.commentary.flagsForContentIds({15, 16, 17});

      expect(single, isNotNull);
      final batchFlags = batch[15];
      expect(batchFlags, isNotNull);
      expect(batchFlags!.hasSharh, single!.hasSharh);
      expect(batchFlags.hasHadith, single.hasHadith);
      expect(batchFlags.hasBenefit, single.hasBenefit);
      expect(batch.length, lessThanOrEqualTo(3));
    });

    test('loads commentary for known content', () {
      final commentary = client.commentary.byContentId(15);
      expect(commentary, isNotNull);
      expect(commentary!.isNotEmpty, isTrue);
    });

    test('search finds morning adhkar titles', () {
      final (total, titles) = client.search.searchTitles(
        const HisnSearchQuery(
          value: 'الصباح',
          mode: HisnSearchMode.typical,
        ),
      );
      expect(total, greaterThan(0));
      expect(titles, isNotEmpty);
    });

    test('resolves plain text for Quranic content', () {
      final item = client.contents.all().firstWhere((c) => c.isQuranic);
      final plain = item.toPlainText(client.uthmani);
      expect(plain, isNotEmpty);
      expect(plain, isNot(contains('QuranText')));
    });

    test('filters by authenticity when enabled', () {
      final items = client.contents.byTitleId(29);
      final filtered = client.filterContents(
        items,
        const HisnFilterCriteria(
          filterByAuthenticity: true,
          activeAuthenticities: {HisnAuthenticity.sahih},
        ),
      );
      for (final item in filtered) {
        expect(item.hokm, HisnAuthenticity.sahih.dbValue);
      }
    });
  });

  group('collections beside Hisn', () {
    late HisnClient client;
    setUpAll(() async => client = await HisnClient.open());
    tearDownAll(() => client.close());

    test('keep their size, order and distinct ids', () {
      final counts = client.contents.countByTitleId();
      expect(
        [
          for (final title in client.titles.all())
            if (title.collection != 'hisn')
              (title.collection, title.id, counts[title.id]),
        ],
        [
          ('ibnUthaymeen', 1201, 17),
          ('quranDuas', 1001, 53),
          ('sunnahDuas', 1101, 96),
          ('ruqyah', 1303, 33),
          ('ruqyah', 1302, 72),
          ('ruqyah', 1301, 190),
        ],
      );
      final titles = client.titles.all();
      final ids = client.contents.all().map((item) => item.id).toList();
      expect(titles.map((title) => title.id).toSet(), hasLength(titles.length));
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids.where((id) => id <= 1000), hasLength(335));
    });

    test('say how often to recite only when the book does', () {
      expect(client.titles.byId(1201)!.recurrence, HisnRecurrence.daily);
      expect(client.titles.byId(1001)!.recurrence, isNull);
    });

    test('a shorter ruqyah repeats items of the long one, in order', () {
      final long = client.contents.byTitleId(1301).map((i) => i.id).toList();
      final short = client.contents.byTitleId(1303).map((i) => i.id).toList();
      expect(short, long.where(short.contains));
    });

    test('Quran duas show the words of the bundled Quran', () {
      // The last five are the author's own words, after an ayah.
      final items = client.contents.byTitleId(1001).take(48);
      for (final item in items) {
        // The database holds a place in the Quran, never its text.
        expect(item.rawContent, matches(r'^Quran(Text|Words)\[[\d:(),-]+\]$'));
        expect(item.source, startsWith('سورة '));
        final text = item.toPlainText(client.uthmani).trim();
        expect(text, startsWith('﴿ '));
        expect(text, endsWith(' ﴾'));
      }
      String shown(int number) =>
          client.contents.byId(1001000 + number)!.toPlainText(client.uthmani);
      final ayah = client.uthmani
          .getArabicText(surah: 2, startAyah: 127, endAyah: 127)
          .split(' ');
      expect(shown(2), '﴿ ${ayah.skip(7).join(' ')} ﴾');
      expect(shown(2), endsWith('ٱلۡعَلِيمُ ١٢٧ ﴾'));
      // Ends inside the ayah, so it carries no ayah number.
      expect(shown(47), endsWith('وَٱلۡمُؤۡمِنَٰتِۖ ﴾'));
      // Runs over two ayat, with the number of the first between them.
      expect(shown(16).split(' '), hasLength(19));
      expect(shown(16), contains('١٥٥'));
    });

    test('keep the published reference and grading, and add none', () {
      for (final item in client.contents.byTitleId(1101)) {
        expect(item.source, isNotEmpty);
        expect(item.hokm, isEmpty);
      }
      for (final item in client.contents.byTitleId(1301)) {
        expect(item.source, isNotEmpty);
        expect(item.authenticity, isNotNull);
      }
      final uthaymeen = client.contents.byTitleId(1201);
      expect(uthaymeen.where((item) => item.hasSource), hasLength(2));
      expect(uthaymeen.where((item) => item.hasHokm), isEmpty);
      expect(client.contents.byId(1101064)!.rawContent, endsWith('وَاغْفِرْ لِي'));
    });

    test('Quran passages of Hisn can be found by their words', () {
      final (_, items) = client.search.searchContents(
        const HisnSearchQuery(value: 'لا تأخذه سنة ولا نوم', limit: -1),
      );
      expect(items.map((item) => item.id), containsAll([88, 93, 1201001]));
      for (final item in client.contents.all().where((i) => i.isQuranic)) {
        expect(item.searchText.trim(), contains(' '), reason: '${item.id}');
      }
    });
  });

  test('a search folds both sides and reads wildcards as text', () async {
    final client = await HisnClient.openFromDirectory(
      'assets/database',
      searchKey: (text) => text.replaceAll('أ', 'ا'),
    );
    addTearDown(client.close);
    int hits(String value) =>
        client.search.searchContents(HisnSearchQuery(value: value)).$1;
    expect(hits('أعوذ'), greaterThan(0));
    expect(hits('اعوذ'), hits('أعوذ'));
    expect(hits('%'), 0);
    expect(hits('_'), 0);
    expect(hits(r'\'), 0);
  });
}
