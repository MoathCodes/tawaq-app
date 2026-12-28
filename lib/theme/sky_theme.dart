import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// [base] recoloured for controls that sit on the sky, which is dark in light
/// themes too.
FThemeData buildSkyTheme(FThemeData base, {required bool touch}) {
  final surfaces = base.surfaces;
  Color lifted(double by) =>
      Color.lerp(surfaces.skyBottom, surfaces.skyInk, by)!;
  final colors = base.colors.copyWith(
    brightness: Brightness.dark,
    background: surfaces.skyTop,
    foreground: surfaces.skyInk,
    primary: surfaces.skyAccent,
    primaryForeground: surfaces.skyTop,
    secondary: lifted(0.1),
    secondaryForeground: surfaces.skyInk,
    muted: lifted(0.1),
    mutedForeground: surfaces.skyInkMuted,
    card: lifted(0.06),
    border: lifted(0.24),
  );
  final typeface = FTypeface.inherit(
    colors: colors,
    touch: touch,
    fontFamily: FontFamily.iBMPlexSansArabic,
  );
  final typography = FTypography(display: typeface, body: typeface).scale(
    sizeScalar: base.typography.body.md.fontSize! / typeface.md.fontSize!,
  );
  return FThemeData(
    colors: colors,
    touch: touch,
    typography: typography,
    icons: base.icons,
    extensions: [base.radii, base.durations, surfaces],
  );
}
