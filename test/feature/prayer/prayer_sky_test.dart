import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_sky.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(tz.initializeTimeZones);

  // The clocks go back and forward in the night after these evenings.
  for (final (name, evening) in [
    ('an ordinary night', (2026, 10, 14)),
    ('the night the clocks go back', (2026, 10, 24)),
    ('the night the clocks go forward', (2026, 3, 28)),
  ]) {
    test('the moon does not jump at midnight on $name', () {
      final london = getLocation('Europe/London');
      final inputs = PrayerTimeInputs(
        method: PrayerSettings.defaultSettings().method,
        coordinates: Coordinates(51.5072, -0.1276),
        location: london,
      );
      PrayerSky skyAt(TZDateTime now) => PrayerSky.of(
        PrayerDaySnapshot(
          now: now,
          location: london,
          bundle: computePrayerDayBundle(inputs: inputs, anchorNow: now),
        ),
      );

      final (year, month, day) = evening;
      final midnight = TZDateTime(london, year, month, day + 1);
      final before = skyAt(midnight.subtract(const Duration(seconds: 1)));
      final after = skyAt(midnight);

      expect(before.isNight, isTrue);
      expect(after.isNight, isTrue);
      expect(after.now.dx, closeTo(before.now.dx, 0.002));
      expect(
        after.marks.last.time.difference(before.marks.last.time).inMinutes,
        closeTo(0, 1),
      );
    });
  }

  // London's isha starts after midnight in May. In Reykjavík in June maghrib
  // does too, and isha meets fajr.
  for (final (city, zone, coordinates, (month, day), moments) in [
    (
      'London',
      'Europe/London',
      Coordinates(51.5072, -0.1276),
      (5, 26),
      [
        ((0, 0, 0), Prayer.maghrib, Prayer.isha),
        ((0, 30, 22), Prayer.maghrib, Prayer.isha),
        ((0, 30, 23), Prayer.isha, Prayer.fajr),
      ],
    ),
    (
      'Reykjavík',
      'Atlantic/Reykjavik',
      Coordinates(64.1466, -21.9426),
      (6, 21),
      [
        ((0, 0, 0), Prayer.asr, Prayer.maghrib),
        ((0, 4, 1), Prayer.asr, Prayer.maghrib),
        ((0, 4, 2), Prayer.maghrib, Prayer.fajr),
        ((1, 29, 29), Prayer.fajr, Prayer.dhuhr),
      ],
    ),
  ]) {
    test('the evening in $city goes on after midnight', () {
      final location = getLocation(zone);
      final inputs = PrayerTimeInputs(
        method: CalculationMethod.muslimWorldLeague,
        coordinates: coordinates,
        location: location,
      );
      PrayerDaySnapshot dayAt(TZDateTime now) => PrayerDaySnapshot(
        now: now,
        location: location,
        bundle: computePrayerDayBundle(inputs: inputs, anchorNow: now),
      );

      final midnight = TZDateTime(location, 2026, month, day + 1);
      final before = PrayerSky.of(
        dayAt(midnight.subtract(const Duration(seconds: 1))),
      );
      final after = PrayerSky.of(dayAt(midnight));
      expect((before.isNight, after.isNight), (false, false));
      expect(after.now.dx, closeTo(before.now.dx, 0.002));
      expect(after.marks, hasLength(before.marks.length));

      for (final ((hour, minute, second), current, next) in moments) {
        final now = dayAt(
          TZDateTime(location, 2026, month, day + 1, hour, minute, second),
        );
        expect(
          getCurrentPrayer(
            currentTime: now.now,
            location: location,
            timeline: now.timeline,
          ),
          current,
        );
        expect(resolveNextAdhanGlance(now)!.prayer, next);
      }

      final ((hour, minute, second), _, next) = moments[1];
      final last = dayAt(
        TZDateTime(location, 2026, month, day + 1, hour, minute, second),
      );
      final card = computePrayerCardDecision(snapshot: last);
      expect((card.prayer, card.isCountdown), (next, true));
      expect(card.referenceTime, resolveNextAdhanGlance(last)!.adhanTime);
    });
  }
}
