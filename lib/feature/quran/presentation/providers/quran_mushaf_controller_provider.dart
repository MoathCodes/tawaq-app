import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quran_mushaf_controller_provider.g.dart';

/// Shared [MushafReaderController] for the Quran screen.
///
/// Reused across header selectors, mushaf panes, and study panel instead of
/// passing the controller through multiple widget layers.
@Riverpod(keepAlive: true)
MushafReaderController quranMushafController(Ref ref) {
  final controller = MushafReaderController();
  ref.onDispose(controller.dispose);
  return controller;
}

/// What the header and the player call "the current surah or juz".
extension MushafPagesOnScreen on MushafReaderController {
  /// Details of the last page on screen.
  ///
  /// With two pages, a juz or surah that was just opened can begin on the
  /// second one, so [currentPageInfo] would still name the one before it.
  MushafPageInfo? get lastPageInfo => currentPagesInfo.$2 ?? currentPageInfo;

  /// The surah to play when the person has only opened a place.
  ///
  /// The first one that begins on the open pages, so the Mushaf's first two
  /// pages play Al-Fatihah. Otherwise the one that runs through them.
  int? get surahToPlay {
    final (first, second) = currentPagesInfo;
    for (final page in [?first, ?second]) {
      for (final surah in page.surahNumbers) {
        if (getStartPageForSurahSync(surah) == page.pageNumber) return surah;
      }
    }
    return lastPageInfo?.primarySurahNumber;
  }
}
