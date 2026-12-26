import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_card/prayer_card_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() async { tzdata.initializeTimeZones(); await initializeDateFormatting(); });

  test('fixed-clock offset edit immediately invalidates schedule projections', () async {
    final clock = StreamController<DateTime>();
    final container = ProviderContainer(overrides: [
      settingsStorageProvider.overrideWith((ref) async => Storage<String, String>.inMemory()),
      appClockProvider.overrideWith((ref) => clock.stream),
    ]);
    addTearDown(() async { container.dispose(); await clock.close(); });
    await container.read(prayerSettingsProvider.future);
    final settings = container.read(prayerSettingsProvider.notifier);
    await settings.applyLocationBundle(coordinates: Coordinates(24.471153, 39.6111216),
      location: tz.getLocation('Asia/Riyadh'));
    final sub = container.listen(prayerDayProvider, (_, _) {});
    addTearDown(sub.close);
    clock.add(DateTime.utc(2026, 10, 3, 9, 12));
    await container.read(prayerDayProvider.future);
    container.listen(scheduleCurrentPrayerProvider, (_, _) {});
    container.listen(prayerScheduleProvider(20261003), (_, _) {});
    container.listen(sunnahTimeLabelsProvider, (_, _) {});
    final before = container.read(prayerDayProvider).requireValue!;
    expect(container.read(scheduleCurrentPrayerProvider), Prayer.dhuhr);
    final rows = container.read(prayerScheduleProvider(20261003));
    settings.setPrayerSettings(container.read(prayerSettingsProvider).requireValue.copyWith(
      adhanAdjustments: {Prayer.dhuhr: 30, Prayer.sunrise: 10},
    ));
    await pumpEventQueue();
    expect(container.read(prayerDayProvider).requireValue!.now, before.now);
    expect(container.read(scheduleCurrentPrayerProvider), Prayer.sunrise);
    final adjusted = container.read(prayerScheduleProvider(20261003));
    expect(adjusted[1].prayerTime.difference(rows[1].prayerTime), const Duration(minutes: 30));
    expect(container.read(sunnahTimeLabelsProvider)!.sunrise,
      isNot(container.read(prayerScheduleProvider(20261003))[0].formattedAdhanTime));
  });

  (ProviderContainer, StreamController<DateTime>) app() {
    final clock = StreamController<DateTime>();
    final container = ProviderContainer(
      overrides: [
        settingsStorageProvider.overrideWith(
          (ref) async => Storage<String, String>.inMemory(),
        ),
        appClockProvider.overrideWith((ref) => clock.stream),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await clock.close();
    });
    return (container, clock);
  }

  test('a prayer starts on its own second, not on the next minute', () async {
    final (container, clock) = app();
    await container.read(prayerSettingsProvider.future);
    await container
        .read(prayerSettingsProvider.notifier)
        .applyLocationBundle(
          coordinates: Coordinates(24.471153, 39.6111216),
          location: tz.getLocation('Asia/Riyadh'),
        );
    container
      ..listen(prayerCardCountdownProvider, (_, _) {})
      ..listen(scheduleCurrentPrayerProvider, (_, _) {});

    Future<(Prayer?, Prayer, String)> at(DateTime time) async {
      clock.add(time);
      await pumpEventQueue();
      return (
        container.read(scheduleCurrentPrayerProvider),
        container.read(prayerCardStaticProvider).prayer,
        container.read(prayerCardCountdownProvider),
      );
    }

    await at(DateTime.utc(2026, 10, 3, 9, 12));
    final asr = container.read(prayerDayProvider).value!.timeline.asrToday;
    expect(asr.second, inInclusiveRange(2, 57), reason: 'must be mid-minute');

    expect(await at(asr.subtract(const Duration(seconds: 1))), (
      Prayer.dhuhr,
      Prayer.asr,
      '00:00:01',
    ));
    // It counted 59, 58, 57 for "next prayer: Asr" until the minute ended.
    expect(await at(asr.add(const Duration(seconds: 1))), (
      Prayer.asr,
      Prayer.asr,
      '+00:00:01',
    ));
  });

  test('the next prayer changes when isha starts after midnight', () async {
    final (container, clock) = app();
    await container.read(prayerSettingsProvider.future);
    final notifier = container.read(prayerSettingsProvider.notifier);
    // A Coruna, where isha starts a little after midnight in May.
    await notifier.applyLocationBundle(
      coordinates: Coordinates(43.3623, -8.4115),
      location: tz.getLocation('Europe/Madrid'),
    );
    notifier.setPrayerSettings(
      container
          .read(prayerSettingsProvider)
          .requireValue
          .copyWith(method: CalculationMethod.muslimWorldLeague),
    );
    container.listen(prayerMinuteSnapshotProvider, (_, _) {});

    Future<Prayer?> nextAt(DateTime time) async {
      clock.add(time);
      await pumpEventQueue();
      final day = container.read(prayerMinuteSnapshotProvider)!;
      return resolveNextAdhanGlance(day)?.prayer;
    }

    await nextAt(DateTime.utc(2026, 5, 25, 22, 0, 30));
    final isha = container
        .read(prayerDayProvider)
        .value!
        .timeline
        .ishaYesterday;
    expect((isha.day, isha.hour), (26, 0));
    expect(isha.second, inInclusiveRange(2, 57), reason: 'must be mid-minute');
    expect(await nextAt(isha.subtract(const Duration(seconds: 1))), Prayer.isha);
    expect(await nextAt(isha.add(const Duration(seconds: 1))), Prayer.fajr);
  });
}
