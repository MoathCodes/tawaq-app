// Keep explicit constructor names so Hive CE preserves persisted field IDs.
// ignore_for_file: unnecessary_type_name_in_constructor

import 'package:freezed_annotation/freezed_annotation.dart';

part 'khatmah.freezed.dart';
part 'khatmah.g.dart';

/// What happens to the plan after missed days. Persisted; never reorder.
enum KhatmahCatchUp {
  /// The finish date stays. The remaining pages are spread over the days left.
  keepFinishDate,

  /// The daily portion stays. The finish date moves.
  keepDailyPortion,
}

/// Pages the user confirmed reading on one calendar day.
@freezed
abstract class KhatmahMark with _$KhatmahMark {
  /// Creates a [KhatmahMark].
  factory KhatmahMark({
    /// Calendar day at the prayer location, `yyyy-MM-dd`.
    required String day,

    /// Last page read, counted from the plan's start.
    required int throughPage,
  }) = _KhatmahMark;

  /// Deserializes a [KhatmahMark] from JSON.
  factory KhatmahMark.fromJson(Map<String, dynamic> json) =>
      _$KhatmahMarkFromJson(json);
}

/// A plan to read the Mushaf from [startPage] to its last page.
///
/// Days are calendar days, not instants, so clock changes cannot shift them.
@freezed
abstract class Khatmah with _$Khatmah {
  /// Creates a [Khatmah].
  factory Khatmah({
    required String id,
    required int startPage,

    /// First calendar day of the plan, `yyyy-MM-dd`.
    required String startDay,

    /// Last page of each planned day, in order. The final entry is the last
    /// page of the plan.
    required List<int> dayEnds,
    required KhatmahCatchUp catchUp,

    /// Confirmed reading, oldest first. The last one holds the progress.
    required List<KhatmahMark> marks,

    /// Set when the user finishes the khatmah, `yyyy-MM-dd`.
    String? completedDay,
  }) = _Khatmah;

  const Khatmah._();

  /// Deserializes a [Khatmah] from JSON.
  factory Khatmah.fromJson(Map<String, dynamic> json) =>
      _$KhatmahFromJson(json);

  /// Last page of the plan.
  int get endPage => dayEnds.last;

  /// Pages in the whole plan.
  int get totalPages => endPage - startPage + 1;

  /// Last page confirmed as read, or the page before the start.
  int get readThrough => marks.isEmpty ? startPage - 1 : marks.last.throughPage;

  /// Pages confirmed as read.
  int get pagesRead => readThrough - startPage + 1;

  /// Whether every page is confirmed as read.
  bool get allRead => readThrough >= endPage;

  /// Whether the user has filed this khatmah as finished.
  bool get isCompleted => completedDay != null;
}
