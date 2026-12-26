import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// One option of a [SegmentedChoice].
class SegmentedOption<T> {
  /// Creates an option.
  const new({required this.value, required this.label, this.icon});

  /// Value reported when this option is picked.
  final T value;

  /// Visible and announced name.
  final String label;

  /// Optional leading icon.
  final IconData? icon;
}

/// Two to four short choices on one track, with exactly one selected.
class SegmentedChoice<T> extends StatelessWidget {
  /// Creates a segmented choice.
  const new({
    required this.options,
    required this.value,
    required this.onChange,
    super.key,
  });

  /// Choices in display order.
  final List<SegmentedOption<T>> options;

  /// Selected value, or null while it is loading.
  final T? value;

  /// Called with a newly picked value. Null disables the control.
  final ValueChanged<T>? onChange;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Opacity(
      opacity: onChange == null ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: theme.tabsStyle.decoration,
        child: Row(
          children: [
            for (final option in options)
              Expanded(
                child: _Segment(
                  label: option.label,
                  icon: option.icon,
                  selected: option.value == value,
                  onPress: onChange == null || option.value == value
                      ? null
                      : () => onChange!(option.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPress,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      selected: selected,
      semanticsLabel: label,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        final ink = selected || hovered
            ? colors.foreground
            : colors.mutedForeground;
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            constraints: const BoxConstraints(minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: selected ? theme.tabsStyle.indicatorDecoration : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                if (icon != null)
                  Icon(icon, size: 16, color: selected ? colors.primary : ink),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.sm.copyWith(
                      color: ink,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
