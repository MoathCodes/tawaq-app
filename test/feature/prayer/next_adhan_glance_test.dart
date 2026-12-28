import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

PrayerDaySnapshot _buildSnapshot({
  required TZDateTime now,
  Location? location,
  Coordinates? coordinates,
  CalculationMethod method = const UmmAlQura(),
}) {
  location ??= getLocation('Asia/Riyadh');
  coordinates ??= Coordinates(24.7136, 46.6753);
  final todayDate = TZDateTime(location, now.year, now.month, now.day);
  final yesterdayDate = todayDate.subtract(const Duration(days: 1));

  final today = PrayerTimes(
    date: todayDate,
    coordinates: coordinates,
    calculationMethod: method,
  );
  final yesterday = PrayerTimes(
    date: yesterdayDate,
    coordinates: coordinates,
    calculationMethod: method,
  );
  final todaySunnah = SunnahTimes(today);
  final yesterdaySunnah = SunnahTimes(yesterday);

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

  return PrayerDaySnapshot(
    now: now,
    location: location,
    bundle: PrayerDayBundle(
      today: today,
      yesterday: yesterday,
      todaySunnah: todaySunnah,
      yesterdaySunnah: yesterdaySunnah,
      timeline: timeline,
    ),
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  group('resolveNextAdhanGlance', () {
    test('before fajr returns fajr today', () {
      final location = getLocation('Asia/Riyadh');
      final snapshot = _buildSnapshot(
        now: TZDateTime(location, 2026, 6, 9, 3),
        location: location,
      );

      final glance = resolveNextAdhanGlance(snapshot);
      expect(glance, isNotNull);
      expect(glance!.prayer, Prayer.fajr);
      expect(glance.adhanTime, snapshot.timeline.fajrToday);
    });

    test('after dhuhr returns asr', () {
      final location = getLocation('Asia/Riyadh');
      final snapshot = _buildSnapshot(
        now: TZDateTime(location, 2026, 6, 9, 13),
        location: location,
      );

      final glance = resolveNextAdhanGlance(snapshot);
      expect(glance, isNotNull);
      expect(glance!.prayer, Prayer.asr);
      expect(glance.adhanTime, snapshot.timeline.asrToday);
    });

    test('a maghrib after midnight is still the next one', () {
      final location = getLocation('Atlantic/Reykjavik');
      final glance = resolveNextAdhanGlance(
        _buildSnapshot(
          now: TZDateTime(location, 2026, 6, 22, 0, 0, 30),
          location: location,
          coordinates: Coordinates(64.1466, -21.9426),
          method: const MuslimWorldLeague(),
        ),
      )!;

      expect(glance.prayer, Prayer.maghrib);
      expect(glance.dayKey, 20260621);
    });

    test("the user's adjustments can put isha before maghrib", () {
      final location = getLocation('Atlantic/Reykjavik');
      final inputs = PrayerTimeInputs(
        method: const UmmAlQura().copyWith(ishaInterval: 10),
        coordinates: Coordinates(64.1466, -21.9426),
        location: location,
        adhanAdjustments: const {Prayer.maghrib: 15},
      );
      final now = TZDateTime(location, 2026, 6, 22, 0, 5);
      final glance = resolveNextAdhanGlance(
        PrayerDaySnapshot(
          now: now,
          location: location,
          bundle: computePrayerDayBundle(inputs: inputs, anchorNow: now),
        ),
      )!;
      expect((glance.prayer, glance.dayKey), (Prayer.isha, 20260621));
    });

    test('after isha wraps to tomorrow fajr', () {
      final location = getLocation('Asia/Riyadh');
      final snapshot = _buildSnapshot(
        now: TZDateTime(location, 2026, 6, 9, 23),
        location: location,
      );

      final glance = resolveNextAdhanGlance(snapshot);
      expect(glance, isNotNull);
      expect(glance!.prayer, Prayer.fajr);
      expect(
        glance.adhanTime,
        snapshot.timeline.fajrToday.add(const Duration(days: 1)),
      );
    });
  });

  group('resolveLatestPrayer', () {
    ({Prayer prayer, int dayKey}) latest(int day, int hour, [int minute = 0]) {
      final location = getLocation('Asia/Riyadh');
      final found = resolveLatestPrayer(
        _buildSnapshot(
          now: TZDateTime(location, 2026, 6, day, hour, minute),
          location: location,
        ),
      );
      return (prayer: found.prayer, dayKey: found.dayKey);
    }

    test('after midnight it is the isha of the day before', () {
      expect(latest(9, 23), (prayer: Prayer.isha, dayKey: 20260609));
      expect(latest(10, 0), (prayer: Prayer.isha, dayKey: 20260609));
      expect(latest(10, 2), (prayer: Prayer.isha, dayKey: 20260609));
    });

    test('from its first second a prayer is the latest one', () {
      final location = getLocation('Asia/Riyadh');
      final day = _buildSnapshot(
        now: TZDateTime(location, 2026, 6, 10, 3),
        location: location,
      );
      final fajr = day.timeline.fajrToday;
      ({Prayer prayer, int dayKey}) at(DateTime now) {
        final found = resolveLatestPrayer(
          _buildSnapshot(now: TZDateTime.from(now, location)),
        );
        return (prayer: found.prayer, dayKey: found.dayKey);
      }

      expect(
        at(fajr.subtract(const Duration(seconds: 1))),
        (prayer: Prayer.isha, dayKey: 20260609),
      );
      expect(at(fajr), (prayer: Prayer.fajr, dayKey: 20260610));
    });

    test('between sunrise and dhuhr it is still fajr', () {
      expect(latest(10, 9), (prayer: Prayer.fajr, dayKey: 20260610));
    });
  });
}
