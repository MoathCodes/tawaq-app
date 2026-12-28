import 'package:hooks_riverpod/hooks_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/experimental/json_persist.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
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

  /// Notes how far [chapterId] has come. A chapter finished today stays
  /// finished when it is read again.
  void record(int chapterId, ChapterProgress progress) {
    // Without the stored day, a write would replace it.
    if (!state.hasValue) return;
    final day = state.value!.on(ref.read(tasbihTodayProvider));
    final before = day.chapters[chapterId];
    if ((before?.done ?? false) || before == progress) return;
    state = AsyncData(
      day.copyWith(chapters: {...day.chapters, chapterId: progress}),
    );
  }
}

/// Today's progress in [chapterId]. Null when it has not been opened.
@riverpod
ChapterProgress? chapterProgress(Ref ref, int chapterId) => ref.watch(
  adhkarDayProvider.select((day) => day.value?.chapters[chapterId]),
);
