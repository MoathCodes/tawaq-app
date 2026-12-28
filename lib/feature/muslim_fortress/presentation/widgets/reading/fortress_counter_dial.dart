import 'dart:async';
import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/pulse_ring.dart';
import 'package:tawaq/theme/theme.dart';

/// The round counting button with its progress ring.
///
/// Focus reading and the tasbih page both count with it.
///
/// Each new [count] sends a ring outwards from it.
class FortressCounterDial extends StatefulWidget {
  /// Creates a counter dial.
  const new({
    required this.size,
    required this.progress,
    required this.count,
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

  /// What has been counted so far.
  final int count;

  /// Announced on every count.
  final String semanticsLabel;

  /// Counts once. Null while there is nothing to count.
  final VoidCallback? onPress;

  /// What the dial shows, from top to bottom.
  final List<Widget> children;

  /// Focus owned by the page that reads the counting keys.
  final FocusNode? focusNode;

  @override
  State<FortressCounterDial> createState() => _FortressCounterDialState();
}

class _FortressCounterDialState extends State<FortressCounterDial>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  @override
  void didUpdateWidget(FortressCounterDial old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !reduceMotion(context)) {
      unawaited(_pulse.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final still = reduceMotion(context);
    return CustomPaint(
      painter: _PulsePainter(_pulse, theme.colors.primary),
      child: _dial(context, theme, still: still),
    );
  }

  Widget _dial(BuildContext context, FThemeData theme, {required bool still}) {
    final FortressCounterDial(
      :size,
      :progress,
      :semanticsLabel,
      :focusNode,
      :onPress,
      :children,
    ) = widget;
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

/// A ring that leaves the dial and fades.
class _PulsePainter extends CustomPainter {
  const new(this.pulse, this.color) : super(repaint: pulse);

  final Animation<double> pulse;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (pulse.value >= 1) return;
    final t = Curves.easeOutCubic.transform(pulse.value);
    paintPulseRing(
      canvas,
      centre: size.center(Offset.zero),
      radius: size.width / 2 + 26 * t,
      width: 3 * (1 - t) + 0.5,
      color: color.withValues(alpha: 0.5 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_PulsePainter old) =>
      old.pulse != pulse || old.color != color;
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
