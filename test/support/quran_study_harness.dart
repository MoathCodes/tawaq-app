// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/shell/shell_sidebar.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/sidebar_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/data/editions/edition_store.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_study_routes.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

import 'fake_quranpedia.dart';

class _Locale extends LocaleNotifier {
  _Locale(this.code);
  final String code;

  @override
  Future<String> build() async => code;
}

class _Sidebar extends SidebarSettingsNotifier {
  @override
  Future<bool> build() async => true;
}

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async => QuranScreenState.initial();
}

/// Real surahs and ayat, read once.
///
/// Reading the mushaf files inside a test would leave them locked by that
/// test's fake clock, and the next test would wait for ever.
class _LoadedMushaf extends Fake implements IQuranRepository {
  _LoadedMushaf(this._surahs, this._ayat);
  final List<Surah> _surahs;
  final Map<int, Ayah> _ayat;

  @override
  void dispose() {}

  @override
  Future<void> ensureReady() async {}

  @override
  Future<String> getBasmalah() async => '';

  @override
  Future<List<Juz>> getJuzs() async => const [];

  @override
  Future<List<Hizb>> getHizbs() async => const [];

  @override
  Map<int, Juz> getJuzsSync() => const {};

  @override
  Map<int, Hizb> getHizbsSync() => const {};

  @override
  Future<QuranPage> getPage(int page) async => QuranPage(
    pageNumber: page,
    glyphText: '',
    lines: const [],
    surahs: const [],
    juzNumber: 1,
  );

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) async =>
      _ayat[ayahId]!;

  @override
  Future<List<Surah>> getAllSurahs() async => _surahs;

  @override
  List<Surah> getSurahsSync() => _surahs;

  @override
  Surah? getSurahSync(int number) => _surahs[number - 1];
}

late _LoadedMushaf _mushaf;

/// Reads the ayat these tests open. Call from `setUpAll`.
Future<void> prepareMushafData() async {
  final directory = await Directory.systemTemp.createTemp('tawaq-mushaf-');
  addTearDown(() => directory.delete(recursive: true));
  await MushafReaderLibrary.ensureInitialized(storageDirectory: directory);
  final reader = MushafReaderController();
  _mushaf = _LoadedMushaf(await reader.getAllSurahs(), {
    // Al-Fatihah, and the longest ayah.
    for (final id in [1, 2, 3, 4, 5, 6, 7, 288, 289, 290])
      id: await reader.getAyah(id),
  });
}

/// Loads the fonts these pages use, so measured text is real.
Future<void> loadStudyFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    if (family.contains('QCF')) continue;
    final loader = FontLoader(family);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// The tafsir reader and the library under their real paths.
///
/// The bundled texts, the edition store and the library are the real ones.
/// Only Quranpedia is replaced, by [publisher].
class QuranStudyHarness {
  QuranStudyHarness._(
    this.container,
    this.router,
    this.publisher,
    this._boundary,
  );

  final ProviderContainer container;
  final GoRouter router;
  final FakeQuranpedia publisher;
  final GlobalKey _boundary;

  /// Shows [path] above the Quran page.
  static Future<QuranStudyHarness> pump(
    WidgetTester tester, {
    required String path,
    String language = 'en',
    Size size = const Size(1440, 900),
    ThemeMode theme = ThemeMode.light,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.view.resetDevicePixelRatio);

    final temp = Directory.systemTemp.createTempSync('tawaq-study-');
    final publisher = FakeQuranpedia();
    final store = EditionStore(
      downloads: () async => Directory(p.join(temp.path, 'editions')),
      bundledFallback: () async => Directory(p.join(temp.path, 'bundled')),
      assetsRoot: Directory.current,
    );
    final mushaf = MushafReaderController.withRepository(repository: _mushaf);
    addTearDown(mushaf.dispose);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        localeProvider.overrideWith(() => _Locale(language)),
        sidebarSettingsProvider.overrideWith(_Sidebar.new),
        // The sidebar shows no next prayer before a location is set.
        prayerMinuteSnapshotProvider.overrideWithValue(null),
        quranScreenSettingsProvider.overrideWith(_Settings.new),
        quranMushafControllerProvider.overrideWithValue(mushaf),
        editionStoreProvider.overrideWithValue(store),
        editionDownloaderProvider.overrideWithValue(
          EditionDownloader(client: publisher.client, store: store),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      // Opened under the test's fake clock, which no longer runs here.
      store.dispose().ignore();
      temp.deleteSync(recursive: true);
    });
    await tester.runAsync(() async {
      await container.read(sidebarSettingsProvider.future);
      await container.read(localeProvider.future);
      await container.read(quranScreenSettingsProvider.future);
      await container.read(editionLibraryProvider.future);
    });

    final router = GoRouter(
      initialLocation: '/quran',
      routes: [
        ShellRoute(
          builder: (_, _, child) => Row(
            children: [
              if (size.width >= 1000) const ShellSidebar(),
              Expanded(child: DesktopSelectionArea(child: child)),
            ],
          ),
          routes: [
            GoRoute(path: '/quran', builder: (_, _) => const SizedBox.expand()),
            GoRoute(
              path: kTafsirReaderPath,
              pageBuilder: (context, state) => TafsirReaderRoute(
                sura: int.parse(state.uri.queryParameters['sura']!),
                aya: int.parse(state.uri.queryParameters['aya']!),
              ).buildPage(context, state),
            ),
            GoRoute(
              path: kEditionLibraryPath,
              pageBuilder: (context, state) => EditionLibraryRoute(
                kind: QuranEditionKind.values.byName(
                  state.uri.queryParameters['kind']!,
                ),
              ).buildPage(context, state),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    final data = buildAppTheme(
      palette: AppPalette.manuscript,
      themeMode: theme,
      touch: false,
      textScale: textScale,
    );
    final boundary = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            locale: Locale(language),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (_, child) => FTheme(
              data: data,
              child: FToaster(
                child: ColoredBox(
                  color: data.colors.background,
                  child: DefaultTextStyle(
                    style: data.typography.body.md.copyWith(
                      color: data.colors.foreground,
                    ),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final harness = QuranStudyHarness._(container, router, publisher, boundary);
    harness.router.push<void>(path).ignore();
    await harness.settle(tester);
    return harness;
  }

  String get path =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

  /// Lets file reads and network replies finish, then draws the result.
  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// Saves what is on screen when `TAWAQ_SHOTS` names a folder.
  Future<void> capture(WidgetTester tester, String name) async {
    final folder = Platform.environment['TAWAQ_SHOTS'];
    if (folder == null) return;
    await tester.runAsync(() async {
      final render =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(folder).create(recursive: true);
      await File(p.join(folder, '$name.png'))
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }
}
