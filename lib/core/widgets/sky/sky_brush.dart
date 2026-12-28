import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/surfaces.dart';

/// Draws the parts of a sky: its light, stars, sun, moon and dunes.
///
/// Every sky in the app is drawn with it, so they are all the same place.
class SkyBrush {
  /// Creates a brush for one [tone].
  const new({
    required this.tone,
    required this.colors,
    required this.textDirection,
  });

  /// Colours of the sky, already in the palette's own.
  final SkyTone tone;

  /// Palette roles.
  final AppSurfaces colors;

  /// Reading direction. The mosque stands towards the end.
  final TextDirection textDirection;

  /// Side of the space large gradients are drawn in before scaling up.
  /// Impeller's OpenGL shaders lose any gradient longer than 256 pixels.
  static const _unit = 100.0;

  /// The sky from the top of [size] down to [horizon].
  ///
  /// The colours of the horizon begin [calm] of the way down. After a [calm]
  /// longer than usual they come in slowly, so no edge shows.
  void backdrop(
    Canvas canvas,
    Size size, {
    required double horizon,
    double calm = 0.6,
  }) => _fill(
    canvas,
    size,
    _unit * (horizon + 6) / size.height,
    [
      tone.top,
      tone.middle,
      if (calm > 0.6) ...[
        Color.lerp(tone.middle, tone.horizon, 0.09)!,
        Color.lerp(tone.middle, tone.horizon, 0.38)!,
      ],
      tone.horizon,
    ],
    [
      0,
      calm,
      if (calm > 0.6) ...[calm + (1 - calm) * 0.35, calm + (1 - calm) * 0.7],
      1,
    ],
  );

  /// A sky without a horizon, dark enough for text all the way down.
  void stage(Canvas canvas, Size size) =>
      _fill(canvas, size, _unit, [tone.top, tone.stageFloor]);

  void _fill(
    Canvas canvas,
    Size size,
    double end,
    List<Color> colors, [
    List<double>? stops,
  ]) => canvas
    ..save()
    ..scale(size.width / _unit, size.height / _unit)
    ..drawRect(
      const Rect.fromLTWH(0, 0, _unit, _unit),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, end),
          colors,
          stops,
        ),
    )
    ..restore();

  /// Light spreading [radius] around [at], [strength] of its usual force.
  void glow(Canvas canvas, Offset at, double radius, {double strength = 1}) =>
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(radius / _unit)
        ..drawCircle(
          Offset.zero,
          _unit,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              _unit,
              [
                for (final alpha in const [0.44, 0.2, 0.08, 0.02, 0.0])
                  tone.glow.withValues(alpha: alpha * strength),
              ],
              const [0, 0.25, 0.5, 0.75, 1],
            ),
        )
        ..restore();

  /// Where the mosque of [dunes] stands across the width, from 0 to 1.
  static double mosqueAt(TextDirection direction) =>
      direction == TextDirection.rtl ? 0.36 : 0.64;

  /// Three ridges, each nearer and closer to [ground], with a mosque on the
  /// middle one if [mosque] is true. The sun sets behind them.
  void dunes(
    Canvas canvas,
    Size size, {
    required double horizon,
    required Color ground,
    bool mosque = true,
  }) {
    final depth = size.height - horizon;
    double crest(double t, double base, double height, double phase) =>
        horizon +
        depth * base -
        depth *
            height *
            (math.sin(t * 4.1 + phase) * 0.7 +
                math.sin(t * 9.3 + phase * 1.7) * 0.3);

    void ridge(double base, double height, double phase, Color color) {
      final path = Path()..moveTo(-6, size.height);
      for (var x = -6.0; x <= size.width + 6; x += 6) {
        path.lineTo(x, crest(x / size.width, base, height, phase));
      }
      canvas.drawPath(
        path
          ..lineTo(size.width, size.height)
          ..close(),
        Paint()
          // The crest catches the light of the horizon behind it.
          ..shader = ui.Gradient.linear(
            Offset(0, horizon + depth * (base - height)),
            Offset(0, size.height),
            [Color.lerp(color, tone.horizon, 0.22)!, color],
          ),
      );
    }

    // A light card would leave the ridges as pale as the horizon behind them.
    final near = Color.lerp(
      ground,
      tone.top,
      ground.computeLuminance() > 0.5 ? 0.78 + tone.stars * 0.14 : 0.35,
    )!;
    ridge(0.16, 0.26, 0.4, Color.lerp(tone.horizon, near, 0.34)!);
    if (mosque) {
      final t = mosqueAt(textDirection);
      _paintMosque(
        canvas,
        Offset(size.width * t, crest(t, 0.44, 0.24, 2.5) + 3),
        Color.lerp(tone.horizon, near, 0.62)!,
      );
    }
    ridge(0.44, 0.24, 2.5, Color.lerp(tone.horizon, near, 0.66)!);
    ridge(0.80, 0.17, 4.9, ground);
  }

  /// A dome between two minarets, standing on [base].
  void _paintMosque(Canvas canvas, Offset base, Color color) {
    final shape = Path()
      ..addRect(Rect.fromLTRB(-25, -12, 25, 6))
      // The dome, drawn to a point.
      ..moveTo(-13, -12)
      ..cubicTo(-18, -22, -8, -27, 0, -34)
      ..cubicTo(8, -27, 18, -22, 13, -12)
      ..close();
    for (final x in const [-31.0, 31.0]) {
      shape
        ..addRect(Rect.fromLTRB(x - 2, -38, x + 2, 6))
        ..addRect(Rect.fromLTRB(x - 3.5, -30, x + 3.5, -28))
        ..moveTo(x - 2.6, -38)
        ..lineTo(x, -47)
        ..lineTo(x + 2.6, -38)
        ..close();
    }
    canvas
      ..save()
      ..translate(base.dx, base.dy)
      ..drawPath(shape, Paint()..color = color)
      ..restore();
  }

  /// The sun, centred on [at].
  void sun(Canvas canvas, Offset at) {
    canvas
      ..drawCircle(
        at,
        34,
        Paint()
          ..shader = ui.Gradient.radial(at, 34, [
            tone.glow.withValues(alpha: 0.75),
            tone.glow.withValues(alpha: 0),
          ]),
      )
      ..drawCircle(
        at,
        11,
        Paint()..color = Color.lerp(tone.glow, colors.skyInk, 0.45)!,
      );
  }

  /// The moon, centred on [at]. The dark [disc] behind it covers a line that
  /// runs through the moon.
  void moon(Canvas canvas, Offset at, {bool disc = true}) {
    final face = Path()..addOval(Rect.fromCircle(center: at, radius: 10));
    final bite = Path()
      ..addOval(Rect.fromCircle(center: at.translate(5, -3), radius: 8.5));
    if (disc) canvas.drawCircle(at, 14, Paint()..color = tone.top);
    canvas
      ..drawCircle(
        at,
        34,
        Paint()
          ..shader = ui.Gradient.radial(at, 34, [
            colors.skyInk.withValues(alpha: 0.22),
            colors.skyInk.withValues(alpha: 0),
          ]),
      )
      ..drawPath(
        Path.combine(PathOperation.difference, face, bite),
        Paint()..color = colors.skyInk,
      );
  }

  /// Stars above [horizon], as clear as the tone has them.
  ///
  /// None stands in [clear], where text is: beside Arabic letters a star reads
  /// as one of their dots.
  void stars(
    Canvas canvas,
    Size size, {
    required double horizon,
    List<Rect> clear = const [],
  }) {
    if (tone.stars == 0) return;
    // Fixed seed: the same sky on every repaint.
    final random = math.Random(7);
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final depth = random.nextDouble();
      final radius = 0.5 + random.nextDouble() * 0.8;
      final alpha = (0.18 + random.nextDouble() * 0.5) * tone.stars;
      final at = Offset(x, depth * depth * horizon);
      if (clear.any((text) => text.contains(at))) continue;
      canvas.drawCircle(
        at,
        radius,
        Paint()..color = colors.skyInk.withValues(alpha: alpha),
      );
    }
  }
}
