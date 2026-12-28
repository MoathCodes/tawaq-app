import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/radii.dart';
import 'package:tawaq/theme/surfaces.dart';

/// The one look of every tab bar: a sunken track with the chosen tab raised.
///
/// Installed as `FThemeData.tabsStyle`, and worn by `SegmentedChoice`.
FTabsStyle buildTabsStyle({
  required FColors colors,
  required FTypography typography,
  required FStyle style,
  required AppRadii radii,
}) {
  // Track and chosen tab share one radius. A squarer tab looks like a mistake
  // next to its track at this size.
  ShapeDecoration shape(
    Color color,
    Color borderColor, {
    List<BoxShadow>? shadows,
  }) => ShapeDecoration(
    shape: RoundedSuperellipseBorder(
      side: BorderSide(color: borderColor, width: style.borderWidth),
      borderRadius: radii.md,
    ),
    color: color,
    shadows: shadows,
  );

  // Raised means lighter than the track, in dark palettes too.
  final raised = colors.brightness == Brightness.light
      ? colors.background
      : Color.alphaBlend(
          colors.foreground.withValues(alpha: 0.12),
          colors.muted,
        );

  return FTabsStyle(
    decoration: shape(colors.muted, colors.border),
    indicatorDecoration: shape(
      raised,
      colors.border.faded(0.6),
      shadows: [
        BoxShadow(
          color: colors.barrier.withValues(alpha: 0.05),
          blurRadius: 6,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    labelTextStyle: FVariants.from(
      typography.body.sm.copyWith(
        fontWeight: FontWeight.w500,
        color: colors.mutedForeground,
      ),
      variants: {
        [.selected]: .delta(
          color: colors.foreground,
          fontWeight: FontWeight.w600,
        ),
      },
    ),
    focusedOutlineStyle: style.focusedOutlineStyle,
    padding: const EdgeInsets.all(3),
    minHeight: 30,
  );
}
