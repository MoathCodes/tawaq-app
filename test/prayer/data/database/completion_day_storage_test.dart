import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:tawaq/feature/prayer/data/database/prayer_database.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  late Directory root;
  late Box<int, PrayerCompletion> box;
  late PrayerDatabase database;

  setUpAll(() {
    tz.initializeTimeZones();
    Hive.registerAdapters();
  });
  setUp(() async {
    root = await Directory.systemTemp.createTemp('tawaq-day-');
    Hive.init(root.path);
    box = Box<int, PrayerCompletion>('prayer_completions');
    database = PrayerDatabase(box);
  });
  tearDown(() async {
    await box.closeBox();
    await root.delete(recursive: true);
  });

  PrayerCompletion fajrOn(int dayKey, Location zone, CompletionStatus status) =>
      PrayerCompletion(
        id: null,
        prayer: Prayer.fajr,
        completionTime: calendarDayFromKey(dayKey, zone),
        status: status,
        dayKey: dayKey,
      );

  test('days recorded on a trip stay separate after returning home', () async {
    final riyadh = getLocation('Asia/Riyadh');
    final newYork = getLocation('America/New_York');
    await database.insertOrUpdateCompletion(
      fajrOn(20261009, newYork, CompletionStatus.jamaah),
      newYork,
    );
    await database.insertOrUpdateCompletion(
      fajrOn(20261010, riyadh, CompletionStatus.onTime),
      riyadh,
    );

    // Back in New York, the Riyadh midnight reads as 9 October.
    await database.insertOrUpdateCompletion(
      fajrOn(20261010, newYork, CompletionStatus.late),
      newYork,
    );

    expect(
      (await database.getCompletionsForDay(20261009, newYork)).single.status,
      CompletionStatus.jamaah,
    );
    expect(
      (await database.getCompletionsForDay(20261010, newYork)).single.status,
      CompletionStatus.late,
    );
  });

  test('an older row two zones share is never removed with another', () async {
    final samoa = getLocation('Pacific/Pago_Pago');
    final losAngeles = getLocation('America/Los_Angeles');
    PrayerCompletion old(int id, int dayKey, Location zone) => fajrOn(
      dayKey,
      zone,
      CompletionStatus.jamaah,
    ).copyWith(id: id, dayKey: null);
    // 10 October in Samoa is the same instant as 11 October in New Zealand.
    await box.put(1, old(1, 20261010, samoa));
    await box.put(2, old(2, 20261011, losAngeles));

    for (final zone in [losAngeles, getLocation('Pacific/Auckland')]) {
      await database.repairDuplicates(zone);
      await database.insertOrUpdateCompletion(
        fajrOn(20261011, zone, CompletionStatus.late).copyWith(id: 1),
        zone,
      );
      expect((await box.get(1))!.status, CompletionStatus.jamaah);
      expect(
        (await database.getCompletionsForDay(20261011, zone)).single.status,
        CompletionStatus.late,
      );

      // Clearing twice, as the compact schedule does when a status is shown.
      for (var i = 0; i < 2; i++) {
        await database.deleteCompletionForPrayerOnDay(
          Prayer.fajr,
          20261011,
          zone,
        );
        expect(await database.getCompletionsForDay(20261011, zone), isEmpty);
      }
      expect(
        (await database.getCompletionsForDay(20261010, samoa)).single.id,
        1,
      );
    }
  });

  test('an older shared row can be edited and cleared on its day', () async {
    final hawaii = getLocation('Pacific/Honolulu');
    await box.put(
      1,
      fajrOn(
        20261010,
        hawaii,
        CompletionStatus.late,
      ).copyWith(id: 1, dayKey: null),
    );

    await database.insertOrUpdateCompletion(
      fajrOn(20261010, hawaii, CompletionStatus.jamaah).copyWith(id: 1),
      hawaii,
    );
    expect(
      (await database.getCompletionsForDay(20261010, hawaii)).single.status,
      CompletionStatus.jamaah,
    );
    await database.deleteCompletionForPrayerOnDay(
      Prayer.fajr,
      20261010,
      hawaii,
    );
    expect(await database.getCompletionsForDay(20261010, hawaii), isEmpty);
    await database.insertOrUpdateCompletion(
      fajrOn(20261010, hawaii, CompletionStatus.onTime),
      hawaii,
    );
    expect(
      (await database.getCompletionsForDay(20261010, hawaii)).single.status,
      CompletionStatus.onTime,
    );
    expect(await box.getAllKeys(), hasLength(2));
  });

  test('the day survives reopening, and older rows gain it on edit', () async {
    final riyadh = getLocation('Asia/Riyadh');
    final london = getLocation('Europe/London');
    // A row exactly as beta.8 wrote it.
    await box.put(
      7,
      fajrOn(
        20261010,
        riyadh,
        CompletionStatus.late,
      ).copyWith(id: 7, dayKey: null),
    );
    await box.closeBox();
    box = Box<int, PrayerCompletion>('prayer_completions');
    database = PrayerDatabase(box);

    expect((await box.get(7))!.dayKey, isNull);
    await database.insertOrUpdateCompletion(
      fajrOn(20261010, london, CompletionStatus.jamaah),
      london,
    );
    await box.closeBox();
    box = Box<int, PrayerCompletion>('prayer_completions');

    expect(await box.getAllKeys(), [7]);
    final row = (await box.get(7))!;
    expect(row.status, CompletionStatus.jamaah);
    expect(row.dayKey, 20261010);
  });
}
