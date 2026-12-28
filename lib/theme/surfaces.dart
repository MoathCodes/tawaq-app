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
/// so Neutral, Sage and Omarchy themes get matching surfaces.
@immutable
class AppSurfaces extends ThemeExtension<AppSurfaces> {
  /// Creates the surface roles.
  const new({
    required this.chrome,
    required this.selected,
    required this.picked,
    required this.hairline,
    required this.skyTop,
    required this.skyBottom,
    required this.skyInk,
    required this.skyInkMuted,
    required this.skyAccent,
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
      AppPalette.neutral => (
        const Color(0xFF15161A),
        const Color(0xFF31343D),
        const Color(0xFFF2F2F2),
      ),
      AppPalette.omarchy => _tintedSky(colors.primary),
    };
    return AppSurfaces(
      chrome: dark
          ? Color.lerp(colors.background, Colors.black, 0.24)!
          : Color.lerp(colors.background, colors.secondary, 0.5)!,
      selected: Color.alphaBlend(
        colors.primary.withValues(alpha: dark ? 0.16 : 0.12),
        dark
            ? Color.lerp(colors.background, Colors.black, 0.24)!
            : Color.lerp(colors.background, colors.secondary, 0.5)!,
      ),
      picked: colors.primary.withValues(alpha: dark ? 0.16 : 0.12),
      hairline: colors.border.faded(dark ? 0.7 : 0.75),
      skyTop: skyTop,
      skyBottom: skyBottom,
      skyInk: const Color(0xFFFBF5E9),
      skyInkMuted: const Color(0xFFCFD3DC),
      skyAccent: skyAccent,
      skyDaylight: switch (palette) {
        AppPalette.manuscript => 1,
        AppPalette.sage || AppPalette.omarchy => 0.35,
        AppPalette.neutral => 0.2,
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

  /// Selected row on [chrome], such as the open destination in the sidebar.
  final Color selected;

  /// Fill of the open tab, chosen option or current row on a page or a card.
  final Color picked;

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
    Color? picked,
    Color? hairline,
    Color? skyTop,
    Color? skyBottom,
    Color? skyInk,
    Color? skyInkMuted,
    Color? skyAccent,
    double? skyDaylight,
    List<BoxShadow>? cardShadow,
  }) => AppSurfaces(
    chrome: chrome ?? this.chrome,
    selected: selected ?? this.selected,
    picked: picked ?? this.picked,
    hairline: hairline ?? this.hairline,
    skyTop: skyTop ?? this.skyTop,
    skyBottom: skyBottom ?? this.skyBottom,
    skyInk: skyInk ?? this.skyInk,
    skyInkMuted: skyInkMuted ?? this.skyInkMuted,
    skyAccent: skyAccent ?? this.skyAccent,
    skyDaylight: skyDaylight ?? this.skyDaylight,
    cardShadow: cardShadow ?? this.cardShadow,
  );

  @override
  AppSurfaces lerp(AppSurfaces? other, double t) {
    if (other == null) return this;
    return AppSurfaces(
      chrome: Color.lerp(chrome, other.chrome, t)!,
      selected: Color.lerp(selected, other.selected, t)!,
      picked: Color.lerp(picked, other.picked, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyBottom: Color.lerp(skyBottom, other.skyBottom, t)!,
      skyInk: Color.lerp(skyInk, other.skyInk, t)!,
      skyInkMuted: Color.lerp(skyInkMuted, other.skyInkMuted, t)!,
      skyAccent: Color.lerp(skyAccent, other.skyAccent, t)!,
      skyDaylight: skyDaylight + (other.skyDaylight - skyDaylight) * t,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
    );
  }
}
