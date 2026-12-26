import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
// The solar position code is the same one behind the prayer times. adhan_dart
// (vendored) does not export it, and a second copy could drift from it.
// ignore: implementation_imports
import 'package:adhan_dart/src/astronomical.dart';
// See above.
// ignore: implementation_imports
import 'package:adhan_dart/src/solar_coordinates.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart';

/// Position of the Kaaba, as used by [Qibla.qibla].
final kKaabaCoordinates = Coordinates(21.4225241, 39.8261818);

/// Mean Earth radius in kilometres.
const _kEarthRadiusKm = 6371.0088;

/// Within this distance a bearing to the Kaaba stops being useful.
const kQiblaTooCloseKm = 1.0;

/// The eight compass directions, clockwise from north.
enum CompassPoint {
  /// 0 degrees.
  north,

  /// 45 degrees.
  northEast,

  /// 90 degrees.
  east,

  /// 135 degrees.
  southEast,

  /// 180 degrees.
  south,

  /// 225 degrees.
  southWest,

  /// 270 degrees.
  west,

  /// 315 degrees.
  northWest;

  /// Nearest point to [degrees] clockwise from north.
  static CompassPoint nearest(double degrees) =>
      values[(degrees / 45).round() % values.length];
}

/// Direction and distance to the Kaaba from one place.
@immutable
class QiblaDirection {
  /// Computes the Qibla from [from].
  factory from(Coordinates from) => QiblaDirection._(
    bearing: Qibla.qibla(from),
    distanceKm: greatCircleKm(from, kKaabaCoordinates),
  );

  const new _({required this.bearing, required this.distanceKm});

  /// Degrees clockwise from **true** north, 0 to 360.
  final double bearing;

  /// Shortest distance over the Earth's surface, in kilometres.
  final double distanceKm;

  /// Nearest of the eight compass directions.
  CompassPoint get compassPoint => CompassPoint.nearest(bearing);

  /// Whether the place is so near the Kaaba that the bearing is not useful.
  bool get isAtKaaba => distanceKm < kQiblaTooCloseKm;
}

/// Shortest distance between [a] and [b] on a sphere, in kilometres.
double greatCircleKm(Coordinates a, Coordinates b) {
  final latA = degreesToRadians(a.latitude);
  final latB = degreesToRadians(b.latitude);
  final sinLat = math.sin((latB - latA) / 2);
  final sinLon = math.sin(degreesToRadians(b.longitude - a.longitude) / 2);
  final h =
      sinLat * sinLat + math.cos(latA) * math.cos(latB) * sinLon * sinLon;
  return 2 * _kEarthRadiusKm * math.asin(math.min(1, math.sqrt(h)));
}

/// Where the sun is in the sky.
typedef SunPosition = ({double azimuth, double altitude});

/// Sun position at [instant] seen from [coordinates].
///
/// Azimuth is clockwise from true north. Altitude is above the horizon, both
/// in degrees, without refraction.
SunPosition sunPositionAt(DateTime instant, Coordinates coordinates) {
  final utc = instant.toUtc();
  final hours = utc.hour + utc.minute / 60 + utc.second / 3600;
  final sun = SolarCoordinates(
    Astronomical.julianDay(utc.year, utc.month, utc.day, hours),
  );
  final hourAngle =
      sun.apparentSiderealTime + coordinates.longitude - sun.rightAscension!;

  final h = degreesToRadians(hourAngle);
  final lat = degreesToRadians(coordinates.latitude);
  final dec = degreesToRadians(sun.declination!);
  final azimuthFromSouth = math.atan2(
    math.sin(h),
    math.cos(h) * math.sin(lat) - math.tan(dec) * math.cos(lat),
  );
  return (
    azimuth: unwindAngle(radiansToDegrees(azimuthFromSouth) + 180),
    altitude: Astronomical.altitudeOfCelestialBody(
      coordinates.latitude,
      sun.declination!,
      hourAngle,
    ),
  );
}

/// How the sun lines up with the Qibla at a [QiblaSunMoment].
enum QiblaSunAlignment {
  /// The sun is in the direction of the Qibla.
  towards,

  /// The sun is directly behind someone facing the Qibla.
  opposite,
}

/// A minute of the day when the sun shows the Qibla.
typedef QiblaSunMoment = ({TZDateTime time, QiblaSunAlignment alignment});

/// Minutes of [day] when the sun, while up, stands in line with the Qibla from
/// [coordinates]. Empty when it never does in daylight.
///
/// Only the year, month and day of [day] matter. The day runs from midnight to
/// midnight in [location], so a 23 or 25 hour day is covered in full.
List<QiblaSunMoment> qiblaSunMoments({
  required Coordinates coordinates,
  required DateTime day,
  required Location location,
}) {
  final bearing = Qibla.qibla(coordinates);
  final start = TZDateTime(location, day.year, day.month, day.day);
  final end = TZDateTime(location, day.year, day.month, day.day + 1);

  final moments = <QiblaSunMoment>[];
  double? previous;
  for (
    var time = start;
    !time.isAfter(end);
    time = time.add(const Duration(minutes: 1))
  ) {
    final sun = sunPositionAt(time, coordinates);
    // Zero when the sun is on the Qibla line, in either direction.
    final offset = math.sin(degreesToRadians(sun.azimuth - bearing));
    final last = previous;
    previous = offset;
    if (last == null || last.sign == offset.sign || sun.altitude <= 0) {
      continue;
    }
    // The line was crossed during the last minute. Keep the nearer end.
    final at = last.abs() < offset.abs()
        ? time.subtract(const Duration(minutes: 1))
        : time;
    moments.add((
      time: at,
      alignment: math.cos(degreesToRadians(sun.azimuth - bearing)) > 0
          ? QiblaSunAlignment.towards
          : QiblaSunAlignment.opposite,
    ));
  }
  return moments;
}
