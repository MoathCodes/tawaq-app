import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';

/// One prayer time placed on the sky.
typedef PrayerSkyMark = ({Prayer prayer, DateTime time, Offset position});

/// The day's or night's path across the sky, with prayer times placed on it.
///
/// Positions are fractions of the drawing area. `dx` runs 0 to 1 from the
/// start of the window to its end, in time order. `dy` is height above the
/// horizon: 1 is the top of the path, 0 is the horizon, and below 0 is under it.
@immutable
class PrayerSky {
  /// Creates a sky. Use [PrayerSky.of] to derive one from prayer times.
  const new({
    required this.isNight,
    required this.marks,
    required this.now,
    required this.path,
  });

  /// Builds the sky for [snapshot].
  ///
  /// From Fajr to Isha it follows the sun, which crosses the horizon exactly
  /// at sunrise and maghrib. From Isha to the next Fajr it follows the night,
  /// with midnight and its last third.
  factory of(PrayerDaySnapshot snapshot) {
    final timeline = snapshot.timeline;
    final now = snapshot.now;
    final isNight =
        now.isBefore(timeline.fajrToday) || !now.isBefore(timeline.ishaToday);
    return isNight ? _night(snapshot) : _day(snapshot);
  }

  static const _pathSteps = 72;

  /// Whether the path is the night's rather than the sun's.
  final bool isNight;

  /// Prayer times in the window, in time order.
  final List<PrayerSkyMark> marks;

  /// Where the sun or moon is now.
  final Offset now;

  /// Points along the whole path, in time order.
  final List<Offset> path;

  static PrayerSky _day(PrayerDaySnapshot snapshot) {
    final t = snapshot.timeline;
    final noon = t.dhuhrToday;

    double height(DateTime time) {
      final beforeNoon = time.isBefore(noon);
      final edge = beforeNoon ? t.sunriseToday : t.maghribToday;
      final span = edge.difference(noon).inSeconds.abs();
      if (span == 0) return 1;
      final angle =
          time.difference(noon).inSeconds.abs() / span * (math.pi / 2);
      return math.cos(angle.clamp(0, math.pi));
    }

    return _build(
      isNight: false,
      start: t.fajrToday,
      end: t.ishaToday,
      now: snapshot.now,
      height: height,
      marks: [
        (Prayer.fajr, t.fajrToday),
        (Prayer.sunrise, t.sunriseToday),
        (Prayer.dhuhr, t.dhuhrToday),
        (Prayer.asr, t.asrToday),
        (Prayer.maghrib, t.maghribToday),
        (Prayer.isha, t.ishaToday),
      ],
    );
  }

  static PrayerSky _night(PrayerDaySnapshot snapshot) {
    final t = snapshot.timeline;
    final beforeFajr = snapshot.now.isBefore(t.fajrToday);
    final isha = beforeFajr ? t.ishaYesterday : t.ishaToday;
    final fajr = beforeFajr
        ? t.fajrToday
        : t.fajrToday.add(const Duration(days: 1));
    final span = fajr.difference(isha).inSeconds;

    double height(DateTime time) => span <= 0
        ? 0
        : math.sin(time.difference(isha).inSeconds / span * math.pi);

    return _build(
      isNight: true,
      start: isha,
      end: fajr,
      now: snapshot.now,
      height: height,
      marks: [
        (Prayer.isha, isha),
        for (final prayer in const [Prayer.fajrAfter, Prayer.ishaBefore])
          (prayer, resolveSunnahTime(prayer: prayer, snapshot: snapshot)),
        (Prayer.fajr, fajr),
      ],
    );
  }

  static PrayerSky _build({
    required bool isNight,
    required DateTime start,
    required DateTime end,
    required DateTime now,
    required double Function(DateTime) height,
    required List<(Prayer, DateTime)> marks,
  }) {
    final total = math.max(1, end.difference(start).inSeconds);
    Offset at(DateTime time) => Offset(
      (time.difference(start).inSeconds / total).clamp(0.0, 1.0),
      height(time),
    );
    return PrayerSky(
      isNight: isNight,
      now: at(now),
      marks: [
        for (final (prayer, time) in marks)
          (prayer: prayer, time: time, position: at(time)),
      ],
      path: [
        for (var i = 0; i <= _pathSteps; i++)
          at(start.add(Duration(seconds: total * i ~/ _pathSteps))),
      ],
    );
  }
}
