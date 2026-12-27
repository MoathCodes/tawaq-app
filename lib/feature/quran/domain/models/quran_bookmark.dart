// Keep explicit constructor names so Hive CE preserves persisted field IDs.
// ignore_for_file: unnecessary_type_name_in_constructor

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

part 'quran_bookmark.freezed.dart';
part 'quran_bookmark.g.dart';

/// Last global ayah id in the Mushaf.
const kLastQuranAyahId = MushafConstants.ayahCount;

/// Last page of the Madani Mushaf.
const kLastQuranPage = MushafConstants.pageCount;

/// Longest label a bookmark keeps.
const kQuranBookmarkLabelMaxLength = 60;

/// What a bookmark points at. Persisted; never reorder.
enum QuranBookmarkKind {
  /// One ayah, by its global id.
  ayah,

  /// One Mushaf page.
  page,
}

/// The colour a user gives a bookmark. Persisted; never reorder.
enum QuranBookmarkColor {
  /// The active theme's own accent.
  accent,

  /// Green, tuned to the theme's brightness.
  green,

  /// Blue, tuned to the theme's brightness.
  blue,

  /// Rose, tuned to the theme's brightness.
  rose,
}

/// A saved place in the Mushaf.
@freezed
abstract class QuranBookmark with _$QuranBookmark {
  /// Creates a [QuranBookmark].
  factory QuranBookmark({
    required QuranBookmarkKind kind,

    /// Global ayah id for an ayah, page number for a page.
    required int target,
    required DateTime createdAt,
    required QuranBookmarkColor color,
    String? label,
  }) = _QuranBookmark;

  const QuranBookmark._();

  /// Deserializes a [QuranBookmark] from JSON.
  factory QuranBookmark.fromJson(Map<String, dynamic> json) =>
      _$QuranBookmarkFromJson(json);

  /// Durable key. One place holds at most one bookmark.
  String get key => keyFor(kind, target);

  /// The durable key for a place.
  static String keyFor(QuranBookmarkKind kind, int target) =>
      '${kind.name}:$target';

  /// Whether [target] exists in the Mushaf.
  bool get isValid =>
      target >= 1 &&
      target <=
          switch (kind) {
            QuranBookmarkKind.ayah => kLastQuranAyahId,
            QuranBookmarkKind.page => kLastQuranPage,
          };
}
