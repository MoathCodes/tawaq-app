import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/painting.dart';
import 'package:forui/forui.dart' show FThemeData;
import 'package:intl/intl.dart' show DateFormat;
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/tawaq_mark.dart';
import 'package:tawaq/core/utils/share_card_export.dart';
import 'package:tawaq/core/widgets/sky/sky_brush.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/gen/fonts.gen.dart';

/// One A4 page with the month, for a wall or a chat.
///
/// The month stands under the app's sky, as on every shared card. The table
/// lies on white paper. Flutter draws it, so the Arabic is shaped with the
/// bundled fonts, and the PDF holds the page as an image.
class PrayerCalendarPrintPage {
  /// Creates a page.
  new({
    required this.month,
    required this.place,
    required this.notes,
    required this.days,
    required this.labels,
    required this.timeFormat,
    required FThemeData theme,
  }) : _sky = ShareCardColors.of(theme, ShareCardLook.night),
       _accent = ShareCardColors.of(theme, ShareCardLook.paper).accent;

  /// The month on the page.
  final PrayerCalendarMonth month;

  /// Place and calculation method.
  final String place;

  /// Notes under the table.
  final String notes;

  /// Rows, 28 to 31.
  final List<PrayerCalendarDay> days;

  /// Words and dates.
  final PrayerCalendarLabels labels;

  /// 12 or 24 hour format, as the app shows it.
  final DateFormat timeFormat;

  final ShareCardColors _sky;
  final Color _accent;

  /// A4 in points.
  static const ({double height, double width}) pageSize = (
    width: 595.0,
    height: 842.0,
  );

  /// Pixels per point: 216 dots per inch.
  static const _scale = 3.0;
  static const _margin = 40.0;
  static const _inner = 515.0;
  static const _paper = Color(0xFFFFFFFF);
  static const _ink = Color(0xFF1B1A17);
  static const _muted = Color(0xFF5C574D);
  static const _horizon = 150.0;
  static const _dunes = 40.0;

  /// Weekday, day of the month, date in the other calendar. The six times
  /// share the rest.
  static const _lead = [60.0, 34.0, 126.0];

  /// Space after a Friday, so that weeks stand apart.
  static const _weekGap = 5.0;

  bool get _rtl => labels.l10n.localeName == 'ar';

  /// A printed timetable leaves "am" and "pm" out: the columns say it.
  DateFormat get _clock => (timeFormat.pattern ?? '').contains('a')
      ? DateFormat('h:mm', timeFormat.locale)
      : timeFormat;

  /// The pixels of the page.
  Future<ui.Image> image() async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder)..scale(_scale));
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(
        (pageSize.width * _scale).round(),
        (pageSize.height * _scale).round(),
      );
    } finally {
      picture.dispose();
    }
  }

  /// Draws the page and encodes it as PNG.
  Future<Uint8List> png() async => pngOf(await image());

  TextPainter _text(
    String value, {
    double size = 9.5,
    FontWeight weight = FontWeight.w400,
    Color color = _ink,
    double maxWidth = double.infinity,
    int maxLines = 1,
    String family = FontFamily.iBMPlexSansArabic,
    double height = 1.3,
  }) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: family,
        fontFamilyFallback: const [FontFamily.iBMPlexSansArabic],
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      ),
    ),
    textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  /// Left edge of something [width] wide that starts [start] into the line.
  double _x(double start, double width) =>
      _rtl ? pageSize.width - _margin - start - width : _margin + start;

  /// Draws the page.
  void paint(Canvas canvas) {
    final (:width, :height) = pageSize;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = _paper,
    );
    _paintSky(canvas);

    final foot = height - TawaqMark.signatureFoot;
    TawaqMark.sign(
      canvas,
      Offset(_rtl ? _margin : width - _margin, foot),
      name: labels.l10n.appName,
      color: _accent,
      direction: _rtl ? TextDirection.rtl : TextDirection.ltr,
    );
    final note = _text(
      notes,
      size: 9,
      color: _muted,
      maxWidth: _inner - 96,
      maxLines: 4,
    );
    note.paint(canvas, Offset(_x(0, note.width), foot - note.height / 2));

    const top = _horizon + _dunes + 10;
    final bottom = foot - (note.height / 2).clamp(12, 60) - 12;
    _paintTable(canvas, top, bottom);
  }

  void _paintSky(Canvas canvas) {
    final (:width, height: _) = pageSize;
    final direction = _rtl ? TextDirection.rtl : TextDirection.ltr;
    final sky = SkyBrush(
      tone: _sky.tone,
      colors: _sky.surfaces,
      textDirection: direction,
    );
    final scene = Size(width, _horizon + _dunes);
    final light = Offset(width * (_rtl ? 0.16 : 0.84), _horizon - 44);
    final title = _text(
      labels.monthTitle(month),
      size: _rtl ? 44 : 36,
      weight: FontWeight.w700,
      color: _sky.ink,
      maxWidth: 400,
      family: _rtl ? FontFamily.uthmanTN : FontFamily.iBMPlexSansArabic,
      height: 1.25,
    );
    final other = _text(
      labels.otherCalendarSpan(month.paging, days),
      size: 14.5,
      weight: FontWeight.w500,
      color: _sky.accent,
      maxWidth: 400,
    );
    final below = 24 + title.height + 1;
    final where = _text(place, size: 12, color: _sky.muted, maxWidth: 400);
    final words = [
      (title, Offset(_x(0, title.width), 24)),
      (other, Offset(_x(0, other.width), below)),
      (where, Offset(_x(0, where.width), below + other.height + 3)),
    ];
    canvas
      ..save()
      ..clipRect(Offset.zero & scene);
    sky
      ..backdrop(canvas, scene, horizon: _horizon, calm: 0.62)
      ..glow(canvas, light, 210)
      ..stars(
        canvas,
        scene,
        horizon: _horizon * 0.8,
        clear: [for (final (text, at) in words) (at & text.size).inflate(6)],
      );
    canvas
      ..save()
      ..translate(light.dx, light.dy)
      ..scale(1.7);
    sky.moon(canvas, Offset.zero, disc: false);
    canvas.restore();
    sky.dunes(canvas, scene, horizon: _horizon, ground: _paper);
    canvas.restore();
    for (final (text, at) in words) {
      text.paint(canvas, at);
    }
  }

  void _paintTable(Canvas canvas, double top, double bottom) {
    const header = 24.0;
    final lead = _lead.fold<double>(0, (a, b) => a + b);
    final timeWidth = (_inner - lead) / kPrayerCalendarTimes.length;

    void at(TextPainter painter, double start, double cell, double center) =>
        painter.paint(
          canvas,
          Offset(
            _x(start, cell) + (cell - painter.width) / 2,
            center - painter.height / 2,
          ),
        );
    void from(TextPainter painter, double start, double center) =>
        painter.paint(
          canvas,
          Offset(_x(start, painter.width), center - painter.height / 2),
        );

    for (final (i, prayer) in kPrayerCalendarTimes.indexed) {
      at(
        _text(
          labels.prayer(prayer),
          size: 11,
          weight: FontWeight.w600,
          color: prayer == Prayer.sunrise ? _muted : _accent,
        ),
        lead + i * timeWidth,
        timeWidth,
        top + header / 2,
      );
    }
    final line = Paint()
      ..color = _accent.withValues(alpha: 0.55)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(_margin, top + header),
      Offset(_margin + _inner, top + header),
      line,
    );

    final weeks = days.take(days.length - 1).where((day) => day.isFriday);
    final start = top + header + 4;
    final row = (bottom - start - weeks.length * _weekGap) / days.length;
    final clock = _clock;
    // The sign before an estimated time takes room of its own.
    final timeSize = days.any((day) => day.estimated.isNotEmpty) ? 11.0 : 12.0;
    final hijri = month.paging == PrayerCalendarPaging.hijri;
    var y = start;
    double? railFrom;
    for (final (index, day) in days.indexed) {
      final center = y + row / 2;
      if (day.isFriday) {
        canvas.drawRRect(
          RRect.fromLTRBR(
            _margin - 10,
            y,
            _margin + _inner + 10,
            y + row,
            const Radius.circular(5),
          ),
          Paint()..color = _accent.withValues(alpha: 0.1),
        );
      }
      final weight = day.isFriday ? FontWeight.w600 : FontWeight.w400;
      from(
        _text(
          labels.weekday(day),
          size: 10.5,
          weight: weight,
          color: day.isFriday ? _accent : _muted,
        ),
        0,
        center,
      );
      at(
        _text(
          labels.number(hijri ? day.hijriDay : day.date.day),
          size: 13.5,
          weight: FontWeight.w700,
        ),
        _lead[0],
        _lead[1],
        center,
      );

      final before = index == 0 ? null : days[index - 1];
      final dateStart = _lead[0] + _lead[1] + 12;
      final room = _lead[2] - 24;

      bool marked(PrayerCalendarDay? other) =>
          other != null &&
          other.occasions.isNotEmpty &&
          day.occasions.isNotEmpty &&
          other.occasions.first.id == day.occasions.first.id;
      final occasion =
          day.occasions.isNotEmpty && !(hijri && day.hijriMonth == 9);
      final name = occasion && !marked(before)
          ? _text(
              // Ramadan is already the name of the month beside it.
              day.occasions
                  .where((occasion) => occasion.id != DatedOccasionId.ramadan)
                  .map(labels.occasion)
                  .join(' · '),
              size: 8.5,
              weight: FontWeight.w600,
              color: _accent,
              maxWidth: room,
            )
          : null;
      var date = _text(
        _otherDate(day, before, hijri: hijri),
        size: 10.5,
        color: _muted,
      );
      if (index == 0 && date.width + (name?.width ?? 0) > room) {
        // The first row need not name the month: the header does.
        date = _text(
          labels.number(hijri ? day.date.day : day.hijriDay),
          size: 10.5,
          color: _muted,
        );
      }
      // Some names begin with the Hijri date, such as the ninth of Muharram.
      final named =
          !hijri && (name?.plainText.startsWith(date.plainText) ?? false);
      if (!named) from(date, dateStart, center);
      if (name != null) {
        from(name, named ? dateStart : dateStart + date.width + 6, center);
      }
      if (occasion) {
        if (!marked(before)) railFrom = y + 3;
        final next = index + 1 < days.length ? days[index + 1] : null;
        if (!marked(next)) {
          final rail = _x(dateStart - 8, 0);
          canvas.drawLine(
            Offset(rail, railFrom ?? y + 3),
            Offset(rail, y + row - 3),
            Paint()
              ..color = _accent
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round,
          );
        }
      }

      for (final (i, prayer) in kPrayerCalendarTimes.indexed) {
        at(
          _text(
            labels.time(day, prayer, clock),
            size: timeSize,
            weight: day.isFriday ? FontWeight.w600 : FontWeight.w500,
            color: prayer == Prayer.sunrise ? _muted : _ink,
          ),
          lead + i * timeWidth,
          timeWidth,
          center,
        );
      }
      y += row;
      if (day.isFriday) y += _weekGap;
    }
  }

  /// The date in the other calendar. Its month is named where it begins.
  String _otherDate(
    PrayerCalendarDay day,
    PrayerCalendarDay? before, {
    required bool hijri,
  }) {
    if (hijri) {
      return before == null || before.date.month != day.date.month
          ? labels.dayAndMonth(day)
          : labels.number(day.date.day);
    }
    return before == null || before.hijriMonth != day.hijriMonth
        ? labels.hijriDayAndMonth(day)
        : labels.number(day.hijriDay);
  }
}
