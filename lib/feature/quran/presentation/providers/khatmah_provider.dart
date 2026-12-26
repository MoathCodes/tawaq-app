import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/quran/data/sources/khatmahs.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';

part 'khatmah_provider.g.dart';

/// The active plan and the finished ones.
class KhatmahShelf {
  /// Splits [all] into the active plan and the finished ones, newest first.
  factory from(Iterable<Khatmah> all) {
    final valid = all.where(isKhatmahValid).toList();
    return KhatmahShelf._(
      valid.where((plan) => !plan.isCompleted).firstOrNull,
      List.unmodifiable(
        valid.where((plan) => plan.isCompleted).toList()
          ..sort((a, b) => b.completedDay!.compareTo(a.completedDay!)),
      ),
    );
  }
  const new _(this.active, this.completed);

  /// The plan being read, if any.
  final Khatmah? active;

  /// Finished khatmahs, newest first.
  final List<Khatmah> completed;
}

/// The only writable runtime authority for khatmah plans.
///
/// Progress moves only through [markThrough], which the user confirms. Opening
/// a page never counts as reading it.
@Riverpod(keepAlive: true)
class KhatmahStore extends _$KhatmahStore {
  Future<void> _writeTail = Future<void>.value();

  @override
  Future<KhatmahShelf> build() => _load();

  Future<KhatmahShelf> _load() async => KhatmahShelf.from(
    (await ref.read(khatmahsSourceProvider).getAll()).values,
  );

  /// Starts a plan on today's date. Does nothing when one is already active.
  Future<void> start({
    required int startPage,
    required List<int> dayEnds,
    required KhatmahCatchUp catchUp,
  }) => _serialize(() async {
    if ((await _load()).active != null) return;
    final plan = Khatmah(
      id: 'khatmah-${DateTime.now().microsecondsSinceEpoch}',
      startPage: startPage,
      startDay: khatmahDayToWire(_today),
      dayEnds: dayEnds,
      catchUp: catchUp,
      marks: const [],
    );
    if (!isKhatmahValid(plan)) throw ArgumentError('Invalid khatmah plan');
    await ref.read(khatmahsSourceProvider).put(plan);
  });

  /// Records that the user read through [page] today.
  Future<void> markThrough(int page) => _updateActive((plan) {
    if (page <= plan.readThrough) return plan;
    final through = page > plan.endPage ? plan.endPage : page;
    return plan.copyWith(
      marks: [
        ...plan.marks,
        KhatmahMark(day: khatmahDayToWire(_today), throughPage: through),
      ],
    );
  });

  /// Takes back the last confirmed reading.
  Future<void> undoLastMark() => _updateActive(
    (plan) => plan.marks.isEmpty
        ? plan
        : plan.copyWith(marks: plan.marks.sublist(0, plan.marks.length - 1)),
  );

  /// Chooses what missed days change.
  Future<void> setCatchUp(KhatmahCatchUp catchUp) =>
      _updateActive((plan) => plan.copyWith(catchUp: catchUp));

  /// Starts the same plan again from its first page, today.
  Future<void> restart() => _updateActive(
    (plan) =>
        plan.copyWith(startDay: khatmahDayToWire(_today), marks: const []),
  );

  /// Files the fully read plan under finished khatmahs.
  ///
  /// The date is the day the last page was confirmed.
  Future<void> finish() => _updateActive(
    (plan) =>
        plan.allRead ? plan.copyWith(completedDay: plan.marks.last.day) : plan,
  );

  /// Removes [khatmah], active or finished.
  Future<void> remove(Khatmah khatmah) =>
      _serialize(() => ref.read(khatmahsSourceProvider).delete(khatmah.id));

  /// Puts back a khatmah as it was, after an undo.
  ///
  /// An active plan never replaces a newer active one.
  Future<void> putBack(Khatmah khatmah) => _serialize(() async {
    final active = (await _load()).active;
    if (!khatmah.isCompleted && active != null && active.id != khatmah.id) {
      return;
    }
    await ref.read(khatmahsSourceProvider).put(khatmah);
  });

  DateTime get _today {
    final today = ref.read(calendarTodayProvider);
    if (today == null) throw StateError('The calendar day is not ready');
    return today;
  }

  Future<void> _updateActive(Khatmah Function(Khatmah) change) =>
      _serialize(() async {
        final active = (await _load()).active;
        if (active == null) return;
        final next = change(active);
        if (next == active) return;
        await ref.read(khatmahsSourceProvider).put(next);
      });

  Future<void> _serialize(Future<void> Function() operation) {
    final next = _writeTail.then((_) async {
      await operation();
      final shelf = await _load();
      if (ref.mounted) state = AsyncData(shelf);
    });
    _writeTail = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }
}

/// Today's status of the active plan. Null without a plan or a known date.
@riverpod
KhatmahStatus? khatmahStatus(Ref ref) {
  final plan = ref.watch(
    khatmahStoreProvider.select((shelf) => shelf.value?.active),
  );
  final today = ref.watch(calendarTodayProvider);
  if (plan == null || today == null) return null;
  return KhatmahStatus.on(plan, today);
}

/// Opening pages of the 30 juz.
@riverpod
Future<List<int>> khatmahJuzStartPages(Ref ref) async {
  final controller = ref.watch(quranMushafControllerProvider);
  return Future.wait([
    for (var juz = 1; juz <= 30; juz++) controller.getJuzStartPage(juz),
  ]);
}

/// Surah numbers that appear on a run of pages, first and last.
@riverpod
Future<({int first, int last})> khatmahSurahSpan(
  Ref ref,
  int from,
  int to,
) async {
  final controller = ref.watch(quranMushafControllerProvider);
  final first = await controller.getPageInfo(from);
  final last = await controller.getPageInfo(to);
  return (first: first.surahNumbers.first, last: last.surahNumbers.last);
}
