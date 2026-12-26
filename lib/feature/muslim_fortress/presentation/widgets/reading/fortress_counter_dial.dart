import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// The round counting button with its progress ring.
///
/// Focus reading and the tasbih page both count with it.
class FortressCounterDial extends StatelessWidget {
  /// Creates a counter dial.
  const new({
    required this.size,
    required this.progress,
    required this.semanticsLabel,
    required this.onPress,
    required this.children,
    this.focusNode,
    super.key,
  });

  /// Width and height of the button.
  final double size;

  /// Filled part of the ring, from zero to one.
  final double progress;

  /// Announced on every count.
  final String semanticsLabel;

  /// Counts once. Null while there is nothing to count.
  final VoidCallback? onPress;

  /// What the dial shows, from top to bottom.
  final List<Widget> children;

  /// Focus owned by the page that reads the counting keys.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final still = reduceMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: progress),
      duration: still ? Duration.zero : theme.durations.fast,
      builder: (context, progress, _) => Semantics(
        liveRegion: true,
        label: semanticsLabel,
        child: FTappable(
          key: const ValueKey('fortress-counter'),
          focusNode: focusNode,
          onPress: onPress,
          builder: (context, states, _) => AnimatedScale(
            scale: states.contains(FTappableVariant.pressed) && !still
                ? .97
                : 1,
            duration: still ? Duration.zero : theme.durations.instant,
            child: Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: states.contains(FTappableVariant.hovered)
                    ? theme.colors.secondary
                    : theme.colors.secondary.withValues(alpha: .55),
                border: states.contains(FTappableVariant.focused)
                    ? Border.all(color: theme.colors.primary, width: 2)
                    : null,
              ),
              child: CustomPaint(
                painter: _CounterRing(
                  progress: progress,
                  track: theme.colors.border,
                  active: theme.colors.primary,
                ),
                child: Center(
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterRing extends CustomPainter {
  const _CounterRing({
    required this.progress,
    required this.track,
    required this.active,
  });
  final double progress;
  final Color track;
  final Color active;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(rect.deflate(3), paint..color = track);
    if (progress > 0)
      canvas.drawArc(
        rect.deflate(3),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        paint..color = active,
      );
  }

  @override
  bool shouldRepaint(_CounterRing old) =>
      old.progress != progress || old.track != track || old.active != active;
}
