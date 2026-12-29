import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Turns [child] into the still, quiet shapes of what is on its way.
///
/// For a widget that can lay itself out before its content is there. Other
/// places draw their own shapes with `LoadingBones`.
class FSkeletonizer extends StatelessWidget {
  /// Creates an [FSkeletonizer].
  const new({required this.child, this.enabled = true, super.key});

  /// The widget to show as shapes while [enabled].
  final Widget child;

  /// Whether the content is still on its way.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final colors = context.theme.colors;
    return Skeletonizer(
      effect: SolidColorEffect(color: colors.muted),
      containersColor: colors.muted,
      child: child,
    );
  }
}
