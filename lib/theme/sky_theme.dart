import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// [base] recoloured for controls that sit on the sky, which is dark in light
/// themes too. With a [tone], the controls suit that sky and not the palette's.
FThemeData buildSkyTheme(
  FThemeData base, {
  required bool touch,
  SkyTone? tone,
}) {
  final shown = tone?.inPalette(base.surfaces);
  final surfaces = base.surfaces.copyWith(
    skyTop: shown?.top,
    skyBottom: shown?.stageFloor,
  );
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
  final style = FStyle.inherit(
    colors: colors,
    typography: typography,
    touch: touch,
  );
  final tabs = AppTabsStyles.inherit(
    colors: colors,
    typography: typography,
    style: style,
    radii: base.radii,
  );
  return FThemeData(
    colors: colors,
    touch: touch,
    typography: typography,
    style: style,
    icons: base.icons,
    tabsStyle: tabs.standard,
    extensions: [base.radii, base.durations, tabs, surfaces],
  );
}
