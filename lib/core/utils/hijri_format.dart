import 'package:hijri_date/hijri.dart';
import 'package:timezone/timezone.dart' show TZDateTime;

/// Largest correction, in days, a user can apply to the Hijri calendar.
const kMaxHijriAdjustmentDays = 2;

/// The single owner of Hijri dates in the app.
///
/// The base calendar is Umm al-Qura. Local moon sighting can differ from it by
/// a day or two, so every lookup takes the user's `adjustmentDays` (from
/// `PrayerSettings.hijriAdjustmentDays`). The argument is required on purpose:
/// a caller that forgot it would silently show a different Hijri date from the
/// rest of the app.
abstract final class HijriFormat {
  /// Resolves the Hijri date for the Gregorian [date].
  ///
  /// Uses [date]'s year/month/day wall components as-is. Do not call
  /// [DateTime.toLocal] first — when [date] is a prayer-TZ [TZDateTime], that
  /// would remap to the device timezone and can shift the calendar day.
  ///
  /// The adjustment moves the Hijri date only. The weekday always stays the
  /// real weekday of [date].
  static HijriDate resolve(DateTime date, {required int adjustmentDays}) {
    final shifted = DateTime.utc(
      date.year,
      date.month,
      date.day + adjustmentDays,
    );
    return HijriDate.fromDate(shifted)..wkDay = date.weekday;
  }

  /// Gregorian day (UTC midnight, calendar components only) on which the given
  /// Hijri day falls once [adjustmentDays] is applied. Inverse of [resolve].
  static DateTime toGregorian({
    required int year,
    required int month,
    required int day,
    required int adjustmentDays,
  }) {
    final base = HijriDate().hijriToGregorian(year, month, day);
    return DateTime.utc(base.year, base.month, base.day - adjustmentDays);
  }

  /// Resolves [date] with month and weekday names in [languageCode].
  static HijriDate fromGregorian(
    DateTime date,
    String languageCode, {
    required int adjustmentDays,
  }) {
    HijriDate.setLocal(_resolveLocale(languageCode));
    return resolve(date, adjustmentDays: adjustmentDays);
  }

  /// Formats [date] using hijri_date pattern tokens (`dd`, `MMMM`, `DD`, …).
  static String formatDate(
    DateTime date,
    String languageCode, {
    required int adjustmentDays,
    String pattern = 'dd MMMM yyyy',
  }) {
    return fromGregorian(
      date,
      languageCode,
      adjustmentDays: adjustmentDays,
    ).toFormat(
      _resolveLocale(languageCode) == 'ar'
          ? pattern
                .replaceFirst(
                  'MMMM',
                  _arabicMonths[_month(date, adjustmentDays) - 1],
                )
                .replaceFirst('DDDD', 'ال${_arabicWeekdays[date.weekday - 1]}')
                .replaceFirst('DD', _arabicWeekdays[date.weekday - 1])
                .replaceAll(',', '،')
          : pattern,
    );
  }

  /// Name of Hijri [month] (1-12).
  static String monthName(int month, String languageCode) {
    final locale = _resolveLocale(languageCode);
    if (locale == 'ar') return _arabicMonths[month - 1];
    HijriDate.setLocal(locale);
    return HijriDate().getMonths()[month]!;
  }

  /// Full Hijri label for accessibility.
  static String accessibilityLabel(
    DateTime date,
    String languageCode, {
    required int adjustmentDays,
  }) {
    return formatDate(
      date,
      languageCode,
      adjustmentDays: adjustmentDays,
      pattern: 'DDDD, dd MMMM yyyy',
    );
  }

  /// Short weekday name for line-calendar cells.
  static String shortWeekday(
    DateTime date,
    String languageCode, {
    required int adjustmentDays,
  }) {
    return formatDate(
      date,
      languageCode,
      adjustmentDays: adjustmentDays,
      pattern: 'DD',
    );
  }

  /// Day-of-month numeral for line-calendar cells.
  static String dayOfMonth(
    DateTime date,
    String languageCode, {
    required int adjustmentDays,
  }) {
    return formatDate(
      date,
      languageCode,
      adjustmentDays: adjustmentDays,
      pattern: 'dd',
    );
  }

  static int _month(DateTime date, int adjustmentDays) =>
      resolve(date, adjustmentDays: adjustmentDays).hMonth;

  /// The month names as they are written. hijri_date misspells three of them.
  static const _arabicMonths = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  /// The weekdays without their article, from Monday. hijri_date writes Monday
  /// with a hamza that the rest of the app, rightly, leaves out.
  static const _arabicWeekdays = [
    'اثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
    'أحد',
  ];

  static String _resolveLocale(String languageCode) {
    final code = languageCode.split('_').first;
    return switch (code) {
      'ar' => 'ar',
      'tr' => 'tr',
      'id' => 'id',
      'ms' => 'ms',
      'bn' => 'bn',
      'ur' => 'ur',
      'fil' => 'fil',
      _ => 'en',
    };
  }
}
