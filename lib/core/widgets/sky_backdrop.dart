import 'dart:ui' as ui;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/theme.dart';

/// The palette's sky from top to bottom, with an optional light in it.
///
/// Drawn small and scaled up: Impeller's OpenGL shaders lose any gradient
/// longer than 256 pixels, which leaves a hard edge across a tall panel.
class SkyBackdrop extends StatelessWidget {
  /// Creates the backdrop behind [child].
  const new({required this.child, this.borderRadius, this.light, super.key});

  /// Content over the sky.
  final Widget child;

  /// Corners of the panel. Defaults to the largest radius.
  final BorderRadius? borderRadius;

  /// Where a glow sits. Null leaves the sky plain.
  final AlignmentGeometry? light;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return ClipRRect(
      borderRadius: borderRadius ?? theme.radii.xl,
      child: CustomPaint(
        painter: _SkyBackdropPainter(
          top: theme.surfaces.skyTop,
          bottom: theme.surfaces.skyBottom,
          glow: theme.surfaces.skyAccent,
          light: light?.resolve(Directionality.of(context)),
        ),
        child: child,
      ),
    );
  }
}

class _SkyBackdropPainter extends CustomPainter {
  const new({
    required this.top,
    required this.bottom,
    required this.glow,
    required this.light,
  });

  final Color top;
  final Color bottom;
  final Color glow;
  final Alignment? light;

  static const _unit = 100.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _unit, size.height / _unit)
      ..drawRect(
        const Rect.fromLTWH(0, 0, _unit, _unit),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, _unit), [
            top,
            bottom,
          ]),
      )
      ..restore();
    final light = this.light;
    if (light == null) return;
    final at = light.alongSize(size);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(size.width * 0.5 / _unit)
      ..drawCircle(
        Offset.zero,
        _unit,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            _unit,
            [
              for (final strength in const [0.34, 0.15, 0.05, 0.0])
                glow.withValues(alpha: strength),
            ],
            const [0, 0.3, 0.65, 1],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SkyBackdropPainter old) =>
      old.top != top ||
      old.bottom != bottom ||
      old.glow != glow ||
      old.light != light;
}
