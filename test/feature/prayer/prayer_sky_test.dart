import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_sky.dart';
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
}
