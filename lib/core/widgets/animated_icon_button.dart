import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';

/// An icon button that turns one icon into another when its state changes.
class AnimatedIconButton extends StatelessWidget {
  /// Creates an animated icon button.
  const new({
    required this.primaryIcon,
    required this.secondaryIcon,
    required this.isSecondaryActive,
    super.key,
    this.onPressed,
    this.variant,
    this.size = FButtonSizeVariant.md,
    this.iconSize = 20,
    this.animationDuration = const Duration(milliseconds: 250),
  });

  /// The icon to display when the button is in its primary state.
  final IconData primaryIcon;

  /// The icon to display when the button is in its secondary state.
  final IconData secondaryIcon;

  /// Whether the secondary icon is active.
  final bool isSecondaryActive;

  /// The callback that is called when the button is tapped.
  final VoidCallback? onPressed;

  /// The size of the icon.
  final double iconSize;

  /// The duration of the animation.
  final Duration animationDuration;

  /// The variant of the button.
  final FButtonVariant? variant;

  /// The button size. Defaults to [FButtonSizeVariant.md].
  final FButtonSizeVariant size;

  @override
  Widget build(BuildContext context) => NonSelectable(
    child: FButton(
      variant: variant ?? .ghost,
      size: size,
      onPress: onPressed,
      child: AnimatedSwitcher(
        duration: reduceMotion(context) ? Duration.zero : animationDuration,
        // Each icon turns into place and always settles upright.
        transitionBuilder: (child, animation) => RotationTransition(
          turns: Tween(begin: -0.25, end: 0.0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          isSecondaryActive ? secondaryIcon : primaryIcon,
          key: ValueKey(isSecondaryActive),
          size: iconSize,
        ),
      ),
    ),
  );
}
