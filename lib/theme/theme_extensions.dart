import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/durations.dart';
import 'package:tawaq/theme/radii.dart';
import 'package:tawaq/theme/surfaces.dart';

/// Convenience extension on [FThemeData] for accessing app design tokens.
///
/// Example:
/// ```dart
/// final radii = context.theme.radii;
/// final durations = context.theme.durations;
/// ```
extension AppTokensExtension on FThemeData {
  /// Access the [AppRadii] theme extension.
  AppRadii get radii => extension<AppRadii>();

  /// Access the [AppDurations] theme extension.
  AppDurations get durations => extension<AppDurations>();

  /// Access the [AppSurfaces] theme extension.
  AppSurfaces get surfaces => extension<AppSurfaces>();

  /// checks if the current theme is dark mode.
  bool get isDark => colors.brightness == .dark;
}

/// Shared transparent-thumb divider style for feature split panes.
FResizableDividerStyleDelta splitPaneDividerStyle(BuildContext context) {
  return const FResizableDividerStyleDelta.delta(
    thumbStyle: FResizableDividerThumbStyleDelta.delta(
      decoration: DecorationDelta.boxDelta(
        border: Border.fromBorderSide(BorderSide(color: Colors.transparent)),
      ),
    ),
  );
}

/// Style of a tile group where one tile is chosen: it has the chosen tint.
///
/// A group where several can be ticked stays plain, or it would be one slab.
FTileGroupStyleDelta pickOneTileStyle(BuildContext context) => .delta(
  tileStyles: .delta([
    .all(
      .delta(
        contentDecoration: .delta([
          .exact({
            .selected,
          }, .shapeDelta(color: context.theme.surfaces.selected)),
        ]),
      ),
    ),
  ]),
);
