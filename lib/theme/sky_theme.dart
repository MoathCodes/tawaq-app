import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// The sky themes made from a base theme, the last used at the end. They go away
/// with their base, when the user picks another look.
final _made = Expando<Map<Object, FThemeData>>();

/// A chapter, its card and its bar need one each. The welcome screen passes
/// through many while it moves.
const _keptThemes = 4;

/// [base] recoloured for controls that sit on the sky, which is dark in light
/// themes too. With a [tone], the controls suit that sky and not the palette's.
///
/// Making a theme takes several milliseconds, so the last few are kept.
FThemeData buildSkyTheme(
  FThemeData base, {
  required bool touch,
  SkyTone? tone,
}) {
  final shown = tone?.inPalette(base.surfaces);
  final made = _made[base] ??= {};
  final key = (touch, shown?.top, shown?.stageFloor);
  final theme =
      made.remove(key) ??
      _buildSkyTheme(
        base,
        touch: touch,
        top: shown?.top,
        floor: shown?.stageFloor,
      );
  if (made.length >= _keptThemes) made.remove(made.keys.first);
  return made[key] = theme;
}

FThemeData _buildSkyTheme(
  FThemeData base, {
  required bool touch,
  required Color? top,
  required Color? floor,
}) {
  final surfaces = base.surfaces.copyWith(skyTop: top, skyBottom: floor);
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
  final tabsStyle = buildTabsStyle(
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
    tabsStyle: tabsStyle,
    extensions: [base.radii, base.durations, surfaces],
  );
}
