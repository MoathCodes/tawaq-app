import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// A collection of handcrafted theme presets inspired by manuscript
/// (parchment) aesthetics used across the app.
///
/// This class only exposes static [FThemeData] presets and exists as a
/// central place to select a stylistic theme variant: a dark and a
/// light "Manuscript" theme tuned for readability and contrast.
///
/// **Design Philosophy:**
/// Both themes share one language: parchment, ink and gold leaf. Light mode
/// lays paper cards on a parchment canvas. Dark mode raises warm ink planes
/// from a near-black canvas.
class ManuscriptTheme {
  /// Dark manuscript theme with both touch and desktop variants.
  static final FPlatformThemeData darkManuscript = FPlatformThemeData(
    touch: () => _darkThemeData(touch: true),
    desktop: () => _darkThemeData(touch: false),
  );

  /// Light manuscript theme with both touch and desktop variants.
  static final FPlatformThemeData lightManuscript = FPlatformThemeData(
    touch: () => _lightThemeData(touch: true),
    desktop: () => _lightThemeData(touch: false),
  );

  static FThemeData _darkThemeData({required bool touch}) {
    final colors = FColors(
      brightness: Brightness.dark,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      barrier: const Color(0xFF0B0907).withValues(alpha: 0.72),
      background: const Color(0xFF1A1714),
      foreground: const Color(0xFFF2EADB),
      primary: const Color(0xFFE2AE45),
      primaryForeground: const Color(0xFF1F1709),
      secondary: const Color(0xFF312B23),
      secondaryForeground: const Color(0xFFEBE2D1),
      card: const Color(0xFF24201B),
      muted: const Color(0xFF2B2620),
      mutedForeground: const Color(0xFFB3A48D),
      destructive: const Color(0xFFF0897B),
      destructiveForeground: const Color(0xFF2A0F0B),
      error: const Color(0xFFF0897B),
      errorForeground: const Color(0xFF2A0F0B),
      border: const Color(0xFF3D362C),
    );

    return _buildThemeData(colors: colors, touch: touch);
  }

  static FThemeData _lightThemeData({required bool touch}) {
    // Cards are paper laid on parchment, so they are lighter than the canvas.
    // Every text role keeps 4.5:1 on canvas, card, secondary and muted; see
    // manuscript_theme_contrast_test.dart.
    final colors = FColors(
      brightness: Brightness.light,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      barrier: const Color(0xFF33241A).withValues(alpha: 0.28),
      background: const Color(0xFFFAF6EC),
      foreground: const Color(0xFF33241A),
      primary: const Color(0xFF7F5207),
      primaryForeground: const Color(0xFFFFFBF2),
      secondary: const Color(0xFFEFE5D1),
      secondaryForeground: const Color(0xFF46331F),
      card: const Color(0xFFFFFDF8),
      muted: const Color(0xFFF3ECDD),
      mutedForeground: const Color(0xFF6B5644),
      destructive: const Color(0xFFA8322A),
      destructiveForeground: const Color(0xFFFFFBF2),
      error: const Color(0xFFA8322A),
      errorForeground: const Color(0xFFFFFBF2),
      border: const Color(0xFFE0D3BA),
    );

    return _buildThemeData(colors: colors, touch: touch);
  }

  static FThemeData _buildThemeData({
    required FColors colors,
    required bool touch,
  }) {
    final typography = FTypography.inherit(colors: colors, touch: touch);
    final style = _style(colors: colors, typography: typography, touch: touch);

    return FThemeData(
      colors: colors,
      typography: typography,
      style: style,
      touch: touch,
    );
  }

  static FStyle _style({
    required FColors colors,
    required FTypography typography,
    required bool touch,
  }) {
    const borderRadius = FBorderRadius();
    return FStyle(
      formFieldStyle: .inherit(
        colors: colors,
        typography: typography,
        touch: touch,
      ),
      focusedOutlineStyle: FFocusedOutlineStyle(
        color: colors.primary,
        borderRadius: borderRadius.md,
      ),
      sizes: FSizes.inherit(touch: touch),
      iconStyle: IconThemeData(
        color: colors.foreground,
        size: typography.body.lg.fontSize,
      ),
      tappableStyle: FTappableStyle(),
    );
  }
}

/// Parchment and sage roles derived from the approved Turning ت artwork.
///
/// The icon's #F7F4ED parchment and #37583C fold anchor the light theme.
/// Pale leaf highlights become the dark action color, paired with deep green
/// ink; they are never used as light-theme text. Surfaces carry tonal depth
/// without changing the app's spacing, typography, or component geometry.
class SageTheme {
  /// Light Sage in desktop and touch densities.
  static final FPlatformThemeData lightSage = _platformTheme(lightColors);

  /// Dark Sage in desktop and touch densities.
  static final FPlatformThemeData darkSage = _platformTheme(darkColors);

  /// Shared semantic light roles, also consumed by the Material bridge.
  static final FColors lightColors = FColors(
    brightness: Brightness.light,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    barrier: const Color(0xFF19251D).withValues(alpha: 0.20),
    background: const Color(0xFFF7F4ED),
    foreground: const Color(0xFF24382B),
    primary: const Color(0xFF37583C),
    primaryForeground: const Color(0xFFFFFDF7),
    card: const Color(0xFFFFFDF7),
    secondary: const Color(0xFFE4E8DA),
    secondaryForeground: const Color(0xFF2E4533),
    muted: const Color(0xFFEEEDE3),
    mutedForeground: const Color(0xFF52604C),
    border: const Color(0xFFBEC5B2),
    destructive: const Color(0xFFA33332),
    destructiveForeground: const Color(0xFFFFFDF7),
    error: const Color(0xFFA33332),
    errorForeground: const Color(0xFFFFFDF7),
  );

  /// Shared semantic dark roles with green charcoal and elevated olive planes.
  static final FColors darkColors = FColors(
    brightness: Brightness.dark,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    barrier: const Color(0xFF0C120E).withValues(alpha: 0.75),
    background: const Color(0xFF171F19),
    foreground: const Color(0xFFF0EADF),
    primary: const Color(0xFFB9C78D),
    primaryForeground: const Color(0xFF1C2B20),
    card: const Color(0xFF212C23),
    secondary: const Color(0xFF303B2C),
    secondaryForeground: const Color(0xFFE6EAD9),
    muted: const Color(0xFF293329),
    mutedForeground: const Color(0xFFB6BDAA),
    border: const Color(0xFF475442),
    destructive: const Color(0xFFFFA49A),
    destructiveForeground: const Color(0xFF351C18),
    error: const Color(0xFFFFA49A),
    errorForeground: const Color(0xFF351C18),
  );
}

/// The leather binding of a book, its ivory pages and its brass.
///
/// The accent is wine on paper and brass on leather, and never a mid red, which
/// only an error or a delete button has. Dark surfaces hold the icon's hue at
/// about half its strength, so a long page does not glow red.
class OxbloodTheme {
  /// Light Oxblood in desktop and touch densities.
  static final FPlatformThemeData lightOxblood = _platformTheme(lightColors);

  /// Dark Oxblood in desktop and touch densities.
  static final FPlatformThemeData darkOxblood = _platformTheme(darkColors);

  /// Ivory pages with wine ink.
  static final FColors lightColors = FColors(
    brightness: Brightness.light,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    barrier: const Color(0xFF1E1210).withValues(alpha: 0.28),
    background: const Color(0xFFF9F3EC),
    foreground: const Color(0xFF351D1B),
    primary: const Color(0xFF6D2126),
    primaryForeground: const Color(0xFFFFFBF6),
    card: const Color(0xFFFFFCF9),
    secondary: const Color(0xFFEFE1D7),
    secondaryForeground: const Color(0xFF4A2624),
    muted: const Color(0xFFF4EBE2),
    mutedForeground: const Color(0xFF6C524D),
    border: const Color(0xFFDFCCC1),
    destructive: const Color(0xFFC61C15),
    destructiveForeground: const Color(0xFFFFFBF6),
    error: const Color(0xFFC61C15),
    errorForeground: const Color(0xFFFFFBF6),
  );

  /// Leather planes with ivory ink and brass.
  static final FColors darkColors = FColors(
    brightness: Brightness.dark,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    barrier: const Color(0xFF140808).withValues(alpha: 0.75),
    background: const Color(0xFF221111),
    foreground: const Color(0xFFF1E9DC),
    primary: const Color(0xFFDFB67D),
    primaryForeground: const Color(0xFF27140D),
    card: const Color(0xFF2F1A19),
    secondary: const Color(0xFF412725),
    secondaryForeground: const Color(0xFFEDE1D1),
    muted: const Color(0xFF38201F),
    mutedForeground: const Color(0xFFC4AEA0),
    border: const Color(0xFF593A36),
    destructive: const Color(0xFFFF8276),
    destructiveForeground: const Color(0xFF290B0A),
    error: const Color(0xFFFF8276),
    errorForeground: const Color(0xFF290B0A),
  );
}

/// A clear night: navy planes, ivory ink and moonlight.
///
/// Gold stays in the sky, where it is the moon. Controls take the pale blue of
/// moonlight instead, because gold buttons on navy look like a bank.
class MidnightTheme {
  /// Light Midnight in desktop and touch densities.
  static final FPlatformThemeData lightMidnight = _platformTheme(lightColors);

  /// Dark Midnight in desktop and touch densities.
  static final FPlatformThemeData darkMidnight = _platformTheme(darkColors);

  /// White pages in moonlight with night ink.
  static final FColors lightColors = FColors(
    brightness: Brightness.light,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    barrier: const Color(0xFF0B1125).withValues(alpha: 0.24),
    background: const Color(0xFFEFF2F7),
    foreground: const Color(0xFF192239),
    primary: const Color(0xFF2A3A6A),
    primaryForeground: const Color(0xFFFDFCF9),
    card: const Color(0xFFFCFCFE),
    secondary: const Color(0xFFDEE3EE),
    secondaryForeground: const Color(0xFF263151),
    muted: const Color(0xFFE8EBF3),
    mutedForeground: const Color(0xFF515A6E),
    border: const Color(0xFFC8CEDD),
    destructive: const Color(0xFFB12725),
    destructiveForeground: const Color(0xFFFDFCF9),
    error: const Color(0xFFB12725),
    errorForeground: const Color(0xFFFDFCF9),
  );

  /// The night ground of the icon, and planes above it.
  static final FColors darkColors = FColors(
    brightness: Brightness.dark,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    barrier: const Color(0xFF080C16).withValues(alpha: 0.75),
    background: const Color(0xFF141B2B),
    foreground: const Color(0xFFECE7DA),
    primary: const Color(0xFFBAC7E6),
    primaryForeground: const Color(0xFF131B31),
    card: const Color(0xFF1D2537),
    secondary: const Color(0xFF2A3349),
    secondaryForeground: const Color(0xFFE4DFD4),
    muted: const Color(0xFF232C40),
    mutedForeground: const Color(0xFFAAB3C5),
    border: const Color(0xFF3D475F),
    destructive: const Color(0xFFF98C80),
    destructiveForeground: const Color(0xFF2B0E0C),
    error: const Color(0xFFF98C80),
    errorForeground: const Color(0xFF2B0E0C),
  );
}

FPlatformThemeData _platformTheme(FColors colors) => FPlatformThemeData(
  touch: () => FThemeData(colors: colors, touch: true),
  desktop: () => FThemeData(colors: colors, touch: false),
);
