import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/theme/theme.dart';

/// One bordered control that holds a number between its step buttons.
class StepperFrame extends StatelessWidget {
  /// Creates a [StepperFrame].
  const new({required this.children, this.highlighted = false, super.key});

  /// Step buttons and the value, in reading order.
  final List<Widget> children;

  /// Marks a focused or unsaved value.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return AnimatedContainer(
      duration: reduceMotion(context) ? Duration.zero : theme.durations.fast,
      decoration: BoxDecoration(
        borderRadius: theme.radii.md,
        border: Border.all(
          color: highlighted ? theme.colors.primary : theme.colors.border,
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Step control for numeric fields, placed inside a [StepperFrame].
class NumericStepButton extends StatelessWidget {
  /// Creates a [NumericStepButton].
  const new({
    required this.icon,
    required this.enabled,
    required this.onPress,
    required this.label,
    super.key,
  });

  /// Icon shown inside the control (typically plus or minus).
  final IconData icon;

  /// Whether the button accepts presses.
  final bool enabled;

  /// Called when the user activates the control.
  final VoidCallback onPress;

  /// Name for the tooltip and screen readers.
  final String label;

  @override
  Widget build(BuildContext context) => AppTooltip(
    tipBuilder: (_, _) => Text(label),
    child: FButton.icon(
      variant: .ghost,
      size: .sm,
      semanticsLabel: label,
      onPress: enabled ? onPress : null,
      child: Icon(icon, size: 16),
    ),
  );
}
