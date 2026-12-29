import 'package:flutter/widgets.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/stepped_loop.dart';

/// A small three-bar "now playing" equalizer that animates while audio plays.
///
/// Bars pulse on a staggered loop, echoing the gold equalizer in the player
/// design. Purely decorative; [color] sets the bar color.
class RecitationEqualizer extends StatefulWidget {
  /// Creates a [RecitationEqualizer].
  const new({
    required this.color,
    this.animating = true,
    this.height = 14,
    this.barWidth = 2.5,
    this.gap = 2,
    super.key,
  });

  /// Bar color.
  final Color color;

  /// When false, bars stay static.
  final bool animating;

  /// Overall height of the tallest bar.
  final double height;

  /// Width of each bar.
  final double barWidth;

  /// Horizontal gap between bars.
  final double gap;

  @override
  State<RecitationEqualizer> createState() => _RecitationEqualizerState();
}

class _RecitationEqualizerState extends State<RecitationEqualizer> {
  final _loop = SteppedLoop(period: const Duration(milliseconds: 900));

  bool get _moving => widget.animating && !reduceMotion(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoop();
  }

  @override
  void didUpdateWidget(covariant RecitationEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLoop();
  }

  void _syncLoop() =>
      _loop.run(_moving && TickerMode.valuesOf(context).enabled);

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size(widget.barWidth * 3 + widget.gap * 2, widget.height),
      painter: _BarsPainter(
        loop: _loop,
        moving: _moving,
        color: widget.color,
        barWidth: widget.barWidth,
        gap: widget.gap,
        direction: Directionality.of(context),
      ),
    ),
  );
}

/// Draws the bars inside a box that never changes size, so a step repaints the
/// bars and nothing around them.
class _BarsPainter extends CustomPainter {
  new({
    required this.loop,
    required this.moving,
    required this.color,
    required this.barWidth,
    required this.gap,
    required this.direction,
  }) : super(repaint: loop);

  static const _phases = [0.0, 0.2, 0.4];

  final SteppedLoop loop;
  final bool moving;
  final Color color;
  final double barWidth;
  final double gap;

  /// The first bar stands where a line of text begins.
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final (i, phase) in _phases.indexed) {
      final t = (loop.value + phase) % 1.0;
      final scale = moving ? 0.3 + 0.7 * (t < 0.5 ? t * 2 : (1 - t) * 2) : 0.45;
      final height = size.height * scale;
      final along = i * (barWidth + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            direction == TextDirection.ltr
                ? along
                : size.width - along - barWidth,
            size.height - height,
            barWidth,
            height,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.loop != loop ||
      old.moving != moving ||
      old.color != color ||
      old.barWidth != barWidth ||
      old.gap != gap ||
      old.direction != direction;
}
