import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_sky_tone.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

PrayerDaySnapshot _at(
  DateTime Function(Location) time, {
  String zone = 'Asia/Riyadh',
  double latitude = 24.7136,
  double longitude = 46.6753,
}) {
  final location = getLocation(zone);
  final now = TZDateTime.from(time(location), location);
  return PrayerDaySnapshot(
    now: now,
    location: location,
    bundle: computePrayerDayBundle(
      inputs: PrayerTimeInputs(
        method: CalculationMethod.muslimWorldLeague,
        coordinates: Coordinates(latitude, longitude),
        location: location,
        adhanAdjustments: const {},
      ),
      anchorNow: now,
    ),
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  for (final palette in AppPalette.values) {
    test('text over the sky is readable all day in $palette', () {
      final surfaces = buildAppTheme(
        palette: palette,
        themeMode: ThemeMode.dark,
        touch: false,
        textScale: 1,
      ).surfaces;
      for (var minute = 0; minute < 24 * 60; minute += 10) {
        final tone = prayerSkyToneOf(
          _at((l) => TZDateTime(l, 2026, 12, 28, minute ~/ 60, minute % 60)),
        ).inPalette(surfaces);
        // The panel's text ends about halfway down to the horizon, and a page
        // that is all sky ends in this colour.
        final behind = tone.stageFloor;
        final when = '${minute ~/ 60}:${minute % 60}';
        expect(
          _contrast(surfaces.skyInk, behind),
          greaterThanOrEqualTo(4.5),
          reason: 'text at $when',
        );
        // The countdown is large and bold.
        expect(
          _contrast(surfaces.skyAccent, behind),
          greaterThanOrEqualTo(3),
          reason: 'countdown at $when',
        );
      }
    });
  }

  test('the sky is dark after isha and bright at noon', () {
    final night = prayerSkyToneOf(_at((l) => TZDateTime(l, 2026, 12, 28, 23)));
    final noon = prayerSkyToneOf(_at((l) => TZDateTime(l, 2026, 12, 28, 12)));
    expect(night, SkyTone.night);
    expect(noon.stars, 0);
    expect(
      noon.horizon.computeLuminance(),
      greaterThan(night.horizon.computeLuminance() * 4),
    );
  });

  test('a night whose isha falls after midnight still has a sky', () {
    for (var hour = 0; hour < 24; hour++) {
      expect(
        () => prayerSkyToneOf(
          _at(
            (l) => TZDateTime(l, 2026, 5, 26, hour, 5),
            zone: 'Europe/London',
            latitude: 51.5074,
            longitude: -0.1278,
          ),
        ),
        returnsNormally,
      );
    }
  });
}
