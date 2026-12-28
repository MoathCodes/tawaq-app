import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Draws the ring that a count sends outwards, for a painter.
///
/// It is made of two halves. A whole thin circle of this size comes with
/// shaded corners around it in Flutter's OpenGL renderer.
void paintPulseRing(
  Canvas canvas, {
  required Offset centre,
  required double radius,
  required double width,
  required Color color,
}) {
  final around = Rect.fromCircle(center: centre, radius: radius);
  canvas.drawPath(
    Path()
      ..addArc(around, 0, math.pi)
      ..addArc(around, math.pi, math.pi),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color,
  );
}
