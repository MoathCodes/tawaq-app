import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

FThemeData _theme({
  AppPalette palette = AppPalette.manuscript,
  ThemeMode mode = ThemeMode.light,
  double textScale = 1,
}) => buildAppTheme(
  palette: palette,
  themeMode: mode,
  touch: false,
  textScale: textScale,
);

void main() {
  test('the track and the chosen tab share one radius', () {
    final theme = _theme();
    BorderRadiusGeometry radiusOf(Decoration decoration) =>
        ((decoration as ShapeDecoration).shape as RoundedSuperellipseBorder)
            .borderRadius;

    expect(radiusOf(theme.tabsStyle.decoration), theme.radii.md);
    expect(radiusOf(theme.tabsStyle.indicatorDecoration), theme.radii.md);
  });

  test('the chosen tab is lighter than its track, day and night', () {
    double light(Decoration decoration) =>
        (decoration as ShapeDecoration).color!.computeLuminance();

    for (final palette in AppPalette.values) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final tabs = _theme(palette: palette, mode: mode).tabsStyle;
        expect(
          light(tabs.indicatorDecoration),
          greaterThan(light(tabs.decoration)),
          reason: '$palette $mode',
        );
      }
    }
  });

  test('tab labels follow the app text size', () {
    double size(double textScale) =>
        _theme(textScale: textScale).tabsStyle.labelTextStyle
            .resolve({})
            .fontSize!;

    expect(size(1.2), greaterThan(size(0.9)));
  });
}
