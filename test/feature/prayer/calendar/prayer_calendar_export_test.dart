import 'dart:convert';
import 'dart:ui' show Paragraph;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_export.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_print_page.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

/// Counts the texts that are drawn.
class _TextCounter extends Fake implements Canvas {
  int texts = 0;

  @override
  void drawParagraph(Paragraph paragraph, Offset offset) => texts++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting();
  });

  PrayerCalendarLabels labels(String language) =>
      PrayerCalendarLabels(lookupAppLocalizations(Locale(language)));

  List<PrayerCalendarDay> london(int month) => computePrayerCalendarMonth(
    inputs: PrayerTimeInputs(
      method: CalculationMethod.muslimWorldLeague,
      coordinates: Coordinates(51.5074, -0.1278),
      location: getLocation('Europe/London'),
    ),
    month: PrayerCalendarMonth(
      paging: PrayerCalendarPaging.gregorian,
      year: 2026,
      month: month,
    ),
  );

  List<PrayerCalendarDay> tromso() => computePrayerCalendarMonth(
    inputs: PrayerTimeInputs(
      method: CalculationMethod.muslimWorldLeague,
      coordinates: Coordinates(69.6492, 18.9553),
      location: getLocation('Europe/Berlin'),
    ),
    month: const PrayerCalendarMonth(
      paging: PrayerCalendarPaging.gregorian,
      year: 2026,
      month: 5,
    ),
  );

  group('CSV', () {
    for (final language in ['en', 'ar']) {
      test('has one full row per day in $language', () {
        final days = london(3);
        final csv = prayerCalendarCsv(days: days, labels: labels(language));
        expect(csv, startsWith('\uFEFF'));
        final rows = const LineSplitter()
            .convert(csv.substring(1))
            .map((row) => row.split(','))
            .toList();
        expect(rows, hasLength(32));
        expect(rows.every((row) => row.length == 12), isTrue);
        final time = DateFormat('HH:mm', 'en');
        for (final (i, day) in days.indexed) {
          final row = rows[i + 1];
          expect(row[0], '2026-03-${'${i + 1}'.padLeft(2, '0')}');
          for (final (j, prayer) in kPrayerCalendarTimes.indexed) {
            expect(row[3 + j], time.format(day.timeOf(prayer)!));
          }
        }
      });
    }

    test('leaves times empty when the day has none', () {
      final row = const LineSplitter().convert(
        prayerCalendarCsv(days: tromso(), labels: labels('en')),
      )[17];
      expect(row, startsWith('2026-05-17,Sun,30 Dhu Al-Qi\'dah 1447 AH,,,,,,'));
      expect(row, endsWith('No times for this day'));
    });
  });

  group('ICS', () {
    String ics(
      List<PrayerCalendarDay> days, {
      String language = 'en',
      String place = 'London',
    }) => prayerCalendarIcs(
      title: 'March 2026',
      locationName: place,
      days: days,
      labels: labels(language),
      exportedAt: DateTime.utc(2026, 3, 1, 8, 5),
    );

    test('writes the exact instant on both sides of a clock change', () {
      final days = london(3);
      final file = ics(days);
      final starts = RegExp(r'DTSTART:(\d{8}T\d{6}Z)')
          .allMatches(file)
          .map((m) => m[1])
          .toList();
      expect(starts, hasLength(31 * 5));
      final format = DateFormat("yyyyMMdd'T'HHmm'00Z'", 'en');
      var i = 0;
      for (final day in days) {
        for (final prayer in [
          Prayer.fajr,
          Prayer.dhuhr,
          Prayer.asr,
          Prayer.maghrib,
          Prayer.isha,
        ]) {
          expect(starts[i++], format.format(day.timeOf(prayer)!.toUtc()));
        }
      }
      // 29 March starts summer time: 13:06 on the clock is 12:06 UTC.
      final dhuhr = days[28].timeOf(Prayer.dhuhr)!;
      expect(dhuhr.hour, 13);
      expect(dhuhr.toUtc().hour, 12);
    });

    test('keeps ids stable and unique, so importing twice adds nothing', () {
      Iterable<String?> ids(String file) =>
          RegExp('UID:(.*)\r\n').allMatches(file).map((m) => m[1]);
      final first = ids(ics(london(3))).toList();
      expect(first.toSet(), hasLength(first.length));
      expect(ids(ics(london(3))), first);
    });

    test('ends lines with CRLF and folds them at 75 octets', () {
      final file = ics(
        london(3),
        language: 'ar',
        place: 'مدينة طويلة الاسم جدا, حي بعيد; شارع آخر لا ينتهي اسمه أبدا',
      );
      expect(file.replaceAll('\r\n', ''), isNot(contains('\n')));
      for (final line in file.split('\r\n')) {
        expect(utf8.encode(line).length, lessThanOrEqualTo(75));
      }
      final unfolded = file.replaceAll('\r\n ', '');
      expect(unfolded, contains(r'جدا\, حي بعيد\; شارع'));
    });

    test('skips days without times and says when a time is estimated', () {
      final file = ics(tromso());
      expect(file, isNot(contains('UID:20260517')));
      expect(file, contains('DESCRIPTION:Estimated'));
    });
  });

  group('text', () {
    test('shows each day the way the app does', () {
      final days = london(3);
      final text = prayerCalendarText(
        title: 'March 2026',
        days: days,
        labels: labels('en'),
        timeFormat: DateFormat.Hm('en'),
      );
      final lines = text.split('\n');
      expect(lines.first, 'March 2026');
      expect(lines, hasLength(33));
      final sixth = days[5];
      expect(
        lines[7],
        startsWith(
          'Fri 6 Mar (17 Ramadan): Fajr '
          '${DateFormat.Hm('en').format(sixth.timeOf(Prayer.fajr)!)}, ',
        ),
      );
      expect(lines[7], endsWith(' · Ramadan'));
    });

    test('Arabic never mixes two kinds of digits', () {
      final text = prayerCalendarText(
        title: '',
        days: london(3),
        labels: labels('ar'),
        timeFormat: DateFormat.jm('ar'),
      );
      expect(
        text.contains(RegExp('[0-9]')) && text.contains(RegExp('[٠-٩]')),
        isFalse,
      );
    });
  });

  test('a printed Hijri month names an occasion beside the full date', () {
    const month = PrayerCalendarMonth(
      paging: PrayerCalendarPaging.hijri,
      year: 1455,
      month: 1,
    );
    final days = computePrayerCalendarMonth(
      inputs: PrayerTimeInputs(
        method: CalculationMethod.ummAlQura,
        coordinates: Coordinates(24.7136, 46.6753),
        location: getLocation('Asia/Riyadh'),
      ),
      month: month,
    );
    // The ninth of the one month is the ninth of the other.
    expect(days[8].hijriDay, 9);
    expect(days[8].date.day, 9);
    expect(
      labels('en').occasion(days[8].occasions.single),
      startsWith('9 Muharram'),
    );
    int texts(List<PrayerCalendarDay> days) {
      final canvas = _TextCounter();
      PrayerCalendarPrintPage(
        month: month,
        place: 'Riyadh',
        notes: '',
        days: days,
        labels: labels('en'),
        timeFormat: DateFormat.jm('en'),
        theme: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
      ).paint(canvas);
      return canvas.texts;
    }

    // The day before has no name. A named day has one text more than it.
    final [..., plain, named] = days.sublist(0, 9);
    expect(plain.occasions, isEmpty);
    expect(texts([plain, named]), texts([plain, plain]) + 1);
  });
}
