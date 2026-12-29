import 'package:flutter/widgets.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';

/// A column that builds one more of its [children] in every frame, for sections
/// of a page that start below the edge of the window.
///
/// With reduced motion all of them are there from the first frame.
class ColumnInSteps extends StatefulWidget {
  /// Creates a [ColumnInSteps].
  const new({required this.spacing, required this.children, super.key});

  /// The space between two sections.
  final double spacing;

  /// The sections, the ones in view first.
  final List<Widget> children;

  @override
  State<ColumnInSteps> createState() => _ColumnInStepsState();
}

class _ColumnInStepsState extends State<ColumnInSteps> {
  int _built = 1;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) _built = widget.children.length;
    if (_built < widget.children.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _built++);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.spacing,
      children: widget.children.take(_built).toList(),
    );
  }
}
