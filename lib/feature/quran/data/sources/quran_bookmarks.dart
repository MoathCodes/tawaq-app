import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';

part 'quran_bookmarks.g.dart';

/// Hive box that holds [QuranBookmark]s by [QuranBookmark.key].
const kQuranBookmarksBox = 'quran_bookmarks';

/// Provides the bookmark storage.
@Riverpod(keepAlive: true)
QuranBookmarks quranBookmarksSource(Ref ref) {
  final box = Box<String, QuranBookmark>(kQuranBookmarksBox);
  ref.onDispose(box.closeBox);
  return QuranBookmarks(box);
}

/// Stores Quran bookmarks. Every write is flushed before it completes.
class QuranBookmarks {
  /// Creates the storage over [_box].
  const new(this._box);
  final Box<String, QuranBookmark> _box;

  /// Every stored bookmark by its durable key.
  Future<Map<String, QuranBookmark>> getAll() => _box.toMap();

  /// Adds or replaces [bookmark].
  Future<void> put(QuranBookmark bookmark) async {
    await _box.put(bookmark.key, bookmark);
    await _box.flushBox();
  }

  /// Removes the bookmark under [key].
  Future<void> delete(String key) async {
    await _box.delete(key);
    await _box.flushBox();
  }
}
