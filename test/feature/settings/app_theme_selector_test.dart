import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/desktop/omarchy_theme_source.dart';
import 'package:tawaq/feature/settings/data/models/app_text_scale.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/theme/app_theme_selector.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/omarchy_theme_provider.dart';
import 'package:tawaq/theme/theme_model.dart';

class _TestThemeNotifier extends ThemeNotifier {
  @override
  Future<ThemePrefs> build() async => const ThemePrefs(
    appPalette: AppPalette.manuscript,
    themeMode: ThemeMode.light,
  );
}

const _availableTheme = OmarchyThemeSnapshot(
  isAvailable: true,
  values: {
    'mode': 'dark',
    'accent': '#BB9AF7',
    'background': '#05010C',
    'foreground': '#FFFFFF',
  },
);

Widget _host(
  ProviderContainer container, {
  Locale? locale,
  double textScale = 1,
}) => UncontrolledProviderScope(
  container: container,
  child: FTheme(
    data: buildAppTheme(
      palette: AppPalette.manuscript,
      themeMode: ThemeMode.light,
      touch: false,
      textScale: textScale,
    ),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: ColorThemeSelectorContent()),
    ),
  ),
);

ProviderContainer _container({required bool available}) => ProviderContainer(
  overrides: [
    themeProvider.overrideWith(_TestThemeNotifier.new),
    omarchyThemeProvider.overrideWith(
      (ref) => Stream.value(
        available ? _availableTheme : const OmarchyThemeSnapshot.unavailable(),
      ),
    ),
  ],
);

void main() {
  setUpAll(() async {
    // The test font is far wider than the app's.
    final font = FontLoader(FontFamily.iBMPlexSansArabic);
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      font.addFont(
        rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
        ),
      );
    }
    await font.load();
  });

  for (final locale in ['ar', 'en']) {
    for (final (width, scale) in [
      for (final width in [296.0, 360.0, 560.0, 656.0, 760.0])
        for (final scale in [1.0, AppTextScale.extraLarge.scalar])
          (width, scale),
    ]) {
      testWidgets('six palettes fit $width px in $locale at $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final container = _container(available: true);
        addTearDown(container.dispose);
        await tester.pumpWidget(
          _host(container, locale: Locale(locale), textScale: scale),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(Locale(locale));
        for (final palette in AppPalette.values) {
          final name = find.text(palette.getLocaleName(l10n));
          expect(name, findsOneWidget);
          // The whole name shows, on one line.
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(of: name, matching: find.byType(RichText)),
          );
          expect(text.didExceedMaxLines, isFalse, reason: palette.name);
          await tester.tap(name);
          await tester.pumpAndSettle();
          expect(container.read(themeProvider).value?.appPalette, palette);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('selects Sage alongside existing palettes', (tester) async {
    final container = _container(available: false);
    addTearDown(container.dispose);
    await tester.pumpWidget(_host(container));
    await tester.pump();
    expect(find.text('Sage'), findsOneWidget);
    await tester.tap(find.text('Sage'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(container.read(themeProvider).value?.appPalette, AppPalette.sage);
  });

  testWidgets('hides Omarchy when no active Omarchy palette is available', (
    tester,
  ) async {
    final container = _container(available: false);
    addTearDown(container.dispose);

    await tester.pumpWidget(_host(container));
    await tester.pump();

    expect(find.text('Omarchy'), findsNothing);
  });

  testWidgets('shows and selects Omarchy when its palette is available', (
    tester,
  ) async {
    final container = _container(available: true);
    addTearDown(container.dispose);

    await tester.pumpWidget(_host(container));
    await tester.pump();

    expect(find.text('Omarchy'), findsOneWidget);
    await tester.tap(find.text('Omarchy'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(container.read(themeProvider).value?.appPalette, AppPalette.omarchy);
  });
}
