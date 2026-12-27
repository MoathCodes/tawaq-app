import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';

/// Wraps per-ayah timing data for the currently loaded surah and selection.
///
/// All methods are pure and synchronous; callers own the async timing load.
class RecitationTimeline {
  /// Creates a timeline with optional timing and optional range markers.
  const new({
    this.timing,
    this.rangeStartAyah,
    this.rangeEndAyah,
  });

  /// Per-ayah timing for the loaded surah, or null when unavailable.
  final SurahTiming? timing;

  /// First ayah of the current selection, if any.
  final int? rangeStartAyah;

  /// Last ayah of the current selection, if any.
  final int? rangeEndAyah;

  /// Whether ayah-by-ayah timing is available.
  bool get hasTiming => timing != null;

  /// Total duration of the surah audio, or zero when unknown.
  Duration get totalDuration {
    final ms = timing?.totalMs ?? 0;
    return ms > 0 ? Duration(milliseconds: ms) : Duration.zero;
  }

  /// Returns the ayah number at [position], or null when no timing exists.
  int? ayahAt(Duration position) {
    final timing = this.timing;
    if (timing == null) return null;
    return timing.ayahAt(position.inMilliseconds);
  }

  /// Moves a [position] just before the start of [ayah] onto that start.
  ///
  /// A seek lands on the audio frame before the exact start of the ayah.
  Duration landedOn(int? ayah, Duration position) {
    final start = ayah == null ? null : startOfAyah(ayah);
    if (start == null || position >= start) return position;
    final early = start - position;
    return early <= const Duration(milliseconds: 100) ? start : position;
  }

  /// Returns the start time of [ayah], or null if unknown.
  Duration? startOfAyah(int ayah) {
    final segment = timing?.forAyah(ayah);
    if (segment == null) return null;
    return Duration(milliseconds: segment.startMs);
  }

  /// Returns the end time of [ayah], or null if unknown.
  Duration? endOfAyah(int ayah) {
    final segment = timing?.forAyah(ayah);
    if (segment == null) return null;
    return Duration(milliseconds: segment.endMs);
  }

  /// Returns the start of the range, or zero if no range is set.
  Duration get rangeStart {
    final ayah = rangeStartAyah;
    if (ayah == null) return Duration.zero;
    return startOfAyah(ayah) ?? Duration.zero;
  }

  /// Returns the end of the range, or [totalDuration] if no range end is set.
  Duration get rangeEnd {
    final ayah = rangeEndAyah;
    if (ayah == null) return totalDuration;
    return endOfAyah(ayah) ?? totalDuration;
  }

  /// Clamps [position] inside the current range.
  ///
  /// Without timing, [rangeEnd] resolves to zero — pass [position] through so
  /// untimed continuous scrub is not collapsed to the start of the file.
  Duration clampToRange(Duration position) {
    final start = rangeStart;
    final end = rangeEnd;

    if (end <= start) {
      if (start > Duration.zero && position < start) {
        return start;
      }
      return position;
    }

    final clamped = position.inMilliseconds.clamp(
      start.inMilliseconds,
      end.inMilliseconds,
    );
    return Duration(milliseconds: clamped);
  }

  /// Keeps [position] inside the last ayah of the range.
  ///
  /// The player stops a moment past the end, where the next ayah begins.
  Duration beforeRangeEnd(Duration position) {
    final last = rangeEnd - const Duration(milliseconds: 1);
    return last > Duration.zero && position > last ? last : position;
  }

  /// Snaps [position] to the start of the ayah that contains it when timing
  /// exists; otherwise returns [position] unchanged.
  Duration snapToNearestAyah(Duration position) {
    final timing = this.timing;
    if (timing == null) return position;

    final ayah = timing.ayahAt(position.inMilliseconds);
    if (ayah != null) {
      return startOfAyah(ayah) ?? position;
    }

    final ayat = timing.ayat.where((a) => a.ayah > 0).toList();
    if (ayat.isEmpty) return position;

    final posMs = position.inMilliseconds;
    if (posMs < ayat.first.startMs) {
      return Duration(milliseconds: ayat.first.startMs);
    }
    return Duration(milliseconds: ayat.last.startMs);
  }

  /// Returns the first ayah at or after [position], or null without timing.
  int? nextAyahAtOrAfter(Duration position) {
    final timing = this.timing;
    if (timing == null) return null;

    final posMs = position.inMilliseconds;
    for (final a in timing.ayat) {
      if (a.startMs >= posMs) return a.ayah;
    }
    return timing.ayat.lastOrNull?.ayah;
  }
}

/// Builds a [RecitationTimeline] from [state] and loaded [timing].
RecitationTimeline timelineFor(RecitationState state, SurahTiming? timing) {
  final segment = state.currentSegment;
  return RecitationTimeline(
    timing: timing,
    rangeStartAyah: segment?.startAyah,
    rangeEndAyah: segment?.endAyah,
  );
}

/// Pure bookkeeping for post-EOF gapless surah continuation.
///
/// Used by the recitation controller's gapless continuation path so URI / timeline /
/// playlist-index seeding stay in one place (and can be unit-tested without
/// mirroring controller internals).
///
/// [seededTrackIndex] is set below [openAtIndex] so a missing `currentIndex`
/// tick after `openAll` still allows an explicit GaplessTrackAdvanced.
({
  String lastResolvedUri,
  RecitationTimeline timeline,
  int seededTrackIndex,
  int openAtIndex,
})
gaplessContinuationBookkeeping({
  required String nextUri,
  required RecitationState stateForTimeline,
  SurahTiming? nextTiming,
}) {
  return (
    lastResolvedUri: nextUri,
    timeline: timelineFor(stateForTimeline, nextTiming),
    seededTrackIndex: 0,
    openAtIndex: 1,
  );
}

/// Whether openAll left the seeded index untouched (no currentIndex tick).
bool shouldExplicitGaplessAdvance({
  required int? trackIndexAfterOpen,
  required int seededTrackIndex,
}) => trackIndexAfterOpen == seededTrackIndex;
