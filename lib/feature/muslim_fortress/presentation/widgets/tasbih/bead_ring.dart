import 'dart:async';
import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/pulse_ring.dart';

/// Beads on the string when there is no target to count to.
const kEndlessBeads = 33;

/// Beyond this many, a bead stands for more than one count.
const kMostBeads = 100;

/// A string of prayer beads that is counted by pressing it.
///
/// Each count carries one bead across the gap in the string. When a round is
/// full, the next count brings the beads back.
class BeadRing extends StatefulWidget {
  /// Creates the ring.
  const new({
    required this.size,
    required this.count,
    required this.inRound,
    required this.target,
    required this.semanticsLabel,
    required this.onPress,
    required this.child,
    this.focusNode,
    super.key,
  });

  /// Width and height.
  final double size;

  /// Everything counted so far. A higher one sends a ring outwards.
  final int count;

  /// Counted in this round.
  final int inRound;

  /// Counts in a round, or zero without a target.
  final int target;

  /// Announced on every count.
  final String semanticsLabel;

  /// Counts once.
  final VoidCallback onPress;

  /// What the ring surrounds.
  final Widget child;

  /// Focus owned by the page that reads the counting keys.
  final FocusNode? focusNode;

  /// Beads drawn for [target].
  static int beadsFor(int target) =>
      target == 0 ? kEndlessBeads : math.min(target, kMostBeads);

  /// Beads carried over after [inRound] counts towards [target].
  static double carried(int inRound, int target) {
    final beads = beadsFor(target);
    if (target == 0) {
      return inRound == 0 ? 0 : ((inRound - 1) % beads + 1).toDouble();
    }
    return inRound * beads / target;
  }

  @override
  State<BeadRing> createState() => _BeadRingState();
}

class _BeadRingState extends State<BeadRing>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  bool get _full => widget.target > 0 && widget.inRound == widget.target;

  @override
  void didUpdateWidget(BeadRing old) {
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
    return Semantics(
      liveRegion: true,
      label: widget.semanticsLabel,
      child: FTappable(
        key: const ValueKey('fortress-counter'),
        focusNode: widget.focusNode,
        onPress: widget.onPress,
        builder: (context, states, _) => TweenAnimationBuilder<double>(
          tween: Tween(end: BeadRing.carried(widget.inRound, widget.target)),
          duration: still ? Duration.zero : const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (context, carried, child) => CustomPaint(
            painter: _BeadsPainter(
              beads: BeadRing.beadsFor(widget.target),
              carried: carried,
              pulse: _pulse,
              full: _full,
              accent: theme.colors.primary,
              ink: theme.colors.foreground,
              focused: states.contains(FTappableVariant.primaryFocused),
            ),
            child: child,
          ),
          child: SizedBox.square(
            dimension: widget.size,
            child: Center(child: ExcludeSemantics(child: widget.child)),
          ),
        ),
      ),
    );
  }
}

class _BeadsPainter extends CustomPainter {
  const new({
    required this.beads,
    required this.carried,
    required this.pulse,
    required this.full,
    required this.accent,
    required this.ink,
    required this.focused,
  }) : super(repaint: pulse);

  final int beads;

  /// Beads on the counted side. The last one may be on its way.
  final double carried;
  final Animation<double> pulse;
  final bool full;
  final Color accent;
  final Color ink;
  final bool focused;

  /// Where the string is tied: at the bottom, where the tassel hangs.
  static const _knot = math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    // Room for the tassel under the ring.
    final radius = size.width / 2 - 20;
    // The knot takes a place, and the gap takes three.
    final step = 2 * math.pi / (beads + 4);
    final bead = math.min(15, radius * math.sin(step / 2) * 0.94).toDouble();
    Offset at(double places) =>
        centre + Offset.fromDirection(_knot + places * step, radius);

    if (pulse.value < 1) {
      final t = Curves.easeOutCubic.transform(pulse.value);
      paintPulseRing(
        canvas,
        centre: centre,
        radius: radius + (full ? 64 : 34) * t,
        width: (full ? 5 : 2.5) * (1 - t) + 0.5,
        color: accent.withValues(alpha: 0.45 * (1 - t)),
      );
    }
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (focused ? accent : ink).withValues(
          alpha: focused ? 0.8 : 0.3,
        ),
    );
    _paintTassel(canvas, at(0));

    for (var i = 0; i < beads; i++) {
      // 0 waits beyond the gap, 1 has been carried over.
      final over = (carried - i).clamp(0.0, 1.0);
      final centre = at(1 + i + 3 * (1 - over));
      // The string is parted in thirds, as real ones are.
      final divider = beads == 99 && (i == 32 || i == 65);
      _paintBead(
        canvas,
        centre,
        divider ? bead * 1.25 : bead,
        Color.lerp(ink.withValues(alpha: 0.26), accent, over)!,
        over,
      );
    }
  }

  void _paintBead(
    Canvas canvas,
    Offset at,
    double radius,
    Color color,
    double lit,
  ) => canvas
    ..drawCircle(at, radius, Paint()..color = color)
    // Light from above gives it a round face.
    ..drawCircle(
      at.translate(-radius * 0.28, -radius * 0.32),
      radius * 0.42,
      Paint()..color = Colors.white.withValues(alpha: 0.14 + 0.26 * lit),
    );

  void _paintTassel(Canvas canvas, Offset at) {
    final paint = Paint()
      ..color = accent
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: at.translate(0, 2), width: 9, height: 16),
        const Radius.circular(5),
      ),
      paint,
    );
    for (final spread in const [-4.0, 0.0, 4.0]) {
      canvas.drawLine(
        at.translate(0, 9),
        at.translate(spread, 19),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BeadsPainter old) =>
      old.beads != beads ||
      old.carried != carried ||
      old.pulse != pulse ||
      old.full != full ||
      old.accent != accent ||
      old.ink != ink ||
      old.focused != focused;
}
