import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Height for each pixel of width. The Mushaf page leaves this much room.
const _kPanelAspect = 0.12;

/// The illuminated panel at the head of a surah, in the theme's own colours.
///
/// The surface under it shows through behind the name, so the panel fits
/// whatever it lies on.
class SurahHeaderPanel extends StatelessWidget {
  /// Draws the panel around [name], a line of text of any size.
  const new({
    required this.width,
    required this.colors,
    required this.name,
    super.key,
  });

  /// Width of the panel. Everything on it grows with it.
  final double width;

  /// The colours of the theme.
  final FColors colors;

  /// The name of the surah.
  final Widget name;

  @override
  Widget build(BuildContext context) {
    final height = width * _kPanelAspect;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _PanelPainter(
          gold: colors.primary,
          dark: colors.brightness == Brightness.dark,
        ),
        child: Center(
          child: SizedBox(
            height: height / 2,
            child: FittedBox(child: name),
          ),
        ),
      ),
    );
  }
}

class _PanelPainter extends CustomPainter {
  const new({required this.gold, required this.dark});

  final Color gold;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    // The panel is drawn 48 units high.
    final unit = size.height / 48;
    canvas
      ..save()
      ..scale(unit);
    final panel = Offset.zero & (size / unit);
    final centre = panel.center;
    final frame = RRect.fromRectAndRadius(
      panel.deflate(0.6),
      const Radius.circular(6),
    );
    final inner = frame.deflate(3);
    final name = _medallion(
      Rect.fromCenter(center: centre, width: 236, height: 37),
    );
    final stars = [
      for (final side in const [-153.0, 153.0]) centre.translate(side, 0),
    ];
    final plates = Path();
    for (final star in stars) {
      plates.addPath(_star(star, 17), Offset.zero);
    }
    final openings = Path()
      ..addPath(name, Offset.zero)
      ..addPath(plates, Offset.zero);

    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(frame),
          openings,
        ),
        _fill(dark ? 0.13 : 0.11),
      )
      ..save()
      ..clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(inner),
          openings,
        ),
      )
      ..drawPath(_lattice(panel), _line(faint: true, width: 0.55))
      ..restore()
      ..drawRRect(inner, _line(faint: true, width: 0.6))
      ..drawRRect(frame, _line(width: 1))
      ..drawPath(name, _line(width: 1))
      ..drawPath(plates, _line(width: 0.9));
    for (final star in stars) {
      canvas
        ..drawPath(_octagon(star, 11.2), _line(faint: true, width: 0.7))
        ..drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addPath(_star(star, 8.2, turn: math.pi / 8), Offset.zero)
            ..addPath(_octagon(star, 2.6), Offset.zero),
          _fill(1),
        );
    }
    canvas.restore();
  }

  Paint _fill(double alpha) => Paint()..color = gold.withValues(alpha: alpha);

  Paint _line({required double width, bool faint = false}) => Paint()
    ..color = gold.withValues(
      alpha: faint ? (dark ? 0.24 : 0.2) : (dark ? 0.62 : 0.55),
    )
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_PanelPainter old) => old.gold != gold || old.dark != dark;
}

/// A plate as long as [rect], with a lobed point at each end.
Path _medallion(Rect rect) {
  const tip = 34.0;
  final half = rect.height / 2;
  final path = Path()..moveTo(rect.right - tip, rect.bottom);
  // Down the right end is side 1, and up the left end is side -1.
  void end(double x, double side) {
    Offset at(double along, double up) =>
        Offset(x + side * tip * along, rect.center.dy + side * half * up);
    void curve(Offset a, Offset b, Offset to) =>
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
    curve(at(0.30, 1), at(0.36, 0.52), at(0.62, 0.40));
    curve(at(0.82, 0.30), at(0.90, 0.10), at(1, 0));
    curve(at(0.90, -0.10), at(0.82, -0.30), at(0.62, -0.40));
    curve(at(0.36, -0.52), at(0.30, -1), at(0, -1));
  }

  end(rect.right - tip, 1);
  path.lineTo(rect.left + tip, rect.top);
  end(rect.left + tip, -1);
  return path..close();
}

/// Rows of small stars that touch at their points.
Path _lattice(Rect panel) {
  const cell = 14.0;
  final columns = (panel.width / 2 / cell).ceil();
  final path = Path();
  for (var x = -columns; x <= columns; x++) {
    for (var y = -2; y <= 2; y++) {
      path.addPath(
        _star(panel.center.translate(x * cell, y * cell), cell / 2),
        Offset.zero,
      );
    }
  }
  return path;
}

/// The eight-pointed star that two squares make.
Path _star(Offset centre, double radius, {double turn = 0}) {
  final notch = radius * math.cos(math.pi / 4) / math.cos(math.pi / 8);
  return Path()..addPolygon([
    for (var i = 0; i < 16; i++)
      centre +
          Offset.fromDirection(
            turn + i * math.pi / 8,
            i.isEven ? radius : notch,
          ),
  ], true);
}

Path _octagon(Offset centre, double radius) => Path()
  ..addPolygon([
    for (var i = 0; i < 8; i++)
      centre + Offset.fromDirection((i + 0.5) * math.pi / 4, radius),
  ], true);
