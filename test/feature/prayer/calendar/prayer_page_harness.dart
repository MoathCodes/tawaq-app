// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/shell/shell_sidebar.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/sidebar_settings_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_link_button.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_icon.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

/// Settings held in memory.
class FakePrayerSettings extends PrayerSettingsNotifier {
  FakePrayerSettings(this.initial);
  final PrayerSettings initial;

  @override
  Future<PrayerSettings> build() async => initial;
}

class _FakeLocale extends LocaleNotifier {
  _FakeLocale(this.code);
  final String code;

  @override
  Future<String> build() async => code;
}

class _FakeSidebar extends SidebarSettingsNotifier {
  @override
  Future<bool> build() async => true;
}

/// Riyadh with Umm al-Qura times and two iqamah offsets.
PrayerSettings riyadhSettings({String name = 'Riyadh'}) =>
    PrayerSettings.defaultSettings().copyWith(
      locationName: name,
      coordinates: Coordinates(24.7136, 46.6753),
      location: getLocation('Asia/Riyadh'),
      timezoneResolved: true,
      iqamahSettings: {Prayer.fajr: 25, Prayer.maghrib: 10},
    );

class _FakeReminders extends ReminderSettingsNotifier {
  _FakeReminders(this.initial);
  final ReminderSettings initial;

  @override
  Future<ReminderSettings> build() async => initial;
}

/// The prayer pages under their real paths, beside the real sidebar.
class PrayerPageHarness {
  PrayerPageHarness._(this.container, this.router, this.boundary);

  final ProviderContainer container;
  final GoRouter router;
  final GlobalKey boundary;

  static Future<PrayerPageHarness> pump(
    WidgetTester tester, {
    PrayerSettings? settings,
    DateTime? now,
    String language = 'en',
    Size size = const Size(1600, 1000),
    ThemeMode theme = ThemeMode.light,
    double textScale = 1,
    String path = '/prayer/calendar',
    // Drawn at /prayer instead of the two buttons alone.
    WidgetBuilder? prayerPage,
    ReminderSettings reminders = const ReminderSettings(),
  }) async {
    await tester.binding.setSurfaceSize(size);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        prayerSettingsProvider.overrideWith(
          () => FakePrayerSettings(
            settings ??
                riyadhSettings(name: language == 'ar' ? 'الرياض' : 'Riyadh'),
          ),
        ),
        localeProvider.overrideWith(() => _FakeLocale(language)),
        appIconProvider.overrideWithValue(AppIcon.standard),
        sidebarSettingsProvider.overrideWith(_FakeSidebar.new),
        reminderSettingsProvider.overrideWith(() => _FakeReminders(reminders)),
        appClockProvider.overrideWith(
          (ref) => Stream.value(now ?? DateTime.utc(2026, 12, 26, 9)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sidebarSettingsProvider.future);
    await container.read(localeProvider.future);
    await container.read(prayerSettingsProvider.future);

    late final GoRouter router;
    router = GoRouter(
      initialLocation: path,
      routes: [
        ShellRoute(
          builder: (_, _, child) => Row(
            children: [
              const ShellSidebar(),
              Expanded(child: DesktopSelectionArea(child: child)),
            ],
          ),
          routes: [
            GoRoute(
              path: '/prayer',
              builder: (context, _) =>
                  prayerPage?.call(context) ??
                  Center(
                    child: PrayerLinkButton(
                      key: const ValueKey('prayer-open-calendar'),
                      icon: FLucideIcons.calendarDays,
                      label: AppLocalizations.of(context)!.prayerCalendarOpen,
                      onPress: () => const PrayerCalendarRoute().go(context),
                    ),
                  ),
              routes: [
                GoRoute(
                  path: 'calendar',
                  pageBuilder: (context, state) =>
                      const PrayerCalendarRoute().buildPage(context, state),
                ),
                GoRoute(
                  path: 'log',
                  pageBuilder: (context, state) => PrayerLogRoute(
                    day: int.tryParse(state.uri.queryParameters['day'] ?? ''),
                  ).buildPage(context, state),
                ),
              ],
            ),
            GoRoute(
              path: '/settings',
              builder: (_, state) => Text('settings ${state.uri}'),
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
    // The live Prayer screen never stops animating.
    if (prayerPage == null) {
      await tester.pumpAndSettle();
    } else {
      await pumpFrames(tester);
    }
    return PrayerPageHarness._(container, router, boundary);
  }

  String get path => router.routeInformationProvider.value.uri.path;

  /// Saves what is on screen to [file].
  Future<void> capture(WidgetTester tester, String file) => tester.runAsync(
    () async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(file).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    },
  );
}

/// Two seconds of frames, for pages that never settle.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Prepares timezones and date names.
Future<void> preparePrayerPages() async {
  tz.initializeTimeZones();
  await initializeDateFormatting();
}

/// Loads the app's text and icon fonts, so measured text is real.
Future<void> loadAppFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    if (family != 'IBMPlexSansArabic' && !family.endsWith('LucideIcons')) {
      continue;
    }
    final loader = FontLoader(family);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
