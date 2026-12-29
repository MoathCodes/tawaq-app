import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Softens a color that may already be translucent.
extension FadedColor on Color {
  /// Keeps [factor] of this color's own opacity.
  ///
  /// Neutral's dark border is white at 10%. Setting an absolute alpha on it
  /// would draw a bright white line.
  Color faded(double factor) => withValues(alpha: a * factor);
}

/// Surface roles that Forui's [FColors] has no slot for.
///
/// Access via `context.theme.surfaces`. Every value derives from the palette,
/// so every theme gets matching surfaces.
@immutable
class AppSurfaces extends ThemeExtension<AppSurfaces> {
  /// Creates the surface roles.
  const new({
    required this.chrome,
    required this.selected,
    required this.current,
    required this.hairline,
    required this.skyTop,
    required this.skyBottom,
    required this.skyInk,
    required this.skyInkMuted,
    required this.skyAccent,
    required this.skyGlow,
    required this.skyDaylight,
    required this.cardShadow,
  });

  /// Derives the roles for [palette] from its resolved [colors].
  factory inherit({required FColors colors, required AppPalette palette}) {
    final dark = colors.brightness == Brightness.dark;
    final (skyTop, skyBottom, skyAccent) = switch (palette) {
      // Lapis and gold leaf, the two colours of illuminated manuscripts.
      AppPalette.manuscript => (
        const Color(0xFF101D36),
        const Color(0xFF24406B),
        const Color(0xFFF0C468),
      ),
      AppPalette.sage => (
        const Color(0xFF13241A),
        const Color(0xFF2C4B36),
        const Color(0xFFD3DE9F),
      ),
      // The red that stays in the west after sunset.
      AppPalette.oxblood => (
        const Color(0xFF250A0B),
        const Color(0xFF541F1E),
        const Color(0xFFEFC37E),
      ),
      // Deeper than Manuscript's lapis, with a pale moon.
      AppPalette.midnight => (
        const Color(0xFF0B1125),
        const Color(0xFF253359),
        const Color(0xFFEAD19C),
      ),
      AppPalette.neutral => (
        const Color(0xFF15161A),
        const Color(0xFF31343D),
        const Color(0xFFF2F2F2),
      ),
      AppPalette.omarchy => _tintedSky(colors.primary),
    };
    // Gold light turns a navy sky grey and a red one brown. These two have a
    // light of their own.
    final skyGlow = switch (palette) {
      AppPalette.oxblood => const Color(0xFFD87C58),
      AppPalette.midnight => const Color(0xFF8FA4DA),
      _ => skyAccent,
    };
    return AppSurfaces(
      chrome: dark
          ? Color.lerp(colors.background, Colors.black, 0.24)!
          : Color.lerp(colors.background, colors.secondary, 0.5)!,
      selected: colors.primary.withValues(alpha: dark ? 0.16 : 0.12),
      current: colors.primary.withValues(alpha: 0.08),
      hairline: colors.border.faded(dark ? 0.7 : 0.75),
      skyTop: skyTop,
      skyBottom: skyBottom,
      skyInk: const Color(0xFFFBF5E9),
      skyInkMuted: const Color(0xFFCFD3DC),
      skyAccent: skyAccent,
      skyGlow: skyGlow,
      skyDaylight: switch (palette) {
        AppPalette.manuscript => 1,
        AppPalette.midnight => 0.55,
        AppPalette.sage || AppPalette.omarchy => 0.35,
        AppPalette.neutral => 0.2,
        // More blue than this turns the red sky mauve at noon.
        AppPalette.oxblood => 0.14,
      },
      cardShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? 0.18 : 0.045),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  /// Window frame: title bar and sidebar. Sits behind the page canvas.
  final Color chrome;

  /// Fill of the open tab or chosen option, on any surface.
  final Color selected;

  /// Fill of what is current: today, the prayer now or next, the open card.
  /// Lighter than [selected], because it lies under text that is read.
  final Color current;

  /// Divider between rows that share one card.
  final Color hairline;

  /// Upper colour of the prayer sky panel. Always dark, in both modes.
  final Color skyTop;

  /// Lower colour of the prayer sky panel. Always dark, in both modes.
  final Color skyBottom;

  /// Main text on the sky panel.
  final Color skyInk;

  /// Supporting text on the sky panel.
  final Color skyInkMuted;

  /// Highlight on the sky panel: countdown, sun and the travelled path.
  final Color skyAccent;

  /// Light along the horizon and around the sun or the moon.
  final Color skyGlow;

  /// How much of the real sky's colour the palette lets through, 0 to 1.
  final double skyDaylight;

  /// Soft lift for cards that need to stand off the canvas.
  final List<BoxShadow> cardShadow;

  static (Color, Color, Color) _tintedSky(Color primary) {
    final hsl = HSLColor.fromColor(primary);
    final saturation = hsl.saturation.clamp(0.0, 0.45);
    Color at(double lightness, [double? s]) =>
        HSLColor.fromAHSL(1, hsl.hue, s ?? saturation, lightness).toColor();
    return (at(0.10), at(0.24), at(0.80, hsl.saturation.clamp(0.0, 0.85)));
  }

  @override
  AppSurfaces copyWith({
    Color? chrome,
    Color? selected,
    Color? current,
    Color? hairline,
    Color? skyTop,
    Color? skyBottom,
    Color? skyInk,
    Color? skyInkMuted,
    Color? skyAccent,
    Color? skyGlow,
    double? skyDaylight,
    List<BoxShadow>? cardShadow,
  }) => AppSurfaces(
    chrome: chrome ?? this.chrome,
    selected: selected ?? this.selected,
    current: current ?? this.current,
    hairline: hairline ?? this.hairline,
    skyTop: skyTop ?? this.skyTop,
    skyBottom: skyBottom ?? this.skyBottom,
    skyInk: skyInk ?? this.skyInk,
    skyInkMuted: skyInkMuted ?? this.skyInkMuted,
    skyAccent: skyAccent ?? this.skyAccent,
    skyGlow: skyGlow ?? this.skyGlow,
    skyDaylight: skyDaylight ?? this.skyDaylight,
    cardShadow: cardShadow ?? this.cardShadow,
  );

  @override
  AppSurfaces lerp(AppSurfaces? other, double t) {
    if (other == null) return this;
    return AppSurfaces(
      chrome: Color.lerp(chrome, other.chrome, t)!,
      selected: Color.lerp(selected, other.selected, t)!,
      current: Color.lerp(current, other.current, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyBottom: Color.lerp(skyBottom, other.skyBottom, t)!,
      skyInk: Color.lerp(skyInk, other.skyInk, t)!,
      skyInkMuted: Color.lerp(skyInkMuted, other.skyInkMuted, t)!,
      skyAccent: Color.lerp(skyAccent, other.skyAccent, t)!,
      skyGlow: Color.lerp(skyGlow, other.skyGlow, t)!,
      skyDaylight: skyDaylight + (other.skyDaylight - skyDaylight) * t,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
    );
  }
}
