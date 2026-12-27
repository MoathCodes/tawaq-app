import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/app/desktop/adhan_alert_controller.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/core/audio/audio_track.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_alert_channel.dart';

/// Records deliver/cancel calls. `cancel` is a no-op when idle, mirroring the
/// real channels.
class _FakeChannel implements PrayerAlertChannel {
  new(this.debugName, this.log);

  @override
  final String debugName;
  final List<String> log;

  bool _active = false;
  int delivered = 0;
  int cancelled = 0;

  bool get isActive => _active;

  @override
  Future<void> deliver(PrayerAlertEvent event) async {
    delivered++;
    _active = true;
    log.add('deliver:$debugName');
  }

  @override
  Future<void> cancel() async {
    if (!_active) return;
    _active = false;
    cancelled++;
    log.add('cancel:$debugName');
  }
}

/// Takes until [_faded] to stop, as the adhan sound does.
class _FadingChannel implements PrayerAlertChannel {
  new(this._faded);

  final Future<void> _faded;
  bool _active = false;

  @override
  String get debugName => 'sound';

  @override
  Future<void> deliver(PrayerAlertEvent event) async => _active = true;

  @override
  Future<void> cancel() async {
    if (_active) await _faded;
  }
}

/// Blocks [deliver] until [release] is called — for queue/dispose races.
class _BlockingChannel implements PrayerAlertChannel {
  new(this.debugName, this.log);

  @override
  final String debugName;
  final List<String> log;

  final _deliverGate = Completer<void>();
  int delivered = 0;
  int cancelled = 0;

  void release() {
    if (!_deliverGate.isCompleted) _deliverGate.complete();
  }

  @override
  Future<void> deliver(PrayerAlertEvent event) async {
    delivered++;
    log.add('deliver:$debugName');
    await _deliverGate.future;
  }

  @override
  Future<void> cancel() async {
    cancelled++;
    log.add('cancel:$debugName');
    release();
  }
}

final _track = AudioTrack.asset(
  id: 'x',
  title: 'x',
  assetPath: 'assets/audio/adhan/x.mp3',
);

PlaybackState get _playing => PlaybackPlaying(
  track: _track,
  position: Duration.zero,
  duration: const Duration(minutes: 2),
);

PrayerAlertEvent _event({
  required bool playSound,
  PrayerAlertKind kind = PrayerAlertKind.adhan,
  Prayer prayer = Prayer.fajr,
  bool showInApp = true,
}) {
  return PrayerAlertEvent(
    kind: kind,
    prayer: prayer,
    scheduledTime: DateTime(2026, 6, 9, 5, 30),
    playSound: playSound,
    showInApp: showInApp,
    showOsNotification: true,
    volume: 80,
    soundAssetPath: playSound ? 'assets/audio/adhan/x.mp3' : null,
  );
}

void main() {
  group('PrayerAlertCoordinator', () {
    late StreamController<PlaybackState> playback;
    late List<String> log;
    late _FakeChannel channel;
    late PrayerAlertCoordinator coordinator;

    setUp(() {
      playback = StreamController<PlaybackState>.broadcast();
      log = [];
      channel = _FakeChannel('a', log);
      coordinator = PrayerAlertCoordinator(
        channels: [channel],
        playbackStream: playback.stream,
        notifyOnlyTimeout: const Duration(milliseconds: 20),
        soundSafetyCap: const Duration(seconds: 5),
      );
    });

    tearDown(() async {
      await coordinator.dispose();
      await playback.close();
    });

    test('delivers, then cancels when playback completes', () async {
      await coordinator.dispatch(_event(playSound: true));
      expect(channel.delivered, 1);
      expect(channel.cancelled, 0);

      playback
        ..add(_playing)
        ..add(const PlaybackIdle());
      await pumpEventQueue();

      expect(channel.cancelled, 1);
    });

    test('cancels when playback reaches PlaybackCompleted', () async {
      await coordinator.dispatch(_event(playSound: true));
      expect(channel.delivered, 1);

      playback
        ..add(_playing)
        ..add(
          PlaybackCompleted(
            track: _track,
            position: const Duration(minutes: 2),
            duration: const Duration(minutes: 2),
          ),
        );
      await pumpEventQueue();

      expect(channel.cancelled, 1);
    });

    test('a failed sound leaves the card up like a silent alert', () async {
      final failing = PrayerAlertCoordinator(
        channels: [channel],
        playbackStream: playback.stream,
        notifyOnlyTimeout: const Duration(milliseconds: 500),
        soundSafetyCap: const Duration(minutes: 5),
      );
      addTearDown(failing.dispose);
      await failing.dispatch(_event(playSound: true));
      playback
        ..add(_playing)
        ..add(const PlaybackError(track: null, message: 'boom'))
        ..add(const PlaybackIdle());
      await pumpEventQueue();
      expect(channel.cancelled, 0);

      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(channel.cancelled, 1);
    });

    test('a sound that failed at once does not hold the card', () async {
      final failed = PrayerAlertCoordinator(
        channels: [channel],
        playbackStream: playback.stream,
        currentPlayback: () =>
            const PlaybackError(track: null, message: 'boom'),
        notifyOnlyTimeout: const Duration(milliseconds: 500),
        soundSafetyCap: const Duration(minutes: 5),
      );
      addTearDown(failed.dispose);
      await failed.dispatch(_event(playSound: true));
      expect(channel.cancelled, 0);

      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(channel.cancelled, 1);
    });

    test('ignores an idle emitted before playback started', () async {
      await coordinator.dispatch(_event(playSound: true));
      playback.add(const PlaybackIdle());
      await pumpEventQueue();

      expect(channel.cancelled, 0);
    });

    test('a new event preempts the in-flight alert', () async {
      await coordinator.dispatch(_event(playSound: true));
      expect(channel.delivered, 1);

      // A different prayer so this is a genuine preempt rather than the
      // adhan/iqamah overlap-skip (iqamah for the same prayer is skipped).
      await coordinator.dispatch(
        _event(
          playSound: true,
          kind: PrayerAlertKind.iqamah,
          prayer: Prayer.dhuhr,
        ),
      );

      expect(channel.delivered, 2);
      expect(channel.cancelled, 1);
      // The first alert is torn down before the second is shown.
      expect(log, ['deliver:a', 'cancel:a', 'deliver:a']);
    });

    test('notify-only alert auto-dismisses after the timeout', () async {
      await coordinator.dispatch(_event(playSound: false));
      expect(channel.delivered, 1);
      expect(channel.cancelled, 0);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      await pumpEventQueue();

      expect(channel.cancelled, 1);
    });

    test('dismiss tears the active alert down', () async {
      await coordinator.dispatch(_event(playSound: true));
      await coordinator.dismiss();
      await pumpEventQueue();

      expect(channel.cancelled, 1);
    });

    test('the card closes at once while the sound fades out', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final fade = Completer<void>();
      final session = container.read(prayerAlertSessionStateProvider.notifier);
      final alerts = PrayerAlertCoordinator(
        channels: [
          container.read(adhanAlertControllerProvider.notifier),
          _FadingChannel(fade.future),
        ],
        playbackStream: playback.stream,
        soundSafetyCap: const Duration(seconds: 5),
        onSessionChanged: (event) =>
            event == null ? session.clear() : session.start(event),
      );
      addTearDown(alerts.dispose);
      await alerts.dispatch(_event(playSound: true, showInApp: false));
      expect(container.read(prayerAlertSessionStateProvider), isNotNull);

      final dismissed = alerts.dismiss();
      await pumpEventQueue();
      expect(container.read(prayerAlertSessionStateProvider), isNull);
      expect(alerts.isActive, isTrue);

      fade.complete();
      await dismissed;
      expect(alerts.isActive, isFalse);
    });

    test('dispose mid-alert tears down active channels', () async {
      await coordinator.dispatch(_event(playSound: true));
      expect(channel.delivered, 1);
      expect(channel.isActive, isTrue);
      expect(channel.cancelled, 0);

      await coordinator.dispose();

      expect(channel.cancelled, 1);
      expect(channel.isActive, isFalse);
    });

    test(
      'dispose during queued dispatch does not deliver queued work',
      () async {
        final blocking = _BlockingChannel('block', log);
        final localCoordinator = PrayerAlertCoordinator(
          channels: [blocking],
          playbackStream: playback.stream,
          notifyOnlyTimeout: const Duration(milliseconds: 20),
          soundSafetyCap: const Duration(seconds: 5),
        );

        unawaited(localCoordinator.dispatch(_event(playSound: false)));
        await pumpEventQueue();
        expect(blocking.delivered, 1);

        unawaited(localCoordinator.dispatch(_event(playSound: false)));
        await localCoordinator.dispose();

        blocking.release();
        await pumpEventQueue();

        await Future<void>.delayed(const Duration(milliseconds: 40));
        await pumpEventQueue();

        expect(blocking.delivered, 1);
        expect(blocking.cancelled, greaterThanOrEqualTo(1));
      },
    );

    test('dispose does not re-arm finish timers', () async {
      await coordinator.dispatch(_event(playSound: false));
      expect(channel.delivered, 1);

      await coordinator.dispose();
      expect(channel.cancelled, 1);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      await pumpEventQueue();

      expect(channel.cancelled, 1);
    });

    test('enqueue after dispose is a no-op', () async {
      await coordinator.dispatch(_event(playSound: true));
      expect(channel.delivered, 1);

      await coordinator.dispose();

      await coordinator.dispatch(_event(playSound: true));
      await coordinator.dismiss();
      await pumpEventQueue();

      expect(channel.delivered, 1);
      expect(channel.cancelled, 1);
    });
  });
}
