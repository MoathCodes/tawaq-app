import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';

import '../../support/fortress_harness.dart' show MemoryBox;

void main() {
  late Directory directory;

  // Disposed providers close their own boxes without anyone waiting for it.
  Future<void> closeBoxes() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  setUpAll(Hive.registerAdapters);
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tawaq-adhkar-');
    Hive.init(directory.path);
  });
  tearDown(() async {
    await closeBoxes();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  ProviderContainer app({DateTime? today}) {
    final container = ProviderContainer(
      overrides: [
        calendarTodayProvider.overrideWithValue(
          today ?? DateTime.utc(2026, 3, 1),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<ProviderContainer> restart(
    ProviderContainer old, {
    DateTime? today,
  }) async {
    old.dispose();
    await closeBoxes();
    await Hive.close();
    return app(today: today);
  }

  test('own adhkar keep their text, order and ids across a restart', () async {
    var container = app();
    var store = container.read(ownAdhkarStoreProvider.notifier);
    // Added at the same moment, they still get different ids.
    final added = await Future.wait([
      for (final text in ['أ', 'ب', 'ج', 'د'])
        store.add(text: text, repeatCount: 3, note: 'n', source: 's'),
    ]);
    expect({for (final dhikr in added) dhikr.id}, hasLength(4));
    await store.move(added[3].id, 0);
    await store.move(added[0].id, 3);

    container = await restart(container);
    var all = await container.read(ownAdhkarStoreProvider.future);
    expect(all.map((dhikr) => dhikr.text).join(), 'دبجأ');
    expect(all.first.note, 'n');
    expect(all.first.source, 's');
    expect(all.first.repeatCount, 3);

    // Deleting and undoing puts it back in its place.
    store = container.read(ownAdhkarStoreProvider.notifier);
    final removed = all[1];
    await store.remove(removed);
    await store.save(removed);
    all = await container.read(ownAdhkarStoreProvider.future);
    expect(all.map((dhikr) => dhikr.text).join(), 'دبجأ');
  });

  test('counts, target and totals survive a restart and a new day', () async {
    var container = app();
    await container.read(tasbihCountsStoreProvider.future);
    var store = container.read(tasbihCountsStoreProvider.notifier);
    // Quick presses, none waited for, none lost.
    await Future.wait([for (var i = 0; i < 40; i++) store.count(86)]);
    await store.undo(86);
    await store.setTarget(86, 99);

    container = await restart(container, today: DateTime.utc(2026, 3, 2));
    var row = (await container.read(tasbihCountsStoreProvider.future))[86]!;
    expect((row.count, row.total, row.target), (39, 39, 99));
    expect(row.countOn(container.read(tasbihTodayProvider)), 0);

    store = container.read(tasbihCountsStoreProvider.notifier);
    await store.count(86);
    await store.reset(86);
    row = container.read(tasbihCountsStoreProvider).value![86]!;
    expect((row.count, row.dayCount, row.total), (0, 1, 40));
    // Counted again before undoing the reset: nothing is lost.
    await store.count(86);
    await store.restore(86, 40);
    row = container.read(tasbihCountsStoreProvider).value![86]!;
    expect((row.count, row.dayCount, row.total), (41, 2, 41));
  });

  test('a failed write goes back to what is stored, and says so', () async {
    final box = MemoryBox<TasbihCount>();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        tasbihCountsBoxProvider.overrideWithValue(box),
        calendarTodayProvider.overrideWithValue(DateTime.utc(2026)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(tasbihCountsStoreProvider.future);
    final store = container.read(tasbihCountsStoreProvider.notifier);
    await store.count(86);
    box.broken = true;
    await expectLater(store.count(86), throwsA(isA<FileSystemException>()));
    expect(box.rows['86']!.count, 1);
  });

  test('rounds of a target', () {
    TasbihCount at(int count, int target) => TasbihCount(
      phraseId: 86,
      count: count,
      target: target,
      total: count,
      day: '',
      dayCount: 0,
      lastUsedAt: DateTime(2026),
    );
    expect((at(0, 33).inRound, at(0, 33).rounds), (0, 0));
    expect((at(33, 33).inRound, at(33, 33).rounds), (33, 1));
    expect((at(34, 33).inRound, at(34, 33).rounds), (1, 1));
    expect((at(500, 0).inRound, at(500, 0).rounds), (500, 0));
    expect(at(0, 33).undone('').total, 0);
  });
}
