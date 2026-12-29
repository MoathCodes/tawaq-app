import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Draws a thin ring, for a painter.
///
/// It is made of two halves. A whole thin circle comes with grey corners around
/// it in Flutter's OpenGL renderer.
void paintThinRing(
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
