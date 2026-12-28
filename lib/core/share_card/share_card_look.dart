import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// What a share card is printed on.
enum ShareCardLook {
  /// Ink on paper.
  paper,

  /// The palette's own dark sky.
  night,

  /// Sunrise.
  dawn,

  /// Full daylight.
  day,

  /// Sunset.
  dusk;

  /// The look closest to the app as it is on screen.
  static ShareCardLook matching(FThemeData theme) =>
      theme.colors.brightness == Brightness.dark ? night : paper;
}

/// Every colour on a share card, from the person's palette and a look.
@immutable
class ShareCardColors {
  const new _({
    required this.look,
    required this.tone,
    required this.surfaces,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.land,
    required this.ground,
    required this.groundInk,
    required this.groundMuted,
    required this.groundAccent,
    required this.positive,
    required this.positiveFill,
    required this.negativeFill,
  });

  /// Resolves [look] in the palette of [theme].
  factory of(FThemeData theme, ShareCardLook look) =>
      look == ShareCardLook.paper ? _paper(theme) : _sky(theme, look);

  static ShareCardColors _sky(FThemeData theme, ShareCardLook look) {
    final surfaces = theme.surfaces;
    final tone = switch (look) {
      // In full colour whatever the palette: someone who picks a sunset wants
      // a sunset.
      ShareCardLook.dawn => SkyTone.sunrise,
      ShareCardLook.day => SkyTone.morning,
      ShareCardLook.dusk => SkyTone.sunset,
      // Moonlight: the palette's sky, paler towards the horizon.
      ShareCardLook.night || ShareCardLook.paper => SkyTone(
        top: surfaces.skyTop,
        middle: surfaces.skyBottom,
        horizon: Color.lerp(surfaces.skyBottom, surfaces.skyInk, 0.26)!,
        glow: Color.lerp(surfaces.skyAccent, surfaces.skyInk, 0.55)!,
        stars: 0.8,
      ),
    };
    final ground = Color.lerp(tone.top, Colors.black, 0.28)!;
    // An accent made for a grey or green sky does not suit a daylight one.
    final gold = look == ShareCardLook.night
        ? surfaces.skyAccent
        : Color.lerp(tone.glow, surfaces.skyAccent, surfaces.skyDaylight)!;
    // The lowest lines lie where the horizon's light is just beginning.
    final behind = Color.lerp(tone.stageFloor, tone.horizon, 0.14)!;
    final accent = _readable(gold, behind, 4.5);
    const green = Color(0xFF8FD6B0);
    final greenFill = Color.lerp(ground, green, 0.16)!;
    return ShareCardColors._(
      look: look,
      tone: tone,
      surfaces: surfaces,
      ink: surfaces.skyInk,
      muted: _readable(surfaces.skyInkMuted, behind, 4.5),
      accent: accent,
      land: tone,
      ground: ground,
      groundInk: surfaces.skyInk,
      groundMuted: surfaces.skyInkMuted,
      groundAccent: _readable(gold, ground, 4.5),
      positive: _readable(green, greenFill, 4.5),
      positiveFill: greenFill,
      negativeFill: const Color(0xFFC23B31),
    );
  }

  static ShareCardColors _paper(FThemeData theme) {
    final own = theme.colors;
    final hue = HSLColor.fromColor(own.primary);
    final saturation = math.min(hue.saturation, 0.5);
    Color tint(double lightness, [double strength = 1]) => HSLColor.fromAHSL(
      1,
      hue.hue,
      saturation * strength,
      lightness,
    ).toColor();
    final light = own.brightness == Brightness.light;
    // A dark app still prints on light paper, in the hue of its palette.
    final paper = light ? own.background : tint(0.965, 0.8);
    final ink = light ? own.foreground : tint(0.13, 0.6);
    final muted = light ? own.mutedForeground : tint(0.34, 0.4);
    final accent = _readable(light ? own.primary : tint(0.3), paper, 4.5);
    final ground = Color.lerp(paper, accent, 0.14)!;
    const green = Color(0xFF1F6B45);
    final greenFill = Color.lerp(paper, green, 0.16)!;
    return ShareCardColors._(
      look: ShareCardLook.paper,
      tone: SkyTone(
        top: paper,
        middle: paper,
        horizon: Color.lerp(paper, theme.surfaces.skyAccent, 0.42)!,
        glow: theme.surfaces.skyAccent,
        stars: 0,
      ),
      surfaces: theme.surfaces,
      ink: ink,
      muted: muted,
      accent: accent,
      land: SkyTone(
        top: Color.lerp(paper, accent, 0.62)!,
        middle: paper,
        horizon: Color.lerp(paper, theme.surfaces.skyAccent, 0.42)!,
        glow: theme.surfaces.skyAccent,
        stars: 0,
      ),
      ground: ground,
      groundInk: ink,
      groundMuted: _readable(muted, ground, 4.5),
      groundAccent: _readable(accent, ground, 4.5),
      positive: _readable(green, greenFill, 4.5),
      positiveFill: greenFill,
      negativeFill: const Color(0xFFA9322A),
    );
  }

  /// What these colours were resolved for.
  final ShareCardLook look;

  /// The sky, or the light on the paper.
  final SkyTone tone;

  /// Palette roles, for the sky's drawing.
  final AppSurfaces surfaces;

  /// The shared text.
  final Color ink;

  /// Text beside it.
  final Color muted;

  /// Titles and ornaments.
  final Color accent;

  /// The light the dunes stand in.
  final SkyTone land;

  /// The land under the horizon, which carries the source.
  final Color ground;

  /// The source.
  final Color groundInk;

  /// Labels inside the source.
  final Color groundMuted;

  /// The app's mark.
  final Color groundAccent;

  /// A ruling Dorar marks as accepted.
  final Color positive;

  /// Behind a ruling Dorar marks as accepted.
  final Color positiveFill;

  /// Behind a ruling Dorar marks as rejected.
  final Color negativeFill;

  /// The box of a ruling, and the words in it. A rejected one is a solid red
  /// on every look, so that no palette can make it blend in.
  ({Color fill, Color ink}) ruling(ShareSourceTone tone) => switch (tone) {
    ShareSourceTone.negative => (fill: negativeFill, ink: Colors.white),
    ShareSourceTone.positive => (fill: positiveFill, ink: positive),
    ShareSourceTone.unmarked ||
    ShareSourceTone.strong ||
    ShareSourceTone.plain => (
      fill: Color.lerp(ground, groundInk, 0.1)!,
      ink: groundInk,
    ),
  };

  /// Whether the text lies on a sky.
  bool get isSky => look != ShareCardLook.paper;

  /// The lightest or darkest that text can lie on, above the horizon.
  Color get floor => isSky ? tone.stageFloor : tone.top;
}

/// WCAG contrast between two opaque colours.
double contrastBetween(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// [color] moved away from [behind] until it reaches [ratio].
Color _readable(Color color, Color behind, double ratio) {
  final target = behind.computeLuminance() > 0.35 ? Colors.black : Colors.white;
  var result = color;
  for (
    var step = 1;
    contrastBetween(result, behind) < ratio && step <= 20;
    step++
  ) {
    result = Color.lerp(color, target, step / 20)!;
  }
  return result;
}
