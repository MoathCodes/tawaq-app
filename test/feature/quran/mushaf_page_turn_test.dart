// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_playback_follower.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/mushaf_page_turn.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Ten ayahs to a page. Pages 1 to 4 hold surah 1, the rest surah 2.
class _Repo extends Fake implements IQuranRepository {
  static final _first = Surah(
    number: 1,
    glyph: '',
    hasBasmalah: true,
    ayahCount: 40,
  );
  static final _second = Surah(
    number: 2,
    glyph: '',
    hasBasmalah: true,
    ayahCount: 200,
  );

  @override
  Future<void> ensureReady() async {}
  @override
  String? getBasmalahSync() => '';
  @override
  Future<String> getBasmalah() async => '';
  @override
  Future<List<Juz>> getJuzs() async => [];
  @override
  Map<int, Juz> getJuzsSync() => {};
  @override
  Future<List<Hizb>> getHizbs() async => [];
  @override
  Map<int, Hizb> getHizbsSync() => {};
  @override
  Juz? getJuzSync(int number) => null;
  @override
  Hizb? getHizbSync(int number) => null;
  @override
  Future<List<Surah>> getAllSurahs() async => getSurahsSync();
  @override
  List<Surah> getSurahsSync() => [_first, _second];
  @override
  Surah? getSurahSync(int number) => number == 1 ? _first : _second;
  @override
  Future<Surah?> getSurah(int number) async => getSurahSync(number);

  QuranPage _page(int page) => QuranPage(
    pageNumber: page,
    glyphText: '',
    surahs: const [],
    juzNumber: 1,
  );
  @override
  Future<QuranPage> getPage(int page) async => _page(page);
  @override
  QuranPage? peekCachedPage(int page) => _page(page);

  Ayah _ayah(int surah, int number) {
    final id = (surah == 1 ? 0 : 40) + number;
    return Ayah(
      ayahId: id,
      juz: 1,
      page: (id - 1) ~/ 10 + 1,
      surahNumber: surah,
      numberInSurah: number,
      text: '',
      textPlain: '',
    );
  }

  @override
  Future<Ayah> getAyah(int id, [bool removeNewLines = true]) async =>
      id <= 40 ? _ayah(1, id) : _ayah(2, id - 40);
  @override
  Future<Ayah> getAyahBySurah(
    int surah,
    int number, [
    bool removeNewLines = true,
  ]) async => _ayah(surah, number);
  @override
  Future<int> getPageForAyah(int id) async => (id - 1) ~/ 10 + 1;
}

class _Recitation extends RecitationController {
  @override
  RecitationState build() =>
      const RecitationState(surah: 1, currentAyah: 1, active: true);

  void recite(int surah, int ayah) =>
      state = state.copyWith(surah: surah, currentAyah: ayah);
}

class _Settings extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async => RecitationSettings.initial();
}

void main() {
  late MushafReaderController controller;

  Future<void> pump(
    WidgetTester tester, {
    int pages = 2,
    bool still = false,
    int initialPage = 1,
  }) async {
    controller = MushafReaderController.withRepository(
      repository: _Repo(),
      pagesPerViewport: pages,
      initialPage: initialPage,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(800, 600),
            disableAnimations: still,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MushafPageTurn(
              controller: controller,
              pages: pages,
              child: ListenableBuilder(
                listenable: controller.page,
                builder: (_, _) => ColoredBox(
                  color: Colors.white,
                  child: Text('page ${controller.currentPage}'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The leaf is the only thing drawn over the pages.
  final leaf = find.descendant(
    of: find.byType(MushafPageTurn),
    matching: find.byType(CustomPaint),
  );

  for (final pages in [1, 2]) {
    testWidgets('a leaf turns both ways and is gone after, $pages at a time', (
      tester,
    ) async {
      await pump(tester, pages: pages);
      expect(leaf, findsNothing);
      for (final (go, page) in [
        (() => controller.jumpToPage(5), 5),
        (() => controller.jumpToPage(1), 1),
      ]) {
        go();
        await tester.pump();
        expect(find.text('page $page'), findsOneWidget, reason: 'at once');
        expect(leaf, findsOneWidget);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
        expect(leaf, findsOneWidget);
        await tester.pumpAndSettle();
        expect(leaf, findsNothing);
        expect(tester.takeException(), isNull);
        // Longer than a quick turn, which is told by a real clock.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
      }
    });
  }

  testWidgets('quick turns and reduced motion show no leaf', (tester) async {
    await pump(tester);
    controller.jumpToPage(3);
    await tester.pump();
    expect(leaf, findsOneWidget);
    controller.jumpToPage(5);
    await tester.pump();
    expect(leaf, findsNothing);
    expect(find.text('page 5'), findsOneWidget);

    await pump(tester, still: true);
    controller.jumpToPage(3);
    await tester.pump();
    expect(leaf, findsNothing);
  });

  testWidgets('one swipe turns one leaf, and a mouse drag none', (
    tester,
  ) async {
    await pump(tester, initialPage: 5);
    final at = tester.getCenter(find.byType(MushafPageTurn));
    await tester.dragFrom(at, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(controller.currentPage, 7);
    await tester.dragFrom(at, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(controller.currentPage, 5);
    await tester.dragFrom(
      at,
      const Offset(400, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(controller.currentPage, 5);
  });

  testWidgets('one step of a sideways wheel turns one leaf', (tester) async {
    await pump(tester, initialPage: 5);
    final wheel = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(tester.getCenter(find.byType(MushafPageTurn)));
    for (final (offset, page) in [
      (const Offset(-53, 0), 7),
      (const Offset(53, 0), 5),
      (const Offset(0, 53), 5),
    ]) {
      await tester.sendEventToBinding(wheel.scroll(offset));
      await tester.pumpAndSettle();
      expect(controller.currentPage, page);
    }
  });

  testWidgets('a press on the old pages does not reach the new ones', (
    tester,
  ) async {
    await pump(tester);
    controller.jumpToPage(3);
    await tester.pump();
    final pages = find.byType(ColoredBox).last;
    expect(pages.hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(pages.hitTestable(), findsOneWidget);
  });

  testWidgets('the contents name the surah that was opened', (tester) async {
    await pump(tester, initialPage: 3);
    expect(controller.surahInView(opened: 9), controller.surahInView());
  });

  group('following a recitation', () {
    final away = <bool>[];
    late _Recitation recitation;

    Future<void> follow(
      WidgetTester tester, {
      int initialPage = 1,
      bool openedOnPage = false,
    }) async {
      controller = MushafReaderController.withRepository(
        repository: _Repo(),
        initialPage: initialPage,
      );
      addTearDown(controller.dispose);
      recitation = _Recitation();
      away.clear();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            quranMushafControllerProvider.overrideWithValue(controller),
            recitationControllerProvider.overrideWith(() => recitation),
            recitationSettingsProvider.overrideWith(_Settings.new),
          ],
          child: HookConsumer(
            builder: (_, ref, _) {
              away.add(useQuranPlaybackFollower(ref, openedOnPage: openedOnPage));
              return const SizedBox();
            },
          ),
        ),
      );
      // The ayah is looked up after the frame.
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('leaves someone who turned away, until it catches up', (
      tester,
    ) async {
      await follow(tester);
      Future<void> recite(int surah, int ayah) async {
        recitation.recite(surah, ayah);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pumpAndSettle();
      }

      await recite(1, 10);
      await recite(1, 11);
      expect(controller.currentPage, 2, reason: 'followed over the page');
      expect(away.last, isFalse);

      controller.jumpToPage(8);
      await tester.pumpAndSettle();
      expect(away.last, isTrue);
      await recite(1, 12);
      await recite(1, 13);
      expect(controller.currentPage, 8, reason: 'stays where they went');

      // Going back by hand is enough to be followed again.
      controller.jumpToPage(2);
      await tester.pumpAndSettle();
      expect(away.last, isFalse);
      for (var ayah = 14; ayah <= 21; ayah++) {
        await recite(1, ayah);
      }
      expect(controller.currentPage, 3);

      // So is choosing another ayah to hear.
      controller.jumpToPage(8);
      await tester.pumpAndSettle();
      await recite(2, 60);
      expect(controller.currentPage, 10);
      expect(away.last, isFalse);
    });

    testWidgets('leaves someone who opened another page', (tester) async {
      await follow(tester, initialPage: 8, openedOnPage: true);
      expect(controller.currentPage, 8);
      expect(away.last, isTrue);
      recitation.recite(1, 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(controller.currentPage, 8);
      expect(away.last, isTrue);
    });

    test('knows what the recitation did by itself', () {
      const plain = RecitationState();
      const range = RecitationState(
        rangeFrom: AyahReference(surah: 1, ayah: 3),
        rangeTo: AyahReference(surah: 1, ayah: 5),
      );
      bool next((int, int) a, (int, int) b, [RecitationState s = plain]) =>
          isNextInRecitation(a, b, state: s, lastAyah: 7);
      expect(next((1, 3), (1, 4)), isTrue);
      expect(next((1, 7), (2, 1)), isTrue);
      expect(next((1, 7), (1, 1)), isTrue);
      expect(next((1, 5), (1, 3), range), isTrue);
      expect(next((1, 3), (1, 5)), isFalse);
      expect(next((1, 3), (2, 1)), isFalse);
      expect(next((1, 5), (1, 3)), isFalse);
    });
  });
}
