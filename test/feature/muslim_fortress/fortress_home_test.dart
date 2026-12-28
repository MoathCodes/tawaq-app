import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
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
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_home.dart';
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
    expect(
      [
        for (final chapter in chapters)
          if (FortressTopic.of(chapter) == null) chapter.title,
      ],
      isEmpty,
    );
    expect(chapters.map(FortressTopic.of).toSet(), FortressTopic.values.toSet());
  });

  for (final language in ['en', 'ar']) {
    testWidgets('a chapter opens from its shelf and goes back ($language)', (
      tester,
    ) async {
      final app = await FortressHarness.pump(
        tester,
        client: client,
        language: language,
        settings: const FortressScreenState(
          favoriteChapterIds: [_chapter],
          defaultBookmarksSeeded: true,
        ),
      );
      final screen = tester.getRect(find.byType(FortressHome));
      final shelf = tester.getCenter(
        find.byKey(const ValueKey('fortress-shelf-favorites')),
      );
      expect(shelf.dx > screen.center.dx, language == 'ar');

      // Far down the page, so the way back has a place to return to.
      final row = find
          .descendant(
            of: find.byKey(
              ValueKey('fortress-shelf-${FortressTopic.anyTime.name}'),
            ),
            matching: find.byType(Text),
          )
          .last;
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
      await press(
        tester,
        find.text(duas.first.category).last,
      );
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

  testWidgets('yesterday\'s reading does not count today', (tester) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      adhkarDay: const AdhkarDay(
        day: '2026-02-28',
        chapters: {_chapter: ChapterProgress(done: true)},
      ),
    );
    expect(app.container.read(chapterProgressProvider(_chapter)), isNull);
    expect(find.text(app.l10n.fortressStartReading), findsOneWidget);
  });

  test('progress is left alone when the chapter changed since', () {
    const progress = ChapterProgress(index: 1, remaining: [0, 2, 1]);
    expect(progress.fits([1, 3, 1]), isTrue);
    expect(progress.fits([1, 3]), isFalse, reason: 'one was deleted');
    expect(progress.fits([1, 1, 1]), isFalse, reason: 'fewer repetitions');
    expect(
      const ChapterProgress(done: true, remaining: [0]).fits([1]),
      isFalse,
      reason: 'a finished chapter starts over',
    );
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
