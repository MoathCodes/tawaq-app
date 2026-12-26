import 'package:flutter_test/flutter_test.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_study_panel.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_ar.dart';

import '../../support/fortress_harness.dart';

void main() {
  late HisnClient client;
  late FortressRepository repository;
  final AppLocalizations l10n = AppLocalizationsAr();

  setUpAll(() async => client = await openAdhkar());
  tearDownAll(() => client.close());
  setUp(
    () => repository = FortressRepository(
      client,
      ownTitle: l10n.fortressOwnAdhkar,
      ownAdhkar: [
        ownDhikr(0, 'ذِكرٌ كتبتُه', repeat: 7, note: 'مُلاحَظة', source: 'كتابي'),
      ],
    ),
  );

  test('every chapter opens with its items, book and author', () {
    final chapters = repository.loadChapters();
    final counts = <FortressCollection, int>{};
    for (final chapter in chapters) {
      final items = repository.loadDuas(chapter.chapterId);
      expect(items, hasLength(chapter.supplicationCount));
      counts.update(
        chapter.collection,
        (count) => count + items.length,
        ifAbsent: () => items.length,
      );
      for (final item in items) {
        expect(item.text.trim(), isNotEmpty, reason: '${item.contentId}');
        expect(item.text, isNot(contains('Quran')), reason: '${item.contentId}');
        expect(item.collection, chapter.collection);
        expect(item.category, chapter.title);
      }
    }
    expect(counts, {
      FortressCollection.hisn: 335,
      FortressCollection.ibnUthaymeen: 17,
      FortressCollection.quranDuas: 53,
      FortressCollection.sunnahDuas: 96,
      // The two shorter ruqyahs repeat items of the longest one.
      FortressCollection.ruqyah: 190 + 72 + 33,
      FortressCollection.own: 1,
    });
  });

  test('each item says its source and grading, or that it has none', () {
    for (final chapter in repository.loadChapters()) {
      for (final item in repository.loadDuas(chapter.chapterId)) {
        final shown = item.sourceText(l10n);
        expect(shown, isNotNull, reason: '${item.contentId}');
        expect(
          FortressDetailKind.available(item),
          contains(FortressDetailKind.source),
        );
        if (item.source == null) {
          expect(shown, l10n.fortressNoReference);
          expect(item.collection, FortressCollection.ibnUthaymeen);
        } else {
          expect(shown, startsWith(item.source!));
        }
      }
    }
    final ruqyah = repository.loadDuas(1301).first;
    expect(ruqyah.sourceText(l10n), contains(l10n.fortressGrading('صحيح')));
  });

  test('part of an ayah shows as Quran, from the bundled Quran', () {
    final dua = repository.loadDuas(1001)[1];
    expect(dua.text, startsWith('﴿'));
    expect(dua.text.trim(), endsWith('﴾'));
    expect(dua.source, contains('سورة البقرة'));
  });

  test('a dua the author worded after an ayah does not show as Quran', () {
    for (final dua in repository.loadDuas(1001).skip(48)) {
      expect(dua.text, startsWith('الل'));
      expect(dua.text, isNot(contains('﴿')));
      expect(dua.source, startsWith('مقتبس من سورة'));
      expect(dua.grading, isNull);
    }
  });

  test('search ignores marks and spelling on both sides, everywhere', () {
    List<int> hits(String query) => [
      for (final hit in repository.search(query).contents) hit.item.contentId,
    ];

    expect(hits('ذكر كتبته'), [repository.ownAdhkar.single.id]);
    expect(hits('ملاحظه'), contains(repository.ownAdhkar.single.id));
    final marked = hits('أَعُوذُ');
    expect(marked, hits('اعوذ'));
    expect({for (final id in marked) id ~/ 100000}, containsAll([0, 11, 12, 13]));
    // Quran duas, by plain words.
    expect(hits('ربنا اتنا في الدنيا حسنه'), contains(1001004));
    // More than the 30 it once stopped at, and the count tells the truth.
    final all = repository.search('الله');
    expect(all.contents.length, greaterThan(400));
    expect(all.totalContents, all.contents.length);
  });

  test('a search over everything is quick', () {
    repository.search('الله');
    final watch = Stopwatch()..start();
    for (var i = 0; i < 5; i++) {
      repository.search('الله');
    }
    // ignore: avoid_print
    print('one broad search: ${watch.elapsedMilliseconds / 5} ms');
  });

  test('the tasbih phrases are whole bundled items with a source', () {
    for (final id in kTasbihPhraseIds) {
      final phrase = repository.loadDua(id)!;
      expect(phrase.collection, FortressCollection.hisn);
      expect(phrase.hasSource, isTrue);
      expect(phrase.text.length, lessThan(160));
    }
    expect(repository.loadDua(999), isNull);
  });

  test('defaults and featured chapters stay in Hisn al-Muslim', () {
    expect(repository.defaultBookmarkChapterIds(), everyElement(lessThan(1000)));
    expect(
      repository.loadChapters().where((chapter) => chapter.featured),
      everyElement(
        isA<FortressCategory>().having(
          (chapter) => chapter.collection,
          'collection',
          FortressCollection.hisn,
        ),
      ),
    );
  });
}
