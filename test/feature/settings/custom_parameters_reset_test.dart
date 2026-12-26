// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/custom_parameters_content.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as timezone;

void main() {
  setUpAll(tz.initializeTimeZones);

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget child,
    CalculationMethod method,
    Locale locale,
  ) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        deviceTimezoneLookupProvider.overrideWithValue(
          () async => timezone.getLocation('Asia/Kuwait'),
        ),
        settingsStorageProvider.overrideWith(
          (_) async => Storage<String, String>.inMemory(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(prayerSettingsProvider.future);
    await container
        .read(prayerSettingsProvider.notifier)
        .update(
          (settings) => settings.copyWith(
            coordinates: Coordinates(29.37, 47.98),
            method: method,
          ),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: FToaster(child: Scaffold(body: child)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  for (final locale in AppLocalizations.supportedLocales) {
    final l10n = lookupAppLocalizations(locale);

    testWidgets('invalid angles are refused and reset restores the preset in '
        '$locale', (tester) async {
      final container = await pump(
        tester,
        const SingleChildScrollView(child: CustomParametersAccordion()),
        CalculationMethod.egyptian,
        locale,
      );
      await tester.tap(find.text(l10n.customParametersTitle));
      await tester.pumpAndSettle();
      CalculationMethod saved() =>
          container.read(prayerSettingsProvider).requireValue.method;
      Future<void> enterFajr(String text) async {
        await tester.enterText(find.byType(EditableText).first, text);
        await tester.tap(find.text(l10n.saveParameters));
        await tester.pump(const Duration(milliseconds: 500));
      }

      await enterFajr('45');
      expect(saved(), CalculationMethod.egyptian);
      expect(find.text(l10n.invalidParametersDescription), findsOneWidget);
      expect(find.text(l10n.parametersSavedTitle), findsNothing);

      await enterFajr('12');
      expect(saved().fajrAngle, 12);

      await tester.tap(find.text(l10n.resetToDefaults));
      await tester.pump(const Duration(milliseconds: 500));
      expect(saved(), CalculationMethod.egyptian);
      expect(find.text('19.5'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('a saved empty method asks for a method in $locale', (
      tester,
    ) async {
      var opened = 0;
      final container = await pump(
        tester,
        PrayerScreen(onSetMethod: () => opened++),
        CalculationMethod.other,
        locale,
      );
      expect(find.text(l10n.prayerMethodRequiredTitle), findsOneWidget);
      await tester.tap(find.text(l10n.onboardingOpenSetupAction));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(
        container.read(prayerSettingsProvider).requireValue.method,
        isA<OtherCalculationMethod>(),
      );
    });
  }
}
