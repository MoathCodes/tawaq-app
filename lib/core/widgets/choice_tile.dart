import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/theme/theme.dart';

/// One of several tiles, where one is chosen.
///
/// The chosen one has the app's chosen tint and a border in the main colour.
class ChoiceTile extends StatelessWidget {
  /// Creates a [ChoiceTile].
  const new({
    required this.label,
    required this.selected,
    required this.onPress,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
    super.key,
  });

  /// Announced name.
  final String label;

  /// Whether this is the chosen tile.
  final bool selected;

  /// Called when the tile is picked. Null while it cannot be.
  final VoidCallback? onPress;

  /// Space around [child].
  final EdgeInsets padding;

  /// What the tile shows.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return FTappable.static(
      selected: selected,
      semanticsLabel: label,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, child) => Opacity(
        opacity: onPress == null ? 0.4 : 1,
        child: FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedBox(
            duration: theme.durations.fast,
            padding: padding,
            decoration: BoxDecoration(
              color: selected
                  ? theme.surfaces.selected
                  : theme.colors.foreground.withValues(
                      alpha:
                          onPress != null &&
                              states.contains(FTappableVariant.hovered)
                          ? 0.05
                          : 0,
                    ),
              borderRadius: theme.radii.md,
              border: Border.all(
                color: selected
                    ? theme.colors.primary
                    : theme.surfaces.hairline,
              ),
            ),
            child: child,
          ),
        ),
      ),
      child: NonSelectable(child: child),
    );
  }
}
