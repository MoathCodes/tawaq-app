import 'package:flutter/painting.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/tawaq_icon_art.dart';

/// The ق of the app icon, as an outline that takes any colour.
///
/// Same drawing as `assets/images/tawaq_tray-symbolic.svg`.
abstract final class TawaqMark {
  static const _box = Rect.fromLTRB(10, -2.1, 86, 88);

  /// Width of the mark at [height].
  static double widthAt(double height) => height * _box.width / _box.height;

  /// Draws the mark with its top left corner at [at].
  static void paint(Canvas canvas, Offset at, double height, Color color) =>
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(height / _box.height)
        ..translate(-_box.left, -_box.top)
        ..drawPath(tawaqSmallMark, Paint()..color = color)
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
