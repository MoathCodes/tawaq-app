import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_timeline.dart';

/// Land tolerance for pending intentional seeks (scrub / skip / navigate).
///
/// Position ticks farther than this from [RecitationState.pendingSeekTarget]
/// are ignored so stale engine positions do not thrash highlight / range-end.
const pendingSeekToleranceMs = 500;

/// Wall-clock timeout before a pending seek is abandoned and UI reverts.
const pendingSeekTimeout = Duration(seconds: 2);

/// Epsilon used when deciding whether playback is "at the end of the track"
/// for resume-from-start behavior on toggle.
const nearTrackEndTolerance = Duration(milliseconds: 500);

/// Clamp for ayah / range repeat counts accepted from settings or UI.
int clampRepeatCount(int count) => count.clamp(1, 99);

/// Whether [position] is within [pendingSeekToleranceMs] of [target].
bool positionNearTarget(Duration position, Duration target) {
  return (position.inMilliseconds - target.inMilliseconds).abs() <=
      pendingSeekToleranceMs;
}

/// Whether [position] is near the end of [duration] (toggle resume-from-start).
bool isNearTrackEnd(Duration position, Duration duration) {
  return position >= duration - nearTrackEndTolerance &&
      duration > Duration.zero;
}

/// Current ayah from state, or guess from [timeline] at [state.position].
///
/// A finished selection is still at its last ayah.
int? currentAyahOrGuess(
  RecitationState state,
  RecitationTimeline timeline,
) {
  return state.currentAyah ??
      (state.isEnded
          ? lastPlayableAyah(state, timeline)
          : timeline.ayahAt(state.position));
}

/// Where "previous ayah" goes, or null at the start of the selection.
///
/// Once the selection has finished, it goes back into its last ayah.
int? previousAyahTarget(
  RecitationState state,
  RecitationTimeline timeline,
) {
  final current = currentAyahOrGuess(state, timeline);
  if (state.isEnded && state.currentAyah == null) return current;
  if (current == null || current <= firstPlayableAyah(state)) return null;
  return current - 1;
}

/// First ayah of the current selection (or 1 for whole surah).
int firstPlayableAyah(RecitationState state) {
  return state.currentSegment?.startAyah ?? 1;
}

/// Last ayah of the current selection, or last timed ayah of the surah.
int? lastPlayableAyah(
  RecitationState state,
  RecitationTimeline timeline,
) {
  final segEnd = state.currentSegment?.endAyah;
  if (segEnd != null) return segEnd;
  final ayat = timeline.timing?.ayat.where((a) => a.ayah > 0).toList();
  return ayat?.lastOrNull?.ayah;
}

/// Whether there is a next ayah after [currentAyah] within the selection.
bool hasNextAyahAfterLoop({
  required RecitationState state,
  required RecitationTimeline timeline,
  required int currentAyah,
}) {
  final nextAyah = currentAyah + 1;
  final endAyah = state.currentSegment?.endAyah;
  if (endAyah != null) {
    return nextAyah <= endAyah && timeline.startOfAyah(nextAyah) != null;
  }
  return timeline.startOfAyah(nextAyah) != null &&
      timeline.endOfAyah(nextAyah) != null;
}

/// True when a bounded range selection has reached its end boundary.
bool isPastRangeEnd({
  required RecitationState state,
  required RecitationTimeline timeline,
  required Duration position,
}) {
  if (state.ayahRepeatCount > 1 || !state.isRange) return false;
  final endBoundary = timeline.rangeEnd;
  // An untimed timeline has no position-based range boundary. Its rangeEnd
  // falls back to zero, which would otherwise make every positive-duration
  // playback look complete on the first position tick. Natural EOF owns
  // completion for untimed audio.
  if (endBoundary <= Duration.zero) return false;
  return position >= endBoundary && state.duration > Duration.zero;
}

/// True when mpv's A-B loop wrapped the current ayah (position jumped back).
///
/// Used only for UI repeat-counter heuristics; playback advance is driven by
/// native `remainingAbLoops` / [RecitationState.ayahLoopExiting].
bool detectAyahLoopWrap(
  RecitationState state,
  Duration newPosition,
  RecitationTimeline timeline,
) {
  final ayah = state.currentAyah;
  if (ayah == null || state.ayahRepeatsRemaining <= 1) return false;

  final start = timeline.startOfAyah(ayah);
  final end = timeline.endOfAyah(ayah);
  if (start == null || end == null) return false;

  final prevMs = state.position.inMilliseconds;
  final newMs = newPosition.inMilliseconds;
  final startMs = start.inMilliseconds;
  final endMs = end.inMilliseconds;
  final span = endMs - startMs;
  if (span <= 0) return false;

  final wasNearEnd = prevMs >= startMs + (span * 0.55);
  final isNearStart = newMs <= startMs + (span * 0.45);
  final jumpedBack = newMs < prevMs - 80;

  return wasNearEnd && isNearStart && jumpedBack;
}

/// Where to continue from later: the start of the current ayah, or the exact
/// position once that ayah has ended, so it is not recited a second time.
Duration checkpointPosition(
  RecitationState state,
  RecitationTimeline timeline,
) {
  final ayah = state.currentAyah;
  if (ayah == null || state.moshaf?.hasTiming != true) return state.position;
  final end = timeline.endOfAyah(ayah);
  if (end != null && state.position >= end) return state.position;
  return timeline.startOfAyah(ayah) ?? state.position;
}

/// End of the current ayah, or null in the pause after it.
///
/// A sleep timer set in that pause waits for the next ayah.
Duration? _endOfUnfinishedAyah(
  RecitationState state,
  RecitationTimeline timeline,
) {
  final ayah = state.currentAyah;
  final end = ayah == null ? null : timeline.endOfAyah(ayah);
  return end == null || state.position >= end ? null : end;
}

/// Content boundary for [state.sleep], or null when sleep is off / countdown.
Duration? sleepBoundary(
  RecitationState state, {
  required RecitationTimeline timeline,
}) {
  return switch (state.sleep) {
    RecitationSleep.off => null,
    RecitationSleep.endOfAyah => _endOfUnfinishedAyah(state, timeline),
    // [timeline] ends with the loaded surah, which is not the end of a range
    // that goes on to another one. The end of the track decides there.
    RecitationSleep.endOfRange =>
      timeline.rangeEnd > Duration.zero &&
              (state.rangeFrom == null || state.rangeTo?.surah == state.surah)
          ? timeline.rangeEnd
          : null,
    RecitationSleep.endOfSurah =>
      state.duration > Duration.zero ? state.duration : null,
    _ => null,
  };
}

/// Prefer timing-derived duration when the engine reports a shorter value.
Duration mergeReportedDuration({
  required Duration current,
  required Duration reported,
}) {
  final timingMs = current.inMilliseconds;
  final candidateMs = timingMs > 0 && reported.inMilliseconds < timingMs
      ? timingMs
      : reported.inMilliseconds;
  return Duration(milliseconds: candidateMs);
}
