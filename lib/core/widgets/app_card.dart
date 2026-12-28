import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/theme/theme.dart';

/// The app's card: one surface, one corner, one hover and one selected look.
///
/// With [onPress] the whole card opens something. Buttons inside it keep their
/// own presses.
class AppCard extends StatelessWidget {
  /// Creates an [AppCard].
  const new({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onPress,
    this.selected = false,
    this.semanticsLabel,
    this.semanticsExpanded,
    this.excludeSemantics = false,
    this.focusNode,
    this.color,
    super.key,
  });

  /// The card's content.
  final Widget child;

  /// Space between the edge and [child].
  final EdgeInsetsGeometry padding;

  /// Opens what the card stands for.
  final VoidCallback? onPress;

  /// Whether the card is the open or chosen one.
  final bool selected;

  /// Announced name of a card with [onPress].
  final String? semanticsLabel;

  /// Whether the card is open, for one that opens in place.
  final bool? semanticsExpanded;

  /// Whether [semanticsLabel] replaces what [child] announces.
  final bool excludeSemantics;

  /// Keyboard focus of a card with [onPress].
  final FocusNode? focusNode;

  /// Surface, when the card lies on another card.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final onPress = this.onPress;
    if (onPress == null) return _surface(context);
    // Static: a card this wide must not shrink while it is pressed.
    return FTappable.static(
      focusNode: focusNode,
      selected: selected,
      semanticsLabel: semanticsLabel,
      semanticsExpanded: semanticsExpanded,
      excludeSemantics: excludeSemantics,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        style: FFocusedOutlineStyleDelta.delta(
          borderRadius: context.theme.radii.lg,
        ),
        // A press anywhere opens the card, so its text cannot be selected.
        child: NonSelectable(
          child: _surface(
            context,
            hovered: states.contains(FTappableVariant.hovered),
          ),
        ),
      ),
    );
  }

  /// How the card looks, for one that is part of a scrolling list.
  static BoxDecoration decoration(
    FThemeData theme, {
    Color? color,
    bool selected = false,
    bool hovered = false,
  }) {
    final colors = theme.colors;
    final surface = color ?? colors.card;
    return BoxDecoration(
      color: selected
          ? Color.alphaBlend(colors.primary.withValues(alpha: .04), surface)
          : hovered
          ? Color.alphaBlend(colors.secondary.withValues(alpha: .4), surface)
          : surface,
      borderRadius: theme.radii.lg,
      border: Border.all(
        color: selected
            ? colors.primary
            : hovered
            ? colors.mutedForeground.withValues(alpha: .55)
            : theme.surfaces.hairline,
      ),
    );
  }

  Widget _surface(BuildContext context, {bool hovered = false}) {
    final theme = context.theme;
    return AnimatedBox(
      duration: theme.durations.instant,
      padding: padding,
      // A list that reaches the edge must not paint over the round corners.
      clipBehavior: padding == EdgeInsets.zero ? Clip.antiAlias : Clip.none,
      decoration: decoration(
        theme,
        color: color,
        selected: selected,
        hovered: hovered,
      ),
      child: child,
    );
  }
}
