import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';

part 'tasbih_provider.g.dart';

/// Everything the tasbih can count: bundled phrases, then the user's adhkar.
///
/// Empty while the adhkar load.
@riverpod
List<FortressDuaItem> tasbihPhrases(Ref ref) {
  final repository = ref.watch(fortressRepositoryProvider).value;
  if (repository == null) return const [];
  return [
    ...kTasbihPhraseIds.map(repository.loadDua).nonNulls,
    if (repository.ownTitle != null)
      ...repository.loadDuas(kOwnAdhkarChapterId),
  ];
}

/// The phrase used last, or the first one. Null while anything loads.
@riverpod
FortressDuaItem? tasbihPhrase(Ref ref) {
  final phrases = ref.watch(tasbihPhrasesProvider);
  final counts = ref.watch(tasbihCountsStoreProvider).value;
  if (phrases.isEmpty || counts == null) return null;
  return phrases.reduce((best, phrase) {
    final used = counts[phrase.contentId]?.lastUsedAt;
    final bestUsed = counts[best.contentId]?.lastUsedAt;
    if (used == null) return best;
    return bestUsed == null || used.isAfter(bestUsed) ? phrase : best;
  });
}
