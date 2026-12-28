import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/prayer/presentation/provider/location_service_provider.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/feature/settings/presentation/provider/settings_screen_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/screens/settings_screen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  for (final locale in ['en', 'ar']) {
    testWidgets(
      'each press opens one section and is published once in $locale',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        _size(tester, const Size(1200, 800));
        final container = _container();
        final routed = <String>[];
        var routeKey = 'keyboard-shortcuts';
        await tester.pumpWidget(
          _host(
            container,
            locale,
            StatefulBuilder(
              builder: (context, update) => SettingsScreen(
                tabKey: routeKey,
                onTabChanged: (key) {
                  routed.add(key);
                  update(() => routeKey = key);
                },
                about: const Text('about body'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(routed, isEmpty);

        for (final key in ['location', 'about', 'appearance']) {
          await tester.tap(_section(key));
          await tester.pumpAndSettle();
          expect(find.byKey(ValueKey('settings-tab-$key')), findsOneWidget);
          expect(routed, [key]);
          expect(container.read(settingsScreenSettingsProvider).value, key);
          routed.clear();
        }
        expect(find.text('about body'), findsNothing);
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets('every section opens in a narrow window in $locale', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      // The width left for settings at 900 px with the sidebar open.
      _size(tester, const Size(620, 700));
      await tester.pumpWidget(
        _host(_container(), locale, const SettingsScreen()),
      );
      await tester.pumpAndSettle();
      for (final tab in visibleTabs()) {
        await tester.ensureVisible(_section(tab.key));
        await tester.pumpAndSettle();
        await tester.tap(_section(tab.key));
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey('settings-tab-${tab.key}')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('reopens on the section that was last open', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    _size(tester, const Size(1200, 800));
    final container = _container();
    await container.read(settingsScreenSettingsProvider.future);
    container
        .read(settingsScreenSettingsProvider.notifier)
        .setActiveTabKey('backup');
    final routed = <String>[];
    await tester.pumpWidget(
      _host(container, 'en', SettingsScreen(onTabChanged: routed.add)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-tab-backup')), findsOneWidget);
    expect(routed, ['backup']);
    debugDefaultTargetPlatformOverride = null;
  });
}

Finder _section(String key) => find.byKey(ValueKey('settings-section-$key'));

void _size(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      settingsStorageProvider.overrideWith(
        (ref) async => Storage<String, String>.inMemory(),
      ),
      deviceLocationAvailableProvider.overrideWith((ref) async => false),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Widget _host(ProviderContainer container, String locale, Widget child) {
  final theme = buildAppTheme(
    palette: AppPalette.manuscript,
    themeMode: ThemeMode.dark,
    touch: false,
    textScale: 1,
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: theme.toApproximateMaterialTheme(),
      locale: Locale(locale),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FTheme(
        data: theme,
        child: Scaffold(body: child),
      ),
    ),
  );
}
