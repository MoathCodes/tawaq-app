import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart' show rootBundle;
import 'package:mpv_audio_kit/mpv_audio_kit.dart' hide PlaybackState;
import 'package:tawaq/core/audio/audio_lease.dart';
import 'package:tawaq/core/audio/audio_track.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/theme/app_icon_files.dart';

/// Converts an [AudioTrack] into the mpv [Media] representation used by
/// [TawaqAudioService.openAll].
Media _mediaFromTrack(AudioTrack track) => Media(track.uri);

/// Default fade-in applied when [TawaqAudioService.play] is called without an
/// explicit ramp.
const kAudioDefaultFadeIn = Duration(milliseconds: 800);

/// Default fade-out applied when [TawaqAudioService.stop] is called without an
/// explicit ramp.
const kAudioDefaultFadeOut = Duration(milliseconds: 500);

/// Linux MPRIS `.desktop` basename for Tawaq (see install script).
const kMediaSessionDesktopEntry = 'tawaq';

/// Stable MPRIS / SMTC app identity. Must be set on the first
/// [Player.setMediaSession] call — mpv_audio_kit locks the bus name at enable.
const kMediaSessionAppName = 'Tawaq';

/// mpv player defaults for Tawaq.
///
/// Resume is owned by Hive checkpoints + [openAndSeekTo]; native watch-later
/// must stay off so it does not fight app-side seek/resume.
const kTawaqPlayerConfiguration = PlayerConfiguration(
  resumePlayback: false,
  forceSeekable: true,
);

const kRecitationSeekLogName = 'tawaq.recitation.seek';

/// Caller-resolved display fields for the OS media session.
///
/// Title and artist must be the surah and reciter names — never defer to mp3
/// file tags once published. [appName] and [album] come from localized ARB
/// strings (`mediaSessionAppName`, `mediaSessionAudioBy`).
class MediaSessionPublishMetadata {
  /// Creates [MediaSessionPublishMetadata].
  const new({
    required this.title,
    required this.artist,
    required this.appName,
    required this.album,
  });

  /// Surah name shown as the session title.
  final String title;

  /// Reciter name shown as the session artist.
  final String artist;

  /// Localized app display name (MPRIS / SMTC identity).
  final String appName;

  /// Localized album line (e.g. "Audio by mp3quran.net").
  final String album;
}

PlayerApi _startMpv() => Player(configuration: kTawaqPlayerConfiguration);

/// Memory for the undecoded stream. mpv's 150 MiB default holds a whole surah.
const _demuxerSettings = DemuxerSettings(
  maxBytes: 32 * 1024 * 1024,
  maxBackBytes: 8 * 1024 * 1024,
);

/// How long a silent server may stall a stream before mpv gives up.
const _networkTimeout = Duration(seconds: 30);

/// How long mpv may take to open a file or land a seek.
const _seekLandingTimeout = Duration(seconds: 15);

/// Throttle for refreshing the audio lease during continuous playback.
const _leaseKeepAliveThrottle = Duration(seconds: 10);

/// Process-wide mpv-backed audio engine for adhan and Quran recitation.
class TawaqAudioService {
  /// Creates a [TawaqAudioService].
  ///
  /// [leaseRegistry] is for tests that need a custom registry. Prefer
  /// [watchdogTimeout] when you only need a short unattended deadline — that
  /// path keeps the production watchdog→engine-clear hook.
  new({
    PlayerApi? player,
    this._startPlayer = _startMpv,
    AudioLeaseRegistry? leaseRegistry,
    Duration watchdogTimeout = const Duration(seconds: 30),
  }) {
    // Watchdog must stop the engine — releasing ownership alone leaves an
    // orphaned loaded track that fights the next owner.
    _leases =
        leaseRegistry ??
        AudioLeaseRegistry(
          watchdogTimeout: watchdogTimeout,
          onWatchdogForceRelease: (owner) {
            developer.log(
              'Watchdog force-releasing lease for $owner',
              name: 'tawaq.audio',
            );
            _leaseOwnerController.add(null);
            unawaited(_clearEngineAfterWatchdog());
          },
        );
    if (player != null) _attach(player);
    _stateController.add(_state);
  }

  /// The mpv engine, or null until something is played.
  ///
  /// Its library and threads take memory that most launches never use, so
  /// reading [_player] starts it, and anything that only quietens or describes
  /// the engine reads this field.
  PlayerApi? _engine;
  final PlayerApi Function() _startPlayer;
  final _started = Completer<PlayerApi>();

  /// Starts the engine for a sound that must not wait for it.
  void prepare() => _player;

  PlayerApi get _player {
    final running = _engine;
    if (running != null) return running;
    final player = _startPlayer();
    _attach(player);
    return player;
  }

  void _attach(PlayerApi player) {
    _engine = player;
    // autoPlay defaults to false: open(play: false) never starts playback
    // until play() is called explicitly, so seeks complete before audio.
    // Identify the audio client once; it never changes for the lifetime of
    // the process.
    unawaited(player.setAudioClientName('Tawaq'));
    unawaited(player.setDemuxer(_demuxerSettings));
    unawaited(player.setNetworkTimeout(_networkTimeout));
    unawaited(_reportNetworkErrorsAtOnce());
    _subscriptions.addAll([
      // State is emitted only on real lifecycle transitions. Position/duration
      // ticks are intentionally NOT bridged here — UI that needs them watches
      // [positionStream]/[durationStream] directly, which avoids reallocating
      // and re-broadcasting a full [PlaybackState] many times per second.
      player.stream.playing.listen((_) => _emitState()),
      player.stream.playWhenReady.listen((_) => _emitState()),
      player.stream.completed.listen((completed) {
        if (completed) {
          _onNaturalCompletion();
        } else {
          _trackCompleted = false;
          _emitState();
        }
      }),
      player.stream.eofReached.listen((reached) {
        if (reached) {
          _onNaturalCompletion();
        }
      }),
      player.stream.duration.listen(
        (_) => unawaited(_refreshPublishedSession()),
      ),
      // Carries every error-level log line, most of which mpv recovers from.
      // [PlayerStream.endFile] below decides when playback has really failed.
      player.stream.error.listen(
        (error) => developer.log(error.message, name: 'tawaq.audio'),
      ),
      // mpv plays on in silence when it cannot open a speaker.
      player.stream.audioOutputState.listen((output) {
        if (output != AudioOutputState.failed || _activeTrack == null) return;
        _failActiveTrack('audio output failed');
        unawaited(player.stop());
      }),
      player.stream.seekCompleted.listen((_) => _settleSeekLanding(true)),
      player.stream.endFile.listen((endFile) {
        switch (endFile.reason) {
          case MpvEndFileReason.eof:
            _onNaturalCompletion();
          case MpvEndFileReason.error:
            _failActiveTrack('endFile error: ${endFile.error}');
          case MpvEndFileReason.stop:
          case MpvEndFileReason.quit:
          case MpvEndFileReason.redirect:
            // Benign: emitted when stop()/open()/playlist-next is called.
            // The initiator already manages state; do not surface as error.
            break;
        }
      }),
      player.stream.buffering.listen(_onBuffering),
      player.stream.pausedForCache.listen(_onBuffering),
      player.stream.position.listen(_refreshLeaseKeepAliveFromPlayback),
    ]);
    _started.complete(player);
  }

  /// A stream of the engine, silent until the engine has started.
  Stream<T> _whenStarted<T>(Stream<T> Function(PlayerStream stream) pick) {
    final running = _engine;
    if (running != null) return pick(running.stream);
    return Stream.fromFuture(_started.future)
        .asyncExpand((player) => pick(player.stream));
  }

  final _stateController = StreamController<PlaybackState>.broadcast();
  final _completionController = StreamController<void>.broadcast();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  AudioTrack? _activeTrack;
  PlaybackState _state = const PlaybackIdle();
  MediaSessionPublishMetadata? _publishedMetadata;
  String _artworkAsset = AppIcon.standard.picture(512);
  CoverArt? _appIconArtwork;
  bool _trackCompleted = false;
  bool _disposed = false;

  /// Desired output volume (0-100) used as the fade target.
  double _targetVolume = 100;

  /// Last volume applied to the player (may differ from [_targetVolume] mid-fade).
  double _actualVolume = 100;

  /// Owned in-flight fade; cancel always settles [_ActiveFade.done].
  _ActiveFade? _activeFade;

  final _volumeController = StreamController<double>.broadcast();
  final _leaseOwnerController = StreamController<String?>.broadcast();

  // ---- Lease state ----------------------------------------------------------
  // Pure, mpv-free ownership coordination is delegated to AudioLeaseRegistry
  // so the lease logic stays unit-testable without native player init.
  late final AudioLeaseRegistry _leases;
  Duration? _lastKeepAlivePosition;
  Timer? _leaseKeepAliveTimer;

  /// Current lease owner, or null when idle.
  String? get currentLeaseOwner => _leases.currentOwner;

  /// Emits whenever exclusive transport ownership changes.
  Stream<String?> get leaseOwnerStream => _leaseOwnerController.stream;

  PlaybackState get state => _state;

  Stream<PlaybackState> get stateStream => _stateController.stream;

  /// Fires once when the active track reaches its natural end without unloading.
  Stream<void> get completionStream => _completionController.stream;

  /// Whether a track is currently loaded (including paused-at-EOF).
  bool get hasActiveTrack => _activeTrack != null;

  /// Whether the user/play intent axis is set (stable across seeks/buffering).
  bool get playWhenReady => _engine?.state.playback.playWhenReady ?? false;

  /// Emits whenever [playWhenReady] changes.
  Stream<bool> get playWhenReadyStream =>
      _whenStarted((stream) => stream.playWhenReady);

  Stream<Duration> get positionStream =>
      _whenStarted((stream) => stream.position);

  Stream<Duration> get durationStream =>
      _whenStarted((stream) => stream.duration);

  /// Seekable cache intervals without exposing the platform player to UI.
  Stream<List<PlaybackBufferRange>> get bufferedRangesStream =>
      _whenStarted((stream) => stream.demuxerCacheState).map(
        (state) => [
          for (final range in state.seekableRanges)
            (start: range.start, end: range.end),
        ],
      );

  /// Emits the currently active playlist index (0-based) whenever it
  /// changes. Derived from [PlayerStream.playlist].
  Stream<int> get currentIndexStream =>
      _whenStarted((stream) => stream.playlist)
          .map((playlist) => playlist.index);

  /// Incoming commands issued by the OS media session (lockscreen taps,
  /// Bluetooth headset buttons, Siri / Google Assistant, Android Auto /
  /// CarPlay). These are auto-applied to the native player by the package;
  /// this passthrough exists so the app's command router can layer
  /// lease-owner dispatch (recitation vs adhan) on top — e.g. route a
  /// `next` command to recitation's ayah/surah skip logic instead of the
  /// raw mpv playlist.
  Stream<MediaSessionCommand> get mediaSessionCommands =>
      _whenStarted((stream) => stream.mediaSessionCommands);

  /// The advertised capabilities + metadata published to the OS media
  /// session. Exposed so the command router can reason about which
  /// controls the surfaces render.
  Set<MediaAction> get mediaSessionActions => _mediaSessionActions;

  final Set<MediaAction> _mediaSessionActions = const {
    MediaAction.play,
    MediaAction.pause,
    MediaAction.playPause,
    MediaAction.next,
    MediaAction.previous,
    MediaAction.seek,
    MediaAction.stop,
  };

  /// Low-level player handle for visualizers and advanced UI.
  PlayerApi get player => _player;

  void _emit(PlaybackState next) {
    _state = next;
    _stateController.add(_state);
  }

  void _emitState() {
    final track = _activeTrack;
    if (track == null) {
      _stopLeaseKeepAliveTimer();
      _emit(const PlaybackIdle());
      return;
    }
    final position = _player.state.playback.position;
    final duration = _player.state.playback.duration;
    _refreshLeaseKeepAlive();
    if (_trackCompleted) {
      _emit(
        PlaybackCompleted(track: track, position: position, duration: duration),
      );
      return;
    }
    _emit(
      _player.state.playback.playWhenReady
          ? PlaybackPlaying(
              track: track,
              position: position,
              duration: duration,
            )
          : PlaybackPaused(
              track: track,
              position: position,
              duration: duration,
            ),
    );
  }

  // ignore: avoid_positional_boolean_parameters
  void _onBuffering(bool stalled) {
    final track = _activeTrack;
    if (track == null || _trackCompleted) return;
    if (stalled) {
      _refreshLeaseKeepAlive();
      _emit(PlaybackBuffering(track));
    } else if (_state is PlaybackBuffering) {
      _emitState();
    }
  }

  /// Refreshes the lease watchdog while a track is loaded for the current
  /// owner — including paused and EOF — not only while [playWhenReady].
  ///
  /// Position ticks cover continuous play; a periodic timer covers pause/EOF
  /// where mpv stops advancing position.
  void _refreshLeaseKeepAlive() {
    final owner = _leases.currentOwner;
    if (_activeTrack == null || owner == null) {
      _stopLeaseKeepAliveTimer();
      return;
    }
    _leases.keepAlive(owner: owner);
    _leaseKeepAliveTimer ??= Timer.periodic(_leaseKeepAliveThrottle, (_) {
      final currentOwner = _leases.currentOwner;
      if (_activeTrack == null || currentOwner == null) {
        _stopLeaseKeepAliveTimer();
        return;
      }
      _leases.keepAlive(owner: currentOwner);
    });
  }

  void _stopLeaseKeepAliveTimer() {
    _leaseKeepAliveTimer?.cancel();
    _leaseKeepAliveTimer = null;
    _lastKeepAlivePosition = null;
  }

  /// Refreshes the lease watchdog during continuous playback.
  ///
  /// [_emitState] only runs on lifecycle transitions; mpv position ticks keep
  /// long sessions from losing the lease while audio is still playing.
  void _refreshLeaseKeepAliveFromPlayback(Duration position) {
    if (_activeTrack == null) return;
    final owner = _leases.currentOwner;
    if (owner == null) return;

    final last = _lastKeepAlivePosition;
    if (last != null && position - last < _leaseKeepAliveThrottle) {
      return;
    }
    _lastKeepAlivePosition = position;
    _refreshLeaseKeepAlive();
  }

  /// Returns true when an eof event likely reflects a network stall rather
  /// than natural completion, which mpv reports the same way.
  ///
  /// Only a stream that ended more than 10% before the reported duration of a
  /// track longer than 30s counts: VBR mp3s often overestimate duration.
  bool _isLikelyNetworkDrop({
    required Duration duration,
    required Duration position,
    required String uri,
  }) {
    if (!uri.startsWith('http')) return false;
    if (duration <= const Duration(seconds: 30)) return false;
    if (duration <= Duration.zero) return false;
    final thresholdMs = (duration.inMilliseconds * 0.90).round();
    return position.inMilliseconds < thresholdMs;
  }

  void _failActiveTrack(String message) {
    final track = _activeTrack;
    _beginSession();
    _activeTrack = null;
    _trackCompleted = false;
    _cancelFade();
    _emit(PlaybackError(track: track, message: message));
  }

  void _onNaturalCompletion() {
    final track = _activeTrack;
    if (track == null || _trackCompleted) return;
    final position = _player.state.playback.position;
    final duration = _player.state.playback.duration;
    if (_isLikelyNetworkDrop(
      duration: duration,
      position: position,
      uri: track.uri,
    )) {
      _failActiveTrack('network drop: ended at $position of $duration');
      return;
    }
    _trackCompleted = true;
    _completionController.add(null);
    unawaited(_player.pause());
    _emitState();
  }

  /// Pauses at EOF while keeping the loaded track and media session intact.
  Future<void> pauseAtEof() async {
    if (_activeTrack == null) return;
    _trackCompleted = true;
    await _player.pause();
    _emitState();
  }

  /// Resets native loop/gapless/prefetch modes to safe defaults.
  ///
  /// Called automatically on [stop], [play], [openAll], and [openAndSeekTo].
  /// Controllers should also call this when tearing down gapless recitation.
  Future<void> resetPlaybackModes() async {
    if (_engine == null) return;
    await _player.setLoop(Loop.off);
    await _player.setGapless(Gapless.weak);
    await _player.setPrefetchPlaylist(false);
  }

  /// Publishes rich OS media-session metadata using caller-resolved strings.
  ///
  /// Title/artist are explicit overrides — mpv file tags never replace them.
  /// Artwork uses the bundled Tawaq app icon; duration refreshes automatically
  /// when [durationStream] resolves.
  Future<void> publishMediaSession(MediaSessionPublishMetadata metadata) async {
    _publishedMetadata = metadata;
    await _ensureAppIconArtwork();
    await _player.setMediaSession(_buildMediaSession());
  }

  Future<void> _refreshPublishedSession() async {
    if (_publishedMetadata == null || _activeTrack == null) return;
    final current = _player.state.settings.mediaSession;
    if (current == null) {
      await _player.setMediaSession(_buildMediaSession());
      return;
    }
    final duration = _player.state.playback.duration;
    final nextDuration = duration > Duration.zero ? duration : null;
    if (current.duration == nextDuration) return;
    await _player.setMediaSession(current.copyWith(duration: nextDuration));
  }

  /// Shows the picture [asset] in the system's media controls from now on.
  Future<void> showArtwork(String asset) async {
    if (asset == _artworkAsset) return;
    _artworkAsset = asset;
    _appIconArtwork = null;
    if (_publishedMetadata == null) return;
    await _ensureAppIconArtwork();
    // The session may have ended, or the picture changed again, meanwhile.
    if (asset != _artworkAsset || _player.state.settings.mediaSession == null) {
      return;
    }
    await _player.setMediaSession(_buildMediaSession());
  }

  Future<void> _ensureAppIconArtwork() async {
    if (_appIconArtwork != null) return;
    final asset = _artworkAsset;
    try {
      final data = await rootBundle.load(asset);
      if (asset != _artworkAsset) return await _ensureAppIconArtwork();
      _appIconArtwork = CoverArt(
        bytes: data.buffer.asUint8List(),
        mimeType: 'image/png',
      );
    } on Object catch (error) {
      developer.log(
        'Failed to load media session app icon: $error',
        name: 'tawaq.audio',
      );
    }
  }

  MediaSession _buildMediaSession() {
    final metadata = _publishedMetadata;
    final duration = _player.state.playback.duration;
    final artwork = _appIconArtwork == null
        ? MediaSessionArtwork.none
        : MediaSessionArtwork.custom(_appIconArtwork!);
    return MediaSession(
      title: metadata?.title,
      artist: metadata?.artist,
      album: metadata?.album,
      appName: metadata?.appName ?? kMediaSessionAppName,
      desktopEntry: kMediaSessionDesktopEntry,
      artwork: artwork,
      duration: duration > Duration.zero ? duration : null,
      actions: _mediaSessionActions,
      autoApplyPlaylistNavigation: false,
    );
  }

  /// Adhan/simple fallback when no [publishMediaSession] metadata is set.
  MediaSession _mediaSessionFor(AudioTrack track) {
    final duration = _player.state.playback.duration;
    return MediaSession(
      title: track.title,
      artist: track.subtitle ?? kMediaSessionAppName,
      appName: kMediaSessionAppName,
      desktopEntry: kMediaSessionDesktopEntry,
      duration: duration > Duration.zero ? duration : null,
      actions: _mediaSessionActions,
      autoApplyPlaylistNavigation: false,
    );
  }

  Future<void> _applyMediaSessionForTrack(AudioTrack track) async {
    if (_publishedMetadata != null) {
      await _ensureAppIconArtwork();
      await _player.setMediaSession(_buildMediaSession());
    } else {
      await _player.setMediaSession(_mediaSessionFor(track));
    }
  }

  /// Loads [tracks] as a playlist, optionally starting at [index], and
  /// starts playback. Replaces any current file or playlist.
  Future<void> openAll(
    List<AudioTrack> tracks, {
    int index = 0,
    String? owner,
  }) async {
    final effectiveOwner = owner ?? _leases.currentOwner ?? 'unknown';
    if (!_leases.hasValidLease(effectiveOwner)) {
      await acquire(owner: effectiveOwner);
    }
    final session = _beginSession();
    _cancelFade();
    _trackCompleted = false;
    await _clearWatchLater();
    await clearAbLoop();
    await resetPlaybackModes();
    if (session != _session) return;
    final activeTrack = tracks.elementAtOrNull(index);
    _activeTrack = activeTrack;
    _emit(PlaybackLoading(activeTrack ?? _fallbackTrack(tracks)));
    try {
      await _player.setVolume(_targetVolume);
      await _player.openAll(
        tracks.map(_mediaFromTrack).toList(),
        play: true,
        index: index,
      );
      if (session != _session) return;
      if (tracks.isNotEmpty) {
        await _applyMediaSessionForTrack(
          tracks[index.clamp(0, tracks.length - 1)],
        );
      }
      if (session != _session) return;
      _emitState();
    } on Object catch (error) {
      if (session != _session) return;
      _activeTrack = null;
      _trackCompleted = false;
      _cancelFade();
      _emit(PlaybackError(track: null, message: error.toString()));
    }
  }

  Future<void> play(
    AudioTrack track, {
    Duration fadeIn = kAudioDefaultFadeIn,
    String? owner,
    bool force = false,
  }) async {
    final effectiveOwner = owner ?? _leases.currentOwner ?? 'unknown';
    if (!_leases.hasValidLease(effectiveOwner)) {
      await acquire(owner: effectiveOwner, force: force);
    }
    final session = _beginSession();
    _cancelFade();
    _trackCompleted = false;
    await _clearWatchLater();
    await clearAbLoop();
    await resetPlaybackModes();
    if (session != _session) return;
    _activeTrack = track;
    _emit(PlaybackLoading(track));
    try {
      await _player.setVolume(fadeIn > Duration.zero ? 0 : _targetVolume);
      await _player.open(Media(track.uri), play: false);
      if (session != _session) return;
      await _applyMediaSessionForTrack(track);
      if (session != _session) return;
      if (fadeIn > Duration.zero) {
        unawaited(_fadeVolume(from: 0, duration: fadeIn));
      }
      await _player.play();
      if (session != _session) return;
      _emitState();
    } on Object catch (error) {
      if (session != _session) return;
      _activeTrack = null;
      _trackCompleted = false;
      _cancelFade();
      _emit(PlaybackError(track: track, message: error.toString()));
    }
  }

  /// Identifies the open that owns the engine. Every new open, stop, release
  /// or failure starts a new one.
  int _session = 0;
  Completer<bool>? _seekLanding;
  Timer? _seekLandingTimer;

  /// Makes an open or seek still in flight give up at once. After each wait it
  /// compares its session, so it cannot play over whatever replaced it.
  int _beginSession() {
    _settleSeekLanding(false);
    return ++_session;
  }

  /// Arms a wait for mpv's next seek landing, which also marks a loaded file.
  ///
  /// Completes with false as soon as a newer seek or session replaces it.
  Future<bool> _armSeekLanding() {
    _settleSeekLanding(false);
    final landing = _seekLanding = Completer<bool>();
    // The caller awaits it only after its own mpv command returns.
    landing.future.ignore();
    _seekLandingTimer = Timer(_seekLandingTimeout, () {
      if (!landing.isCompleted) {
        landing.completeError(
          TimeoutException('No seek landing', _seekLandingTimeout),
        );
      }
    });
    return landing.future;
  }

  // ignore: avoid_positional_boolean_parameters
  void _settleSeekLanding(bool landed) {
    _seekLandingTimer?.cancel();
    _seekLandingTimer = null;
    final landing = _seekLanding;
    _seekLanding = null;
    if (landing != null && !landing.isCompleted) landing.complete(landed);
  }

  Future<void> _clearWatchLater() async {
    try {
      await _player.deleteResumeConfig();
      developer.log('deleteResumeConfig', name: kRecitationSeekLogName);
    } on Object catch (error) {
      developer.log(
        'deleteResumeConfig failed (continuing): $error',
        name: kRecitationSeekLogName,
      );
    }
  }

  /// Opens media without auto-play then seeks to [start] and begins playback.
  ///
  /// Waits for mpv's post-load [PlayerStream.seekCompleted] before issuing
  /// [Player.seek], then waits for the seek landing before calling [play].
  /// Returns without playing when another open, [stop] or [release] replaces it.
  ///
  /// With [startPaused] the track is ready at [start] but makes no sound.
  Future<void> openAndSeekTo(
    AudioTrack track, {
    Duration? start,
    Duration fadeIn = kAudioDefaultFadeIn,
    bool startPaused = false,
    String? owner,
  }) async {
    final effectiveOwner = owner ?? _leases.currentOwner ?? 'unknown';
    if (!_leases.hasValidLease(effectiveOwner)) {
      await acquire(owner: effectiveOwner);
    }
    final session = _beginSession();
    _cancelFade();
    _trackCompleted = false;
    await _clearWatchLater();
    await clearAbLoop();
    await resetPlaybackModes();
    if (session != _session) return;
    _activeTrack = track;
    _emit(PlaybackLoading(track));
    try {
      developer.log(
        'openAndSeekTo start uri=${track.uri} '
        'startMs=${start?.inMilliseconds ?? 0} session=$session',
        name: kRecitationSeekLogName,
      );
      await _player.setVolume(fadeIn > Duration.zero ? 0 : _targetVolume);
      if (session != _session) return;
      final loadReady = _armSeekLanding();
      await _player.open(Media(track.uri), play: false);
      if (session != _session) return;
      await _applyMediaSessionForTrack(track);
      await loadReady;
      if (session != _session) return;
      developer.log(
        'openAndSeekTo loadReady session=$session',
        name: kRecitationSeekLogName,
      );

      if (start != null && start > Duration.zero) {
        developer.log(
          'openAndSeekTo start seek targetMs=${start.inMilliseconds} '
          'session=$session',
          name: kRecitationSeekLogName,
        );
        final seekLanding = _armSeekLanding();
        await _player.seek(start);
        await seekLanding;
        if (session != _session) return;
        developer.log(
          'openAndSeekTo seekCompleted session=$session',
          name: kRecitationSeekLogName,
        );
      }
      if (startPaused) {
        await _player.setVolume(_targetVolume);
      } else {
        if (fadeIn > Duration.zero) {
          unawaited(_fadeVolume(from: 0, duration: fadeIn));
        }
        await _player.play();
      }
      if (session != _session) return;
      developer.log(
        'openAndSeekTo done paused=$startPaused',
        name: kRecitationSeekLogName,
      );
      _emitState();
    } on Object catch (error) {
      if (session != _session) return;
      developer.log(
        'openAndSeekTo failed session=$session: $error',
        name: kRecitationSeekLogName,
      );
      _activeTrack = null;
      _trackCompleted = false;
      _cancelFade();
      _emit(PlaybackError(track: track, message: error.toString()));
    }
  }

  /// Seeks to [position] in the currently loaded track.
  ///
  /// Returns `false` when nothing is loaded, another owner holds the lease, or a
  /// newer seek, open or stop replaces this one.
  /// Re-acquires an idle lease when a track is still loaded (e.g. after the
  /// unattended watchdog released ownership during continuous play).
  /// Prefer this over [PlayerApi.seek] so callers avoid mpv errors during file
  /// reloads (e.g. reciter switches).
  Future<bool> seek(Duration position, {String? owner}) async {
    if (_activeTrack == null) {
      developer.log('seek reject reason=noTrack', name: kRecitationSeekLogName);
      return false;
    }

    final effectiveOwner = owner ?? _leases.currentOwner;
    if (effectiveOwner == null) {
      developer.log('seek reject reason=noOwner', name: kRecitationSeekLogName);
      return false;
    }

    if (!_leases.hasValidLease(effectiveOwner)) {
      final holder = _leases.currentOwner;
      if (holder != null && holder != effectiveOwner) {
        developer.log(
          'seek reject reason=leaseHeldBy other=$holder requested=$effectiveOwner',
          name: kRecitationSeekLogName,
        );
        return false;
      }
      developer.log(
        'seek reacquire owner=$effectiveOwner',
        name: kRecitationSeekLogName,
      );
      await acquire(owner: effectiveOwner);
    }

    developer.log(
      'seek begin targetMs=${position.inMilliseconds} session=$_session',
      name: kRecitationSeekLogName,
    );
    // A finished range paused before the end of its file, so mpv never reports
    // leaving that end. A landing at the real end marks it completed again.
    _trackCompleted = false;
    try {
      final seekLanding = _armSeekLanding();
      await _player.seek(position, exact: true);
      if (!await seekLanding) return false;
      developer.log(
        'seekCompleted landed targetMs=${position.inMilliseconds}',
        name: kRecitationSeekLogName,
      );
      _emitState();
      return true;
    } on Object catch (error) {
      developer.log(
        'seek failed/timeout targetMs=${position.inMilliseconds}: $error',
        name: kRecitationSeekLogName,
      );
      return false;
    }
  }

  /// Pauses playback when [owner] holds the lease (or [force] is true).
  ///
  /// Returns `false` when [owner] is omitted/wrong and [force] is false.
  Future<bool> pause({String? owner, bool force = false}) async {
    if (!_mayControlTransport(owner: owner, force: force)) return false;
    await _engine?.pause();
    _emitState();
    return true;
  }

  /// Resumes playback when [owner] holds the lease (or [force] is true).
  ///
  /// Returns `false` when [owner] is omitted/wrong and [force] is false.
  Future<bool> resume({String? owner, bool force = false}) async {
    if (!_mayControlTransport(owner: owner, force: force)) return false;
    await _engine?.play();
    _trackCompleted = false;
    _emitState();
    return true;
  }

  /// True when [owner]/[force] may drive pause/resume/stop transport.
  ///
  /// Fail closed: an omitted [owner] never impersonates the current holder.
  /// Only [force] or a matching lease owner may control transport.
  bool _mayControlTransport({String? owner, bool force = false}) {
    if (force) return true;
    if (owner == null) return false;
    return _leases.hasValidLease(owner);
  }

  Future<void> stop({
    Duration fadeOut = Duration.zero,
    String? owner,
    bool force = false,
  }) async {
    if (!_mayControlTransport(owner: owner, force: force)) {
      return; // ignore stop from non-owner
    }
    final session = _beginSession();
    _cancelFade();
    if (fadeOut > Duration.zero && _activeTrack != null) {
      await _fadeVolume(from: _actualVolume, to: 0, duration: fadeOut);
      // Whatever started during the fade owns the engine now.
      if (session != _session) return;
    }
    await _unloadEngine(releaseLease: true);
  }

  /// Current target output volume (0-100).
  double get volume => _targetVolume;

  /// Emits the target volume whenever it changes.
  Stream<double> get volumeStream => _volumeController.stream;

  Future<void> setVolume(double volume) async {
    _targetVolume = volume.clamp(0, 100).toDouble();
    _volumeController.add(_targetVolume);
    // While a ramp is in flight it owns the volume; it will land on the new
    // target on completion.
    if (_activeFade == null) {
      _actualVolume = _targetVolume;
      await _engine?.setVolume(_targetVolume);
    }
  }

  /// Ramps the player volume from [from] to [to] over [duration].
  ///
  /// Without [to] it lands on the volume the user has set by then, which can
  /// change during the ramp.
  ///
  /// Cancel always settles the returned Future (via [_cancelFade]) so callers
  /// that `await` a fade never hang when a superseding play/stop/error cancels.
  Future<void> _fadeVolume({
    required double from,
    required Duration duration,
    double? to,
  }) async {
    _cancelFade();
    final start = from.clamp(0, 100).toDouble();
    double end() => (to ?? _targetVolume).clamp(0, 100).toDouble();
    _actualVolume = start;
    await _player.setVolume(start);
    if (duration <= Duration.zero || start == end()) {
      _actualVolume = end();
      await _player.setVolume(_actualVolume);
      return;
    }
    final steps = (duration.inMilliseconds / _fadeStep.inMilliseconds).ceil();
    final done = Completer<void>();
    var i = 0;
    final timer = Timer.periodic(_fadeStep, (timer) {
      i++;
      final value = i >= steps ? end() : start + (end() - start) * i / steps;
      _actualVolume = value.clamp(0, 100).toDouble();
      unawaited(_player.setVolume(_actualVolume));
      if (i >= steps) {
        timer.cancel();
        final active = _activeFade;
        _activeFade = null;
        if (active != null && !active.done.isCompleted) {
          active.done.complete();
        }
      }
    });
    _activeFade = _ActiveFade(timer: timer, done: done);
    await done.future;
  }

  /// Cancels any in-flight fade and always settles its Completer.
  void _cancelFade() {
    final active = _activeFade;
    if (active == null) return;
    _activeFade = null;
    active.timer.cancel();
    if (!active.done.isCompleted) {
      active.done.complete();
    }
  }

  // ---- A-B loop & native loop -----------------------------------------------

  /// Clears mpv A-B loop markers so a new track (e.g. adhan) does not inherit
  /// recitation per-ayah loop state.
  Future<void> clearAbLoop() async {
    if (_engine == null) return;
    await setAbLoopA(null);
    await setAbLoopB(null);
    await setAbLoopCount(null);
  }

  /// Sets the A marker for an A-B loop. Pass `null` to clear.
  Future<void> setAbLoopA(Duration? a) => _player.setAbLoopA(a);

  /// Sets the B marker for an A-B loop. Pass `null` to clear.
  Future<void> setAbLoopB(Duration? b) => _player.setAbLoopB(b);

  /// Sets the number of A-B loop repetitions. Pass `null` for infinite.
  Future<void> setAbLoopCount(int? count) => _player.setAbLoopCount(count);

  /// Remaining A-B loop iterations (null when no loop or infinite).
  Stream<int?> get remainingAbLoopsStream =>
      _whenStarted((stream) => stream.remainingAbLoops);

  /// Enables or disables prefetching the next playlist entry during
  /// playback.
  // ignore: avoid_positional_boolean_parameters
  Future<void> setPrefetchPlaylist(bool enabled) =>
      _player.setPrefetchPlaylist(enabled);

  /// Sets the gapless-playback policy across playlist boundaries.
  Future<void> setGapless(Gapless gapless) => _player.setGapless(gapless);

  AudioTrack _fallbackTrack(List<AudioTrack> tracks) {
    return tracks.isNotEmpty
        ? tracks.first
        : AudioTrack.network(
            id: 'fallback',
            title: 'Fallback',
            url: 'asset:///fallback.mp3',
          );
  }

  /// Releases the lease for [owner] if it currently holds it.
  ///
  /// Clears published media-session metadata so a subsequent owner (e.g. adhan)
  /// does not inherit surah/reciter identity from a prior recitation session.
  /// Idempotent: safe to call when the lease is idle or held by another
  /// owner.
  Future<void> release({required String owner}) async {
    if (!_leases.hasValidLease(owner)) return;
    _beginSession();
    _publishedMetadata = null;
    _stopLeaseKeepAliveTimer();
    await _engine?.setMediaSession(null);
    _leases.releaseCurrent();
    _leaseOwnerController.add(null);
  }

  /// Releases native handles. Called on app shutdown. Idempotent.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _beginSession();
    _cancelFade();
    _stopLeaseKeepAliveTimer();
    await _leases.dispose();
    await _volumeController.close();
    await _leaseOwnerController.close();
    await _completionController.close();
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    await _stateController.close();
    await _engine?.dispose();
  }

  // ---- Lease API ------------------------------------------------------------

  /// Acquires exclusive ownership of the audio engine.
  ///
  /// Returns a lease token that must be released when done. If another owner
  /// holds the lease, the call waits until it is released or the watchdog
  /// forces a release. Pass [force] to steal immediately: the prior session is
  /// stopped (no fade) then ownership transfers — callers need not race a
  /// separate suspend ritual for correctness.
  Future<AudioLease> acquire({
    required String owner,
    bool force = false,
  }) async {
    if (force) {
      final holder = _leases.currentOwner;
      if (holder != null && holder != owner) {
        await _unloadEngine(releaseLease: true);
      }
    }
    final lease = await _leases.acquire(owner: owner, force: force);
    _leaseOwnerController.add(owner);
    return lease;
  }

  /// Unloads the loaded track and optionally releases the lease.
  Future<void> _unloadEngine({required bool releaseLease}) async {
    _beginSession();
    _cancelFade();
    _activeTrack = null;
    _trackCompleted = false;
    _publishedMetadata = null;
    _stopLeaseKeepAliveTimer();
    await _emptyEngine();
    _emit(const PlaybackIdle());
    if (releaseLease) {
      _leases.releaseCurrent();
      _leaseOwnerController.add(null);
    }
  }

  Future<void> _emptyEngine() async {
    _actualVolume = _targetVolume;
    if (_engine == null) return;
    await _clearWatchLater();
    await clearAbLoop();
    await resetPlaybackModes();
    await _player.stop();
    await _player.setMediaSession(null);
    _actualVolume = _targetVolume;
    await _player.setVolume(_targetVolume);
  }

  /// A failed track is reported here and retried by its owner, so the player
  /// must not bring it back by itself. Switching its recovery off adds an
  /// FFmpeg option that retries every read first, which hides a lost
  /// connection for almost a minute, so that option is taken out again.
  Future<void> _reportNetworkErrorsAtOnce() async {
    await _player.setNetworkRecovery(NetworkRecovery.off);
    await _player.sendRawCommand([
      'change-list',
      'stream-lavf-o',
      'remove',
      'reconnect_on_network_error',
    ]);
  }

  /// Watchdog path: clear engine state after the registry already released.
  Future<void> _clearEngineAfterWatchdog() async {
    _beginSession();
    _cancelFade();
    _activeTrack = null;
    _trackCompleted = false;
    _publishedMetadata = null;
    _stopLeaseKeepAliveTimer();
    try {
      await _emptyEngine();
    } on Object catch (error) {
      developer.log(
        'Watchdog engine clear failed: $error',
        name: 'tawaq.audio',
      );
    }
    _emit(const PlaybackIdle());
  }
}

/// In-flight volume ramp. Cancel must always complete [done].
final class _ActiveFade {
  new({required this.timer, required this.done});

  final Timer timer;
  final Completer<void> done;
}

/// Interval between volume steps while fading.
const _fadeStep = Duration(milliseconds: 40);
