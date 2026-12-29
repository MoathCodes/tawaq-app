import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart' show FColors;
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/theme/app_icon_files.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/tawaq_icon_art.dart';
import 'package:tawaq/theme/theme_model.dart';

export 'package:tawaq/theme/app_icon_files.dart';

/// The one choice of app icon. The window, the tray, the Dock, the launcher,
/// the media controls and the app's own pages all show this one.
///
/// It follows the colours on screen, so it changes with the palette, the mode
/// and the system appearance.
final appIconProvider = Provider.autoDispose<AppIcon>((ref) {
  final palette = ref.watch(
    themeProvider.select((t) => t.value?.appPalette ?? AppPalette.manuscript),
  );
  return ref.watch(
    appThemeDataProvider.select((theme) => appIconFor(palette, theme.colors)),
  );
});

/// The icon that belongs to [palette] when the app shows [colors].
AppIcon appIconFor(AppPalette palette, FColors colors) {
  final light = colors.brightness == Brightness.light;
  return switch (palette) {
    AppPalette.manuscript =>
      light ? AppIcon.manuscriptLight : AppIcon.manuscriptDark,
    AppPalette.neutral => light ? AppIcon.neutralLight : AppIcon.neutralDark,
    AppPalette.sage => light ? AppIcon.sageLight : AppIcon.sageDark,
    AppPalette.omarchy => appIconFor(_paletteNear(colors.primary), colors),
  };
}

/// The palette whose accent is closest to that of an Omarchy theme: gold and
/// red go with Manuscript, green with Sage. Blue, purple and grey have no
/// relative among Tawaq's own palettes, and Neutral suits them all.
AppPalette _paletteNear(Color accent) {
  final HSVColor(:hue, :saturation) = HSVColor.fromColor(accent);
  if (saturation < 0.15) return AppPalette.neutral;
  if (hue < 70 || hue >= 340) return AppPalette.manuscript;
  return hue < 180 ? AppPalette.sage : AppPalette.neutral;
}

/// The app icon inside the app.
class TawaqAppIcon extends ConsumerWidget {
  /// Creates the icon, [size] wide and high.
  const new({required this.size, super.key});

  /// Its width and height.
  final double size;

  /// Below this many pixels the ridges of the carved picture cannot be seen.
  static const _carvedFrom = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icon = ref.watch(appIconProvider);
    final pixels = size * MediaQuery.devicePixelRatioOf(context);
    return pixels < _carvedFrom
        ? CustomPaint(size: Size.square(size), painter: _FlatIcon(icon))
        : Image.asset(
            icon.picture(pixels),
            width: size,
            height: size,
            gaplessPlayback: true,
          );
  }
}

/// The flat drawing, sharp at any size.
class _FlatIcon extends CustomPainter {
  const new(this.icon);

  final AppIcon icon;

  static double _bend(double t) => t.sign * math.pow(t.abs(), 0.4).toDouble();

  static final _tile = Path()
    ..addPolygon([
      for (var i = 0; i < 360; i++)
        Offset(
          50 + 46.5 * _bend(math.cos(i * math.pi / 180)),
          50 + 46.5 * _bend(math.sin(i * math.pi / 180)),
        ),
    ], true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100)
      ..drawPath(_tile, Paint()..color = icon.tile)
      ..translate(tawaqMarkOffset.dx, tawaqMarkOffset.dy)
      ..scale(tawaqMarkScale)
      ..drawPath(tawaqLetter, Paint()..color = icon.letter)
      ..drawPath(tawaqDots, Paint()..color = icon.dots)
      ..restore();
  }

  @override
  bool shouldRepaint(_FlatIcon old) => old.icon != icon;
}
