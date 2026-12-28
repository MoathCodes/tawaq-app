// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/quran/data/sources/khatmahs.dart';
import 'package:tawaq/feature/quran/data/sources/quran_bookmarks.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Reader double over a Quran where page N holds ayah N of surah 1 or 2.
class FakeReader extends Mock implements MushafReaderController {
  @override
  late final MushafPageListenable page = _pages;
  final _pages = _FakePages();
  @override
  int get pagesPerViewport => _pages.pagesPerViewport;
  @override
  set pagesPerViewport(int value) => _pages.pagesPerViewport = value;
  @override
  int get currentPage => page.currentPage;
  @override
  (int, int?) get currentPages => page.currentPages;
  @override
  MushafPageInfo? get currentPageInfo => page.currentPageInfo;
  @override
  (MushafPageInfo?, MushafPageInfo?) get currentPagesInfo =>
      page.currentPagesInfo;
  @override
  void jumpToPage(int pageNumber) => _pages.show(pageNumber);
  @override
  Future<void> jumpToAyah(int ayahId, {bool select = false}) async =>
      jumpToPage(ayahId);
  @override
  Future<void> jumpToSurah(int surahNumber) async =>
      jumpToPage(getStartPageForSurahSync(surahNumber)!);
  @override
  Future<MushafPageInfo> getPageInfo(int page) async => info(page);
  @override
  Future<int> getJuzStartPage(int juz) async =>
      juz == 1 ? 1 : (juz - 1) * 20 + 2;
  @override
  int? getStartPageForSurahSync(int surahNumber) => surahNumber == 1 ? 1 : 2;
  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) async =>
      ayah(ayahId);
  @override
  Surah? getSurahSync(int number) => surahs[number - 1];
  @override
  Future<List<Surah>> getAllSurahs() async => surahs;

  static final surahs = [
    Surah(
      number: 1,
      nameArabic: 'الفاتحة',
      nameEnglish: 'Al-Fatihah',
      glyph: '',
      hasBasmalah: true,
      ayahCount: 1,
    ),
    Surah(
      number: 2,
      nameArabic: 'البقرة',
      nameEnglish: 'Al-Baqarah',
      glyph: '',
      hasBasmalah: true,
      ayahCount: 603,
    ),
  ];

  static MushafPageInfo info(int page) => MushafPageInfo(
    pageNumber: page,
    juzNumber: page < 22 ? 1 : ((page - 2) ~/ 20 + 1).clamp(1, 30),
    surahNumbers: [if (page == 1) 1 else 2],
    surahNames: const [''],
    firstAyahId: page,
    lastAyahId: page,
    ayahIds: [page],
  );

  static Ayah ayah(int id) => Ayah(
    ayahId: id,
    juz: 1,
    page: id,
    surahNumber: id == 1 ? 1 : 2,
    numberInSurah: id == 1 ? 1 : id - 1,
    text: 'نص الآية $id',
    textPlain: 'نص الآية $id',
  );
}

class _FakePages extends ChangeNotifier implements MushafPageListenable {
  @override
  int currentPage = 1;
  @override
  int pagesPerViewport = 1;
  int? get _second => pagesPerViewport == 2 ? currentPage + 1 : null;
  @override
  (int, int?) get currentPages => (currentPage, _second);
  @override
  MushafPageInfo get currentPageInfo => FakeReader.info(currentPage);
  @override
  (MushafPageInfo?, MushafPageInfo?) get currentPagesInfo =>
      (currentPageInfo, _second == null ? null : FakeReader.info(_second!));

  void show(int page) {
    currentPage = page;
    notifyListeners();
  }
}

/// Bookmarks in memory. [fail] stands in for a full disk.
class MemoryBookmarks implements QuranBookmarks {
  final stored = <String, QuranBookmark>{};
  bool fail = false;

  void _check() {
    if (fail) throw StateError('private disk diagnostic');
  }

  @override
  Future<Map<String, QuranBookmark>> getAll() async => {...stored};
  @override
  Future<void> put(QuranBookmark bookmark) async {
    _check();
    stored[bookmark.key] = bookmark;
  }

  @override
  Future<void> delete(String key) async {
    _check();
    stored.remove(key);
  }
}

/// Khatmahs in memory. [fail] stands in for a full disk.
class MemoryKhatmahs implements Khatmahs {
  final stored = <String, Khatmah>{};
  bool fail = false;

  @override
  Future<Map<String, Khatmah>> getAll() async => {...stored};
  @override
  Future<void> put(Khatmah khatmah) async {
    if (fail) throw StateError('private disk diagnostic');
    stored[khatmah.id] = khatmah;
  }

  @override
  Future<void> delete(String id) async => stored.remove(id);
}

class TestSelection extends QuranSelectedAyahId {
  @override
  int? build() => null;
}

/// Everything the bookmarks and khatmah surfaces read.
class LibraryFixture {
  final reader = FakeReader();
  final bookmarks = MemoryBookmarks();
  final khatmahs = MemoryKhatmahs();
  final clock = StreamController<DateTime>.broadcast();
  DateTime now = DateTime.utc(2026, 3, 1, 12);

  late final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: overrides,
  );

  List<Override> get overrides => [
    quranMushafControllerProvider.overrideWithValue(reader),
    quranBookmarksSourceProvider.overrideWithValue(bookmarks),
    khatmahsSourceProvider.overrideWithValue(khatmahs),
    quranSelectedAyahIdProvider.overrideWith(TestSelection.new),
    calendarWallClockProvider.overrideWithValue((instant) => instant),
    appClockProvider.overrideWith((ref) async* {
      yield now;
      yield* clock.stream;
    }),
  ];

  /// Moves the shared clock.
  void travelTo(DateTime instant) => clock.add(now = instant);

  /// Shows a button that runs [open], the way the reader header does.
  Future<void> pumpHost(
    WidgetTester tester, {
    required Widget child,
    String locale = 'en',
    Size size = const Size(1000, 800),
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    addTearDown(container.dispose);
    final theme = buildAppTheme(
      palette: AppPalette.manuscript,
      themeMode: mode,
      touch: false,
      textScale: textScale,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: theme,
          child: FToaster(
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: theme.toApproximateMaterialTheme(),
              builder: (_, child) =>
                  MaterialUiCompatibilityBridge(child: child!),
              home: Scaffold(body: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// A button by the name assistive technology reads.
Finder buttonNamed(String name) => find.byWidgetPredicate(
  (widget) => widget is FButton && widget.semanticsLabel == name,
);
