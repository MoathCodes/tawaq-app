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
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

/// Space the path's prayer names need under the horizon.
const kPrayerSkyFooterHeight = 34.0;

/// Panel painted as the sky at this moment.
///
/// The horizon glow follows the time of day. With [showPath] it also draws the
/// sun's path from Fajr to Isha, or the night's from Isha to Fajr, with every
/// prayer placed at its real time. The drawing repeats the schedule below it,
/// so screen readers skip it.
class PrayerSkyPanel extends ConsumerWidget {
  /// Creates the panel behind [child].
  const new({
    required this.child,
    required this.showPath,
    required this.borderRadius,
    super.key,
  });

  /// Content laid over the sky.
  final Widget child;

  /// Whether there is room for the path and its prayer names.
  final bool showPath;

  /// Corner radius of the panel.
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final snapshot = ref.watch(prayerMinuteSnapshotProvider);
    final sky = snapshot == null ? null : PrayerSky.of(snapshot);
    final next = snapshot == null
        ? null
        : resolveNextAdhanGlance(snapshot)?.prayer;
    final l10n = context.l10n;

    return ClipRRect(
      borderRadius: borderRadius,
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
            glow: prayerSkyGlow(
              snapshot == null
                  ? Prayer.isha
                  : getCurrentPrayer(
                      currentTime: snapshot.now,
                      location: snapshot.location,
                      timeline: snapshot.timeline,
                    ),
            ),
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

/// Light on the horizon while [prayer] is the current slot.
Color prayerSkyGlow(Prayer prayer) => switch (prayer) {
  Prayer.fajr => const Color(0xFF9C8FD8),
  Prayer.sunrise => const Color(0xFFF0A27A),
  Prayer.dhuhr => const Color(0xFFF1D68E),
  Prayer.asr => const Color(0xFFF0B259),
  Prayer.maghrib => const Color(0xFFE8745C),
  Prayer.isha ||
  Prayer.fajrAfter ||
  Prayer.ishaBefore => const Color(0xFF7E93CC),
};

/// Paints [PrayerSkyPanel].
class PrayerSkyPainter extends CustomPainter {
  /// Creates the painter.
  const new({
    required this.sky,
    required this.showPath,
    required this.progress,
    required this.colors,
    required this.glow,
    required this.next,
    required this.nameOf,
    required this.labelStyle,
    required this.textDirection,
    required this.textScaler,
  });

  /// Path to draw. Null until prayer times are ready.
  final PrayerSky? sky;

  /// Whether to draw the path and prayer names.
  final bool showPath;

  /// How far the opening movement has run, 0 to 1.
  final double progress;

  /// Palette roles.
  final AppSurfaces colors;

  /// Horizon light.
  final Color glow;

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

  static const _inset = 28.0;
  static const _headroom = 30.0;

  /// The furthest the path goes under the horizon.
  static const _drop = 7.0;

  static double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final sky = this.sky;
    final horizon = showPath
        ? size.height - textScaler.scale(kPrayerSkyFooterHeight)
        : size.height;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(bounds.topCenter, bounds.bottomCenter, [
          colors.skyTop,
          colors.skyBottom,
        ]),
    );

    // Height of the path in pixels above the horizon. It meets the horizon at
    // a flat angle and levels off just under it, so the line has no corner and
    // Fajr and Isha stay clear of their names.
    final rise = horizon - _headroom;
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
    final glowCenter = Offset(body?.dx ?? size.width / 2, horizon);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.radial(
          glowCenter,
          math.max(size.width * 0.55, 1),
          [glow.withValues(alpha: 0.30), glow.withValues(alpha: 0)],
        ),
    );
    if (sky == null || sky.isNight) _paintStars(canvas, size, horizon);
    if (sky == null || !showPath) return;

    canvas
      ..drawRect(
        Rect.fromLTRB(0, horizon, size.width, size.height),
        Paint()..color = colors.skyTop.withValues(alpha: 0.38),
      )
      ..drawLine(
        Offset(0, horizon),
        Offset(size.width, horizon),
        Paint()..color = colors.skyInk.withValues(alpha: 0.16),
      );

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
      ..drawPath(whole, stroke..color = colors.skyInk.withValues(alpha: 0.22))
      ..drawPath(
        travelled..lineTo(body!.dx, body.dy),
        stroke
          ..strokeWidth = 2
          ..color = colors.skyAccent.withValues(alpha: 0.85),
      );

    _paintMarks(canvas, size, sky, place, cut, horizon);
    sky.isNight ? _paintMoon(canvas, body) : _paintSun(canvas, body, horizon);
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
    double cut,
    double horizon,
  ) {
    var taken = <Rect>[];
    // Obligatory prayers claim their label space first; sunrise and the night
    // marks give way when high latitudes push the times together.
    final ordered = [...sky.marks]
      ..sort((a, b) {
        int rank(PrayerSkyMark mark) => mark.prayer.isObligatory ? 0 : 1;
        return rank(a).compareTo(rank(b));
      });
    for (final mark in ordered) {
      final at = place(mark.position);
      final passed = mark.position.dx <= cut;
      final isNext = mark.prayer == next && !passed;
      canvas
        ..drawCircle(at, 4.5, Paint()..color = colors.skyBottom)
        ..drawCircle(
          at,
          isNext ? 4.5 : 3,
          Paint()
            ..color = passed || isNext
                ? colors.skyAccent
                : colors.skyInk.withValues(alpha: 0.6),
        );

      final label = TextPainter(
        text: TextSpan(
          text: nameOf(mark),
          style: labelStyle.copyWith(
            color: isNext ? colors.skyAccent : colors.skyInkMuted,
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final double left = (at.dx - label.width / 2).clamp(
        AppSpacing.md,
        math.max(AppSpacing.md, size.width - AppSpacing.md - label.width),
      );
      final box = Rect.fromLTWH(
        left,
        horizon + (size.height - horizon - label.height) / 2 + 2,
        label.width,
        label.height,
      );
      final crowded = taken.any(box.inflate(4).overlaps);
      if (!crowded) {
        label.paint(canvas, box.topLeft);
        taken = [...taken, box];
      }
      label.dispose();
    }
  }

  void _paintSun(Canvas canvas, Offset at, double horizon) {
    final up = at.dy <= horizon;
    canvas
      ..drawCircle(
        at,
        34,
        Paint()
          ..shader = ui.Gradient.radial(at, 34, [
            colors.skyAccent.withValues(alpha: up ? 0.45 : 0.18),
            colors.skyAccent.withValues(alpha: 0),
          ]),
      )
      ..drawCircle(
        at,
        9,
        Paint()
          ..color = up
              ? colors.skyAccent
              : Color.lerp(colors.skyAccent, colors.skyBottom, 0.35)!,
      );
  }

  void _paintMoon(Canvas canvas, Offset at) {
    final disc = Path()..addOval(Rect.fromCircle(center: at, radius: 10));
    final bite = Path()
      ..addOval(Rect.fromCircle(center: at.translate(5, -3), radius: 8.5));
    canvas
      ..drawCircle(at, 14, Paint()..color = colors.skyTop)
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
    for (var i = 0; i < 46; i++) {
      final x = random.nextDouble() * size.width;
      final depth = random.nextDouble();
      final radius = 0.5 + random.nextDouble() * 0.8;
      canvas.drawCircle(
        Offset(x, depth * depth * horizon),
        radius,
        Paint()
          ..color = colors.skyInk.withValues(
            alpha: 0.18 + random.nextDouble() * 0.4,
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
      old.glow != glow ||
      old.next != next ||
      old.labelStyle != labelStyle ||
      old.textDirection != textDirection ||
      old.textScaler != textScaler;
}
