import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

PrayerCalendarMonth gregorian(int year, int month) => PrayerCalendarMonth(
  paging: PrayerCalendarPaging.gregorian,
  year: year,
  month: month,
);

PrayerCalendarMonth hijri(int year, int month) => PrayerCalendarMonth(
  paging: PrayerCalendarPaging.hijri,
  year: year,
  month: month,
);

/// Every calendar cell must equal the Prayer screen's bundle for that day,
/// whatever moment of the day the screen first computed it.
void expectMatchesPrayerScreen(
  PrayerTimeInputs inputs,
  PrayerCalendarMonth month,
) {
  final location = inputs.location;
  for (final day in computePrayerCalendarMonth(inputs: inputs, month: month)) {
    final DateTime(:year, month: m, day: d) = day.date;
    for (final (hour, minute) in [(0, 0), (0, 30), (12, 0), (23, 59)]) {
      final bundle = computePrayerDayBundle(
        inputs: inputs,
        anchorNow: TZDateTime(location, year, m, d, hour, minute),
      );
      final screen = bundle.timeline;
      final reason = '$year-$m-$d at $hour:$minute';
      expect(day.timeOf(Prayer.fajr), screen.fajrToday, reason: reason);
      expect(day.timeOf(Prayer.sunrise), screen.sunriseToday, reason: reason);
      expect(day.timeOf(Prayer.dhuhr), screen.dhuhrToday, reason: reason);
      expect(day.timeOf(Prayer.asr), screen.asrToday, reason: reason);
      expect(day.timeOf(Prayer.maghrib), screen.maghribToday, reason: reason);
      expect(day.timeOf(Prayer.isha), screen.ishaToday, reason: reason);
      expect(day.middleOfNight, screen.middleOfNightToday, reason: reason);
      expect(day.lastThirdOfNight, screen.lastThirdToday, reason: reason);
    }
  }
}

void main() {
  setUpAll(tz.initializeTimeZones);

  late PrayerTimeInputs cairo;
  late PrayerTimeInputs london;
  late PrayerTimeInputs makkah;

  setUp(() {
    cairo = PrayerTimeInputs(
      method: CalculationMethod.egyptian,
      coordinates: Coordinates(30.0444, 31.2357),
      location: getLocation('Africa/Cairo'),
      adhanAdjustments: const {Prayer.fajr: 3, Prayer.isha: -2},
    );
    london = PrayerTimeInputs(
      method: CalculationMethod.muslimWorldLeague,
      coordinates: Coordinates(51.5074, -0.1278),
      location: getLocation('Europe/London'),
    );
    makkah = PrayerTimeInputs(
      method: CalculationMethod.ummAlQura,
      coordinates: Coordinates(21.4225, 39.8262),
      location: getLocation('Asia/Riyadh'),
    );
  });

  group('Gregorian pages', () {
    test('list every day once around Cairo and London clock changes', () {
      // Cairo skips midnight on 24 April 2026 and repeats an hour on
      // 29 October. London changes on 29 March and 25 October.
      for (final month in [3, 4, 10]) {
        final days = gregorian(2026, month).days(hijriAdjustmentDays: 0);
        final length = month == 4 ? 30 : 31;
        expect(
          [for (final day in days) day.day],
          [for (var d = 1; d <= length; d++) d],
        );
        expect(days.every((day) => day.month == month), isTrue);
      }
    });

    test('turn the year and know February', () {
      expect(gregorian(2026, 12).shift(1), gregorian(2027, 1));
      expect(gregorian(2027, 1).shift(-1), gregorian(2026, 12));
      expect(gregorian(2026, 5).shift(12), gregorian(2027, 5));
      expect(gregorian(2028, 2).days(hijriAdjustmentDays: 0), hasLength(29));
      expect(gregorian(2027, 2).days(hijriAdjustmentDays: 0), hasLength(28));
    });

    test('stop at the edges of the Umm al-Qura table', () {
      for (final paging in PrayerCalendarPaging.values) {
        final first = PrayerCalendarMonth(
          paging: paging,
          year: paging.years.first,
          month: 1,
        );
        final last = PrayerCalendarMonth(
          paging: paging,
          year: paging.years.last,
          month: 12,
        );
        expect(first.hasPrevious, isFalse);
        expect(first.hasNext, isTrue);
        expect(last.hasNext, isFalse);
        for (final month in [first, last]) {
          for (final adjustment in [-2, 2]) {
            expect(
              computePrayerCalendarMonth(
                inputs: makkah.copyWith(hijriAdjustmentDays: adjustment),
                month: month,
              ),
              isNotEmpty,
            );
          }
        }
      }
    });
  });

  group('Hijri pages', () {
    test('start and end on the published dates', () {
      final ramadan = hijri(1447, 9).days(hijriAdjustmentDays: 0);
      expect(ramadan.first, DateTime.utc(2026, 2, 18));
      expect(ramadan.last, DateTime.utc(2026, 3, 19));
      expect(
        hijri(1448, 1).days(hijriAdjustmentDays: 0).first,
        DateTime.utc(2026, 6, 16),
      );
    });

    test('follow each other without a gap for every adjustment', () {
      for (var adjustment = -2; adjustment <= 2; adjustment++) {
        var month = hijri(1447, 1);
        var expected = month.days(hijriAdjustmentDays: adjustment).first;
        for (var i = 0; i < 26; i++) {
          final days = month.days(hijriAdjustmentDays: adjustment);
          expect(days.length, inInclusiveRange(29, 30));
          for (final day in days) {
            expect(day, expected);
            expected = DateTime.utc(day.year, day.month, day.day + 1);
          }
          month = month.shift(1);
        }
        expect(month, hijri(1449, 3));
      }
    });

    test('every row belongs to the page after an adjustment', () {
      final rows = computePrayerCalendarMonth(
        inputs: makkah.copyWith(hijriAdjustmentDays: -1),
        month: hijri(1447, 9),
      );
      expect(rows.first.date, DateTime.utc(2026, 2, 19));
      expect(rows.map((row) => row.hijriMonth).toSet(), {9});
      expect(
        [for (final row in rows) row.hijriDay],
        [for (var d = 1; d <= rows.length; d++) d],
      );
    });

    test('containing finds the page of a day in both calendars', () {
      final day = DateTime(2026, 2, 18);
      PrayerCalendarMonth page(PrayerCalendarPaging paging, int adjustment) =>
          PrayerCalendarMonth.containing(
            day,
            paging: paging,
            hijriAdjustmentDays: adjustment,
          );
      expect(page(PrayerCalendarPaging.gregorian, 0), gregorian(2026, 2));
      expect(page(PrayerCalendarPaging.hijri, 0), hijri(1447, 9));
      expect(page(PrayerCalendarPaging.hijri, -1), hijri(1447, 8));
    });
  });

  group('times equal the Prayer screen', () {
    test('in Cairo in the months its clock changes', () {
      expectMatchesPrayerScreen(cairo, gregorian(2026, 4));
      expectMatchesPrayerScreen(cairo, gregorian(2026, 10));
    });

    test('in London in the months its clock changes', () {
      expectMatchesPrayerScreen(london, gregorian(2026, 3));
      expectMatchesPrayerScreen(london, gregorian(2026, 10));
    });

    test('across a year boundary and a Hijri page', () {
      expectMatchesPrayerScreen(makkah, gregorian(2026, 12));
      expectMatchesPrayerScreen(makkah, gregorian(2027, 1));
      expectMatchesPrayerScreen(
        makkah.copyWith(hijriAdjustmentDays: 1),
        hijri(1448, 9),
      );
    });
  });

  test('the day before a clock change keeps its own yesterday', () {
    // 30 March 2026 follows London's 23 hour day. At 00:30, 24 hours earlier
    // is 23:30 on 28 March, so stepping by hours used to pick the wrong day.
    final london0030 = computePrayerDayBundle(
      inputs: london,
      anchorNow: TZDateTime(london.location, 2026, 3, 30, 0, 30),
    );
    final isha = london0030.timeline.ishaYesterday;
    expect((isha.month, isha.day), (3, 29));
  });

  test('local wall time moves with the clock change', () {
    final rows = computePrayerCalendarMonth(
      inputs: london,
      month: gregorian(2026, 3),
    );
    final before = rows[27].timeOf(Prayer.dhuhr)!;
    final after = rows[28].timeOf(Prayer.dhuhr)!;
    expect((before.hour, after.hour), (12, 13));
  });

  group('Ramadan Isha with Umm al-Qura', () {
    Duration ishaGap(int adjustment, DateTime day) {
      final row = computePrayerCalendarDay(
        inputs: makkah.copyWith(hijriAdjustmentDays: adjustment),
        day: day,
      );
      return row.timeOf(Prayer.isha)!.difference(row.timeOf(Prayer.maghrib)!);
    }

    const usual = Duration(minutes: 90);
    const ramadan = Duration(minutes: 120);

    test('follows the adjusted first day of Ramadan', () {
      final first = DateTime(2026, 2, 18);
      expect(ishaGap(0, first), ramadan);
      expect(ishaGap(-1, first), usual);
      expect(ishaGap(-1, DateTime(2026, 2, 19)), ramadan);
      expect(ishaGap(1, DateTime(2026, 2, 17)), ramadan);
      expect(ishaGap(0, DateTime(2026, 2, 17)), usual);
    });

    test('ends with the adjusted Ramadan', () {
      final eid = DateTime(2026, 3, 20);
      expect(ishaGap(0, eid), usual);
      expect(ishaGap(-1, eid), ramadan);
      expect(ishaGap(1, DateTime(2026, 3, 19)), usual);
    });

    test('leaves other methods alone', () {
      for (final adjustment in [-2, 0, 2]) {
        final row = computePrayerCalendarDay(
          inputs: cairo.copyWith(hijriAdjustmentDays: adjustment),
          day: DateTime(2026, 2, 18),
        );
        final base = computePrayerCalendarDay(
          inputs: cairo,
          day: DateTime(2026, 2, 18),
        );
        expect(row.timeOf(Prayer.isha), base.timeOf(Prayer.isha));
      }
    });
  });

  test('fast length is the difference between the minutes on display', () {
    for (final row in computePrayerCalendarMonth(
      inputs: cairo,
      month: gregorian(2026, 10),
    )) {
      final fajr = row.timeOf(Prayer.fajr)!;
      final maghrib = row.timeOf(Prayer.maghrib)!;
      expect(
        row.fastingDuration!.inMinutes,
        maghrib.hour * 60 + maghrib.minute - fajr.hour * 60 - fajr.minute,
      );
    }
  });

  group('high latitudes', () {
    late PrayerTimeInputs tromso;
    setUp(
      () => tromso = PrayerTimeInputs(
        method: CalculationMethod.muslimWorldLeague,
        coordinates: Coordinates(69.6492, 18.9553),
        location: getLocation('Europe/Berlin'),
      ),
    );

    test('mark estimated times', () {
      final june = computePrayerCalendarMonth(
        inputs: tromso,
        month: gregorian(2026, 6),
      );
      expect(june.every((day) => day.estimated.length == 6), isTrue);
      final april = computePrayerCalendarDay(
        inputs: tromso,
        day: DateTime(2026, 4, 20),
      );
      expect(april.estimated, {Prayer.fajr, Prayer.isha});
    });

    test('keep a row for days without usable times', () {
      final january = computePrayerCalendarMonth(
        inputs: tromso,
        month: gregorian(2026, 1),
      );
      expect(january, hasLength(31));
      expect(
        [
          for (final day in january)
            if (day.schedule == null) day.date.day,
        ],
        [14, 15],
      );
      expect(january[13].timeOf(Prayer.fajr), isNull);
      expect(january[13].fastingDuration, isNull);
    });
  });

  group('occasions', () {
    List<DatedOccasionId> on(int month, int day) => [
      for (final o in occasionsOn(hijriMonth: month, hijriDay: day)) o.id,
    ];

    test('fall on their Hijri days', () {
      expect(on(9, 1), [DatedOccasionId.ramadan]);
      expect(on(9, 30), [DatedOccasionId.ramadan]);
      expect(on(10, 1), [DatedOccasionId.eidAlFitr]);
      expect(on(10, 2), isEmpty);
      expect(on(1, 9), [DatedOccasionId.tasua]);
      expect(on(1, 10), [DatedOccasionId.ashura]);
      expect(on(12, 9), [DatedOccasionId.arafah]);
      expect(on(12, 10), [DatedOccasionId.eidAlAdha]);
      expect(on(12, 11), [DatedOccasionId.tashriq]);
      expect(on(7, 13), [DatedOccasionId.whiteDays]);
      expect(on(7, 16), isEmpty);
    });

    test('do not offer white days in Ramadan or on a day of Tashriq', () {
      expect(on(9, 14), [DatedOccasionId.ramadan]);
      expect(on(12, 13), [DatedOccasionId.tashriq]);
      expect(on(12, 14), [DatedOccasionId.whiteDays]);
    });

    test('carry no reference until a verified one is added', () {
      expect(kDatedOccasions.every((o) => o.hadithReference == null), isTrue);
    });
  });
}
