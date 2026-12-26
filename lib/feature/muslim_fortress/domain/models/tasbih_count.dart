// Keep explicit constructor names so Hive CE preserves persisted field IDs.
// ignore_for_file: unnecessary_type_name_in_constructor

import 'package:freezed_annotation/freezed_annotation.dart';

part 'tasbih_count.freezed.dart';
part 'tasbih_count.g.dart';

/// Largest target a user can set.
const kMaxTasbihTarget = 100000;

/// Target of a phrase the user has not counted yet.
const kDefaultTasbihTarget = 33;

/// Bundled phrases of the tasbih, as content ids of whole Hisn al-Muslim items.
const kTasbihPhraseIds = [86, 319, 320, 288, 109, 111, 83, 114, 115];

/// What the user has counted of one phrase.
@freezed
abstract class TasbihCount with _$TasbihCount {
  /// Creates a [TasbihCount].
  factory TasbihCount({
    /// Content id of the phrase, bundled or the user's own.
    required int phraseId,

    /// Count since the last reset.
    required int count,

    /// Count to reach, or zero for none.
    required int target,

    /// Everything ever counted.
    required int total,

    /// Calendar day of [dayCount], as `yyyy-MM-dd`.
    required String day,

    /// Count on [day].
    required int dayCount,
    required DateTime lastUsedAt,
  }) = _TasbihCount;

  const TasbihCount._();

  /// Deserializes a [TasbihCount] from JSON.
  factory TasbihCount.fromJson(Map<String, dynamic> json) =>
      _$TasbihCountFromJson(json);

  /// Durable storage key.
  String get key => '$phraseId';

  /// Whether every number can be true together.
  bool get isValid =>
      phraseId > 0 &&
      count >= 0 &&
      dayCount >= 0 &&
      total >= count &&
      total >= dayCount &&
      target >= 0 &&
      target <= kMaxTasbihTarget;

  /// Count within the current round. A full round shows as the target itself.
  int get inRound =>
      target == 0 || count == 0 ? count : (count - 1) % target + 1;

  /// Finished rounds of the target.
  int get rounds => target == 0 ? 0 : count ~/ target;

  /// Today's count, given [today] as `yyyy-MM-dd`.
  int countOn(String today) => day == today ? dayCount : 0;

  /// One more on [today].
  TasbihCount counted(String today) => copyWith(
    count: count + 1,
    total: total + 1,
    day: today,
    dayCount: countOn(today) + 1,
  );

  /// Takes back one count. Totals follow, and never go below what is left.
  TasbihCount undone(String today) => count == 0
      ? this
      : copyWith(
          count: count - 1,
          total: total - 1,
          day: today,
          dayCount: countOn(today) > 0 ? countOn(today) - 1 : 0,
              );
}
