import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:tawaq/theme/surfaces.dart';

/// The colours of the sky at one moment.
///
/// The upper half stays dark enough at every hour for the text laid over it;
/// `prayer_sky_tone_test.dart` checks the whole day.
@immutable
class SkyTone {
  /// Creates a tone.
  const new({
    required this.top,
    required this.middle,
    required this.horizon,
    required this.glow,
    required this.stars,
  });

  /// Between [a] and [b].
  factory lerp(SkyTone a, SkyTone b, double t) => SkyTone(
    top: Color.lerp(a.top, b.top, t)!,
    middle: Color.lerp(a.middle, b.middle, t)!,
    horizon: Color.lerp(a.horizon, b.horizon, t)!,
    glow: Color.lerp(a.glow, b.glow, t)!,
    stars: a.stars + (b.stars - a.stars) * t,
  );

  /// The palette's own sky, for what belongs to no time of day.
  factory palette(AppSurfaces surfaces) => SkyTone(
    top: surfaces.skyTop,
    middle: surfaces.skyBottom,
    horizon: Color.lerp(surfaces.skyBottom, surfaces.skyAccent, 0.28)!,
    glow: surfaces.skyAccent,
    stars: 0.5,
  );

  /// The dark sky between isha and the first light.
  static const night = SkyTone(
    top: Color(0xFF0B1226),
    middle: Color(0xFF16233F),
    horizon: Color(0xFF29406B),
    glow: Color(0xFF7E93CC),
    stars: 1,
  );

  /// The first light, at fajr.
  static const firstLight = SkyTone(
    top: Color(0xFF111733),
    middle: Color(0xFF2B2E58),
    horizon: Color(0xFF7D6390),
    glow: Color(0xFF9C8FD8),
    stars: 0.8,
  );

  /// Between the first light and sunrise.
  static const dawn = SkyTone(
    top: Color(0xFF1B2450),
    middle: Color(0xFF514877),
    horizon: Color(0xFFD98F8A),
    glow: Color(0xFFF2A98C),
    stars: 0.35,
  );
  /// The sun on the horizon in the morning.
  static const sunrise = SkyTone(
    top: Color(0xFF203F70),
    middle: Color(0xFF56658F),
    horizon: Color(0xFFF0AC7E),
    glow: Color(0xFFFFC98A),
    stars: 0,
  );
  /// Between sunrise and noon.
  static const morning = SkyTone(
    top: Color(0xFF1D4A7C),
    middle: Color(0xFF35699A),
    horizon: Color(0xFFA9C9D6),
    glow: Color(0xFFFFE3AE),
    stars: 0,
  );
  /// The middle of the day.
  static const noon = SkyTone(
    top: Color(0xFF184C80),
    middle: Color(0xFF2F6A9E),
    horizon: Color(0xFF9CC4D8),
    glow: Color(0xFFFFEFC6),
    stars: 0,
  );
  /// The start of asr.
  static const afternoon = SkyTone(
    top: Color(0xFF234A78),
    middle: Color(0xFF496B8C),
    horizon: Color(0xFFE6C48C),
    glow: Color(0xFFFFD994),
    stars: 0,
  );
  /// Low sun before sunset.
  static const golden = SkyTone(
    top: Color(0xFF26406F),
    middle: Color(0xFF66587C),
    horizon: Color(0xFFF2A65C),
    glow: Color(0xFFFFC46B),
    stars: 0,
  );
  /// The sun on the horizon in the evening.
  static const sunset = SkyTone(
    top: Color(0xFF1C2654),
    middle: Color(0xFF6A3E68),
    horizon: Color(0xFFEE7F50),
    glow: Color(0xFFFF9A5C),
    stars: 0.1,
  );
  /// Between sunset and isha.
  static const dusk = SkyTone(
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
  SkyTone inPalette(AppSurfaces surfaces) {
    final keep = surfaces.skyDaylight;
    if (keep >= 1) return this;
    Color mix(Color own, Color palette) => Color.lerp(palette, own, keep)!;
    return SkyTone(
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

  /// Where a page that is all sky ends at the bottom.
  ///
  /// The horizon is too bright for text, and such a page has text everywhere.
  Color get stageFloor => Color.lerp(top, middle, 0.7)!;

  @override
  bool operator ==(Object other) =>
      other is SkyTone &&
      top == other.top &&
      middle == other.middle &&
      horizon == other.horizon &&
      glow == other.glow &&
      stars == other.stars;

  @override
  int get hashCode => Object.hash(top, middle, horizon, glow, stars);
}
