import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Eases to the new size of [child], or takes it at once with reduced motion.
///
/// An [AnimatedSize] of zero length marks itself dirty while it is laid out,
/// which Flutter reports as an error. So there is none in that case.
class SmoothSize extends StatelessWidget {
  /// Creates a [SmoothSize].
  const new({required this.alignment, required this.child, super.key});

  /// The side of [child] that stays in place.
  final AlignmentGeometry alignment;

  /// What changes size.
  final Widget child;

  @override
  Widget build(BuildContext context) => reduceMotion(context)
      ? child
      : AnimatedSize(
          duration: context.theme.durations.normal,
          curve: Curves.easeOutCubic,
          alignment: alignment,
          child: child,
        );
}
