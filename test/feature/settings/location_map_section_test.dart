import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/location_section/location_map_section.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

class _TestPrayerSettings extends PrayerSettingsNotifier {
  @override
  Future<PrayerSettings> build() async => PrayerSettings.defaultSettings();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  testWidgets('the credit opens a link, and an inactive map can be disposed', (tester) async {
    final opened = <Uri>[];
    final container = ProviderContainer(
      overrides: [
        externalLinkLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
        prayerSettingsProvider.overrideWith(_TestPrayerSettings.new),
      ],
    );
    addTearDown(container.dispose);

    await container.read(prayerSettingsProvider.future);
    final settings = container.read(prayerSettingsProvider).value!;
    final theme = buildAppTheme(
      palette: AppPalette.neutral,
      themeMode: ThemeMode.light,
      touch: false,
      textScale: 1,
    );

    Future<void> pumpMap({required bool mapActive}) {
      return tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: FTheme(
            data: theme,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: LocationMapContainer(
                  mapActive: mapActive,
                  enabled: true,
                  autoLocation: false,
                  coordinates: settings.coordinates,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // The credit is a link, not a place on the map.
    await pumpMap(mapActive: true);
    await tester.pump();
    await tester.tap(find.text('© OpenStreetMap'));
    await tester.pump(const Duration(seconds: 2));
    expect(opened, [Uri.parse('https://www.openstreetmap.org/copyright')]);
    expect(
      container.read(prayerSettingsProvider).value!.coordinates,
      settings.coordinates,
    );

    // Inactive map avoids the map and its tiles; still exercises flush-on-deactivate + dispose.
    await pumpMap(mapActive: false);
    await tester.pump();

    await pumpMap(mapActive: true);
    await tester.pump();

    await pumpMap(mapActive: false);
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
