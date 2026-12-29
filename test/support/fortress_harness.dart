// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hivez_flutter/hivez_flutter.dart' as hive;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/shell/covered_page.dart';
import 'package:tawaq/app/shell/shell_sidebar.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/sidebar_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_icon.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// A Hive box in memory.
///
/// A real one, opened inside a widget test, would stay locked by that test's
/// fake clock. The stores have their own tests over real files.
class MemoryBox<T> extends Fake implements hive.Box<String, T> {
  MemoryBox([Map<String, T> initial = const {}]) : rows = {...initial};
  final Map<String, T> rows;

  /// Makes every read and write fail while set.
  bool broken = false;

  void _check() {
    if (broken) throw const FileSystemException('disk full');
  }

  @override
  Future<Map<String, T>> toMap() async {
    _check();
    return {...rows};
  }

  @override
  Future<void> put(String key, T value) async {
    _check();
    rows[key] = value;
  }

  @override
  Future<void> putAll(Map<String, T> entries) async {
    _check();
    rows.addAll(entries);
  }

  @override
  Future<void> delete(String key) async {
    _check();
    rows.remove(key);
  }

  @override
  Future<void> flushBox() async => _check();

  @override
  Future<void> closeBox() async {}
}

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

class _Settings extends FortressScreenSettingsNotifier {
  _Settings(this.initial);
  final FortressScreenState initial;

  @override
  Future<FortressScreenState> build() async => initial;
}

/// Today's progress, kept only while the test runs.
class MemoryAdhkarDay extends AdhkarDayNotifier {
  MemoryAdhkarDay([this.initial = const AdhkarDay()]);
  final AdhkarDay initial;

  @override
  Future<AdhkarDay> build() async =>
      (state.value ?? initial).on(ref.watch(tasbihTodayProvider));
}

/// Opens the bundled adhkar the way the app does.
Future<HisnClient> openAdhkar() => HisnClient.openFromDirectory(
  'packages/hisn_elmoslem/assets/database',
  searchKey: normalizeArabicForSearch,
);

/// The Fortress and the tasbih under their real paths, over the bundled texts.
class FortressHarness {
  FortressHarness._(
    this.container,
    this.router,
    this.own,
    this.counts,
    this._boundary,
  );

  final ProviderContainer container;
  final GoRouter router;
  final MemoryBox<OwnDhikr> own;
  final MemoryBox<TasbihCount> counts;
  final GlobalKey _boundary;

  static Future<FortressHarness> pump(
    WidgetTester tester, {
    required HisnClient client,
    String path = kFortressPath,
    String language = 'en',
    Size size = const Size(1440, 900),
    ThemeMode theme = ThemeMode.light,
    double textScale = 1,
    List<OwnDhikr> own = const [],
    List<TasbihCount> counts = const [],
    bool brokenOwn = false,
    AdhkarDay adhkarDay = const AdhkarDay(),
    // Changes the calendar day while the test runs.
    ValueNotifier<DateTime>? date,
    // Drawn at /prayer, for what opens the Fortress from Today.
    WidgetBuilder? today,
    FortressScreenState settings = const FortressScreenState(
      defaultBookmarksSeeded: true,
    ),
  }) async {
    await tester.binding.setSurfaceSize(size);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.view.resetDevicePixelRatio);

    final ownBox = MemoryBox({for (final dhikr in own) dhikr.key: dhikr})
      ..broken = brokenOwn;
    final countsBox = MemoryBox({for (final row in counts) row.key: row});
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        localeProvider.overrideWith(() => _Locale(language)),
        appIconProvider.overrideWithValue(AppIcon.standard),
        sidebarSettingsProvider.overrideWith(_Sidebar.new),
        // The sidebar shows no next prayer before a location is set.
        prayerMinuteSnapshotProvider.overrideWithValue(null),
        hisnClientProvider.overrideWith((ref) async => client),
        ownAdhkarBoxProvider.overrideWithValue(ownBox),
        tasbihCountsBoxProvider.overrideWithValue(countsBox),
        calendarTodayProvider.overrideWith((ref) {
          date?.addListener(ref.invalidateSelf);
          ref.onDispose(() => date?.removeListener(ref.invalidateSelf));
          return date?.value ?? DateTime.utc(2026, 3);
        }),
        fortressScreenSettingsProvider.overrideWith(() => _Settings(settings)),
        adhkarDayProvider.overrideWith(() => MemoryAdhkarDay(adhkarDay)),
        fortressRecommendedCategoriesProvider.overrideWith(
          (ref) => [
            ...?ref
                .watch(fortressRepositoryProvider)
                .value
                ?.loadChapters()
                .where((chapter) => chapter.chapterId == 28),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: path,
      routes: [
        ShellRoute(
          builder: (_, _, child) => CoveredPage(
            child: Row(
              children: [
                if (size.width >= 1000) const ShellSidebar(),
                Expanded(child: DesktopSelectionArea(child: child)),
              ],
            ),
          ),
          routes: [
            GoRoute(
              path: kFortressPath,
              pageBuilder: (context, state) => MuslimFortressRoute(
                fromToday: state.uri.queryParameters['from-today'] == 'true',
              ).buildPage(context, state),
              routes: [
                GoRoute(
                  path: 'tasbih',
                  pageBuilder: (context, state) => TasbihRoute(
                    fromToday:
                        state.uri.queryParameters['from-today'] == 'true',
                  ).buildPage(context, state),
                ),
              ],
            ),
            if (today != null)
              GoRoute(path: '/prayer', builder: (context, _) => today(context)),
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
          child: Consumer(
            builder: (_, ref, _) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              routerConfig: router,
              locale: Locale(ref.watch(localeProvider).value ?? language),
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
      ),
    );
    await tester.pumpAndSettle();
    return FortressHarness._(container, router, ownBox, countsBox, boundary);
  }

  AppLocalizations get l10n => lookupAppLocalizations(
    Locale(container.read(localeProvider).value ?? 'en'),
  );

  String get path =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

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

/// One dhikr the user wrote.
OwnDhikr ownDhikr(
  int number,
  String text, {
  int repeat = 1,
  String? note,
  String? source,
}) => OwnDhikr(
  id: kFirstOwnDhikrId + number,
  text: text,
  repeatCount: repeat,
  position: number,
  note: note,
  source: source,
);
