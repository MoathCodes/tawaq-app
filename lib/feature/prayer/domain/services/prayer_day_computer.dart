import 'package:adhan_dart/adhan_dart.dart';
import 'package:logger/logger.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/services/adhan_time_utils.dart';
import 'package:timezone/timezone.dart';

/// Shared rounding policy for all prayer-time reads (live and historical).
const kPrayerTimesRoundToMinutes = false;

/// Computes prayer times for [anchor]'s calendar day using [inputs].
///
/// Only the year, month and day of [anchor] matter, read as they stand. Pass a
/// day already expressed in the prayer timezone.
///
/// Does **not** apply user [PrayerTimeInputs.adhanAdjustments] — those are
/// added by [computePrayerDaySchedule] after sunnah times are derived from the
/// raw schedule.
PrayerTimes computePrayerTimesForAnchor({
  required PrayerTimeInputs inputs,
  required DateTime anchor,
  Logger? log,
}) {
  var times = PrayerTimes(
    // Noon where the prayers are, not on this computer: the day key of a
    // schedule is read from this instant in the prayer timezone, and noon
    // exists on every calendar day.
    date: TZDateTime(
      inputs.location,
      anchor.year,
      anchor.month,
      anchor.day,
      12,
    ),
    coordinates: inputs.coordinates,
    calculationMethod: inputs.method,
    roundToMinutes: kPrayerTimesRoundToMinutes,
  );

  // Umm al-Qura puts Isha 90 minutes after Maghrib, and 120 in Ramadan. The
  // extra half hour belongs to the Ramadan people are actually fasting, so the
  // rule follows the user's Hijri adjustment. Otherwise the app could say
  // "1 Ramadan" while still using the Sha'ban Isha, and keep the late Isha on
  // Eid night.
  if (inputs.method is UmmAlQura &&
      HijriFormat.resolve(
            anchor,
            adjustmentDays: inputs.hijriAdjustmentDays,
          ).hMonth ==
          9) {
    log?.d('Adjusting Isha for Ramadan');
    times = times.copyWith(isha: times.isha.add(const Duration(minutes: 30)));
  }

  return times;
}

/// Computes the schedule of one calendar [day] (year, month and day as given).
///
/// The single per-day computation behind the live Prayer screen, its past days
/// and the prayer calendar, so all three show the same minute.
///
/// Sunnah night windows stay derived from the **unadjusted** schedule so
/// middle/last-third of night do not shift with per-prayer adhan offsets.
PrayerDaySchedule computePrayerDaySchedule({
  required PrayerTimeInputs inputs,
  required DateTime day,
  Logger? log,
}) {
  final raw = computePrayerTimesForAnchor(
    inputs: inputs,
    anchor: day,
    log: log,
  );
  return PrayerDaySchedule(
    times: _applyAdhanAdjustments(raw, inputs.adhanAdjustments),
    sunnah: SunnahTimes(raw),
  );
}

/// Builds today/yesterday prayer bundles for the calendar day of [anchorNow].
///
/// Obligatory adhan times in [PrayerDayBundle.today] / [PrayerDayBundle.yesterday]
/// and [PrayerDayTimeline] include [PrayerTimeInputs.adhanAdjustments].
PrayerDayBundle computePrayerDayBundle({
  required PrayerTimeInputs inputs,
  required TZDateTime anchorNow,
  Logger? log,
}) {
  final location = inputs.location;
  final localNow = TZDateTime.from(anchorNow, location);

  final PrayerDaySchedule(times: today, sunnah: todaySunnah) =
      computePrayerDaySchedule(inputs: inputs, day: localNow, log: log);
  final PrayerDaySchedule(times: yesterday, sunnah: yesterdaySunnah) =
      computePrayerDaySchedule(
        inputs: inputs,
        // Calendar step, not 24 hours: the day before may be 23 or 25 long.
        day: DateTime.utc(localNow.year, localNow.month, localNow.day - 1),
        log: log,
      );

  final timeline = PrayerDayTimeline(
    fajrToday: TZDateTime.from(today.fajr, location),
    sunriseToday: TZDateTime.from(today.sunrise, location),
    dhuhrToday: TZDateTime.from(today.dhuhr, location),
    asrToday: TZDateTime.from(today.asr, location),
    maghribToday: TZDateTime.from(today.maghrib, location),
    ishaToday: TZDateTime.from(today.isha, location),
    asrYesterday: TZDateTime.from(yesterday.asr, location),
    maghribYesterday: TZDateTime.from(yesterday.maghrib, location),
    ishaYesterday: TZDateTime.from(yesterday.isha, location),
    middleOfNightToday: TZDateTime.from(todaySunnah.middleOfTheNight, location),
    middleOfNightYesterday: TZDateTime.from(
      yesterdaySunnah.middleOfTheNight,
      location,
    ),
    lastThirdToday: TZDateTime.from(todaySunnah.lastThirdOfTheNight, location),
    lastThirdYesterday: TZDateTime.from(
      yesterdaySunnah.lastThirdOfTheNight,
      location,
    ),
    fajrTomorrow: TZDateTime.from(today.fajrAfter, location),
  );

  return PrayerDayBundle(
    today: today,
    yesterday: yesterday,
    todaySunnah: todaySunnah,
    yesterdaySunnah: yesterdaySunnah,
    timeline: timeline,
  );
}

PrayerTimes _applyAdhanAdjustments(
  PrayerTimes times,
  Map<Prayer, int> adjustments,
) {
  if (adjustments.isEmpty) return times;
  return times.copyWith(
    fajr: applyAdhanAdjustment(
      prayerTime: times.fajr,
      prayer: Prayer.fajr,
      adjustments: adjustments,
    ),
    dhuhr: applyAdhanAdjustment(
      prayerTime: times.dhuhr,
      prayer: Prayer.dhuhr,
      adjustments: adjustments,
    ),
    asr: applyAdhanAdjustment(
      prayerTime: times.asr,
      prayer: Prayer.asr,
      adjustments: adjustments,
    ),
    maghrib: applyAdhanAdjustment(
      prayerTime: times.maghrib,
      prayer: Prayer.maghrib,
      adjustments: adjustments,
    ),
    isha: applyAdhanAdjustment(
      prayerTime: times.isha,
      prayer: Prayer.isha,
      adjustments: adjustments,
    ),
    fajrAfter: applyAdhanAdjustment(
      prayerTime: times.fajrAfter,
      prayer: Prayer.fajr,
      adjustments: adjustments,
    ),
  );
}
