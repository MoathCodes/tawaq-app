import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/radii.dart';
import 'package:tawaq/theme/spacing.dart';
import 'package:tawaq/theme/surfaces.dart';

/// The three tab appearances used across the app.
///
/// [standard] is installed as `FThemeData.tabsStyle`, so a bare [FTabs] already
/// picks it up. The other two are opted into per call site:
///
/// ```dart
/// FTabs(style: context.theme.tabs.compact, children: [...]);
/// ```
class AppTabsStyles extends ThemeExtension<AppTabsStyles> {
  /// Creates an [AppTabsStyles] from explicit styles.
  const new({required this.standard, required this.compact});

  /// Derives the tab styles from the palette.
  factory inherit({
    required FColors colors,
    required FTypography typography,
    required FStyle style,
    required AppRadii radii,
  }) {
    // Track and indicator share `radii.md` across every variant. A concentric
    // inner radius would be tighter, but the pill reads as its own surface at
    // this scale and a squarer corner looks like a mistake next to the track.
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

    // One look at every density: a sunken track with the selected tab raised.
    final track = shape(colors.muted, colors.border);
    // Raised means lighter than the track, in dark palettes too.
    final light = colors.brightness == Brightness.light;
    final raised = shape(
      light
          ? colors.background
          : Color.alphaBlend(
              colors.foreground.withValues(alpha: 0.12),
              colors.muted,
            ),
      colors.border.faded(0.6),
      shadows: [
        BoxShadow(
          color: colors.barrier.withValues(alpha: 0.05),
          blurRadius: 6,
          offset: const Offset(0, 1),
        ),
      ],
    );

    FTabsStyle build({
      required Decoration decoration,
      required Decoration indicatorDecoration,
      required TextStyle labelTextStyle,
      EdgeInsets padding = const EdgeInsets.all(3),
      double minHeight = 30,
      double spacing = AppSpacing.md,
    }) => FTabsStyle(
      decoration: decoration,
      indicatorDecoration: indicatorDecoration,
      labelTextStyle: FVariants.from(
        labelTextStyle.copyWith(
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
      padding: padding,
      minHeight: minHeight,
      spacing: spacing,
    );

    return AppTabsStyles(
      standard: build(
        decoration: track,
        indicatorDecoration: raised,
        labelTextStyle: typography.body.sm,
      ),
      compact: build(
        decoration: track,
        indicatorDecoration: raised,
        labelTextStyle: typography.body.sm,
        // Compact tabs drive state that renders elsewhere, so their own
        // content slot is empty and needs no gap below the bar.
        spacing: 0,
      ),
    );
  }

  /// Tabs on a page or card surface. Also the app-wide default.
  final FTabsStyle standard;

  /// [standard] with no room for content below the bar, for headers and dialogs
  /// where the bar changes something elsewhere.
  final FTabsStyle compact;

  @override
  AppTabsStyles copyWith({FTabsStyle? standard, FTabsStyle? compact}) =>
      AppTabsStyles(
        standard: standard ?? this.standard,
        compact: compact ?? this.compact,
      );

  @override
  AppTabsStyles lerp(AppTabsStyles? other, double t) {
    if (other == null) return this;
    return AppTabsStyles(
      standard: standard.lerp(other.standard, t),
      compact: compact.lerp(other.compact, t),
    );
  }
}
