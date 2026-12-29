import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final palette in AppPalette.values) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      test('$palette $mode keeps text readable on every surface', () {
        final theme = buildAppTheme(
          palette: palette,
          themeMode: mode,
          touch: false,
          textScale: 1,
        );
        final s = theme.surfaces;
        final c = theme.colors;
        final pairs = {
          'sky ink': (s.skyInk, s.skyBottom),
          'sky muted ink': (s.skyInkMuted, s.skyBottom),
          'sky accent': (s.skyAccent, s.skyBottom),
          'step number': (s.skyTop, s.skyAccent),
          'main button': (c.primaryForeground, c.primary),
          for (final (name, surface) in [
            ('page', c.background),
            ('card', c.card),
            ('sidebar', s.chrome),
          ]) ...{
            name: (c.foreground, surface),
            '$name muted': (c.mutedForeground, surface),
            '$name accent': (c.primary, surface),
            '$name chosen': (
              c.foreground,
              Color.alphaBlend(s.selected, surface),
            ),
            '$name chosen muted': (
              c.mutedForeground,
              Color.alphaBlend(s.selected, surface),
            ),
            '$name chosen accent': (
              c.primary,
              Color.alphaBlend(s.selected, surface),
            ),
          },
        };
        // Borders are quiet lines. Anything stronger outlines every card.
        expect(
          _contrast(Color.alphaBlend(s.hairline, c.card), c.card),
          lessThan(2),
          reason: 'hairline',
        );
        expect(
          _contrast(
            theme.sliderStyles.horizontal.inactiveColor.resolve({}),
            c.card,
          ),
          greaterThan(1.15),
          reason: 'slider track',
        );
        final on = <FSwitchVariant>{FSwitchVariant.selected};
        expect(
          _contrast(
            theme.switchStyle.thumbColor.resolve(on),
            theme.switchStyle.trackColor.resolve(on),
          ),
          greaterThan(3),
          reason: 'switch thumb',
        );
        expect({
          for (final MapEntry(:key, value: (ink, surface)) in pairs.entries)
            if (_contrast(ink, surface) < 4.5) key: _contrast(ink, surface),
        }, isEmpty);
      });
    }
  }
}
