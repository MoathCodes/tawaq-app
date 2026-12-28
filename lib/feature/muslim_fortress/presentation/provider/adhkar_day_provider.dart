import 'package:hooks_riverpod/hooks_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/experimental/json_persist.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';

part 'adhkar_day_provider.g.dart';

/// Where the reading of each chapter stands today.
///
/// Kept on disk, so closing a chapter halfway loses nothing. A new day starts
/// empty.
@Riverpod(keepAlive: true)
@JsonPersist()
class AdhkarDayNotifier extends _$AdhkarDayNotifier {
  @override
  Future<AdhkarDay> build() async {
    final today = ref.watch(tasbihTodayProvider);
    await persist(
      ref.watch(settingsStorageProvider.future),
      options: kSettingsPersistForever,
    ).future;
    return (state.value ?? const AdhkarDay()).on(today);
  }

  /// Notes what [counts] says of [chapterId]. Nothing counted, as after an
  /// undo, leaves no trace.
  void record(int chapterId, ChapterCounts counts) {
    // Without the stored day, a write would replace it.
    if (!state.hasValue) return;
    final day = state.value!.on(ref.read(tasbihTodayProvider));
    final chapters = {...day.chapters};
    if (counts.counted.isEmpty) {
      if (chapters.remove(chapterId) == null) return;
    } else {
      if (chapters[chapterId] == counts) return;
      chapters[chapterId] = counts;
    }
    state = AsyncData(day.copyWith(chapters: chapters));
  }
}

/// Today's progress in [chapterId]. Null when nothing was counted.
@riverpod
ChapterProgress? chapterProgress(Ref ref, int chapterId) {
  final counts = ref.watch(
    adhkarDayProvider.select((day) => day.value?.chapters[chapterId]),
  );
  if (counts == null) return null;
  final repository = ref.watch(fortressRepositoryProvider).value;
  if (repository == null) return null;
  return counts.among([
    for (final dua in repository.loadDuas(chapterId))
      (id: dua.contentId, target: dua.targetCount),
  ]);
}
