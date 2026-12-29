// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_mushaf_pane.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/quran_page_slider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/ayah_selection_actions.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _TestQuranScreenSettings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async {
    return QuranScreenState.initial().copyWith(spread: QuranPageSpread.two);
  }
}

class _MushafViewportTestRepo implements IQuranRepository {
  @override
  Future<void> ensureReady() async {}

  @override
  Future<List<Surah>> getAllSurahs() async => [];

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) =>
      throw UnimplementedError();

  @override
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]) => throw UnimplementedError();

  @override
  Future<String> getBasmalah() async => '';

  @override
  String? getBasmalahSync() => '';

  @override
  Future<Juz> getJuz(int number) => throw UnimplementedError();

  @override
  Future<List<Juz>> getJuzs() async => [];

  @override
  Map<int, Juz> getJuzsSync() => {};

  @override
  Future<int> getJuzStartPage(int juzNumber) async => 1;

  @override
  Juz? getJuzSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber) => null;

  @override
  Future<Hizb> getHizb(int number) => throw UnimplementedError();

  @override
  Future<List<Hizb>> getHizbs() async => [];

  @override
  Map<int, Hizb> getHizbsSync() => {};

  @override
  Future<int> getHizbStartPage(int hizbNumber) async => 1;

  @override
  Hizb? getHizbSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber) => null;

  @override
  Future<QuranPage> getPage(int page) async {
    return QuranPage(
      pageNumber: page,
      glyphText: '',
      surahs: const [],
      juzNumber: 1,
    );
  }

  @override
  QuranPage? peekCachedPage(int page) => null;

  @override
  Future<int> getPageForAyah(int ayahId) async => 1;

  @override
  Future<int> getStartPageForSurah(int surahNumber) async => 1;

  @override
  Future<Surah?> getSurah(int surahNumber) async => null;

  @override
  List<Surah> getSurahsSync() => [];

  @override
  Surah? getSurahSync(int number) => null;

  @override
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) async => [];

  @override
  Future<void> warmUpSearchIndex() async {}
}

void main() {
  late MushafReaderController controller;

  setUp(() {
    controller = MushafReaderController.withRepository(
      repository: _MushafViewportTestRepo(),
    );
  });

  tearDown(() {
    controller.dispose();
  });

  Widget wrap({required double width, required Widget child, Ayah? selected}) {
    final theme = buildAppTheme(
      palette: AppPalette.neutral,
      themeMode: ThemeMode.light,
      touch: false,
      textScale: 1,
    );

    return ProviderScope(
      overrides: [
        quranScreenSettingsProvider.overrideWith(_TestQuranScreenSettings.new),
        quranMushafControllerProvider.overrideWithValue(controller),
        appThemeDataProvider.overrideWithValue(theme),
        if (selected != null)
          quranSelectedAyahProvider.overrideWith((ref) => selected),
      ],
      child: FTheme(
        data: theme,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(width: width, height: 700, child: child),
          ),
        ),
      ),
    );
  }

  testWidgets('study mode keeps the page slider and the way back', (
    tester,
  ) async {
    var back = 0;
    Widget pane({required bool away}) => wrap(
      width: 420,
      // The last ayah that was followed, on another page.
      selected: Ayah(
        ayahId: 9,
        juz: 1,
        page: 9,
        surahNumber: 2,
        numberInSurah: 2,
        text: '',
        textPlain: '',
      ),
      child: QuranMushafPane(
        studyOpen: true,
        onBackToRecitation: away ? () => back++ : null,
      ),
    );
    await tester.pumpWidget(pane(away: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // The study panel has the actions of its ayah, beside its name.
    expect(find.byType(AyahActionsCard), findsNothing);
    expect(find.byType(QuranPageSlider), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quran-back-to-recitation')));
    expect(back, 1);

    await tester.pumpWidget(pane(away: false));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AyahActionsCard), findsNothing);
    expect(find.byType(QuranPageSlider), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one page left of two is the page of the chosen ayah', (
    tester,
  ) async {
    for (final (page, kept) in [(4, 4), (3, 3)]) {
      controller.jumpToPage(3);
      Widget pane(double width) => wrap(
        width: width,
        selected: Ayah(
          ayahId: 9,
          juz: 1,
          page: page,
          surahNumber: 2,
          numberInSurah: 2,
          text: '',
          textPlain: '',
        ),
        child: const QuranMushafPane(studyOpen: true),
      );
      await tester.pumpWidget(pane(800));
      await tester.pump();
      expect(
        tester.widget<MushafReader>(find.byType(MushafReader)).pagesPerViewport,
        2,
      );
      await tester.pumpWidget(pane(420));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.currentPage, kept);
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('QuranMushafPane double-page guard', () {
    testWidgets('publishes the page the reader settled on', (tester) async {
      int? publishedPage;
      await tester.pumpWidget(
        wrap(
          width: 700,
          child: QuranMushafPane(onPageChanged: (page) => publishedPage = page),
        ),
      );
      await tester.pump();

      final reader = tester.widget<MushafReader>(find.byType(MushafReader));
      // The reader calls this once a page turn has come to rest.
      reader.onPageSettled!(2);
      expect(publishedPage, 2);
    });

    testWidgets('falls back to single page below 2× mushaf minimum width', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(width: 700, child: const QuranMushafPane()));
      await tester.pump();

      final reader = tester.widget<MushafReader>(find.byType(MushafReader));
      expect(reader.pagesPerViewport, 1);
    });

    testWidgets('keeps two-page spread when container is wide enough', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(width: 800, child: const QuranMushafPane()));
      await tester.pump();

      final reader = tester.widget<MushafReader>(find.byType(MushafReader));
      expect(reader.pagesPerViewport, 2);
    });
  });
}
