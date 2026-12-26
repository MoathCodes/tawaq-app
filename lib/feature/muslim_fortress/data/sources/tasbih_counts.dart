import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';

part 'tasbih_counts.g.dart';

/// Hive box that holds [TasbihCount]s by [TasbihCount.key].
const kTasbihCountsBox = 'tasbih_counts';

/// Provides the storage of tasbih counts.
@Riverpod(keepAlive: true)
Box<String, TasbihCount> tasbihCountsBox(Ref ref) {
  final box = Box<String, TasbihCount>(kTasbihCountsBox);
  ref.onDispose(box.closeBox);
  return box;
}

/// Today's date as the `yyyy-MM-dd` that [TasbihCount.day] holds.
@Riverpod(keepAlive: true)
String tasbihToday(Ref ref) {
  final day = ref.watch(calendarTodayProvider) ?? DateTime.now();
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

/// The only writable runtime authority for tasbih counts, by phrase id.
///
/// A count shows at once and is then written. When a write fails, the state
/// goes back to what the disk has and the call throws.
@Riverpod(keepAlive: true)
class TasbihCountsStore extends _$TasbihCountsStore {
  Future<void> _writeTail = Future<void>.value();

  @override
  Future<Map<int, TasbihCount>> build() => _load();

  Future<Map<int, TasbihCount>> _load() async {
    final all = await ref.read(tasbihCountsBoxProvider).toMap();
    return Map.unmodifiable({
      for (final row in all.values)
        if (row.isValid) row.phraseId: row,
    });
  }

  /// Makes [phraseId] the phrase the page opens with.
  Future<void> select(int phraseId) => _update(phraseId, (row) => row);

  /// Counts [phraseId] once.
  Future<void> count(int phraseId) =>
      _update(phraseId, (row) => row.counted(_today));

  /// Takes back one count.
  Future<void> undo(int phraseId) =>
      _update(phraseId, (row) => row.undone(_today));

  /// Sets the target. Zero is no target.
  Future<void> setTarget(int phraseId, int target) =>
      _update(phraseId, (row) => row.copyWith(target: target));

  /// Starts the count again. Today's count and the total stay.
  Future<void> reset(int phraseId) =>
      _update(phraseId, (row) => row.copyWith(count: 0));

  /// Puts back a [cleared] count, with what was counted since.
  Future<void> restore(int phraseId, int cleared) =>
      _update(phraseId, (row) => row.copyWith(count: row.count + cleared));

  String get _today => ref.read(tasbihTodayProvider);

  Future<void> _update(
    int phraseId,
    TasbihCount Function(TasbihCount) change,
  ) async {
    final all = state.value;
    // Without the stored counts, a write would replace them.
    if (all == null) return;
    final row =
        all[phraseId] ??
        TasbihCount(
          phraseId: phraseId,
          count: 0,
          target: kDefaultTasbihTarget,
          total: 0,
          day: _today,
          dayCount: 0,
          lastUsedAt: DateTime.now(),
        );
    final next = change(row).copyWith(lastUsedAt: DateTime.now());
    state = AsyncData(Map.unmodifiable({...all, phraseId: next}));
    final written = _writeTail.then((_) async {
      final box = ref.read(tasbihCountsBoxProvider);
      await box.put(next.key, next);
      await box.flushBox();
    });
    _writeTail = written.catchError((_) {});
    try {
      await written;
    } on Object {
      final stored = await AsyncValue.guard(_load);
      if (ref.mounted) state = stored;
      rethrow;
    }
  }
}
