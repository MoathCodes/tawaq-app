import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';

void main() {
  late Directory directory;

  // Disposed providers close their own boxes without anyone waiting for it.
  Future<void> closeBoxes() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  setUpAll(Hive.registerAdapters);
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tawaq-library-');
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

  /// Ends the app and starts it again over the same files.
  Future<ProviderContainer> restart(
    ProviderContainer old, {
    DateTime? today,
  }) async {
    old.dispose();
    await closeBoxes();
    await Hive.close();
    return app(today: today);
  }

  test('bookmarks with label and color survive a restart', () async {
    var container = app();
    final store = container.read(quranBookmarksStoreProvider.notifier);
    final added = await store.toggle(QuranBookmarkKind.ayah, 262);
    await store.toggle(QuranBookmarkKind.page, 42);
    await store.save(
      added.bookmark.copyWith(label: 'حفظ', color: QuranBookmarkColor.rose),
    );
    final before = container.read(quranBookmarksStoreProvider).value!;
    container = await restart(container);
    final after = await container.read(quranBookmarksStoreProvider.future);
    // Hive keeps times to the millisecond.
    Object wire(QuranBookmark bookmark) =>
        bookmark.toJson()
          ..['createdAt'] = bookmark.createdAt.millisecondsSinceEpoch;
    expect(after.values.map(wire), before.values.map(wire));
    expect(after.keys, ['ayah:262', 'page:42']);
    expect(after['ayah:262']!.label, 'حفظ');
  });

  test('quick repeated toggles end where the last one says', () async {
    final container = app();
    final store = container.read(quranBookmarksStoreProvider.notifier);
    final results = await Future.wait([
      for (var i = 0; i < 5; i++) store.toggle(QuranBookmarkKind.ayah, 1),
    ]);
    expect(results.map((r) => r.added), [true, false, true, false, true]);
    expect(container.read(quranBookmarksStoreProvider).value!.keys, ['ayah:1']);
  });

  test('a khatmah goes from start to finished across restarts', () async {
    var container = app();
    await container
        .read(khatmahStoreProvider.notifier)
        .start(
          startPage: 600,
          dayEnds: khatmahEndsForDays(startPage: 600, days: 2),
          catchUp: KhatmahCatchUp.keepFinishDate,
        );
    await container.read(khatmahStoreProvider.notifier).markThrough(602);
    container = await restart(container, today: DateTime.utc(2026, 3, 2));
    final shelf = await container.read(khatmahStoreProvider.future);
    expect(shelf.active!.marks.single.day, '2026-03-01');
    expect(container.read(khatmahStatusProvider)!.portion, (
      from: 603,
      to: 604,
    ));

    final store = container.read(khatmahStoreProvider.notifier);
    await store.finish();
    expect(container.read(khatmahStoreProvider).value!.active, isNotNull);
    await store.markThrough(700);
    await store.finish();
    final done = container.read(khatmahStoreProvider).value!;
    expect(done.active, isNull);
    expect(done.completed.single.completedDay, '2026-03-02');
    expect(done.completed.single.readThrough, 604);

    container = await restart(container);
    final kept = await container.read(khatmahStoreProvider.future);
    expect(kept.completed.single, done.completed.single);
  });

  test('a second plan cannot replace the active one', () async {
    final container = app();
    final store = container.read(khatmahStoreProvider.notifier);
    Future<void> start(int page) => store.start(
      startPage: page,
      dayEnds: const [604],
      catchUp: KhatmahCatchUp.keepDailyPortion,
    );
    await start(1);
    await start(2);
    final first = container.read(khatmahStoreProvider).value!.active!;
    expect(first.startPage, 1);
    await store.remove(first);
    await start(3);
    // An undo that comes too late must not hide the newer plan.
    await store.putBack(first);
    expect(container.read(khatmahStoreProvider).value!.active!.startPage, 3);
  });
}
