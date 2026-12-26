import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/qibla.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(tz.initializeTimeZones);

  // Bearings (degrees from true north) and distances published in the city
  // table of https://miniwebtool.com/qibla-direction-finder/ (read 2026-12-26).
  const published = [
    ('New York', 40.7128, -74.0060, 58.5, 10306, CompassPoint.northEast),
    ('Los Angeles', 34.0522, -118.2437, 23.9, 13424, CompassPoint.northEast),
    ('Toronto', 43.6532, -79.3832, 54.6, 10496, CompassPoint.northEast),
    ('London', 51.5074, -0.1278, 119.0, 4794, CompassPoint.southEast),
    ('Paris', 48.8566, 2.3522, 119.2, 4496, CompassPoint.southEast),
    ('Istanbul', 41.0082, 28.9784, 151.6, 2405, CompassPoint.southEast),
    ('Cairo', 30.0444, 31.2357, 136.1, 1287, CompassPoint.southEast),
    ('Jakarta', -6.2088, 106.8456, 295.2, 7920, CompassPoint.northWest),
    ('Sydney', -33.8688, 151.2093, 277.5, 13236, CompassPoint.west),
  ];

  for (final (city, lat, lon, bearing, distance, point) in published) {
    test('$city matches the published bearing and distance', () {
      final qibla = QiblaDirection.from(Coordinates(lat, lon));
      expect(qibla.bearing, closeTo(bearing, 0.1));
      expect(qibla.distanceKm, closeTo(distance, 10));
      expect(qibla.compassPoint, point);
      expect(qibla.isAtKaaba, isFalse);
    });
  }

  test('knows when the bearing is not useful', () {
    expect(QiblaDirection.from(kKaabaCoordinates).isAtKaaba, isTrue);
    // Masjid Quba in Madinah is far enough to need one.
    expect(
      QiblaDirection.from(Coordinates(24.4393, 39.6173)).isAtKaaba,
      isFalse,
    );
  });

  test('compass points wrap around north', () {
    expect(CompassPoint.nearest(0), CompassPoint.north);
    expect(CompassPoint.nearest(337.6), CompassPoint.north);
    expect(CompassPoint.nearest(359.9), CompassPoint.north);
    expect(CompassPoint.nearest(337.4), CompassPoint.northWest);
  });

  group('sun', () {
    test('stands over the Kaaba at the announced moment', () {
      // The yearly alignment announced from Makkah: 28 May, 12:18 local.
      final sun = sunPositionAt(
        DateTime.utc(2026, 5, 28, 9, 18),
        kKaabaCoordinates,
      );
      expect(sun.altitude, greaterThan(89.8));
    });

    test('points at the Qibla everywhere that sees that moment', () {
      for (final (lat, lon, zone) in [
        (51.5074, -0.1278, 'Europe/London'),
        (30.0444, 31.2357, 'Africa/Cairo'),
        (41.0082, 28.9784, 'Europe/Istanbul'),
      ]) {
        final moments = qiblaSunMoments(
          coordinates: Coordinates(lat, lon),
          day: DateTime(2026, 5, 28),
          location: getLocation(zone),
        );
        final towards = moments.singleWhere(
          (m) => m.alignment == QiblaSunAlignment.towards,
        );
        expect(
          towards.time.difference(DateTime.utc(2026, 5, 28, 9, 18)).abs(),
          lessThanOrEqualTo(const Duration(minutes: 1)),
        );
      }
    });

    test('azimuth agrees with sunrise and noon', () {
      final london = Coordinates(51.5074, -0.1278);
      final times = PrayerTimes(
        date: DateTime(2026, 3, 20, 12),
        coordinates: london,
        calculationMethod: CalculationMethod.muslimWorldLeague,
        roundToMinutes: false,
      );
      // Equinox: the sun rises almost due east and is due south at transit.
      expect(sunPositionAt(times.sunrise, london).azimuth, closeTo(90, 1.5));
      expect(sunPositionAt(times.sunrise, london).altitude, closeTo(-0.83, .1));
      final transit = times.dhuhr.subtract(
        Duration(
          minutes:
              CalculationMethod.muslimWorldLeague.methodAdjustments[Prayer
                  .dhuhr] ??
              0,
        ),
      );
      expect(sunPositionAt(transit, london).azimuth, closeTo(180, 0.3));
    });

    test('moments are in daylight and really on the line', () {
      final sydney = Coordinates(-33.8688, 151.2093);
      final bearing = Qibla.qibla(sydney);
      final moments = qiblaSunMoments(
        coordinates: sydney,
        day: DateTime(2026, 12, 26),
        location: getLocation('Australia/Sydney'),
      );
      expect(
        [for (final m in moments) m.alignment],
        [QiblaSunAlignment.opposite, QiblaSunAlignment.towards],
      );
      for (final (:time, :alignment) in moments) {
        final sun = sunPositionAt(time, sydney);
        final expected = alignment == QiblaSunAlignment.towards
            ? bearing
            : (bearing + 180) % 360;
        expect(sun.altitude, greaterThan(0));
        expect(sun.azimuth, closeTo(expected, 0.5));
        expect(time.day, 26);
      }
    });

    test('says nothing when the sun never lines up in daylight', () {
      expect(
        qiblaSunMoments(
          coordinates: Coordinates(51.5074, -0.1278),
          day: DateTime(2026, 12, 26),
          location: getLocation('Europe/London'),
        ),
        isEmpty,
      );
    });
  });
}
