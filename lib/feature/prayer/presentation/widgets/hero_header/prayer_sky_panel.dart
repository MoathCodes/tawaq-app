import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_sky.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_sky_tone.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

/// Height of the dunes under the sky while the path is drawn.
const kPrayerSkyGroundHeight = 58.0;

/// Narrower than this, the path passes under the text instead of between it.
const kPrayerSkyRoomBesidePath = 860.0;

/// Panel painted as the sky at this moment.
///
/// Its colours follow the time of day. With [showPath] it also draws the sun's
/// path from Fajr to Isha, or the night's from Isha to Fajr, with every prayer
/// placed at its real time. The drawing repeats the prayers listed below it, so
/// screen readers skip it.
class PrayerSkyPanel extends ConsumerWidget {
  /// Creates the panel behind [child].
  const new({
    required this.child,
    required this.showPath,
    required this.ground,
    super.key,
  });

  /// Content laid over the sky.
  final Widget child;

  /// Whether there is room for the path.
  final bool showPath;

  /// Colour of what lies under the sky. The nearest dune takes it, so the
  /// landscape runs into the surface below.
  final Color ground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final snapshot = ref.watch(prayerMinuteSnapshotProvider);
    final sky = snapshot == null ? null : PrayerSky.of(snapshot);
    final tone = snapshot == null
        ? PrayerSkyTone.night
        : PrayerSkyTone.of(snapshot);
    final next = snapshot == null
        ? null
        : resolveNextAdhanGlance(snapshot)?.prayer;
    final l10n = context.l10n;

    return ClipRect(
      child: TweenAnimationBuilder<double>(
        // Plays once, when the page opens: the sun travels to where it is now.
        tween: Tween(begin: 0, end: 1),
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, progress, child) => CustomPaint(
          painter: PrayerSkyPainter(
            sky: sky,
            showPath: showPath,
            progress: progress,
            colors: surfaces,
            tone: tone.inPalette(surfaces),
            ground: ground,
            next: next,
            nameOf: (mark) => mark.prayer.getLocaleName(l10n, date: mark.time),
            labelStyle: theme.typography.body.xs.copyWith(height: 1.2),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          ),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

/// The same landscape without a time: no path, no sun, just [tone]'s light.
class PrayerSkyScene extends StatelessWidget {
  /// Creates the scene.
  const new({required this.tone, super.key});

  /// Colours of the sky.
  final PrayerSkyTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return ExcludeSemantics(
      child: ClipRect(
        child: CustomPaint(
          size: Size.infinite,
          painter: PrayerSkyPainter(
            sky: null,
            showPath: false,
            progress: 1,
            colors: theme.surfaces,
            tone: tone.inPalette(theme.surfaces),
            ground: theme.colors.card,
            next: null,
            nameOf: (_) => '',
            labelStyle: theme.typography.body.xs,
            textDirection: Directionality.of(context),
            textScaler: TextScaler.noScaling,
          ),
        ),
      ),
    );
  }
}

/// Paints [PrayerSkyPanel].
class PrayerSkyPainter extends CustomPainter {
  /// Creates the painter.
  const new({
    required this.sky,
    required this.showPath,
    required this.progress,
    required this.colors,
    required this.tone,
    required this.ground,
    required this.next,
    required this.nameOf,
    required this.labelStyle,
    required this.textDirection,
    required this.textScaler,
  });

  /// Path to draw. Null until prayer times are ready.
  final PrayerSky? sky;

  /// Whether to draw the path.
  final bool showPath;

  /// How far the opening movement has run, 0 to 1.
  final double progress;

  /// Palette roles.
  final AppSurfaces colors;

  /// Colours of the sky now.
  final PrayerSkyTone tone;

  /// Colour of the nearest dune.
  final Color ground;

  /// The next prayer, whose name is highlighted.
  final Prayer? next;

  /// Localized name of a mark.
  final String Function(PrayerSkyMark) nameOf;

  /// Style of the prayer names.
  final TextStyle labelStyle;

  /// Reading direction. Time runs right to left in Arabic.
  final TextDirection textDirection;

  /// Accessibility text scale.
  final TextScaler textScaler;

  /// Side of the space large gradients are drawn in before scaling up.
  /// Impeller's OpenGL shaders lose any gradient longer than 256 pixels.
  static const _unit = 100.0;

  static const _inset = 28.0;
  static const _headroom = 38.0;

  /// Headroom that keeps the path under the panel's text.
  static const _headroomUnderText = 128.0;

  /// The furthest the path goes under the horizon.
  static const _drop = 22.0;

  /// Height above the horizon a mark needs before its name clears the dunes.
  static const _labelHeight = 0.2;

  static double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);

  @override
  void paint(Canvas canvas, Size size) {
    final sky = this.sky;
    final horizon =
        size.height - (showPath || sky == null ? kPrayerSkyGroundHeight : 22.0);

    canvas
      ..save()
      ..scale(size.width / _unit, size.height / _unit)
      ..drawRect(
        const Rect.fromLTWH(0, 0, _unit, _unit),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, _unit * (horizon + 6) / size.height),
            [tone.top, tone.middle, tone.horizon],
            const [0, 0.6, 1],
          ),
      )
      ..restore();

    // Height of the path in pixels above the horizon. It meets the horizon at
    // a flat angle and levels off under it, so the line has no corner.
    final rise =
        horizon -
        (size.width < kPrayerSkyRoomBesidePath
            ? _headroomUnderText
            : _headroom);
    double lift(double height) {
      final eased = rise * math.pow(height.abs(), 1.4);
      return height >= 0 ? eased : -_drop * _tanh(eased / _drop);
    }

    Offset place(Offset point) {
      final dx = textDirection == TextDirection.rtl ? 1 - point.dx : point.dx;
      return Offset(
        _inset + dx * (size.width - _inset * 2),
        horizon - lift(point.dy),
      );
    }

    final body = sky == null ? null : place(_along(sky));
    final light = body ?? Offset(size.width / 2, horizon);
    canvas
      ..save()
      ..translate(light.dx, light.dy)
      ..scale(size.width * 0.46 / _unit)
      ..drawCircle(
        Offset.zero,
        _unit,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            _unit,
            [
              for (final strength in const [0.44, 0.2, 0.08, 0.02, 0.0])
                tone.glow.withValues(alpha: strength),
            ],
            const [0, 0.25, 0.5, 0.75, 1],
          ),
      )
      ..restore();
    if (tone.stars > 0) _paintStars(canvas, size, horizon);

    if (sky != null && showPath && body != null) {
      _paintPath(canvas, sky, place, body);
      _paintMarks(canvas, size, sky, place, body);
      sky.isNight ? _paintMoon(canvas, body) : _paintSun(canvas, body);
    }
    _paintDunes(canvas, size, horizon);
  }

  void _paintPath(
    Canvas canvas,
    PrayerSky sky,
    Offset Function(Offset) place,
    Offset body,
  ) {
    final cut = _along(sky).dx;
    final whole = Path();
    final travelled = Path();
    for (final (i, point) in sky.path.indexed) {
      final at = place(point);
      i == 0 ? whole.moveTo(at.dx, at.dy) : whole.lineTo(at.dx, at.dy);
      if (point.dx <= cut) {
        i == 0
            ? travelled.moveTo(at.dx, at.dy)
            : travelled.lineTo(at.dx, at.dy);
      }
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.5;
    canvas
      ..drawPath(whole, stroke..color = colors.skyInk.withValues(alpha: 0.24))
      ..drawPath(
        travelled..lineTo(body.dx, body.dy),
        stroke
          ..strokeWidth = 2
          ..color = colors.skyAccent.withValues(alpha: 0.9),
      );
  }

  /// Three ridges, each nearer and closer to [ground], with a mosque on the
  /// middle one. The sun sets behind them.
  void _paintDunes(Canvas canvas, Size size, double horizon) {
    final depth = size.height - horizon;
    double crest(double t, double base, double height, double phase) =>
        horizon +
        depth * base -
        depth *
            height *
            (math.sin(t * 4.1 + phase) * 0.7 +
                math.sin(t * 9.3 + phase * 1.7) * 0.3);

    void ridge(double base, double height, double phase, Color color) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 6; x += 6) {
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
    if (showPath || sky == null) {
      final t = textDirection == TextDirection.rtl ? 0.36 : 0.64;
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

  /// Sun or moon position during the opening movement.
  Offset _along(PrayerSky sky) {
    if (progress >= 1) return sky.now;
    final dx = sky.now.dx * progress;
    for (var i = 1; i < sky.path.length; i++) {
      final a = sky.path[i - 1];
      final b = sky.path[i];
      if (b.dx >= dx) {
        final span = b.dx - a.dx;
        return Offset.lerp(a, b, span == 0 ? 1 : (dx - a.dx) / span)!;
      }
    }
    return sky.now;
  }

  void _paintMarks(
    Canvas canvas,
    Size size,
    PrayerSky sky,
    Offset Function(Offset) place,
    Offset body,
  ) {
    final cut = _along(sky).dx;
    for (final mark in sky.marks) {
      final at = place(mark.position);
      final passed = mark.position.dx <= cut;
      final isNext = mark.prayer == next && !passed;
      canvas
        ..drawCircle(at, 5, Paint()..color = tone.top.withValues(alpha: 0.55))
        ..drawCircle(
          at,
          isNext ? 4.5 : 3,
          Paint()
            ..color = passed || isNext
                ? colors.skyAccent
                : colors.skyInk.withValues(alpha: 0.75),
        );
      // Near the horizon the dunes and the sun's own light are in the way.
      if (mark.position.dy < _labelHeight || (at - body).distance < 44) {
        continue;
      }

      final label = TextPainter(
        text: TextSpan(
          text: nameOf(mark),
          style: labelStyle.copyWith(
            color: isNext ? colors.skyAccent : colors.skyInk,
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      // Down the slope a name leans outward, clear of the path beside it.
      final lean = ((mark.position.dx - 0.5) / 0.12).clamp(-1.0, 1.0);
      final side = textDirection == TextDirection.rtl ? -lean : lean;
      label
        ..paint(
          canvas,
          Offset(
            at.dx + (side - 1) * label.width / 2,
            at.dy - 12 - label.height,
          ),
        )
        ..dispose();
    }
  }

  void _paintSun(Canvas canvas, Offset at) {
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

  void _paintMoon(Canvas canvas, Offset at) {
    final disc = Path()..addOval(Rect.fromCircle(center: at, radius: 10));
    final bite = Path()
      ..addOval(Rect.fromCircle(center: at.translate(5, -3), radius: 8.5));
    canvas
      ..drawCircle(at, 14, Paint()..color = tone.top)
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
        Path.combine(PathOperation.difference, disc, bite),
        Paint()..color = colors.skyInk,
      );
  }

  void _paintStars(Canvas canvas, Size size, double horizon) {
    // Fixed seed: the same sky on every repaint.
    final random = math.Random(7);
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final depth = random.nextDouble();
      final radius = 0.5 + random.nextDouble() * 0.8;
      canvas.drawCircle(
        Offset(x, depth * depth * horizon),
        radius,
        Paint()
          ..color = colors.skyInk.withValues(
            alpha: (0.18 + random.nextDouble() * 0.5) * tone.stars,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(PrayerSkyPainter old) =>
      old.sky != sky ||
      old.showPath != showPath ||
      old.progress != progress ||
      old.colors != colors ||
      old.tone != tone ||
      old.ground != ground ||
      old.next != next ||
      old.labelStyle != labelStyle ||
      old.textDirection != textDirection ||
      old.textScaler != textScaler;
}
