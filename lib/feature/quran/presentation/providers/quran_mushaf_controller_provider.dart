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

/// The surah that was last opened by its name.
///
/// Two surahs can begin on the open pages. This says which one was meant.
@Riverpod(keepAlive: true)
class OpenedSurah extends _$OpenedSurah {
  @override
  int? build() => null;

  /// Notes that [surah] is about to open.
  // Called where a surah is chosen, like the reader's other commands.
  // ignore: use_setters_to_change_properties
  void set(int surah) => state = surah;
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
  /// [opened] if it begins on the open pages, else the first one that does, so
  /// the Mushaf's first two pages play Al-Fatihah. Otherwise the one that runs
  /// through them.
  int? surahToPlay({int? opened}) {
    final (first, second) = currentPagesInfo;
    final beginning = [
      for (final page in [?first, ?second])
        for (final surah in page.surahNumbers)
          if (getStartPageForSurahSync(surah) == page.pageNumber) surah,
    ];
    if (beginning.contains(opened)) return opened;
    return beginning.firstOrNull ?? lastPageInfo?.primarySurahNumber;
  }

  /// The surah that is being read, for naming one of the open ones.
  ///
  /// [opened] while it is on the open pages, else the last one on the page
  /// they are named after, so the Mushaf's first two pages name Al-Fatihah.
  int? surahInView({int? opened}) {
    final (first, second) = currentPagesInfo;
    final shown = [...?first?.surahNumbers, ...?second?.surahNumbers];
    return shown.contains(opened)
        ? opened
        : first?.surahNumbers.lastOrNull ?? shown.lastOrNull;
  }
}
