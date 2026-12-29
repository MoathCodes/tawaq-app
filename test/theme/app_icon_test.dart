import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/desktop/omarchy_theme_source.dart';
import 'package:tawaq/core/utils/platform_brightness_provider.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/theme/app_icon.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/omarchy_theme_provider.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Theme extends ThemeNotifier {
  @override
  Future<ThemePrefs> build() async => ThemePrefs.defaults();
}

OmarchyThemeSnapshot _omarchy(String accent, {String mode = 'dark'}) =>
    OmarchyThemeSnapshot(
      isAvailable: true,
      values: {
        'mode': mode,
        'accent': accent,
        'background': mode == 'dark' ? '#111111' : '#eeeeee',
        'foreground': mode == 'dark' ? '#eeeeee' : '#111111',
      },
    );

AppIcon _iconOf(
  AppPalette palette,
  ThemeMode mode, [
  OmarchyThemeSnapshot? omarchy,
]) => appIconFor(
  palette,
  buildAppTheme(
    palette: palette,
    themeMode: mode,
    touch: false,
    textScale: 1,
    omarchyTheme: omarchy,
  ).colors,
);

void main() {
  test('each palette has its own icon in light and in dark', () {
    for (final (palette, light, dark) in [
      (AppPalette.manuscript, AppIcon.manuscriptLight, AppIcon.manuscriptDark),
      (AppPalette.neutral, AppIcon.neutralLight, AppIcon.neutralDark),
      (AppPalette.sage, AppIcon.sageLight, AppIcon.sageDark),
    ]) {
      expect(_iconOf(palette, ThemeMode.light), light);
      expect(_iconOf(palette, ThemeMode.dark), dark);
    }
  });

  test('an Omarchy theme gets the icon closest to its accent', () {
    for (final (accent, icon) in [
      ('#e68e0d', AppIcon.manuscriptDark), // Matte Black
      ('#f38d70', AppIcon.manuscriptDark), // Ristretto
      ('#7daea3', AppIcon.sageDark), // Gruvbox
      ('#8bcbb1', AppIcon.sageDark), // Jade Horse
      ('#81a1c1', AppIcon.neutralDark), // Nord
      ('#7aa2f7', AppIcon.neutralDark), // Tokyo Night
      ('#8d8d8d', AppIcon.neutralDark), // Vantablack
    ]) {
      expect(
        _iconOf(AppPalette.omarchy, ThemeMode.light, _omarchy(accent)),
        icon,
        reason: accent,
      );
    }
    expect(
      _iconOf(
        AppPalette.omarchy,
        ThemeMode.dark,
        _omarchy('#1e66f5', mode: 'light'),
      ),
      AppIcon.neutralLight,
    );
    // Away from Omarchy that palette shows Manuscript, and so does the icon.
    expect(
      _iconOf(
        AppPalette.omarchy,
        ThemeMode.dark,
        const OmarchyThemeSnapshot.unavailable(),
      ),
      AppIcon.manuscriptDark,
    );
  });

  test('the accent of each palette finds that palette', () {
    for (final palette in [
      AppPalette.manuscript,
      AppPalette.neutral,
      AppPalette.sage,
    ]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final colors = buildAppTheme(
          palette: palette,
          themeMode: mode,
          touch: false,
          textScale: 1,
        ).colors;
        expect(
          appIconFor(AppPalette.omarchy, colors),
          appIconFor(palette, colors),
        );
      }
    }
  });

  test('the icon follows the palette, the mode and the system', () async {
    var system = Brightness.light;
    var omarchy = _omarchy('#8bcbb1');
    final container = ProviderContainer(
      overrides: [
        themeProvider.overrideWith(_Theme.new),
        platformBrightnessProvider.overrideWith((_) => Stream.value(system)),
        omarchyThemeProvider.overrideWith((_) => Stream.value(omarchy)),
      ],
    );
    addTearDown(container.dispose);
    final seen = <AppIcon>[];
    container.listen(appIconProvider, (_, icon) => seen.add(icon));
    Future<AppIcon> settle() async {
      await container.read(themeProvider.future);
      await container.read(platformBrightnessProvider.future);
      await container.read(omarchyThemeProvider.future);
      await container.pump();
      return container.read(appIconProvider);
    }

    expect(await settle(), AppIcon.manuscriptLight);
    system = Brightness.dark;
    container.invalidate(platformBrightnessProvider);
    expect(await settle(), AppIcon.manuscriptDark);

    final theme = container.read(themeProvider.notifier)
      ..setPalette(AppPalette.sage);
    expect(await settle(), AppIcon.sageDark);
    theme.setThemeMode(ThemeMode.light);
    expect(await settle(), AppIcon.sageLight);

    theme.setPalette(AppPalette.omarchy);
    expect(await settle(), AppIcon.sageDark);
    omarchy = _omarchy('#7aa2f7');
    container.invalidate(omarchyThemeProvider);
    expect(await settle(), AppIcon.neutralDark);
    expect(seen.last, AppIcon.neutralDark);
  });

  test('every icon has all its files, and no file is left over', () {
    final expected = {
      for (final icon in AppIcon.values) ...{
        for (final size in AppIconFiles.sizes) icon.picture(size),
        icon.windowsWindow,
        icon.windowsTray(alerting: false),
        icon.windowsTray(alerting: true),
      },
    };
    expect({
      for (final file in Directory('assets/app_icons').listSync()) file.path,
    }, expected);
  });

  test('the installed Linux icon is the standard one', () {
    for (final size in AppIconFiles.sizes) {
      expect(
        File('linux/icons/hicolor/${size}x$size/apps/tawaq.png')
            .readAsBytesSync(),
        File(AppIcon.standard.picture(size)).readAsBytesSync(),
      );
    }
  });

  test('a picture is never smaller than the place it fills', () {
    expect(AppIcon.sageDark.picture(48), 'assets/app_icons/sage-dark-48.png');
    expect(AppIcon.sageDark.picture(51), 'assets/app_icons/sage-dark-64.png');
    expect(AppIcon.sageDark.picture(900), 'assets/app_icons/sage-dark-512.png');
  });

  testWidgets('the app draws the flat icon small and the carved one large', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [appIconProvider.overrideWithValue(AppIcon.sageLight)],
    );
    addTearDown(container.dispose);
    Future<void> pump(double size, double ratio) => tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: MediaQueryData(devicePixelRatio: ratio),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: RepaintBoundary(child: TawaqAppIcon(size: size)),
            ),
          ),
        ),
      ),
    );

    await pump(34, 1);
    expect(find.byType(Image), findsNothing);

    // The flat drawing agrees with the picture of the same size.
    await pump(32, 1);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).last,
    );
    await tester.runAsync(() async {
      final drawn = (await (await boundary.toImage()).toByteData())!;
      final codec = await ui.instantiateImageCodec(
        File(AppIcon.sageLight.picture(32)).readAsBytesSync(),
      );
      final picture = (await (await codec.getNextFrame()).image.toByteData())!;
      expect(drawn.lengthInBytes, picture.lengthInBytes);
      var difference = 0.0;
      for (var i = 0; i < drawn.lengthInBytes; i++) {
        difference += (drawn.getUint8(i) - picture.getUint8(i)).abs();
      }
      expect(difference / drawn.lengthInBytes, lessThan(6));
    });

    await pump(34, 2);
    final image = tester.widget<Image>(find.byType(Image)).image as AssetImage;
    expect(image.assetName, AppIcon.sageLight.picture(68));
  });
}
