import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/utils/hijri_format.dart';

void main() {
  (int, int, int) hijri(DateTime date, int adjustment) {
    final result = HijriFormat.resolve(date, adjustmentDays: adjustment);
    return (result.hYear, result.hMonth, result.hDay);
  }

  // R.H. van Gent, "Principal Days of Observance" of the Umm al-Qura calendar.
  // https://webspace.science.uu.nl/~gent0113/islam/ummalqura_principal.htm
  final published = {
    DateTime(2025, 6, 26): (1447, 1, 1),
    DateTime(2026, 2, 18): (1447, 9, 1),
    DateTime(2026, 3, 20): (1447, 10, 1),
    DateTime(2026, 5, 27): (1447, 12, 10),
    DateTime(2026, 6, 16): (1448, 1, 1),
    DateTime(2027, 2, 8): (1448, 9, 1),
    DateTime(2027, 3, 9): (1448, 10, 1),
    DateTime(2027, 5, 16): (1448, 12, 10),
  };

  test('matches the published Umm al-Qura dates with no adjustment', () {
    published.forEach((date, expected) => expect(hijri(date, 0), expected));
  });

  test('moves across month and year boundaries', () {
    // Ramadan 1447 starts on 18 February 2026 in Umm al-Qura.
    expect(hijri(DateTime(2026, 2, 17), 1), (1447, 9, 1));
    expect(hijri(DateTime(2026, 2, 18), -1).$2, 8);
    expect(hijri(DateTime(2026, 2, 19), -1), (1447, 9, 1));
    // The Hijri year turns on 16 June 2026.
    expect(hijri(DateTime(2026, 6, 14), 2), (1448, 1, 1));
    expect(hijri(DateTime(2026, 6, 17), -2).$1, 1447);
    // A Gregorian year boundary.
    expect(
      hijri(DateTime(2026, 12, 31), 1),
      hijri(DateTime(2027), 0),
    );
  });

  test('toGregorian is the inverse of resolve for every adjustment', () {
    for (var adjustment = -2; adjustment <= 2; adjustment++) {
      for (var i = 0; i < 400; i++) {
        final day = DateTime.utc(2026, 1, 1 + i);
        final (year, month, hijriDay) = hijri(day, adjustment);
        expect(
          HijriFormat.toGregorian(
            year: year,
            month: month,
            day: hijriDay,
            adjustmentDays: adjustment,
          ),
          day,
        );
      }
    }
  });

  test('never moves the weekday', () {
    // 25 December 2026 is a Friday.
    final friday = DateTime(2026, 12, 25);
    for (var adjustment = -2; adjustment <= 2; adjustment++) {
      expect(
        HijriFormat.shortWeekday(friday, 'en', adjustmentDays: adjustment),
        'Fri',
      );
      expect(
        HijriFormat.accessibilityLabel(
          friday,
          'en',
          adjustmentDays: adjustment,
        ),
        startsWith('Friday, '),
      );
    }
  });
}
