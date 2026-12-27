import 'package:adhan_dart/adhan_dart.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:timezone/timezone.dart';

/// Formatting helpers for computing human-readable time differences.
extension DateTimeDifference on DateTime {
  /// Returns the absolute difference between this time and [other] formatted
  /// as `HH:mm:ss`.
  String timeDifference(DateTime other) {
    final duration = difference(other);
    return '${duration.inHours.toString().padLeft(2, '0')}:'
        '${(duration.inMinutes % 60).toString().padLeft(2, '0')}:'
        '${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  /// Converts this [DateTime] to the given timezone [location].
  DateTime toLocation(Location location) {
    return TZDateTime.from(this, location);
  }

  /// Whether this instant falls on the same calendar day as [other]
  /// in [location].
  bool isSameCalendarDay(DateTime other, Location location) {
    final day = calendarDayIn(location);
    final otherDay = other.calendarDayIn(location);
    return day.year == otherDay.year &&
        day.month == otherDay.month &&
        day.day == otherDay.day;
  }

  /// Midnight on this instant's calendar day in [location] (naive [DateTime]).
  DateTime calendarDayIn(Location location) {
    final local = toLocation(location);
    return DateTime(local.year, local.month, local.day);
  }
}

/// Convenience formatter for [Duration] instances.
extension DurationFormatting on Duration {
  /// Returns the duration formatted as `HH:mm:ss`.
  String toHHMMSS({required bool useHinduArabicNumerals}) {
    final totalSeconds = inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds ~/ 60) % 60;
    final seconds = totalSeconds % 60;

    final buffer = StringBuffer()
      ..write(
        _formatNumber(
          hours,
          minDigits: 2,
          useHinduArabicNumerals: useHinduArabicNumerals,
        ),
      )
      ..write(':')
      ..write(
        _formatNumber(
          minutes,
          minDigits: 2,
          useHinduArabicNumerals: useHinduArabicNumerals,
        ),
      )
      ..write(':')
      ..write(
        _formatNumber(
          seconds,
          minDigits: 2,
          useHinduArabicNumerals: useHinduArabicNumerals,
        ),
      );

    return buffer.toString();
  }
}

String _formatNumber(
  int value, {
  required int minDigits,
  required bool useHinduArabicNumerals,
}) {
  final westernDigits = value.toString().padLeft(minDigits, '0');
  if (!useHinduArabicNumerals) return westernDigits;

  final buffer = StringBuffer();
  for (final codeUnit in westernDigits.codeUnits) {
    buffer.write(_arabicIndicDigits[codeUnit - 48]);
  }
  return buffer.toString();
}

const List<String> _arabicIndicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Localized labels for [CalculationMethod] values.
extension MethodLocaleExtension on CalculationMethod {
  /// Returns the localized name for this calculation method.
  String getLocaleName(AppLocalizations locale) {
    return switch (this) {
      OtherCalculationMethod() => locale.other,
      MuslimWorldLeague() => locale.muslimWorldLeague,
      Egyptian() => locale.egyptian,
      Karachi() => locale.karachi,
      UmmAlQura() => locale.ummAlQura,
      Dubai() => locale.dubai,
      MoonsightingCommittee() => locale.moonsightingCommittee,
      NorthAmerica() => locale.northAmerica,
      Kuwait() => locale.kuwait,
      Qatar() => locale.qatar,
      Singapore() => locale.singapore,
      Tehran() => locale.tehran,
      Turkiye() => locale.turkiye,
      Morocco() => locale.morocco,
      CustomCalculationMethod() => locale.other,
    };
  }
}

/// Utilities for reading localized prayer times from [PrayerTimes].
extension PrayerLocaleExtension on PrayerTimes {
  /// Returns the localized [DateTime] for [prayer] in the supplied [location].
  DateTime getTimesForPrayer(Prayer prayer, Location location) =>
      TZDateTime.from(timeForPrayer(prayer), location);
}

/// Localized display names for [Prayer] values.
extension PrayerLocaleNameExtension on Prayer {
  /// Returns the localized label for this prayer, including Friday handling
  /// for Jumu'ah.
  String getLocaleName(AppLocalizations locale, {DateTime? date}) {
    return switch (this) {
      Prayer.fajr => locale.fajr,
      Prayer.sunrise => locale.sunrise,
      Prayer.dhuhr =>
        date?.weekday == DateTime.friday ? locale.jumuah : locale.dhuhr,
      Prayer.asr => locale.asr,
      Prayer.maghrib => locale.maghrib,
      Prayer.isha => locale.isha,
      Prayer.ishaBefore => locale.lastThirdOfTheNight,
      Prayer.fajrAfter => locale.midnight,
    };
  }
}
