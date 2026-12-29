import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/place.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/location_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/location_section/location_controls.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

class _ManualLocation extends PrayerSettingsNotifier {
  @override
  Future<PrayerSettings> build() async =>
      PrayerSettings.defaultSettings().copyWith(autoLocation: false);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('the places found look like every other menu', (tester) async {
    final theme = buildAppTheme(
      palette: AppPalette.neutral,
      themeMode: ThemeMode.light,
      touch: false,
      textScale: 1,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerSettingsProvider.overrideWith(_ManualLocation.new),
          searchPlacesProvider('Riyadh').overrideWith(
            (ref) async => [
              Place(
                name: 'Riyadh',
                address: 'Riyadh Region, Saudi Arabia',
                coordinates: Coordinates(24.7, 46.7),
              ),
            ],
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => FTheme(data: theme, child: child!),
          home: const Scaffold(body: PlaceSearchField()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText), 'Riyadh');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Riyadh Region, Saudi Arabia'), findsOneWidget);
    // Plain rows are filled, which hides the edge that sets a menu apart.
    expect(
      tester.widget<FItemGroup>(find.byType(FItemGroup)).style,
      theme.popoverMenuStyle.itemGroupStyle,
    );
  });
}
