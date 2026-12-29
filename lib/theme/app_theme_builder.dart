import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/desktop/omarchy_theme_source.dart';
import 'package:tawaq/core/utils/platform_brightness_provider.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/omarchy_theme.dart';
import 'package:tawaq/theme/omarchy_theme_provider.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

part 'app_theme_builder.g.dart';

bool _isTouchThemePlatform() =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.fuchsia);

/// Builds the root [FThemeData] with palette, density, text scale, app font,
/// and the app's tab styles.
FThemeData buildAppTheme({
  required AppPalette palette,
  required ThemeMode themeMode,
  required bool touch,
  required double textScale,
  OmarchyThemeSnapshot? omarchyTheme,
  Brightness platformBrightness = Brightness.light,
}) {
  final fallbackPalette = palette == AppPalette.omarchy
      ? AppPalette.manuscript
      : palette;
  final effectiveMode = themeMode == ThemeMode.system
      ? (platformBrightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light)
      : themeMode;
  final base = resolveColorScheme(fallbackPalette, effectiveMode, touch: touch);
  final chosen =
      palette == AppPalette.omarchy && omarchyTheme?.isAvailable == true
      ? buildOmarchyColors(omarchyTheme!)
      : palette == AppPalette.neutral && effectiveMode == ThemeMode.light
      // Forui's own grey is too faint on a chosen row.
      ? base.colors.copyWith(mutedForeground: const Color(0xFF5E5E62))
      : base.colors;
  // Forui brightens a button under the pointer so far that its label fades.
  final colors = chosen.brightness == Brightness.light
      ? chosen.copyWith(hoverLighten: 0.03)
      : chosen;
  final typeface = FTypeface.inherit(
    colors: colors,
    touch: touch,
    fontFamily: FontFamily.iBMPlexSansArabic,
  );
  final typography = FTypography(
    display: typeface,
    body: typeface,
  ).scale(sizeScalar: textScale);
  final style = FStyle.inherit(
    colors: colors,
    typography: typography,
    touch: touch,
  );

  const radii = AppRadii.standard();
  final tabsStyle = buildTabsStyle(
    colors: colors,
    typography: typography,
    style: style,
    radii: radii,
  );

  final surfaces = AppSurfaces.inherit(colors: colors, palette: palette);

  final theme = FThemeData(
    colors: colors,
    touch: touch,
    typography: typography,
    style: style,
    icons: base.icons,
    tabsStyle: tabsStyle,
    switchStyle: _switchStyle(colors, style),
    extensions: [radii, const AppDurations.standard(), surfaces],
  );
  final hover = Color.alphaBlend(
    colors.foreground.withValues(alpha: 0.05),
    colors.card,
  );
  final tile = FTileStyleDelta.delta(
    // Forui's own tint would make the row under the pointer stronger than the
    // chosen one.
    contentDecoration: .delta([
      .match({.hovered}, .shapeDelta(color: hover)),
      .match({.pressed}, .shapeDelta(color: hover)),
    ]),
    // Forui sets the second line of a row in 10 px, below every other text.
    contentStyle: .delta(
      subtitleTextStyle: .delta([
        .all(.delta(fontSize: typography.body.xs.fontSize)),
      ]),
      suffixIconStyle: .delta([
        .exact({.selected}, .delta(color: colors.primary)),
      ]),
    ),
  );
  // Forui deepens a delete button under the pointer but not its label.
  final deletingFill = theme.buttonStyles.destructive.base.decoration.resolve({
    FTappableVariant.hovered,
  }) as ShapeDecoration;
  final deleting = readableForeground(
    background: Color.alphaBlend(deletingFill.color!, colors.card),
    candidates: [
      Color.lerp(colors.destructive, colors.foreground, 0.35)!,
      colors.foreground,
    ],
  );
  return theme.copyWith(
    buttonStyles: theme.buttonStyles.apply([
      .exact(
        {.destructive},
        .delta([
          .all(
            .delta(
              contentStyle: .delta(
                textStyle: .delta([
                  .exact({.hovered, .pressed}, .delta(color: deleting)),
                ]),
                iconStyle: .delta([
                  .exact({.hovered, .pressed}, .delta(color: deleting)),
                ]),
              ),
              iconContentStyle: .delta(
                iconStyle: .delta([
                  .exact({.hovered, .pressed}, .delta(color: deleting)),
                ]),
              ),
            ),
          ),
        ]),
      ),
    ]),
    // The open page of a list is marked like any other chosen option.
    paginationStyle: .delta(
      itemDecoration: .delta([
        .match({.selected}, .shapeDelta(color: surfaces.selected)),
      ]),
      itemTextStyle: .delta([
        .match({
          .selected,
        }, .delta(color: colors.foreground, fontWeight: FontWeight.w600)),
      ]),
    ),
    // Forui's own track is the secondary colour, which some cards have too.
    sliderStyles: .delta([
      .all(
        .delta(
          inactiveColor: .delta([
            .all(Color.lerp(colors.secondary, colors.foreground, 0.1)!),
          ]),
        ),
      ),
    ]),
    tileStyles: .delta([.all(tile)]),
    // A group carries its own copy of the tile style.
    tileGroupStyle: .delta(tileStyles: .delta([.all(tile)])),
  );
}

/// Appearance-only theme (palette + mode + density), excluding text scale.
@riverpod
FThemeData appThemeData(Ref ref) {
  final palette = ref.watch(
    themeProvider.select((t) => t.value?.appPalette ?? AppPalette.manuscript),
  );
  final themeMode = ref.watch(
    themeProvider.select((t) => t.value?.themeMode ?? ThemeMode.system),
  );
  final omarchyTheme = ref.watch(omarchyThemeProvider).value;
  return buildAppTheme(
    palette: palette,
    themeMode: themeMode,
    platformBrightness:
        ref.watch(platformBrightnessProvider).value ??
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    touch: _isTouchThemePlatform(),
    textScale: 1,
    omarchyTheme: omarchyTheme,
  );
}

/// Applies persisted app text scale on top of [appThemeDataProvider].
@riverpod
FThemeData appThemeWithTextScale(Ref ref) {
  final scale = ref.watch(
    themeProvider.select(
      (t) => (t.value ?? ThemePrefs.defaults()).appTextScale.scalar,
    ),
  );
  return buildAppTheme(
    palette: ref.watch(
      themeProvider.select((t) => t.value?.appPalette ?? AppPalette.manuscript),
    ),
    themeMode: ref.watch(
      themeProvider.select((t) => t.value?.themeMode ?? ThemeMode.system),
    ),
    platformBrightness:
        ref.watch(platformBrightnessProvider).value ??
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    touch: _isTouchThemePlatform(),
    textScale: scale,
    omarchyTheme: ref.watch(omarchyThemeProvider).value,
  );
}

/// Completes Material compatibility roles for the palettes with tonal surfaces.
/// The other palettes retain their existing Forui approximation.
ThemeData buildAppMaterialTheme(
  FThemeData theme, {
  required AppPalette palette,
}) {
  final material = theme.toApproximateMaterialTheme();
  final tonal = switch (palette) {
    AppPalette.sage || AppPalette.oxblood || AppPalette.midnight => true,
    AppPalette.manuscript || AppPalette.neutral || AppPalette.omarchy => false,
  };
  if (!tonal) return material;
  final colors = theme.colors;
  return material.copyWith(
    colorScheme: material.colorScheme.copyWith(
      primaryContainer: colors.secondary,
      onPrimaryContainer: colors.secondaryForeground,
      tertiary: colors.primary,
      onTertiary: colors.primaryForeground,
      tertiaryContainer: colors.secondary,
      onTertiaryContainer: colors.secondaryForeground,
      onSurfaceVariant: colors.mutedForeground,
      outline: colors.border,
      outlineVariant: colors.border,
      surfaceDim: colors.muted,
      surfaceBright: colors.card,
      surfaceContainerLowest: colors.background,
      surfaceContainerLow: colors.card,
      surfaceContainer: colors.card,
      surfaceContainerHigh: colors.muted,
      surfaceContainerHighest: colors.secondary,
      surfaceTint: colors.primary,
      inverseSurface: colors.foreground,
      onInverseSurface: colors.background,
      inversePrimary: resolveColorScheme(
        palette,
        colors.brightness == Brightness.light
            ? ThemeMode.dark
            : ThemeMode.light,
      ).colors.primary,
    ),
    scaffoldBackgroundColor: colors.background,
    dividerColor: colors.border,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
      selectionColor: colors.primary.withValues(alpha: 0.22),
      selectionHandleColor: colors.primary,
    ),
  );
}

/// Forui's off track is the secondary colour, which disappears on dark cards.
FSwitchStyle _switchStyle(FColors colors, FStyle style) {
  final off = Color.lerp(colors.secondary, colors.foreground, 0.22)!;
  return FSwitchStyle.inherit(colors: colors, style: style).copyWith(
    trackColor: FVariants(
      off,
      variants: {
        [.disabled]: colors.disable(off),
        [.selected]: colors.primary,
        [.selected.and(.disabled)]: colors.disable(colors.primary),
      },
    ),
    // Neutral's dark primary is almost white, and so is Forui's thumb.
    thumbColor: FVariants(
      colors.brightness == .light ? colors.background : colors.foreground,
      variants: {
        [.selected]: colors.primaryForeground,
      },
    ),
  );
}
