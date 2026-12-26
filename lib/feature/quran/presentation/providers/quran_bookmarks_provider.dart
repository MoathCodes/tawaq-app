import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/data/sources/quran_bookmarks.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';

part 'quran_bookmarks_provider.g.dart';

/// The only writable runtime authority for Quran bookmarks.
///
/// State changes only after the write reaches the disk.
@Riverpod(keepAlive: true)
class QuranBookmarksStore extends _$QuranBookmarksStore {
  Future<void> _writeTail = Future<void>.value();

  @override
  Future<Map<String, QuranBookmark>> build() => _load();

  Future<Map<String, QuranBookmark>> _load() async =>
      Map.unmodifiable(await ref.read(quranBookmarksSourceProvider).getAll());

  /// Adds a bookmark for a place, or removes the one it has.
  ///
  /// Returns the bookmark that was added or removed and whether it was added.
  Future<({QuranBookmark bookmark, bool added})> toggle(
    QuranBookmarkKind kind,
    int target,
  ) => _serialize(() async {
    final source = ref.read(quranBookmarksSourceProvider);
    final existing =
        (await source.getAll())[QuranBookmark.keyFor(kind, target)];
    if (existing != null) {
      await source.delete(existing.key);
      await _publish();
      return (bookmark: existing, added: false);
    }
    final bookmark = QuranBookmark(
      kind: kind,
      target: target,
      createdAt: DateTime.now(),
      color: QuranBookmarkColor.accent,
    );
    await source.put(bookmark);
    await _publish();
    return (bookmark: bookmark, added: true);
  });

  /// Saves [bookmark] as given. Also restores one after an undo.
  Future<void> save(QuranBookmark bookmark) => _serialize(() async {
    await ref.read(quranBookmarksSourceProvider).put(bookmark);
    await _publish();
  });

  /// Removes [bookmark].
  Future<void> remove(QuranBookmark bookmark) => _serialize(() async {
    await ref.read(quranBookmarksSourceProvider).delete(bookmark.key);
    await _publish();
  });

  Future<void> _publish() async {
    final next = await _load();
    if (ref.mounted) state = AsyncData(next);
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final next = _writeTail.then((_) => operation());
    _writeTail = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }
}

/// The bookmark on one place, if any.
@riverpod
QuranBookmark? quranBookmarkAt(Ref ref, QuranBookmarkKind kind, int target) =>
    ref.watch(
      quranBookmarksStoreProvider.select(
        (all) => all.value?[QuranBookmark.keyFor(kind, target)],
      ),
    );

/// A bookmark with the ayah it opens.
class QuranBookmarkEntry {
  /// Creates a [QuranBookmarkEntry].
  const new({required this.bookmark, required this.ayah, required this.page});

  /// The stored bookmark.
  final QuranBookmark bookmark;

  /// The bookmarked ayah, or the first ayah of a bookmarked page.
  final Ayah ayah;

  /// Mushaf page the bookmark opens.
  final int page;
}

/// Bookmarks with their ayah text, in Mushaf order.
///
/// On the same page, the page's own bookmark comes first.
@riverpod
Future<List<QuranBookmarkEntry>> quranBookmarkEntries(Ref ref) async {
  final bookmarks = await ref.watch(quranBookmarksStoreProvider.future);
  final controller = ref.watch(quranMushafControllerProvider);
  final entries = await Future.wait(
    bookmarks.values.where((bookmark) => bookmark.isValid).map((
      bookmark,
    ) async {
      final isPage = bookmark.kind == QuranBookmarkKind.page;
      final ayahId = isPage
          ? (await controller.getPageInfo(bookmark.target)).firstAyahId
          : bookmark.target;
      final ayah = await controller.getAyah(ayahId);
      return QuranBookmarkEntry(
        bookmark: bookmark,
        ayah: ayah,
        page: isPage ? bookmark.target : ayah.page,
      );
    }),
  );
  return entries..sort((a, b) {
    final byPage = a.page.compareTo(b.page);
    if (byPage != 0) return byPage;
    final byKind = b.bookmark.kind.index.compareTo(a.bookmark.kind.index);
    return byKind != 0 ? byKind : a.ayah.ayahId.compareTo(b.ayah.ayahId);
  });
}
