import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:tawaq/core/utils/hijri_format.dart';

void main() {
  setUpAll(initializeDateFormatting);

  group('HijriFormat', () {
    test('formats Gregorian date in English', () {
      final label = HijriFormat.formatDate(
        DateTime(2026, 6, 10),
        'en',
        adjustmentDays: 0,
      );

      expect(label, isNotEmpty);
      expect(label, isNot(contains('June')));
    });

    test('formats day-of-month for line calendar cells', () {
      final day = HijriFormat.dayOfMonth(
        DateTime(2026, 6, 10),
        'ar',
        adjustmentDays: 0,
      );

      expect(day, isNotEmpty);
      expect(day, isNot(contains('10')));
    });

    test('spells an Arabic weekday as every other date in the app does', () {
      for (var day = 1; day <= 7; day++) {
        final date = DateTime(2026, 6, day);
        final name = DateFormat.EEEE('ar').format(date);
        final written = HijriFormat.formatDate(
          date,
          'ar',
          adjustmentDays: 0,
          pattern: 'DDDD, dd MMMM yyyy',
        );
        expect(written, startsWith('$name، '));
        expect(written, isNot(contains(',')));
      }
    });

    test('writes the Arabic month names correctly', () {
      // hijri_date itself says ربيع الاول, جمادى الأول and جمادى الثاني.
      expect(HijriFormat.monthName(3, 'ar'), 'ربيع الأول');
      expect(HijriFormat.monthName(5, 'ar'), 'جمادى الأولى');
      expect(HijriFormat.monthName(6, 'ar'), 'جمادى الآخرة');
      expect(
        HijriFormat.formatDate(DateTime(2026, 12, 1), 'ar', adjustmentDays: 0),
        contains('جمادى الآخرة'),
      );
    });

    test('falls back to English for unsupported locales', () {
      expect(
        () => HijriFormat.fromGregorian(
          DateTime(2026, 6, 10),
          'fr',
          adjustmentDays: 0,
        ),
        returnsNormally,
      );
    });
  });
}
