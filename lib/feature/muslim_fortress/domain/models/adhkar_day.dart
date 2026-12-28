import 'package:freezed_annotation/freezed_annotation.dart';

part 'adhkar_day.freezed.dart';
part 'adhkar_day.g.dart';

/// How far the reading of one chapter has come today.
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

  /// Deserializes a [ChapterProgress] from JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$ChapterProgressFromJson(json);

  const new _();

  /// Adhkar counted to their end.
  int get finished => remaining.where((left) => left == 0).length;

  /// Whether it was begun today and not brought to its end.
  bool get isUnderWay => !done && remaining.isNotEmpty;

  /// Whether this can be gone on with in a chapter that asks for [targets].
  ///
  /// The user's own adhkar change, and a new version of the app can bring a
  /// corrected chapter.
  bool fits(List<int> targets) =>
      !done &&
      remaining.length == targets.length &&
      index >= 0 &&
      index < targets.length &&
      [
        for (final (i, left) in remaining.indexed)
          left >= 0 && left <= targets[i],
      ].every((ok) => ok);
}

/// The chapters read on one calendar day.
@freezed
abstract class AdhkarDay with _$AdhkarDay {
  /// Creates an [AdhkarDay].
  const factory({
    /// Calendar day, as `yyyy-MM-dd`.
    @Default('') String day,

    /// Progress by chapter id.
    @Default({}) Map<int, ChapterProgress> chapters,
  }) = _AdhkarDay;

  /// Deserializes an [AdhkarDay] from JSON.
  factory fromJson(Map<String, dynamic> json) => _$AdhkarDayFromJson(json);

  const new _();

  /// The same day, or an empty [today] once the date has changed.
  AdhkarDay on(String today) => day == today ? this : AdhkarDay(day: today);
}
