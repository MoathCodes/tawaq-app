import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/theme/surfaces.dart';

/// The colours of the sky at one moment.
///
/// The upper half stays dark enough at every hour for the text laid over it;
/// `prayer_sky_tone_test.dart` checks the whole day.
@immutable
class PrayerSkyTone {
  /// Creates a tone.
  const new({
    required this.top,
    required this.middle,
    required this.horizon,
    required this.glow,
    required this.stars,
  });

  /// The tone at [day]'s current time, between the two nearest moments.
  factory of(PrayerDaySnapshot day) {
    final keys = _moments(day);
    final now = day.now;
    if (!now.isAfter(keys.first.$1)) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (time, tone) = keys[i];
      if (now.isAfter(time)) continue;
      final (before, from) = keys[i - 1];
      final span = time.difference(before).inSeconds;
      return span <= 0
          ? tone
          : PrayerSkyTone.lerp(
              from,
              tone,
              now.difference(before).inSeconds / span,
            );
    }
    return keys.last.$2;
  }

  /// Between [a] and [b].
  factory lerp(PrayerSkyTone a, PrayerSkyTone b, double t) => PrayerSkyTone(
    top: Color.lerp(a.top, b.top, t)!,
    middle: Color.lerp(a.middle, b.middle, t)!,
    horizon: Color.lerp(a.horizon, b.horizon, t)!,
    glow: Color.lerp(a.glow, b.glow, t)!,
    stars: a.stars + (b.stars - a.stars) * t,
  );

  /// The dark sky between isha and the first light.
  static const night = PrayerSkyTone(
    top: Color(0xFF0B1226),
    middle: Color(0xFF16233F),
    horizon: Color(0xFF29406B),
    glow: Color(0xFF7E93CC),
    stars: 1,
  );

  static const _firstLight = PrayerSkyTone(
    top: Color(0xFF111733),
    middle: Color(0xFF2B2E58),
    horizon: Color(0xFF7D6390),
    glow: Color(0xFF9C8FD8),
    stars: 0.8,
  );

  /// Between the first light and sunrise.
  static const dawn = PrayerSkyTone(
    top: Color(0xFF1B2450),
    middle: Color(0xFF514877),
    horizon: Color(0xFFD98F8A),
    glow: Color(0xFFF2A98C),
    stars: 0.35,
  );
  static const _sunrise = PrayerSkyTone(
    top: Color(0xFF203F70),
    middle: Color(0xFF56658F),
    horizon: Color(0xFFF0AC7E),
    glow: Color(0xFFFFC98A),
    stars: 0,
  );
  static const _morning = PrayerSkyTone(
    top: Color(0xFF1D4A7C),
    middle: Color(0xFF35699A),
    horizon: Color(0xFFA9C9D6),
    glow: Color(0xFFFFE3AE),
    stars: 0,
  );
  static const _noon = PrayerSkyTone(
    top: Color(0xFF184C80),
    middle: Color(0xFF2F6A9E),
    horizon: Color(0xFF9CC4D8),
    glow: Color(0xFFFFEFC6),
    stars: 0,
  );
  static const _afternoon = PrayerSkyTone(
    top: Color(0xFF234A78),
    middle: Color(0xFF496B8C),
    horizon: Color(0xFFE6C48C),
    glow: Color(0xFFFFD994),
    stars: 0,
  );
  static const _golden = PrayerSkyTone(
    top: Color(0xFF26406F),
    middle: Color(0xFF66587C),
    horizon: Color(0xFFF2A65C),
    glow: Color(0xFFFFC46B),
    stars: 0,
  );
  static const _sunset = PrayerSkyTone(
    top: Color(0xFF1C2654),
    middle: Color(0xFF6A3E68),
    horizon: Color(0xFFEE7F50),
    glow: Color(0xFFFF9A5C),
    stars: 0.1,
  );
  static const _dusk = PrayerSkyTone(
    top: Color(0xFF111A3A),
    middle: Color(0xFF35305C),
    horizon: Color(0xFF9A5C78),
    glow: Color(0xFFB4789A),
    stars: 0.6,
  );

  /// Overhead.
  final Color top;

  /// Halfway down to the horizon.
  final Color middle;

  /// Along the horizon.
  final Color horizon;

  /// Light around the sun or the moon.
  final Color glow;

  /// How clearly the stars show, 0 to 1.
  final double stars;

  /// This sky as [surfaces] shows it: Manuscript in full colour, the other
  /// palettes mostly in their own.
  PrayerSkyTone inPalette(AppSurfaces surfaces) {
    final keep = surfaces.skyDaylight;
    if (keep >= 1) return this;
    Color mix(Color own, Color palette) => Color.lerp(palette, own, keep)!;
    return PrayerSkyTone(
      top: mix(top, surfaces.skyTop),
      middle: mix(
        middle,
        Color.lerp(surfaces.skyTop, surfaces.skyBottom, 0.6)!,
      ),
      horizon: mix(
        horizon,
        Color.lerp(surfaces.skyBottom, surfaces.skyAccent, 0.28)!,
      ),
      glow: mix(glow, surfaces.skyAccent),
      stars: stars,
    );
  }

  /// The day's turning points, in time order.
  static List<(DateTime, PrayerSkyTone)> _moments(PrayerDaySnapshot day) {
    final t = day.timeline;
    DateTime between(DateTime a, DateTime b, double part) =>
        a.add(Duration(seconds: (b.difference(a).inSeconds * part).round()));

    final all = [
      // In summer far north, yesterday's isha can start after midnight.
      if (day.now.isBefore(t.ishaYesterday)) (day.now, _dusk),
      (t.ishaYesterday, night),
      (t.fajrToday.subtract(const Duration(minutes: 40)), night),
      (t.fajrToday, _firstLight),
      (between(t.fajrToday, t.sunriseToday, 0.55), dawn),
      (t.sunriseToday, _sunrise),
      (between(t.sunriseToday, t.dhuhrToday, 0.25), _morning),
      (t.dhuhrToday, _noon),
      (t.asrToday, _afternoon),
      (between(t.asrToday, t.maghribToday, 0.7), _golden),
      (t.maghribToday, _sunset),
      (between(t.maghribToday, t.ishaToday, 0.5), _dusk),
      (t.ishaToday, night),
    ];
    // Short nights can put two moments in the wrong order; the earlier wins.
    final ordered = <(DateTime, PrayerSkyTone)>[];
    for (final moment in all) {
      if (ordered.isEmpty || moment.$1.isAfter(ordered.last.$1)) {
        ordered.add(moment);
      }
    }
    return ordered;
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerSkyTone &&
      top == other.top &&
      middle == other.middle &&
      horizon == other.horizon &&
      glow == other.glow &&
      stars == other.stars;

  @override
  int get hashCode => Object.hash(top, middle, horizon, glow, stars);
}
