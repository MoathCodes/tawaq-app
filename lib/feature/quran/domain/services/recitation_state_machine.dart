import 'dart:math' show max;

import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
// The event/effect classes are self-describing and the file has many long
// switch signatures, so suppress documentation and line-length lints.

import 'package:tawaq/feature/quran/domain/services/recitation_playback_policy.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_timeline.dart';

/// Result of a state-machine transition: the next state and any side effects
/// the controller must execute.
typedef RecitationTransition = ({
  RecitationState state,
  List<RecitationEffect> effects,
});

/// Pure state machine for the recitation player.
///
/// The controller feeds events in response to user actions and audio service
/// stream updates. The machine returns the new immutable state plus a list of
/// effects (load, pause, resume, seek, etc.) for the controller to execute.
RecitationTransition transition(
  RecitationState state,
  RecitationEvent event, {
  required RecitationTimeline timeline,
  required int defaultAyahRepeatCount,
  required int defaultRangeRepeatCount,
  bool trackLoaded = false,
  bool? nativePlayWhenReady,

  /// Optional ayah-count lookup for range-preserving surah skip.
  ///
  /// When null, middle-surah segments use a null local end (full file from
  /// ayah 1). Prefer passing this from the controller so partial first-surah
  /// segments seek correctly.
  int Function(int surah)? surahAyahCount,
}) {
  final ayahCount = clampRepeatCount(defaultAyahRepeatCount);
  final rangeCount = clampRepeatCount(defaultRangeRepeatCount);

  switch (event) {
    case PlaySurah():
      return _playSurah(
        state,
        event,
        timeline: timeline,
        ayahRepeatCount: ayahCount,
        rangeRepeatCount: rangeCount,
      );
    case PlayRange():
      return _playRange(
        state,
        event,
        timeline: timeline,
        ayahRepeatCount: ayahCount,
        rangeRepeatCount: rangeCount,
      );
    case TogglePlayPause():
      return _togglePlayPause(
        state,
        timeline: timeline,
        ayahRepeatCount: ayahCount,
        rangeRepeatCount: rangeCount,
        trackLoaded: trackLoaded,
        nativePlayWhenReady: nativePlayWhenReady,
      );
    case Seek():
      return _seek(state, event, timeline: timeline);
    case Stop():
      return _stop(state);
    case SkipAyahNext():
      return _skipAyahNext(state, timeline: timeline);
    case SkipAyahPrevious():
      return _skipAyahPrevious(state, timeline: timeline);
    case SkipSurahNext():
      return _skipSurahNext(
        state,
        timeline: timeline,
        ayahRepeatCount: ayahCount,
        rangeRepeatCount: rangeCount,
        surahAyahCount: surahAyahCount,
      );
    case SkipSurahPrevious():
      return _skipSurahPrevious(
        state,
        timeline: timeline,
        ayahRepeatCount: ayahCount,
        rangeRepeatCount: rangeCount,
        surahAyahCount: surahAyahCount,
      );
    case SetSleep():
      return _setSleep(state, event);
    case AudioPosition():
      return _onAudioPosition(
        state,
        event,
        timeline: timeline,
        surahAyahCount: surahAyahCount,
      );
    case AudioDuration():
      return _onAudioDuration(state, event);
    case AudioStarted():
      return _onAudioStarted(state);
    case AudioBuffering():
      return _onAudioBuffering(state);
    case AudioLoading():
      return _onAudioLoading(state);
    case AudioPaused():
      return _onAudioPaused(state);
    case AudioCompleted():
      return _handleSelectionEnd(
        state,
        timeline: timeline,
        surahAyahCount: surahAyahCount,
      );
    case AudioError():
      return _onAudioError(state, event);
    case PendingSeekTimeout():
      return _onPendingSeekTimeout(state, event);
    case SeekFailed():
      return _onSeekFailed(state, event);
    case AlertSuspend():
      return _alertSuspend(state);
    case AlertResume():
      return _alertResume(state);
    case SetRepeatCounts():
      return _setRepeatCounts(state, event);
    case RecitationSettingsLoaded():
      return _settingsLoaded(state, event);
    case AyahLoopExhausted():
      return _onAudioAbLoopExhausted(state, timeline: timeline);
    case GaplessTrackAdvanced():
      return _onGaplessTrackAdvanced(state, event);
  }
}

PlayRange _playRangeFromState(
  RecitationState state, {
  required Reciter reciter,
  required Moshaf moshaf,
  Duration? resumeFrom,
}) {
  final seg = state.currentSegmentRefs!;
  return PlayRange(
    reciter: reciter,
    moshaf: moshaf,
    from: seg.from,
    to: seg.to,
    globalFrom: state.rangeFrom,
    globalTo: state.rangeTo,
    resumeFrom: resumeFrom,
    openEnded: state.rangeTo == null,
  );
}

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

/// Base class for recitation state-machine events.
sealed class RecitationEvent {
  const new();
}

/// Load and play a whole surah.
final class PlaySurah extends RecitationEvent {
  /// Creates [PlaySurah].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.surah,
    this.resumeFrom,
    this.persistRangeFrom,
    this.persistRangeTo,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final int surah;
  final Duration? resumeFrom;

  /// Optional range endpoints to persist for dialog restore.
  ///
  /// Used when a range preset maps to whole-surah playback (e.g. "this surah"
  /// or a full single-surah custom range). Ordinary surah play leaves these
  /// null so saved range metadata is cleared.
  final AyahReference? persistRangeFrom;
  final AyahReference? persistRangeTo;
}

/// Load and play a global ayah range.
final class PlayRange extends RecitationEvent {
  /// Creates [PlayRange].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.from,
    this.to,
    this.globalFrom,
    this.globalTo,
    this.resumeFrom,
    this.openEnded = false,
  });

  final Reciter reciter;
  final Moshaf moshaf;

  /// Segment-local start (always in the surah being loaded).
  final AyahReference from;

  /// Segment-local end, or null for whole-surah.
  final AyahReference? to;

  /// Global range start; falls back to [from] when null.
  final AyahReference? globalFrom;

  /// Global range end; falls back to [to] when null.
  ///
  /// Ignored when [openEnded] is true.
  final AyahReference? globalTo;

  final Duration? resumeFrom;

  /// When true, the global range has no end (session `rangeTo` stays null)
  /// even if [to]/[globalTo] carry a surah-local segment end for seeking.
  final bool openEnded;
}

/// Play/pause toggle.
final class TogglePlayPause extends RecitationEvent {
  /// Creates [TogglePlayPause].
  const new();
}

/// Seek to [position].
final class Seek extends RecitationEvent {
  /// Creates [Seek].
  const new(this.position);

  final Duration position;
}

/// Clears a stale [RecitationState.pendingSeekTarget] when mpv never lands
/// near the requested position.
final class PendingSeekTimeout extends RecitationEvent {
  /// Creates [PendingSeekTimeout].
  const new({this.revertTo});

  /// Last confirmed mpv position to restore when the seek never lands.
  final Duration? revertTo;
}

/// Seek did not land in mpv — revert optimistic UI state.
final class SeekFailed extends RecitationEvent {
  /// Creates [SeekFailed].
  const new({required this.revertTo});

  /// Last confirmed mpv position before the failed seek.
  final Duration revertTo;
}

/// Stop playback but keep the session visible.
final class Stop extends RecitationEvent {
  /// Creates [Stop].
  const new();
}

/// Advance to the next ayah within the current surah/range.
final class SkipAyahNext extends RecitationEvent {
  /// Creates [SkipAyahNext].
  const new();
}

/// Go back to the previous ayah within the current surah/range.
final class SkipAyahPrevious extends RecitationEvent {
  /// Creates [SkipAyahPrevious].
  const new();
}

/// Load the next available surah in the moshaf.
final class SkipSurahNext extends RecitationEvent {
  /// Creates [SkipSurahNext].
  const new();
}

/// Load the previous available surah in the moshaf.
final class SkipSurahPrevious extends RecitationEvent {
  /// Creates [SkipSurahPrevious].
  const new();
}

/// Change sleep timer.
final class SetSleep extends RecitationEvent {
  /// Creates [SetSleep].
  const new(this.sleep);

  final RecitationSleep sleep;
}

/// Audio position tick.
final class AudioPosition extends RecitationEvent {
  /// Creates [AudioPosition].
  const new(this.position);

  final Duration position;
}

/// Audio total duration reported.
final class AudioDuration extends RecitationEvent {
  /// Creates [AudioDuration].
  const new(this.duration);

  final Duration duration;
}

/// Audio service started playing.
final class AudioStarted extends RecitationEvent {
  /// Creates [AudioStarted].
  const new();
}

/// Audio service is buffering.
final class AudioBuffering extends RecitationEvent {
  /// Creates [AudioBuffering].
  const new();
}

/// Audio service is loading/buffering.
final class AudioLoading extends RecitationEvent {
  /// Creates [AudioLoading].
  const new();
}

/// Audio service paused.
final class AudioPaused extends RecitationEvent {
  /// Creates [AudioPaused].
  const new();
}

/// Audio track reached its end.
final class AudioCompleted extends RecitationEvent {
  /// Creates [AudioCompleted].
  const new();
}

/// Audio track failed.
final class AudioError extends RecitationEvent {
  /// Creates [AudioError].
  const new(this.message);

  final String message;
}

/// Pause for an adhan/iqamah alert.
final class AlertSuspend extends RecitationEvent {
  /// Creates [AlertSuspend].
  const new();
}

/// Resume after an alert.
final class AlertResume extends RecitationEvent {
  /// Creates [AlertResume].
  const new();
}

/// Updates the repeat budgets from persisted settings.
final class SetRepeatCounts extends RecitationEvent {
  /// Creates [SetRepeatCounts].
  const new({this.ayahRepeatCount, this.rangeRepeatCount});

  final int? ayahRepeatCount;
  final int? rangeRepeatCount;
}

/// Fired when the native mpv A-B loop count reaches zero for the current
/// ayah. Used to advance to the next ayah in each-ayah repeat mode.
final class AyahLoopExhausted extends RecitationEvent {
  /// Creates [AyahLoopExhausted].
  const new();
}

/// Restores a persisted session without starting playback.
final class RecitationSettingsLoaded extends RecitationEvent {
  /// Creates [RecitationSettingsLoaded].
  const new({
    this.reciter,
    this.moshaf,
    this.surah,
    this.rangeFrom,
    this.rangeTo,
    this.resumeFrom,
  });

  final Reciter? reciter;
  final Moshaf? moshaf;
  final int? surah;
  final AyahReference? rangeFrom;
  final AyahReference? rangeTo;
  final Duration? resumeFrom;
}

/// Gapless playlist advanced to a new surah.
final class GaplessTrackAdvanced extends RecitationEvent {
  /// Creates [GaplessTrackAdvanced].
  const new({required this.surah, required this.ayah});

  /// The surah now playing.
  final int surah;

  /// The ayah now highlighted.
  final int ayah;
}

// ---------------------------------------------------------------------------
// Effects
// ---------------------------------------------------------------------------

/// Side effect the controller must execute.
sealed class RecitationEffect {
  const new();
}

/// Load a whole surah and optionally seek.
final class LoadSurah extends RecitationEffect {
  /// Creates [LoadSurah].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.surah,
    this.seekTo,
    this.startPaused = false,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final int surah;
  final Duration? seekTo;

  /// Load without sounding, for a session that was paused.
  final bool startPaused;
}

/// Load a global range and optionally seek.
final class LoadRange extends RecitationEffect {
  /// Creates [LoadRange].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.from,
    this.to,
    this.seekTo,
    this.startPaused = false,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final AyahReference from;
  final AyahReference? to;
  final Duration? seekTo;

  /// Load without sounding, for a session that was paused.
  final bool startPaused;
}

/// Pause the audio engine.
final class PauseAudio extends RecitationEffect {
  /// Creates [PauseAudio].
  const new();
}

/// Release the recitation audio lease so alerts can acquire the player.
final class ReleaseAudioLease extends RecitationEffect {
  /// Creates [ReleaseAudioLease].
  const new();
}

/// Resume the audio engine.
final class ResumeAudio extends RecitationEffect {
  /// Creates [ResumeAudio].
  const new();
}

/// Stop the audio engine.
final class StopAudio extends RecitationEffect {
  /// Creates [StopAudio].
  const new();
}

/// Seek the audio engine.
final class SeekAudio extends RecitationEffect {
  /// Creates [SeekAudio].
  const new(this.position);

  final Duration position;
}

/// Highlight an ayah in the mushaf.
final class HighlightAyah extends RecitationEffect {
  /// Creates [HighlightAyah].
  const new({required this.surah, required this.ayah});

  final int surah;
  final int ayah;
}

/// Set native A-B loop markers for a single ayah without reloading audio.
/// Emitted in each-ayah repeat mode when advancing to the next ayah.
final class LoadAyahLoop extends RecitationEffect {
  /// Creates [LoadAyahLoop].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.surah,
    required this.ayah,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final int surah;
  final int ayah;
}

/// Cancel any armed sleep timer (emitted on new play so a stale countdown
/// from a previous session does not fire mid-playback).
final class CancelSleepTimer extends RecitationEffect {
  /// Creates [CancelSleepTimer].
  const new();
}

/// Persist the current playback state for session restore.
final class PersistPlaybackState extends RecitationEffect {
  /// Creates [PersistPlaybackState].
  const new({
    this.surah,
    this.rangeFromSurah,
    this.rangeFromAyah,
    this.rangeToSurah,
    this.rangeToAyah,
    this.positionMs,
  });

  final int? surah;
  final int? rangeFromSurah;
  final int? rangeFromAyah;
  final int? rangeToSurah;
  final int? rangeToAyah;
  final int? positionMs;
}

/// Clears the saved playback position without touching surah/range metadata.
final class ClearPlaybackPosition extends RecitationEffect {
  /// Creates [ClearPlaybackPosition].
  const new();
}

/// Load the current and next surah as a gapless playlist so the following
/// surah plays without reloading.
final class LoadGaplessContinuation extends RecitationEffect {
  /// Creates [LoadGaplessContinuation].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.fromSurah,
    required this.toSurah,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final int fromSurah;
  final int toSurah;
}

/// Clears armed A-B loop markers without reloading audio.
final class ClearNativeAbLoop extends RecitationEffect {
  /// Creates [ClearNativeAbLoop].
  const new();
}

/// Resets native loop/gapless/prefetch to safe defaults.
final class ResetNativePlaybackModes extends RecitationEffect {
  /// Creates [ResetNativePlaybackModes].
  const new();
}

/// Pauses at EOF while keeping the loaded track and media session intact.
final class PauseAtEof extends RecitationEffect {
  /// Creates [PauseAtEof].
  const new();
}

/// Refreshes native A-B loop after a mid-playback repeat-count change.
final class RefreshAbLoop extends RecitationEffect {
  /// Creates [RefreshAbLoop].
  const new({
    required this.reciter,
    required this.moshaf,
    required this.surah,
    required this.ayah,
    required this.repeatCount,
  });

  final Reciter reciter;
  final Moshaf moshaf;
  final int surah;
  final int ayah;
  final int repeatCount;
}

// ---------------------------------------------------------------------------
// Native loop helpers
// ---------------------------------------------------------------------------

List<RecitationEffect> _nativeLoopEffectsForSession(
  RecitationState state, {
  int? ayah,
  bool resetModes = true,
  bool clearAbLoop = true,
}) {
  final effects = <RecitationEffect>[];
  if (resetModes) {
    effects.add(const ResetNativePlaybackModes());
  }
  if (clearAbLoop) {
    effects.add(const ClearNativeAbLoop());
  }
  final loopAyah = ayah ?? state.currentAyah ?? state.currentSegment?.startAyah;
  if (state.ayahRepeatCount > 1 &&
      loopAyah != null &&
      state.reciter != null &&
      state.moshaf != null &&
      state.surah != null) {
    effects.add(
      LoadAyahLoop(
        reciter: state.reciter!,
        moshaf: state.moshaf!,
        surah: state.surah!,
        ayah: loopAyah,
      ),
    );
  }
  return effects;
}

// ---------------------------------------------------------------------------
// Transition implementations
// ---------------------------------------------------------------------------

/// While an alert owns the player, a new selection takes the place of the
/// interrupted one, and [AlertResume] loads it when the alert ends.
RecitationState _behindAlert(RecitationState next) =>
    next.suspendedSnapshot == null
    ? next
    : next.copyWith(suspendedSnapshot: next.copyWith(suspendedSnapshot: null));

RecitationTransition _playSurah(
  RecitationState state,
  PlaySurah event, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
}) {
  final firstAyah = ayahRepeatCount > 1 ? 1 : null;
  final next = state.copyWith(
    reciter: event.reciter,
    moshaf: event.moshaf,
    surah: event.surah,
    rangeFrom: null,
    rangeTo: null,
    segmentStartAyah: null,
    segmentEndAyah: null,
    currentAyah: firstAyah,
    position: event.resumeFrom ?? Duration.zero,
    duration: Duration.zero,
    status: RecitationStatus.loading,
    error: null,
    active: true,
    sleep: RecitationSleep.off,
    repeatsRemaining: rangeRepeatCount,
    ayahRepeatsRemaining: ayahRepeatCount,
    ayahRepeatCount: ayahRepeatCount,
    ayahLoopExiting: false,
    userStopped: false,
    pendingSeekTarget: null,
  );
  return (
    state: _behindAlert(next),
    effects: [
      const CancelSleepTimer(),
      ..._nativeLoopEffectsForSession(next, ayah: firstAyah),
      LoadSurah(
        reciter: event.reciter,
        moshaf: event.moshaf,
        surah: event.surah,
        seekTo: event.resumeFrom,
      ),
      PersistPlaybackState(
        surah: event.surah,
        rangeFromSurah: event.persistRangeFrom?.surah,
        rangeFromAyah: event.persistRangeFrom?.ayah,
        rangeToSurah: event.persistRangeTo?.surah,
        rangeToAyah: event.persistRangeTo?.ayah,
        positionMs: event.resumeFrom?.inMilliseconds,
      ),
    ],
  );
}

/// [continuing] marks the next surah of a range that is already playing. It
/// keeps the sleep timer the listener set.
RecitationTransition _playRange(
  RecitationState state,
  PlayRange event, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
  bool continuing = false,
}) {
  final segStart = event.from.ayah;
  final segEnd = event.to?.ayah;
  final globalFrom = event.globalFrom ?? event.from;
  // openEnded must win over the `globalTo ?? to` fallback, which would
  // otherwise silently bound continue-from-here to the first segment end.
  final globalTo = event.openEnded ? null : (event.globalTo ?? event.to);

  final next = state.copyWith(
    reciter: event.reciter,
    moshaf: event.moshaf,
    surah: event.from.surah,
    rangeFrom: globalFrom,
    rangeTo: globalTo,
    segmentStartAyah: segStart,
    segmentEndAyah: segEnd,
    currentAyah: segStart,
    position: event.resumeFrom ?? Duration.zero,
    duration: Duration.zero,
    status: RecitationStatus.loading,
    error: null,
    active: true,
    sleep: continuing ? state.sleep : RecitationSleep.off,
    repeatsRemaining: rangeRepeatCount,
    ayahRepeatsRemaining: ayahRepeatCount,
    ayahRepeatCount: ayahRepeatCount,
    ayahLoopExiting: false,
    userStopped: false,
    pendingSeekTarget: null,
  );

  return (
    state: _behindAlert(next),
    effects: [
      if (!continuing) const CancelSleepTimer(),
      ..._nativeLoopEffectsForSession(next, ayah: segStart),
      LoadRange(
        reciter: event.reciter,
        moshaf: event.moshaf,
        from: event.from,
        to: event.to,
        seekTo: event.resumeFrom,
      ),
      PersistPlaybackState(
        surah: event.from.surah,
        rangeFromSurah: globalFrom.surah,
        rangeFromAyah: globalFrom.ayah,
        rangeToSurah: globalTo?.surah,
        rangeToAyah: globalTo?.ayah,
        positionMs: event.resumeFrom?.inMilliseconds,
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Navigation helpers
// ---------------------------------------------------------------------------

RecitationTransition _navigateToAyah(
  RecitationState state, {
  required int targetAyah,
  required RecitationTimeline timeline,
}) {
  final startRaw = timeline.startOfAyah(targetAyah);
  if (startRaw == null) {
    return (state: state, effects: const []);
  }

  final start = timeline.clampToRange(startRaw);
  final surah = state.surah;
  final reciter = state.reciter;
  final moshaf = state.moshaf;

  var next = state.copyWith(
    position: start,
    currentAyah: targetAyah,
    ayahLoopExiting: false,
    pendingSeekTarget: start,
    ayahRepeatsRemaining: state.ayahRepeatCount > 1
        ? state.ayahRepeatCount
        : state.ayahRepeatsRemaining,
  );

  if (state.isEnded) {
    next = next.copyWith(
      status: start > Duration.zero
          ? RecitationStatus.paused
          : RecitationStatus.ended,
    );
  }

  final effects = <RecitationEffect>[SeekAudio(start)];
  if (state.ayahRepeatCount > 1 &&
      reciter != null &&
      moshaf != null &&
      surah != null) {
    effects.add(
      LoadAyahLoop(
        reciter: reciter,
        moshaf: moshaf,
        surah: surah,
        ayah: targetAyah,
      ),
    );
  }
  if (surah != null) {
    effects.add(HighlightAyah(surah: surah, ayah: targetAyah));
  }

  return (state: next, effects: effects);
}

RecitationTransition _togglePlayPause(
  RecitationState state, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
  bool trackLoaded = false,
  bool? nativePlayWhenReady,
}) {
  if (state.isEnded) {
    return _replaySelection(
      state,
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
    );
  }

  // Track loaded in mpv: follow native playWhenReady (never unload+reload).
  if (trackLoaded && nativePlayWhenReady != null) {
    if (nativePlayWhenReady) {
      return (state: state, effects: const [PauseAudio()]);
    }
    final atEnd = isNearTrackEnd(state.position, state.duration);
    if (atEnd) {
      return (
        state: state.copyWith(position: timeline.rangeStart),
        effects: [SeekAudio(timeline.rangeStart), const ResumeAudio()],
      );
    }
    return (state: state, effects: const [ResumeAudio()]);
  }

  if (state.isLoading) return (state: state, effects: const []);

  if (state.userStopped) {
    return _replaySelection(
      state,
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
    );
  }

  if (state.isPlaying) {
    return (state: state, effects: const [PauseAudio()]);
  }

  if (state.isPaused) {
    final atEnd = isNearTrackEnd(state.position, state.duration);
    if (atEnd) {
      return (
        state: state.copyWith(position: timeline.rangeStart),
        effects: [SeekAudio(timeline.rangeStart), const ResumeAudio()],
      );
    }
    return (state: state, effects: const [ResumeAudio()]);
  }

  // Idle/error with no loaded track: start playback.
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (reciter == null || moshaf == null || surah == null) {
    return (state: state, effects: const []);
  }

  final resumeFrom = state.position > Duration.zero ? state.position : null;

  if (state.isRange && state.currentSegmentRefs != null) {
    return _playRange(
      state,
      _playRangeFromState(
        state,
        reciter: reciter,
        moshaf: moshaf,
        resumeFrom: resumeFrom,
      ),
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
    );
  }

  return _playSurah(
    state,
    PlaySurah(
      reciter: reciter,
      moshaf: moshaf,
      surah: surah,
      resumeFrom: resumeFrom,
    ),
    timeline: timeline,
    ayahRepeatCount: ayahRepeatCount,
    rangeRepeatCount: rangeRepeatCount,
  );
}

RecitationTransition _replaySelection(
  RecitationState state, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
}) {
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (reciter == null || moshaf == null || surah == null) {
    return (state: state, effects: const []);
  }

  if (state.isRange && state.currentSegmentRefs != null) {
    return _playRange(
      state,
      _playRangeFromState(state, reciter: reciter, moshaf: moshaf),
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
    );
  }

  return _playSurah(
    state,
    PlaySurah(reciter: reciter, moshaf: moshaf, surah: surah),
    timeline: timeline,
    ayahRepeatCount: ayahRepeatCount,
    rangeRepeatCount: rangeRepeatCount,
  );
}

RecitationTransition _seek(
  RecitationState state,
  Seek event, {
  required RecitationTimeline timeline,
}) {
  if (state.isLoading || state.timelinePending) {
    var next = state.copyWith(
      position: event.position,
      pendingSeekTarget: event.position,
    );
    if (state.isEnded) {
      next = next.copyWith(
        status: event.position > Duration.zero
            ? RecitationStatus.paused
            : RecitationStatus.ended,
      );
    }
    return (state: next, effects: [SeekAudio(event.position)]);
  }

  final clamped = timeline.clampToRange(event.position);
  final ayah = timeline.ayahAt(clamped);
  if (ayah != null && timeline.startOfAyah(ayah) != null) {
    return _navigateToAyah(state, targetAyah: ayah, timeline: timeline);
  }

  var next = state.copyWith(position: clamped, pendingSeekTarget: clamped);
  if (state.isEnded) {
    next = next.copyWith(
      status: clamped > Duration.zero
          ? RecitationStatus.paused
          : RecitationStatus.ended,
    );
  }
  return (state: next, effects: [SeekAudio(clamped)]);
}

RecitationTransition _stop(RecitationState state) {
  return (
    state: state.copyWith(
      status: RecitationStatus.idle,
      position: Duration.zero,
      currentAyah: null,
      error: null,
      active: true,
      sleep: RecitationSleep.off,
      userStopped: true,
      ayahLoopExiting: false,
      ayahRepeatsRemaining: state.ayahRepeatCount,
      pendingSeekTarget: null,
      // Stopped during an alert, so nothing comes back when it ends.
      suspendedSnapshot: null,
    ),
    effects: const [
      StopAudio(),
      ClearPlaybackPosition(),
      ResetNativePlaybackModes(),
      ClearNativeAbLoop(),
    ],
  );
}

RecitationTransition _skipAyahNext(
  RecitationState state, {
  required RecitationTimeline timeline,
}) {
  final current = currentAyahOrGuess(state, timeline);
  if (current == null) return (state: state, effects: const []);

  final last = lastPlayableAyah(state, timeline);
  if (last == null || current >= last) {
    return (state: state, effects: const []);
  }

  return _navigateToAyah(state, targetAyah: current + 1, timeline: timeline);
}

RecitationTransition _skipAyahPrevious(
  RecitationState state, {
  required RecitationTimeline timeline,
}) {
  final current = currentAyahOrGuess(state, timeline);
  if (current == null) return (state: state, effects: const []);

  final first = firstPlayableAyah(state);
  if (current <= first) return (state: state, effects: const []);

  return _navigateToAyah(state, targetAyah: current - 1, timeline: timeline);
}

RecitationTransition _skipSurahNext(
  RecitationState state, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
  int Function(int surah)? surahAyahCount,
}) {
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (reciter == null || moshaf == null || surah == null) {
    return (state: state, effects: const []);
  }

  var nextSurah = surah + 1;
  while (nextSurah <= 114 && !moshaf.hasSurah(nextSurah)) {
    nextSurah++;
  }
  final rangeTo = state.rangeTo;
  if (rangeTo != null && nextSurah > rangeTo.surah) {
    return (state: state, effects: const []);
  }
  if (nextSurah > 114 || !moshaf.hasSurah(nextSurah)) {
    return (state: state, effects: const []);
  }

  final rangeFrom = state.rangeFrom;
  if (rangeFrom != null) {
    return _playRangeSegmentInGlobalBounds(
      state,
      reciter: reciter,
      moshaf: moshaf,
      targetSurah: nextSurah,
      globalFrom: rangeFrom,
      globalTo: rangeTo,
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
      surahAyahCount: surahAyahCount,
    );
  }

  return _playSurah(
    state,
    PlaySurah(reciter: reciter, moshaf: moshaf, surah: nextSurah),
    timeline: timeline,
    ayahRepeatCount: ayahRepeatCount,
    rangeRepeatCount: rangeRepeatCount,
  );
}

RecitationTransition _skipSurahPrevious(
  RecitationState state, {
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
  int Function(int surah)? surahAyahCount,
}) {
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (reciter == null || moshaf == null || surah == null) {
    return (state: state, effects: const []);
  }

  var prevSurah = surah - 1;
  while (prevSurah >= 1 && !moshaf.hasSurah(prevSurah)) {
    prevSurah--;
  }
  final rangeFrom = state.rangeFrom;
  if (rangeFrom != null && prevSurah < rangeFrom.surah) {
    return (state: state, effects: const []);
  }
  if (prevSurah < 1 || !moshaf.hasSurah(prevSurah)) {
    return (state: state, effects: const []);
  }

  if (rangeFrom != null) {
    return _playRangeSegmentInGlobalBounds(
      state,
      reciter: reciter,
      moshaf: moshaf,
      targetSurah: prevSurah,
      globalFrom: rangeFrom,
      globalTo: state.rangeTo,
      timeline: timeline,
      ayahRepeatCount: ayahRepeatCount,
      rangeRepeatCount: rangeRepeatCount,
      surahAyahCount: surahAyahCount,
    );
  }

  return _playSurah(
    state,
    PlaySurah(reciter: reciter, moshaf: moshaf, surah: prevSurah),
    timeline: timeline,
    ayahRepeatCount: ayahRepeatCount,
    rangeRepeatCount: rangeRepeatCount,
  );
}

/// Plays the surah-local segment of [targetSurah] inside a preserved global range.
///
/// Endpoint surahs clamp to [globalFrom]/[globalTo]. Middle surahs use the full
/// surah when [surahAyahCount] is provided; otherwise a null local end loads the
/// full file (correct when the segment starts at ayah 1).
RecitationTransition _playRangeSegmentInGlobalBounds(
  RecitationState state, {
  required Reciter reciter,
  required Moshaf moshaf,
  required int targetSurah,
  required AyahReference globalFrom,
  required AyahReference? globalTo,
  required RecitationTimeline timeline,
  required int ayahRepeatCount,
  required int rangeRepeatCount,
  int Function(int surah)? surahAyahCount,
  bool continuing = false,
}) {
  final startAyah = targetSurah == globalFrom.surah ? globalFrom.ayah : 1;
  final int? endAyah;
  if (globalTo != null && targetSurah == globalTo.surah) {
    endAyah = globalTo.ayah;
  } else {
    endAyah = surahAyahCount?.call(targetSurah);
  }
  return _playRange(
    state,
    PlayRange(
      reciter: reciter,
      moshaf: moshaf,
      from: AyahReference(surah: targetSurah, ayah: startAyah),
      to: endAyah != null
          ? AyahReference(surah: targetSurah, ayah: endAyah)
          : null,
      globalFrom: globalFrom,
      globalTo: globalTo,
      openEnded: globalTo == null,
    ),
    timeline: timeline,
    ayahRepeatCount: ayahRepeatCount,
    rangeRepeatCount: rangeRepeatCount,
    continuing: continuing,
  );
}

RecitationTransition _setSleep(RecitationState state, SetSleep event) {
  return (state: state.copyWith(sleep: event.sleep), effects: const []);
}

RecitationTransition _onAudioPosition(
  RecitationState state,
  AudioPosition event, {
  required RecitationTimeline timeline,
  int Function(int surah)? surahAyahCount,
}) {
  if (state.userStopped || state.isIdle) {
    return (state: state, effects: const []);
  }

  final effects = <RecitationEffect>[];

  final pending = state.pendingSeekTarget;
  if (pending != null && !positionNearTarget(event.position, pending)) {
    return (state: state, effects: effects);
  }
  if (pending != null) {
    state = state.copyWith(pendingSeekTarget: null);
  }

  if (state.isPlaying) {
    // Sleep boundary is evaluated against the ayah that was current when the
    // user armed the timer, before we roll over to the next ayah.
    final boundary = sleepBoundary(state, timeline: timeline);
    if (boundary != null && event.position >= boundary) {
      return (
        state: state.copyWith(
          status: RecitationStatus.paused,
          position: event.position,
          currentAyah: null,
          sleep: RecitationSleep.off,
        ),
        effects: const [PauseAudio()],
      );
    }

    // Range boundary only (whole surah ends via natural EOF).
    if (isPastRangeEnd(
      state: state,
      timeline: timeline,
      position: event.position,
    )) {
      return _handleSelectionEnd(
        state.copyWith(position: event.position),
        timeline: timeline,
        surahAyahCount: surahAyahCount,
      );
    }

    // Final repetition of the current ayah finished — advance to the next.
    if (state.ayahLoopExiting && state.currentAyah != null) {
      final ayahEnd = timeline.endOfAyah(state.currentAyah!);
      if (ayahEnd != null && event.position >= ayahEnd) {
        return _advanceAfterAyahLoop(
          state.copyWith(position: event.position),
          timeline: timeline,
          surahAyahCount: surahAyahCount,
        );
      }
    }
  }

  // Per-ayah repeat: pin currentAyah so position ticks never regress the
  // highlight while mpv loops or overshoots past B. Detect loop wraps to
  // decrement [ayahRepeatsRemaining] for live UI repeat counters.
  if (state.ayahRepeatCount > 1) {
    var ayahRepeatsRemaining = state.ayahRepeatsRemaining;
    if (detectAyahLoopWrap(state, event.position, timeline)) {
      ayahRepeatsRemaining = max(1, ayahRepeatsRemaining - 1);
    }
    return (
      state: state.copyWith(
        position: event.position,
        ayahRepeatsRemaining: ayahRepeatsRemaining,
      ),
      effects: effects,
    );
  }

  // Normal tick: update current ayah and highlight if it changed.
  final currentAyah = timeline.ayahAt(event.position);
  final next = state.copyWith(
    position: event.position,
    currentAyah: currentAyah,
  );

  // Skip highlight while a load/timeline swap is in flight — stale timing
  // from the previous moshaf must not drive mushaf lookups.
  if (!state.isLoading &&
      !state.timelinePending &&
      currentAyah != null &&
      currentAyah != state.currentAyah) {
    final surah = state.surah;
    if (surah != null) {
      effects.add(HighlightAyah(surah: surah, ayah: currentAyah));
    }
  }

  return (state: next, effects: effects);
}

RecitationTransition _onAudioDuration(
  RecitationState state,
  AudioDuration event,
) {
  return (
    state: state.copyWith(
      duration: mergeReportedDuration(
        current: state.duration,
        reported: event.duration,
      ),
    ),
    effects: const [],
  );
}

RecitationTransition _onAudioStarted(RecitationState state) {
  return (
    state: state.copyWith(status: RecitationStatus.playing),
    effects: const [],
  );
}

RecitationTransition _onAudioLoading(RecitationState state) {
  return (
    state: state.copyWith(status: RecitationStatus.loading),
    effects: const [],
  );
}

RecitationTransition _onAudioPaused(RecitationState state) {
  return (
    state: state.copyWith(status: RecitationStatus.paused),
    effects: const [],
  );
}

RecitationTransition _onAudioBuffering(RecitationState state) {
  return (
    state: state.copyWith(status: RecitationStatus.buffering),
    effects: const [],
  );
}

RecitationTransition _onGaplessTrackAdvanced(
  RecitationState state,
  GaplessTrackAdvanced event,
) {
  return (
    state: state.copyWith(
      surah: event.surah,
      currentAyah: event.ayah,
      position: Duration.zero,
      duration: Duration.zero,
      status: RecitationStatus.playing,
      active: true,
      pendingSeekTarget: null,
    ),
    effects: const [],
  );
}

RecitationTransition _onAudioError(RecitationState state, AudioError event) {
  return (
    state: state.copyWith(
      status: RecitationStatus.error,
      error: event.message,
      currentAyah: null,
      pendingSeekTarget: null,
    ),
    effects: const [],
  );
}

RecitationTransition _onPendingSeekTimeout(
  RecitationState state,
  PendingSeekTimeout event,
) {
  if (state.pendingSeekTarget == null) {
    return (state: state, effects: const []);
  }
  return (
    state: state.copyWith(
      pendingSeekTarget: null,
      position: event.revertTo ?? state.position,
    ),
    effects: const [],
  );
}

RecitationTransition _onSeekFailed(RecitationState state, SeekFailed event) {
  return (
    state: state.copyWith(pendingSeekTarget: null, position: event.revertTo),
    effects: const [],
  );
}

RecitationTransition _onAudioAbLoopExhausted(
  RecitationState state, {
  required RecitationTimeline timeline,
}) {
  if (state.ayahRepeatCount <= 1) {
    return (state: state, effects: const []);
  }
  if (state.ayahLoopExiting) {
    return (state: state, effects: const []);
  }
  return (state: state.copyWith(ayahLoopExiting: true), effects: const []);
}

RecitationTransition _advanceAfterAyahLoop(
  RecitationState state, {
  required RecitationTimeline timeline,
  int Function(int surah)? surahAyahCount,
}) {
  final currentAyah = state.currentAyah;
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (currentAyah == null ||
      reciter == null ||
      moshaf == null ||
      surah == null) {
    return (state: state, effects: const []);
  }

  final nextAyah = currentAyah + 1;
  final hasNext = hasNextAyahAfterLoop(
    state: state,
    timeline: timeline,
    currentAyah: currentAyah,
  );

  if (!hasNext) {
    return _handleSelectionEnd(
      state.copyWith(ayahLoopExiting: false),
      timeline: timeline,
      surahAyahCount: surahAyahCount,
    );
  }

  final nextStart = timeline.startOfAyah(nextAyah);
  if (nextStart == null) {
    return (state: state, effects: const []);
  }

  return (
    state: state.copyWith(
      currentAyah: nextAyah,
      ayahRepeatsRemaining: state.ayahRepeatCount,
      ayahLoopExiting: false,
      position: nextStart,
      pendingSeekTarget: nextStart,
    ),
    effects: [
      SeekAudio(nextStart),
      LoadAyahLoop(
        reciter: reciter,
        moshaf: moshaf,
        surah: surah,
        ayah: nextAyah,
      ),
      HighlightAyah(surah: surah, ayah: nextAyah),
    ],
  );
}

/// The first surah [moshaf] publishes from [surah] on, or null.
int? _publishedSurahFrom(Moshaf moshaf, int surah) {
  for (var next = surah; next <= 114; next++) {
    if (moshaf.hasSurah(next)) return next;
  }
  return null;
}

RecitationTransition _handleSelectionEnd(
  RecitationState state, {
  required RecitationTimeline timeline,
  int Function(int surah)? surahAyahCount,
}) {
  final rangeFrom = state.rangeFrom;
  final rangeTo = state.rangeTo;
  final surah = state.surah;
  final reciter = state.reciter;
  final moshaf = state.moshaf;

  // The next surah of a bounded range, past any the moshaf does not publish.
  int? nextInRange;
  if (rangeFrom != null && rangeTo != null && surah != null && moshaf != null) {
    final next = _publishedSurahFrom(moshaf, surah + 1);
    if (next != null && next <= rangeTo.surah) nextInRange = next;
  }

  final endedPosition = state.duration > Duration.zero
      ? state.duration
      : state.position;

  final sleepsHere = switch (state.sleep) {
    RecitationSleep.endOfAyah || RecitationSleep.endOfSurah => true,
    RecitationSleep.endOfRange => nextInRange == null,
    _ => false,
  };
  if (sleepsHere) {
    return (
      state: state.copyWith(
        status: RecitationStatus.ended,
        position: endedPosition,
        currentAyah: null,
        ayahLoopExiting: false,
        pendingSeekTarget: null,
        sleep: RecitationSleep.off,
      ),
      effects: const [PauseAtEof()],
    );
  }

  // A range over several surahs plays through before it repeats.
  final repeats = state.repeatsRemaining > 1;
  final repeatsFromFirstSurah =
      nextInRange == null &&
      repeats &&
      rangeFrom != null &&
      rangeTo != null &&
      moshaf != null &&
      rangeFrom.surah != rangeTo.surah;
  final targetSurah = repeatsFromFirstSurah
      ? _publishedSurahFrom(moshaf, rangeFrom.surah)
      : nextInRange;
  if (targetSurah != null &&
      rangeFrom != null &&
      reciter != null &&
      moshaf != null) {
    return _playRangeSegmentInGlobalBounds(
      state,
      reciter: reciter,
      moshaf: moshaf,
      targetSurah: targetSurah,
      globalFrom: rangeFrom,
      globalTo: rangeTo,
      timeline: timeline,
      ayahRepeatCount: state.ayahRepeatCount,
      rangeRepeatCount: repeatsFromFirstSurah
          ? state.repeatsRemaining - 1
          : state.repeatsRemaining,
      surahAyahCount: surahAyahCount,
      continuing: true,
    );
  }

  if (repeats) return _repeatSelection(state, timeline: timeline);

  // Terminal: whole surah playback.
  if (state.isWholeSurah) {
    return (
      state: state.copyWith(
        status: RecitationStatus.ended,
        position: endedPosition,
        currentAyah: null,
        ayahLoopExiting: false,
        pendingSeekTarget: null,
      ),
      effects: const [PauseAtEof()],
    );
  }

  // Terminal: bounded ayah range finished.
  if (state.isRange && rangeTo != null) {
    return (
      state: state.copyWith(
        status: RecitationStatus.ended,
        position: endedPosition,
        currentAyah: null,
        ayahLoopExiting: false,
        pendingSeekTarget: null,
      ),
      effects: const [PauseAtEof()],
    );
  }

  // Open-ended continueFromHere — scan past surahs the moshaf does not
  // publish, then continue or finish cleanly at the end of the Quran.
  if (reciter == null || moshaf == null || surah == null) {
    return (
      state: state.copyWith(
        status: RecitationStatus.error,
        error: 'No next surah available',
        currentAyah: null,
        pendingSeekTarget: null,
      ),
      effects: const [],
    );
  }

  final nextSurah = _publishedSurahFrom(moshaf, surah + 1);
  if (nextSurah == null) {
    return (
      state: state.copyWith(
        status: RecitationStatus.ended,
        position: endedPosition,
        currentAyah: null,
        ayahLoopExiting: false,
        pendingSeekTarget: null,
      ),
      effects: const [PauseAtEof()],
    );
  }

  // Keep rangeFrom so the session stays open-ended across gapless hops
  // instead of degrading to whole-surah after one surah.
  final gapless = state.copyWith(
    surah: nextSurah,
    rangeFrom: rangeFrom,
    rangeTo: null,
    segmentStartAyah: null,
    segmentEndAyah: null,
    currentAyah: null,
    position: Duration.zero,
    status: RecitationStatus.loading,
    repeatsRemaining: state.repeatsRemaining,
    ayahRepeatsRemaining: state.ayahRepeatCount,
    pendingSeekTarget: null,
  );
  return (
    state: gapless,
    effects: [
      ..._nativeLoopEffectsForSession(gapless),
      LoadGaplessContinuation(
        reciter: reciter,
        moshaf: moshaf,
        fromSurah: surah,
        toSurah: nextSurah,
      ),
    ],
  );
}

RecitationTransition _repeatSelection(
  RecitationState state, {
  required RecitationTimeline timeline,
}) {
  final start = timeline.rangeStart;
  final firstAyah = state.currentSegment?.startAyah;
  final reciter = state.reciter;
  final moshaf = state.moshaf;
  final surah = state.surah;
  if (reciter == null || moshaf == null || surah == null) {
    return (state: state, effects: const []);
  }

  final next = state.copyWith(
    repeatsRemaining: state.repeatsRemaining - 1,
    ayahRepeatsRemaining: state.ayahRepeatCount,
    position: start,
    currentAyah: firstAyah,
    status: RecitationStatus.loading,
    ayahLoopExiting: false,
    pendingSeekTarget: null,
  );

  if (state.isRange && state.currentSegmentRefs != null) {
    final seg = state.currentSegmentRefs!;
    return (
      state: next,
      effects: [
        ..._nativeLoopEffectsForSession(next, ayah: firstAyah),
        LoadRange(
          reciter: reciter,
          moshaf: moshaf,
          from: seg.from,
          to: seg.to,
          seekTo: start,
        ),
      ],
    );
  }

  return (
    state: next,
    effects: [
      ..._nativeLoopEffectsForSession(next, ayah: firstAyah),
      LoadSurah(reciter: reciter, moshaf: moshaf, surah: surah, seekTo: start),
    ],
  );
}

RecitationTransition _alertSuspend(RecitationState state) {
  if (!state.isPlaying &&
      !state.isPaused &&
      !state.isBuffering &&
      !state.isLoading) {
    return (state: state, effects: const []);
  }
  return (
    state: state.copyWith(
      status: RecitationStatus.paused,
      // Invalidate in-flight loads so they cannot re-acquire after release.
      loadGeneration: state.loadGeneration + 1,
      // Drop optimistic seek so queued session seeks skip after suspend.
      pendingSeekTarget: null,
      suspendedSnapshot: state.copyWith(),
    ),
    effects: const [PauseAudio(), ReleaseAudioLease()],
  );
}

RecitationTransition _alertResume(RecitationState state) {
  final snapshot = state.suspendedSnapshot;
  if (snapshot == null) return (state: state, effects: const []);

  final effects = <RecitationEffect>[];
  final resumable =
      snapshot.reciter != null &&
      snapshot.moshaf != null &&
      snapshot.surah != null &&
      (snapshot.isPlaying ||
          snapshot.isPaused ||
          snapshot.isBuffering ||
          snapshot.isLoading);

  if (resumable) {
    if (snapshot.isRange && snapshot.currentSegmentRefs != null) {
      final seg = snapshot.currentSegmentRefs!;
      effects.add(
        LoadRange(
          reciter: snapshot.reciter!,
          moshaf: snapshot.moshaf!,
          from: seg.from,
          to: seg.to,
          seekTo: snapshot.position,
          startPaused: snapshot.isPaused,
        ),
      );
    } else {
      effects.add(
        LoadSurah(
          reciter: snapshot.reciter!,
          moshaf: snapshot.moshaf!,
          surah: snapshot.surah!,
          seekTo: snapshot.position,
          startPaused: snapshot.isPaused,
        ),
      );
    }

    // Re-arm per-ayah A-B after load (covers mid-ayah resume).
    if (snapshot.ayahRepeatCount > 1 &&
        snapshot.currentAyah != null &&
        snapshot.moshaf!.hasTiming) {
      effects.add(
        LoadAyahLoop(
          reciter: snapshot.reciter!,
          moshaf: snapshot.moshaf!,
          surah: snapshot.surah!,
          ayah: snapshot.currentAyah!,
        ),
      );
    }
  }

  return (
    state: snapshot.copyWith(
      suspendedSnapshot: null,
      // A load started before the alert must stay superseded.
      loadGeneration: state.loadGeneration,
    ),
    effects: effects,
  );
}

RecitationTransition _setRepeatCounts(
  RecitationState state,
  SetRepeatCounts event,
) {
  final ayah = event.ayahRepeatCount == null
      ? null
      : clampRepeatCount(event.ayahRepeatCount!);
  final range = event.rangeRepeatCount == null
      ? null
      : clampRepeatCount(event.rangeRepeatCount!);
  final next = state.copyWith(
    ayahRepeatCount: ayah ?? state.ayahRepeatCount,
    repeatsRemaining: range ?? state.repeatsRemaining,
    ayahRepeatsRemaining: ayah ?? state.ayahRepeatsRemaining,
  );

  final effects = <RecitationEffect>[];
  final activePlayback =
      next.isPlaying || next.isPaused || next.isBuffering || next.isLoading;
  if (activePlayback && next.reciter != null && next.moshaf != null) {
    effects.addAll(
      _nativeLoopEffectsForSession(
        next,
        ayah: next.currentAyah ?? next.currentSegment?.startAyah,
      ),
    );
    final loopAyah = next.currentAyah ?? next.currentSegment?.startAyah;
    if (next.ayahRepeatCount > 1 &&
        loopAyah != null &&
        next.surah != null &&
        ayah != null &&
        ayah != state.ayahRepeatCount) {
      effects.add(
        RefreshAbLoop(
          reciter: next.reciter!,
          moshaf: next.moshaf!,
          surah: next.surah!,
          ayah: loopAyah,
          repeatCount: next.ayahRepeatCount,
        ),
      );
    }
  }

  return (state: next, effects: effects);
}

RecitationTransition _settingsLoaded(
  RecitationState state,
  RecitationSettingsLoaded event,
) {
  return (
    state: state.copyWith(
      reciter: event.reciter,
      moshaf: event.moshaf,
      surah: event.surah,
      rangeFrom: event.rangeFrom,
      rangeTo: event.rangeTo,
      position: event.resumeFrom ?? Duration.zero,
      active: true,
      error: null,
      initializationStatus: RecitationInitializationStatus.ready,
      initializationError: null,
    ),
    effects: const [],
  );
}
