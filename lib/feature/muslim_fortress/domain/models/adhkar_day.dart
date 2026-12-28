import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'adhkar_day.freezed.dart';
part 'adhkar_day.g.dart';

/// How far the reading of one chapter has come today, beside its adhkar.
@freezed
abstract class ChapterProgress with _$ChapterProgress {
  /// Creates a [ChapterProgress].
  const factory({
    /// The dhikr that was open.
    @Default(0) int index,

    /// What is left to count of each dhikr, in the chapter's order.
    @Default([]) List<int> remaining,

    /// Whether the whole chapter was counted to its end today.
    @Default(false) bool done,
  }) = _ChapterProgress;

  const new _();

  /// Adhkar counted to their end.
  int get finished => remaining.where((left) => left == 0).length;

  /// Whether it was begun today and not brought to its end.
  bool get isUnderWay => !done && remaining.isNotEmpty;
}

/// What was counted in one chapter today, by the id of each dhikr.
///
/// The user's own adhkar move and change, and a new version of the app can
/// bring a corrected chapter. Ids keep each count with its text.
@freezed
abstract class ChapterCounts with _$ChapterCounts {
  /// Creates a [ChapterCounts].
  const factory({
    /// The dhikr that was open.
    int? open,

    /// Times counted. A dhikr that was not begun is missing.
    @Default({}) Map<int, int> counted,

    /// Whether the whole chapter was counted to its end.
    @Default(false) bool done,
  }) = _ChapterCounts;

  /// Deserializes a [ChapterCounts] from JSON.
  factory fromJson(Map<String, dynamic> json) => _$ChapterCountsFromJson(json);

  const new _();

  /// These counts in a chapter that now has [adhkar], or null when none of
  /// them were counted.
  ChapterProgress? among(List<({int id, int target})> adhkar) {
    final remaining = <int>[
      for (final (:id, :target) in adhkar)
        math.max(0, math.max(1, target) - (counted[id] ?? 0)),
    ];
    if (!adhkar.any((dhikr) => (counted[dhikr.id] ?? 0) > 0)) return null;
    final at = adhkar.indexWhere((dhikr) => dhikr.id == open);
    return ChapterProgress(
      // The open one is gone: on to the first that is not finished.
      index: at >= 0 ? at : math.max(0, remaining.indexWhere((n) => n > 0)),
      remaining: remaining,
      done: done && remaining.every((left) => left == 0),
    );
  }
}

/// The chapters read on one calendar day.
@freezed
abstract class AdhkarDay with _$AdhkarDay {
  /// Creates an [AdhkarDay].
  const factory({
    /// Calendar day, as `yyyy-MM-dd`.
    @Default('') String day,

    /// Counts by chapter id.
    @Default({}) Map<int, ChapterCounts> chapters,
  }) = _AdhkarDay;

  /// Deserializes an [AdhkarDay] from JSON.
  factory fromJson(Map<String, dynamic> json) => _$AdhkarDayFromJson(json);

  const new _();

  /// The same day, or an empty [today] once the date has changed.
  AdhkarDay on(String today) => day == today ? this : AdhkarDay(day: today);
}
