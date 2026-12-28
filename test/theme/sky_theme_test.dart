import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/sky_theme.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final palette in AppPalette.values) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      test('text and buttons are readable on every sky in $palette $mode', () {
        final base = buildAppTheme(
          palette: palette,
          themeMode: mode,
          touch: false,
          textScale: 1,
        );
        final skies = {
          'palette': SkyTone.palette(base.surfaces),
          'night': SkyTone.night,
          'first light': SkyTone.firstLight,
          'dawn': SkyTone.dawn,
          'sunrise': SkyTone.sunrise,
          'morning': SkyTone.morning,
          'noon': SkyTone.noon,
          'sunset': SkyTone.sunset,
        };
        for (final MapEntry(key: name, value: tone) in skies.entries) {
          final theme = buildSkyTheme(base, touch: false, tone: tone);
          final colors = theme.colors;
          final shown = tone.inPalette(base.surfaces);
          for (final behind in [shown.top, shown.stageFloor, colors.card]) {
            expect(
              _contrast(colors.foreground, behind),
              greaterThanOrEqualTo(4.5),
              reason: 'text on $name',
            );
            expect(
              _contrast(colors.mutedForeground, behind),
              greaterThanOrEqualTo(3),
              reason: 'small print on $name',
            );
          }
          expect(
            _contrast(colors.primaryForeground, colors.primary),
            greaterThanOrEqualTo(4.5),
            reason: 'button on $name',
          );
        }
      });
    }
  }
}
