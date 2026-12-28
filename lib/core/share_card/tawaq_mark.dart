import 'package:flutter/painting.dart';
import 'package:tawaq/gen/fonts.gen.dart';

/// The Turning ت of the app icon, as an outline that takes any colour.
///
/// Same drawing as `assets/images/tawaq_tray-symbolic.svg`.
abstract final class TawaqMark {
  static final Path _path = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(24, 43)
    ..cubicTo(22, 64, 33, 77, 50, 77)
    ..cubicTo(68, 77, 80, 63, 80, 42)
    ..lineTo(78.4, 27)
    ..cubicTo(78.3, 25.6, 77.7, 25.2, 76.5, 25.6)
    ..cubicTo(64.2, 29.6, 57, 38, 55, 51)
    ..cubicTo(54, 58, 53, 62, 48, 64)
    ..cubicTo(37, 67, 32.5, 56, 34, 46)
    ..cubicTo(34.4, 43.5, 34, 42.6, 32, 42.2)
    ..lineTo(26.8, 41.1)
    ..cubicTo(25.2, 40.8, 24.2, 41.5, 24, 43)
    ..close()
    ..addRRect(RRect.fromLTRBR(37, 29, 45, 37, const Radius.circular(2.1)))
    ..addRRect(RRect.fromLTRBR(50, 29, 58, 37, const Radius.circular(2.1)));

  static const _box = Rect.fromLTRB(23.8, 25.3, 80, 77);

  /// Width of the mark at [height].
  static double widthAt(double height) => height * _box.width / _box.height;

  /// Draws the mark with its top left corner at [at].
  static void paint(Canvas canvas, Offset at, double height, Color color) =>
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(height / _box.height)
        ..translate(-_box.left, -_box.top)
        ..drawPath(_path, Paint()..color = color)
        ..restore();

  /// How far the middle of the signature is from the bottom of what it signs.
  static const signatureFoot = 39.0;

  /// Signs a card, a booklet page or a calendar: the mark and the app's [name],
  /// always this large, up against [edge] on the side where a line ends.
  ///
  /// Returns where it stands.
  static Rect sign(
    Canvas canvas,
    Offset edge, {
    required String name,
    required Color color,
    required TextDirection direction,
  }) {
    const height = 20.0;
    const gap = 7.0;
    final text = TextPainter(
      text: TextSpan(
        text: name,
        style: TextStyle(
          fontFamily: FontFamily.iBMPlexSansArabic,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: color,
        ),
      ),
      textDirection: direction,
    )..layout();
    final rtl = direction == TextDirection.rtl;
    final mark = widthAt(height);
    final width = mark + gap + text.width;
    final left = rtl ? edge.dx : edge.dx - width;
    paint(
      canvas,
      Offset(rtl ? left + text.width + gap : left, edge.dy - height / 2),
      height,
      color,
    );
    text
      ..paint(
        canvas,
        Offset(rtl ? left : left + mark + gap, edge.dy - text.height / 2),
      )
      ..dispose();
    return Rect.fromLTWH(left, edge.dy - height / 2, width, height);
  }
}
