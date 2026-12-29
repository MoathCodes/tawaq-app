import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_topics.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/screens/muslim_fortress_screen.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_favorite_toggle.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_home.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_library.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/search/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_dua_insights.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_study_panel.dart';

import '../../support/fortress_harness.dart';

/// The chapter the harness recommends, with three short adhkar.
const _chapter = 28;

void main() {
  late HisnClient client;
  setUpAll(() async => client = await openAdhkar());
  tearDownAll(() => client.close());

  final counter = find.byKey(const ValueKey('fortress-counter'));
  final back = find.byKey(const ValueKey('fortress-chapter-back'));
  final field = find.byType(TextField);
  final page = find
      .descendant(
        of: find.byKey(const PageStorageKey('fortress-home')),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(field, query);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  test('every chapter of Hisn al-Muslim is on exactly one shelf', () {
    final chapters = [
      for (final title in client.titles.all())
        FortressCategory(
          chapterId: title.id,
          title: title.name,
          recurrence: HisnRecurrence.daily,
          supplicationCount: 1,
        ),
    ];
    expect(chapters, hasLength(greaterThan(130)));
    expect([
      for (final chapter in chapters)
        if (FortressTopic.of(chapter) == null) chapter.title,
    ], isEmpty);
    expect(
      chapters.map(FortressTopic.of).toSet(),
      FortressTopic.values.toSet(),
    );
  });

  for (final language in ['en', 'ar']) {
    testWidgets('a chapter opens from its shelf and goes back ($language)', (
      tester,
    ) async {
      final morning = client.titles.all().firstWhere(
        (title) => title.name.contains(HisnFeaturedTitles.morning),
      );
      final app = await FortressHarness.pump(
        tester,
        client: client,
        language: language,
        settings: FortressScreenState(
          favoriteChapterIds: [_chapter, morning.id],
          defaultBookmarksSeeded: true,
        ),
      );
      // The morning is at the top of the page, so Bookmarks leaves it out.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('fortress-shelf-favorites')),
          matching: find.byType(FortressFavoriteToggle),
        ),
        findsOneWidget,
      );
      final screen = tester.getRect(find.byType(FortressHome));
      final shelf = tester.getCenter(find.text(app.l10n.fortressFavorites));
      expect(shelf.dx > screen.center.dx, language == 'ar');

      // Far down the page, so the way back has a place to return to.
      await tester.scrollUntilVisible(
        find.text(FortressTopic.anyTime.label(app.l10n)),
        300,
        scrollable: page,
      );
      // The heading is the first text, the first chapter the second.
      final row = find
          .descendant(
            of: find.byKey(
              ValueKey('fortress-shelf-${FortressTopic.anyTime.name}'),
            ),
            matching: find.byType(Text),
          )
          .at(1);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(row);
      for (final close in [
        () => tester.tap(back),
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      ]) {
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(FortressCategoryDetailHeader), findsOneWidget);
        expect(field, findsNothing);
        await close();
        await tester.pumpAndSettle();
        expect(find.byType(FortressHome), findsOneWidget);
        expect(tester.getTopLeft(row), before);
      }
      expect(app.path, kFortressPath);
    });
  }

  testWidgets('reading goes on where it stopped, and the day remembers', (
    tester,
  ) async {
    final app = await FortressHarness.pump(tester, client: client);
    final l10n = app.l10n;
    final duas = app.container
        .read(fortressRepositoryProvider)
        .requireValue
        .loadDuas(_chapter);
    final start = find.byKey(const ValueKey('fortress-now'));
    Finder label(String text) =>
        find.descendant(of: start, matching: find.text(text));
    ChapterProgress? progress() =>
        app.container.read(chapterProgressProvider(_chapter));

    expect(label(l10n.fortressStartReading), findsOneWidget);
    await press(tester, start);
    expect(find.byType(FortressFocusReadingView), findsOneWidget);
    expect(app.container.read(focusModeProvider), isTrue);
    for (var i = 0; i < duas.first.targetCount; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pumpAndSettle();
    expect(progress()!.finished, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(FortressHome), findsOneWidget);
    expect(app.container.read(focusModeProvider), isFalse);
    expect(label(l10n.fortressContinueReading), findsOneWidget);
    expect(find.text('1 / ${duas.length}'), findsOneWidget);

    await press(tester, start);
    expect(progress()!.index, 1);
    for (final dua in duas.skip(1)) {
      for (var i = 0; i < dua.targetCount; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump(const Duration(milliseconds: 900));
      }
      await tester.pumpAndSettle();
    }
    expect(progress()!.done, isTrue);
    expect(counter, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(label(l10n.fortressReadAgain), findsOneWidget);

    // Reading it again keeps the tick.
    await press(tester, start);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(progress()!.done, isTrue);
  });

  for (final finish in [false, true]) {
    testWidgets('Escape steps back from reading to the chapter to the home, '
        '${finish ? 'finished' : 'halfway'}', (tester) async {
      final app = await FortressHarness.pump(tester, client: client);
      final duas = app.container
          .read(fortressRepositoryProvider)
          .requireValue
          .loadDuas(_chapter);
      final row = find.descendant(
        of: find.byType(FortressLibrary),
        matching: find.text(duas.first.category),
      );
      await tester.scrollUntilVisible(row, 300, scrollable: page);
      await press(tester, row);
      await press(tester, find.text(app.l10n.fortressStartReading));
      expect(find.byType(FortressFocusReadingView), findsOneWidget);
      if (finish) {
        for (final dua in duas) {
          for (var i = 0; i < dua.targetCount; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
            await tester.pump(const Duration(milliseconds: 900));
          }
          await tester.pumpAndSettle();
        }
        expect(counter, findsNothing);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FortressCategoryDetailHeader), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FortressHome), findsOneWidget);
    });
  }

  testWidgets('one view shows at a time, and the home is not built again', (
    tester,
  ) async {
    await FortressHarness.pump(tester, client: client);
    final surface = find.byType(FortressFocusReadingSurface);
    final home = find.byType(FortressHome);
    final built = tester.element(home);

    await tester.tap(find.byKey(const ValueKey('fortress-now')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(home, findsNothing);
    expect(surface, findsOneWidget);
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(surface, findsNothing);
    expect(tester.element(home), same(built));
    await tester.pumpAndSettle();
  });

  testWidgets('surah banners suit the sky in the light theme', (tester) async {
    final app = await FortressHarness.pump(tester, client: client);
    // The evening adhkar have three surahs in a row.
    final repository = app.container
        .read(fortressRepositoryProvider)
        .requireValue;
    final evening = repository.loadChapters().firstWhere(
      (chapter) => chapter.title.contains(HisnFeaturedTitles.evening),
    );
    app.container.read(fortressScreenControllerProvider.notifier)
      ..openChapter(evening.chapterId)
      ..startFocusReading(
        initialIndex: repository
            .loadDuas(evening.chapterId)
            .indexWhere(
              (dua) => dua.lines.any(
                (line) =>
                    line is HisnQuranLine &&
                    line.presentation is HisnQuranMushafPages,
              ),
            ),
      );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      tester.widget<MushafPageRange>(find.byType(MushafPageRange).first).isDark,
      isTrue,
    );
  });

  testWidgets('undo is kept, from the first count and from the last', (
    tester,
  ) async {
    final app = await FortressHarness.pump(tester, client: client);
    final duas = app.container
        .read(fortressRepositoryProvider)
        .requireValue
        .loadDuas(_chapter);
    ChapterProgress? progress() =>
        app.container.read(chapterProgressProvider(_chapter));
    Future<void> count() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
    }

    await press(tester, find.byKey(const ValueKey('fortress-now')));
    await count();
    expect(progress(), isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(progress(), isNull);

    for (final dua in duas) {
      for (var i = 0; i < dua.targetCount; i++) {
        await count();
      }
    }
    expect(progress()!.done, isTrue);
    await press(tester, find.text(app.l10n.fortressUndoCount));
    expect(progress()!.done, isFalse);
    expect(progress()!.finished, duas.length - 1);
    await count();
    expect(progress()!.done, isTrue);

    // Another reading starts over and leaves the first one done.
    await press(tester, find.text(app.l10n.fortressReadAgain));
    await count();
    expect(progress()!.done, isTrue);
  });

  testWidgets('a new day starts the open chapter over', (tester) async {
    final date = ValueNotifier(DateTime.utc(2026, 3));
    addTearDown(date.dispose);
    final id = client.contents.byTitleId(_chapter).first.id;
    final app = await FortressHarness.pump(
      tester,
      client: client,
      date: date,
      adhkarDay: AdhkarDay(
        day: '2026-03-01',
        chapters: {
          _chapter: ChapterCounts(open: id, counted: {id: 1}),
        },
      ),
    );
    await press(tester, find.byKey(const ValueKey('fortress-now')));
    FortressFocusReadingSurface reader() =>
        tester.widget(find.byType(FortressFocusReadingSurface));
    expect(reader().progress, isNotNull);

    date.value = DateTime.utc(2026, 3, 2);
    await tester.pumpAndSettle();
    expect(reader().progress, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    ChapterProgress? progress() =>
        app.container.read(chapterProgressProvider(_chapter));
    expect(progress()!.finished, 1);

    // Someone counting at midnight keeps their place, but not for the new day.
    final key = reader().key;
    date.value = DateTime.utc(2026, 3, 3);
    await tester.pumpAndSettle();
    expect(reader().key, key);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(progress(), isNull);
  });

  testWidgets('yesterday\'s reading does not count today', (tester) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      adhkarDay: const AdhkarDay(
        day: '2026-02-28',
        chapters: {
          _chapter: ChapterCounts(counted: {1: 1}, done: true),
        },
      ),
    );
    expect(app.container.read(chapterProgressProvider(_chapter)), isNull);
    expect(find.text(app.l10n.fortressStartReading), findsOneWidget);
  });

  test('counts stay with their dhikr when the chapter changes', () {
    const counts = ChapterCounts(open: 7, counted: {7: 2, 8: 1});
    ({int id, int target}) dhikr(int id, int target) =>
        (id: id, target: target);

    expect(
      counts.among([dhikr(7, 3), dhikr(8, 1), dhikr(9, 1)]),
      const ChapterProgress(remaining: [1, 0, 1]),
    );
    // Moved.
    expect(
      counts.among([dhikr(9, 1), dhikr(8, 1), dhikr(7, 3)]),
      const ChapterProgress(index: 2, remaining: [1, 0, 1]),
    );
    // Fewer repetitions, and the open one deleted.
    expect(counts.among([dhikr(7, 1)])!.remaining, [0]);
    expect(counts.among([dhikr(8, 1), dhikr(9, 1)])!.index, 1);
    expect(counts.among([dhikr(9, 1)]), isNull);
    // One added after the end.
    const done = ChapterCounts(counted: {7: 3}, done: true);
    expect(done.among([dhikr(7, 3)])!.done, isTrue);
    expect(done.among([dhikr(7, 3), dhikr(9, 1)])!.isUnderWay, isTrue);
  });

  testWidgets('search keeps typing in view and stays for the way back', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      language: 'ar',
      size: const Size(800, 600),
    );
    await search(tester, 'الحمد');
    expect(find.byType(FortressSearchResultsPane), findsOneWidget);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);

    final chapter = app.container
        .read(fortressRepositoryProvider)
        .requireValue
        .loadChapters()[3];
    await search(tester, chapter.title);
    await tester.tap(
      find
          .descendant(
            of: find.byType(FortressSearchResultsPane),
            matching: find.text(chapter.title),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(FortressCategoryDetailHeader), findsOneWidget);
    // The search field had the keyboard; the page answers its keys now.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(FortressSearchResultsPane), findsOneWidget);

    await search(tester, '');
    expect(find.byType(FortressSearchResultsPane), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the search key leaves a chapter for the search field', (
    tester,
  ) async {
    final app = await FortressHarness.pump(tester, client: client);
    app.container
        .read(fortressScreenControllerProvider.notifier)
        .openChapter(_chapter);
    await tester.pumpAndSettle();
    expect(AppSearchFocusRegistry.instance.focus(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(FortressHome), findsOneWidget);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
  });

  testWidgets('the details cover the chapter and close outside', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      language: 'ar',
    );
    app.container
        .read(fortressScreenControllerProvider.notifier)
        .openChapter(_chapter);
    await tester.pumpAndSettle();
    showFortressStudySheet(
      tester.element(find.byType(FortressCategoryDetailView)),
      app.container
          .read(fortressRepositoryProvider)
          .requireValue
          .loadDuas(_chapter)
          .first,
    );
    await tester.pumpAndSettle();
    final screen = tester.getRect(find.byType(MuslimFortressScreen));
    final sheet = tester.getRect(find.byType(FortressStudyPanel));
    expect(sheet.topLeft, screen.topLeft);
    expect(sheet.bottom, screen.bottom);
    await tester.tapAt(screen.centerRight - const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(find.byType(FortressStudyPanel), findsNothing);
    expect(find.byType(FortressCategoryDetailHeader), findsOneWidget);
  });
}
