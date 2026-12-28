import 'package:freezed_annotation/freezed_annotation.dart';

part 'fortress_screen_state.freezed.dart';
part 'fortress_screen_state.g.dart';

/// Persisted UI state for the Muslim Fortress screen.
@freezed
abstract class FortressScreenState with _$FortressScreenState {
  /// Creates the fortress screen state.
  const factory({
    @Default([]) List<int> favoriteChapterIds,
    @Default(false) bool defaultBookmarksSeeded,
  }) = _FortressScreenState;

  /// Deserializes the fortress screen state from JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$FortressScreenStateFromJson(json);

  /// Returns the default initial screen state.
  factory initial() => const FortressScreenState();

  const new _();

  /// Seeds default bookmarks once for new users.
  ///
  /// Existing favorites are preserved; only the seeded flag is set.
  FortressScreenState seedDefaultBookmarks(List<int> defaultIds) {
    if (defaultBookmarksSeeded) return this;
    if (favoriteChapterIds.isNotEmpty) {
      return copyWith(defaultBookmarksSeeded: true);
    }
    return copyWith(
      favoriteChapterIds: defaultIds,
      defaultBookmarksSeeded: true,
    );
  }
}
