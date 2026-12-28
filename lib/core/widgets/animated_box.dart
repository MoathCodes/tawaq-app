import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';

/// A box whose colour, border and size ease into a new state, such as hovered
/// or chosen.
///
/// A new theme is not a state: its colours arrive at once, with the text on
/// them. An [AnimatedContainer] would keep the old light fill under the new
/// light text until it caught up.
class AnimatedBox extends StatefulWidget {
  /// Creates an [AnimatedBox].
  const new({
    required this.duration,
    this.decoration,
    this.curve = Curves.linear,
    this.width,
    this.height,
    this.constraints,
    this.padding,
    this.alignment,
    this.clipBehavior = Clip.none,
    this.child,
    super.key,
  });

  /// How long a change takes. Without motion it takes no time.
  final Duration duration;

  /// Fill, border and corners.
  final Decoration? decoration;

  /// How a change speeds up and slows down.
  final Curve curve;

  /// Fixed width, when any.
  final double? width;

  /// Fixed height, when any.
  final double? height;

  /// Limits on the size.
  final BoxConstraints? constraints;

  /// Space around [child].
  final EdgeInsetsGeometry? padding;

  /// Where [child] stands in the box.
  final AlignmentGeometry? alignment;

  /// How [child] is cut at the corners.
  final Clip clipBehavior;

  /// What the box holds.
  final Widget? child;

  @override
  State<AnimatedBox> createState() => _AnimatedBoxState();
}

class _AnimatedBoxState extends State<AnimatedBox> {
  FColors? _colors;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final newTheme = _colors != null && _colors != colors;
    _colors = colors;
    return AnimatedContainer(
      duration: newTheme || reduceMotion(context)
          ? Duration.zero
          : widget.duration,
      curve: widget.curve,
      width: widget.width,
      height: widget.height,
      constraints: widget.constraints,
      padding: widget.padding,
      alignment: widget.alignment,
      decoration: widget.decoration,
      clipBehavior: widget.clipBehavior,
      child: widget.child,
    );
  }
}
