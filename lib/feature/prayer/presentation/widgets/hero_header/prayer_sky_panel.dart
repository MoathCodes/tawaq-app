import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/sky/sky_brush.dart';
import 'package:tawaq/feature/prayer/domain/prayer_sky.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_sky_tone.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/sky_tone.dart';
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
        ? SkyTone.night
        : prayerSkyToneOf(snapshot);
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
  final SkyTone tone;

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

    final brush = SkyBrush(
      tone: tone,
      colors: colors,
      textDirection: textDirection,
    )..backdrop(canvas, size, horizon: horizon);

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
    brush
      ..glow(canvas, light, size.width * 0.46)
      ..stars(canvas, size, horizon: horizon);

    if (sky != null && showPath && body != null) {
      _paintPath(canvas, sky, place, body);
      _paintMarks(canvas, size, sky, place, body);
      sky.isNight ? brush.moon(canvas, body) : brush.sun(canvas, body);
    }
    brush.dunes(
      canvas,
      size,
      horizon: horizon,
      ground: ground,
      mosque: showPath || sky == null,
    );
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
