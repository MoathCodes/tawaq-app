import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/gen/fonts.gen.dart';

/// One A4 page with the month as a table, drawn by Flutter.
///
/// Flutter shapes the Arabic with the bundled font. The page is then placed in
/// the PDF as an image, like the Muslim Fortress booklet.
class PrayerCalendarPrintPage {
  /// Creates a page.
  const new({
    required this.title,
    required this.subtitle,
    required this.footer,
    required this.days,
    required this.labels,
    required this.timeFormat,
  });

  /// Month name.
  final String title;

  /// Months of the other calendar, place and method.
  final String subtitle;

  /// Notes under the table.
  final String footer;

  /// Rows, 28 to 31.
  final List<PrayerCalendarDay> days;

  /// Words and dates.
  final PrayerCalendarLabels labels;

  /// 12 or 24 hour format, as the app shows it.
  final DateFormat timeFormat;

  /// A4 in points.
  static const ({double height, double width}) pageSize = (
    width: 595.0,
    height: 842.0,
  );

  /// Pixels per point: 216 dots per inch.
  static const _scale = 3.0;
  static const _margin = 32.0;
  static const _ink = Color(0xFF1B1A17);
  static const _muted = Color(0xFF5C574D);
  static const _line = Color(0xFFD9D4C8);
  static const _fridayFill = Color(0xFFF4F0E4);
  static const _headerFill = Color(0xFFE9E2CF);

  bool get _rtl => labels.l10n.localeName == 'ar';

  /// Draws the page and encodes it as PNG.
  Future<Uint8List> png() async {
    final recorder = ui.PictureRecorder();
    _paint(Canvas(recorder)..scale(_scale));
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (pageSize.width * _scale).round(),
      (pageSize.height * _scale).round(),
    );
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('PNG encoding failed');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
      picture.dispose();
    }
  }

  TextPainter _text(
    String value, {
    double size = 9,
    FontWeight weight = FontWeight.w400,
    Color color = _ink,
    TextAlign align = TextAlign.center,
    double maxWidth = double.infinity,
    int maxLines = 1,
  }) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: FontFamily.iBMPlexSansArabic,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.3,
      ),
    ),
    textAlign: align,
    textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  void _paint(Canvas canvas) {
    final (:width, :height) = pageSize;
    const inner = _margin * 2;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    void centered(TextPainter painter, double top) =>
        painter.paint(canvas, Offset((width - painter.width) / 2, top));

    final heading = _text(title, size: 18, weight: FontWeight.w700);
    centered(heading, _margin);
    final sub = _text(subtitle, color: _muted, maxWidth: width - inner);
    final subTop = _margin + heading.height + 2;
    centered(sub, subTop);
    final note = _text(
      footer,
      size: 7.5,
      color: _muted,
      maxWidth: width - inner,
      maxLines: 3,
    );
    final noteTop = height - _margin - note.height;
    centered(note, noteTop);

    final tableTop = subTop + sub.height + 12;
    final tableHeight = noteTop - 10 - tableTop;
    final rowHeight = tableHeight / (days.length + 1);
    // Weekday, date, Hijri date, then the six times share the rest equally.
    const lead = [58.0, 50.0, 92.0];
    final timeWidth =
        (width - inner - lead.fold<double>(0, (a, b) => a + b)) /
        kPrayerCalendarTimes.length;
    final widths = [...lead, for (final _ in kPrayerCalendarTimes) timeWidth];

    void row(
      int index,
      List<String> cells, {
      Color? fill,
      FontWeight weight = FontWeight.w400,
      String? note,
    }) {
      final top = tableTop + index * rowHeight;
      final bounds = Rect.fromLTWH(_margin, top, width - inner, rowHeight);
      if (fill != null) canvas.drawRect(bounds, Paint()..color = fill);
      canvas.drawLine(
        bounds.bottomLeft,
        bounds.bottomRight,
        Paint()
          ..color = _line
          ..strokeWidth = 0.6,
      );
      var x = 0.0;
      for (final (i, cell) in cells.indexed) {
        final painter = _text(
          cell,
          size: 8.5,
          weight: weight,
          maxWidth: widths[i] - 4,
        );
        final extra = i == 2 && note != null
            ? _text(note, size: 6, color: _muted, maxWidth: widths[i] - 4)
            : null;
        final block = painter.height + (extra?.height ?? 0);
        final start = _rtl ? width - _margin - x - widths[i] : _margin + x;
        final y = top + (rowHeight - block) / 2;
        painter.paint(
          canvas,
          Offset(start + (widths[i] - painter.width) / 2, y),
        );
        extra?.paint(
          canvas,
          Offset(start + (widths[i] - extra.width) / 2, y + painter.height),
        );
        x += widths[i];
      }
    }

    row(
      0,
      [
        labels.l10n.prayerCalendarWeekday,
        labels.l10n.prayerCalendarGregorianDate,
        labels.l10n.prayerCalendarHijriDate,
        for (final Prayer prayer in kPrayerCalendarTimes) labels.prayer(prayer),
      ],
      fill: _headerFill,
      weight: FontWeight.w600,
    );
    for (final (i, day) in days.indexed) {
      row(
        i + 1,
        [
          labels.weekday(day),
          labels.dayAndMonth(day),
          labels.hijriDayAndMonth(day),
          for (final prayer in kPrayerCalendarTimes)
            labels.time(day, prayer, timeFormat),
        ],
        fill: day.isFriday ? _fridayFill : null,
        weight: day.isFriday ? FontWeight.w600 : FontWeight.w400,
        note: day.occasions.isEmpty
            ? null
            : day.occasions.map(labels.occasion).join(' · '),
      );
    }
  }
}
