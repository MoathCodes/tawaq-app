import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';

/// A labelled switch whose track ends exactly on the row's edge.
///
/// Forui's switch paints its track a few pixels inside its own box, which
/// leaves it out of line with every other control in the same card.
class FlushSwitch extends StatelessWidget {
  /// Creates a [FlushSwitch].
  const new({
    required this.label,
    required this.value,
    required this.onChange,
    this.description,
    this.enabled = true,
    this.semanticsLabel,
    super.key,
  });

  /// What the switch controls. Clicking it toggles the switch.
  final Widget label;

  /// Optional supporting line.
  final Widget? description;

  /// Whether the setting is on.
  final bool value;

  /// Whether the setting can be changed.
  final bool enabled;

  /// Name read by screen readers when [label] is not enough on its own.
  final String? semanticsLabel;

  /// Called with the new state.
  final ValueChanged<bool> onChange;

  /// Clear space the switch paints around its track on every side.
  static const _switchInset = 4.0;

  @override
  Widget build(BuildContext context) => NonSelectable(
    child: MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: LayoutBuilder(
        // Lets the inset hang past the row so the track itself reaches the edge.
        builder: (context, constraints) => OverflowBox(
          fit: OverflowBoxFit.deferToChild,
          alignment: AlignmentDirectional.centerStart,
          minWidth: constraints.maxWidth + _switchInset,
          maxWidth: constraints.maxWidth + _switchInset,
          child: FSwitch(
            leadingLabel: true,
            enabled: enabled,
            value: value,
            onChange: onChange,
            semanticsLabel: semanticsLabel,
            label: label,
            description: description,
          ),
        ),
      ),
    ),
  );
}
