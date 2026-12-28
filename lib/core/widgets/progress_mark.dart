import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// A round mark that fills as something gets done, and ends as a tick.
///
/// Decorative: give the control around it a label that says the same.
class ProgressMark extends StatelessWidget {
  /// Creates a mark.
  const new({
    required this.value,
    this.icon,
    this.size = 36,
    this.emphasized = false,
    super.key,
  });

  /// Done part, 0 to 1.
  final double value;

  /// Shown until it is done.
  final IconData? icon;

  /// Width and height.
  final double size;

  /// Whether this is the one to do now.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final done = value >= 1;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0, 1)),
      duration: reduceMotion(context) ? Duration.zero : theme.durations.slow,
      curve: Curves.easeOutCubic,
      builder: (context, shown, child) => CustomPaint(
        painter: _RingPainter(
          value: shown,
          fill: done
              ? colors.primary
              : colors.primary.withValues(alpha: emphasized ? 0.12 : 0),
          track: emphasized
              ? colors.primary.withValues(alpha: 0.35)
              : colors.border,
          arc: colors.primary,
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Icon(
          done ? FLucideIcons.check : icon,
          size: size * 0.5,
          color: done
              ? colors.primaryForeground
              : emphasized
              ? colors.primary
              : colors.mutedForeground,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const new({
    required this.value,
    required this.fill,
    required this.track,
    required this.arc,
  });

  final double value;
  final Color fill;
  final Color track;
  final Color arc;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = (Offset.zero & size).deflate(1);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(circle, Paint()..color = fill)
      ..drawOval(
        circle,
        stroke
          ..strokeWidth = 1.5
          ..color = track,
      );
    if (value <= 0) return;
    canvas.drawArc(
      circle,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      stroke
        ..strokeWidth = 2.5
        ..color = arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.fill != fill ||
      old.track != track ||
      old.arc != arc;
}
