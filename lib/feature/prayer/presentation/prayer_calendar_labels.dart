import 'package:adhan_dart/adhan_dart.dart';
import 'package:intl/intl.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Marks a time that was estimated.
const kEstimatedMark = '≈';

/// Words and dates of the prayer calendar in one language, shared by the
/// screen and every export.
class PrayerCalendarLabels {
  /// Creates labels for [l10n].
  const new(this.l10n);

  /// Source strings.
  final AppLocalizations l10n;

  String get _language => l10n.localeName;

  /// [value] in the digits of the language.
  String number(int value) => localizeDigits('$value', _language);

  String _hijriYear(int year) => l10n.prayerCalendarHijriYear(number(year));

  /// "Sat" / "السبت".
  String weekday(PrayerCalendarDay day) =>
      DateFormat.E(_language).format(day.date);

  /// "26 Dec".
  String dayAndMonth(PrayerCalendarDay day) =>
      DateFormat('d MMM', _language).format(day.date);

  /// "Saturday 26 December 2026".
  String fullDate(PrayerCalendarDay day) =>
      DateFormat('EEEE d MMMM y', _language).format(day.date);

  /// "16 Rajab".
  String hijriDayAndMonth(PrayerCalendarDay day) =>
      '${number(day.hijriDay)} ${HijriFormat.monthName(day.hijriMonth, _language)}';

  /// "16 Rajab 1448 AH".
  String hijriFullDate(PrayerCalendarDay day) =>
      '${hijriDayAndMonth(day)} ${_hijriYear(day.hijriYear)}';

  /// Name of month [number] (1-12) in the [paging] calendar.
  String monthName(PrayerCalendarPaging paging, int number) => switch (paging) {
    PrayerCalendarPaging.gregorian => DateFormat.LLLL(
      _language,
    ).format(DateTime.utc(2000, number)),
    PrayerCalendarPaging.hijri => HijriFormat.monthName(number, _language),
  };

  /// "December 2026" or "Rajab 1448 AH".
  String monthTitle(PrayerCalendarMonth month) {
    final name = monthName(month.paging, month.month);
    return switch (month.paging) {
      PrayerCalendarPaging.gregorian => '$name ${number(month.year)}',
      PrayerCalendarPaging.hijri => '$name ${_hijriYear(month.year)}',
    };
  }

  /// The months of the other calendar that [days] cover.
  String otherCalendarSpan(
    PrayerCalendarPaging paging,
    List<PrayerCalendarDay> days,
  ) {
    if (days.isEmpty) return '';
    final (first, last) = (days.first, days.last);
    final other = switch (paging) {
      PrayerCalendarPaging.gregorian => PrayerCalendarPaging.hijri,
      PrayerCalendarPaging.hijri => PrayerCalendarPaging.gregorian,
    };
    PrayerCalendarMonth monthOf(PrayerCalendarDay day) => PrayerCalendarMonth(
      paging: other,
      year: other == PrayerCalendarPaging.hijri ? day.hijriYear : day.date.year,
      month: other == PrayerCalendarPaging.hijri
          ? day.hijriMonth
          : day.date.month,
    );
    final (from, to) = (monthOf(first), monthOf(last));
    if (from == to) return monthTitle(from);
    final start = from.year == to.year
        ? monthName(other, from.month)
        : monthTitle(from);
    return '$start – ${monthTitle(to)}';
  }

  /// Column heading or label for [prayer]. A [date] on Friday says Jumuah.
  String prayer(Prayer prayer, {DateTime? date}) =>
      prayer.getLocaleName(l10n, date: date);

  /// Where the hadith is found.
  String hadith(HadithReference hadith) {
    final number = localizeDigits('${hadith.number}', _language);
    return switch (hadith.collection) {
      HadithCollection.bukhari => l10n.hadithBukhari(number),
      HadithCollection.muslim => l10n.hadithMuslim(number),
      HadithCollection.abuDawud => l10n.hadithAbuDawud(number),
    };
  }

  /// Name of [occasion].
  String occasion(DatedOccasion occasion) => switch (occasion.id) {
    DatedOccasionId.ramadan => l10n.prayerCalendarOccasionRamadan,
    DatedOccasionId.eidAlFitr => l10n.prayerCalendarOccasionEidAlFitr,
    DatedOccasionId.tasua => l10n.prayerCalendarOccasionTasua,
    DatedOccasionId.ashura => l10n.prayerCalendarOccasionAshura,
    DatedOccasionId.arafah => l10n.prayerCalendarOccasionArafah,
    DatedOccasionId.eidAlAdha => l10n.prayerCalendarOccasionEidAlAdha,
    DatedOccasionId.tashriq => l10n.prayerCalendarOccasionTashriq,
    DatedOccasionId.whiteDays => l10n.prayerCalendarOccasionWhiteDays,
  };

  /// The time of [prayer] on [day], marked when it is estimated.
  String time(PrayerCalendarDay day, Prayer prayer, DateFormat format) {
    final time = day.timeOf(prayer);
    if (time == null) return '–';
    final label = format.format(time);
    return day.estimated.contains(prayer) ? '$kEstimatedMark $label' : label;
  }

  /// Says that the user moved the Hijri dates, so a printed page is not
  /// mistaken for the published calendar. Null when they did not.
  String? hijriAdjustment(int adjustmentDays) => adjustmentDays == 0
      ? null
      : l10n.prayerCalendarHijriAdjusted(
          hijriAdjustmentLabel(l10n, adjustmentDays),
        );
}

/// "1 day ahead", "2 days behind" or "No change".
String hijriAdjustmentLabel(AppLocalizations l10n, int days) =>
    l10n.hijriAdjustmentValue(switch (days) {
      0 => 'zero',
      < 0 => 'minus${-days}',
      _ => 'plus$days',
    });
