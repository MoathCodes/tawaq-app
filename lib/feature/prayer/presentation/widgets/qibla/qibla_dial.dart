import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/prayer/domain/qibla.dart';
import 'package:tawaq/feature/prayer/presentation/qibla_labels.dart';

/// A round map with true north at the top and an arrow towards the Kaaba.
///
/// East is on the right in every language, as on a map.
class QiblaDial extends StatelessWidget {
  /// Creates a [QiblaDial].
  const new({required this.direction, super.key});

  /// Where the Qibla is.
  final QiblaDirection direction;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    return Semantics(
      image: true,
      label: l10n.qiblaDialLabel(
        qiblaBearingLabel(l10n, direction.bearing),
        compassPointName(l10n, direction.compassPoint),
      ),
      child: CustomPaint(
        painter: _DialPainter(
          bearing: direction.bearing,
          cardinals: [
            l10n.qiblaNorthShort,
            l10n.qiblaEastShort,
            l10n.qiblaSouthShort,
            l10n.qiblaWestShort,
          ],
          colors: theme.colors,
          textStyle: theme.typography.body.md,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const new({
    required this.bearing,
    required this.cardinals,
    required this.colors,
    required this.textStyle,
  });

  final double bearing;
  final List<String> cardinals;
  final FColors colors;
  final TextStyle textStyle;

  /// Unit vector for [degrees] clockwise from the top.
  static Offset _towards(double degrees) {
    final angle = degrees * math.pi / 180;
    return Offset(math.sin(angle), -math.cos(angle));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 1;
    // Flutter draws circles with 16-bit numbers on some graphics cards. From a
    // radius of about 180 they overflow and the outline fills a whole square,
    // so draw a small circle and scale it up.
    const unit = 64.0;
    final scale = radius / unit;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..drawCircle(Offset.zero, unit, Paint()..color = colors.card)
      ..drawCircle(
        Offset.zero,
        unit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 / scale
          ..color = colors.border,
      )
      ..restore();

    for (var degrees = 0; degrees < 360; degrees += 5) {
      final direction = _towards(degrees.toDouble());
      final major = degrees % 45 == 0;
      final medium = degrees % 15 == 0;
      canvas.drawLine(
        center + direction * radius * 0.96,
        center + direction * radius * (major ? 0.88 : (medium ? 0.91 : 0.93)),
        Paint()
          ..strokeWidth = major ? 2 : 1
          ..color = major ? colors.foreground : colors.mutedForeground,
      );
    }

    // The arc from north to the Qibla is the bearing itself.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.5),
      -math.pi / 2,
      bearing * math.pi / 180,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * 0.02
        ..color = colors.primary.withValues(alpha: 0.35),
    );

    final direction = _towards(bearing);
    final side = Offset(-direction.dy, direction.dx);
    final base = center + direction * radius * 0.56;
    canvas
      ..drawLine(
        center,
        base,
        Paint()
          ..strokeWidth = radius * 0.03
          ..strokeCap = StrokeCap.round
          ..color = colors.primary,
      )
      ..drawPath(
        Path()
          ..moveTo(
            (center + direction * radius * 0.7).dx,
            (center + direction * radius * 0.7).dy,
          )
          ..lineTo(
            (base + side * radius * 0.065).dx,
            (base + side * radius * 0.065).dy,
          )
          ..lineTo(
            (base - side * radius * 0.065).dx,
            (base - side * radius * 0.065).dy,
          )
          ..close(),
        Paint()..color = colors.primary,
      )
      ..drawCircle(center, radius * 0.045, Paint()..color = colors.primary);

    for (final (i, label) in cardinals.indexed) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: textStyle.copyWith(
            fontSize: radius * 0.1,
            height: 1,
            fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w600,
            color: i == 0 ? colors.foreground : colors.mutedForeground,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final at = center + _towards(i * 90) * radius * 0.79;
      painter
        ..paint(canvas, at - Offset(painter.width / 2, painter.height / 2))
        ..dispose();
    }

    _paintKaaba(canvas, center + direction * radius * 0.79, radius * 0.075);
  }

  /// A small Kaaba at the tip of the arrow, upright whatever the bearing.
  void _paintKaaba(Canvas canvas, Offset at, double half) {
    final box = Rect.fromCenter(center: at, width: half * 2, height: half * 2);
    canvas
      ..drawCircle(at, half * 1.7, Paint()..color = colors.card)
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(half * 0.2)),
        Paint()..color = const Color(0xFF1C1A17),
      )
      ..drawRect(
        Rect.fromLTWH(box.left, box.top + half * 0.45, half * 2, half * 0.32),
        Paint()..color = const Color(0xFFD9A93A),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(half * 0.2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFD9A93A),
      );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.bearing != bearing ||
      old.colors != colors ||
      old.textStyle != textStyle ||
      !listEquals(old.cardinals, cardinals);
}
