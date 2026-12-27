import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mpv_audio_kit/mpv_audio_kit.dart' hide PlaybackState;
import 'package:mpv_audio_kit/mpv_audio_kit.dart' as mpv show PlaybackState;
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/alerts/sound_alert_channel.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/quran/data/repository/recitation_repository.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

import '../core/audio/fake_audio_player.dart';

class _MockMushaf extends Mock implements MushafReaderController {}

class _MockRepository extends Mock implements RecitationRepository {}

class _Settings extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async =>
      const RecitationSettings(autoSaveRecitations: false);
}

class _English extends LocaleNotifier {
  @override
  Future<String> build() async => 'en';
}

const _surahUrl = 'https://example.com/001.mp3';
const _moshaf = Moshaf(
  id: 1,
  name: 'Hafs',
  server: 'https://example.com/',
  surahList: [1],
  surahTotal: 1,
  timingReadId: 1,
);
const _reciter = Reciter(id: 1, name: 'Reciter', moshaf: [_moshaf]);

final _adhan = PrayerAlertEvent(
  kind: PrayerAlertKind.adhan,
  prayer: Prayer.fajr,
  scheduledTime: DateTime(2026, 1, 1, 5),
  playSound: true,
  showInApp: false,
  showOsNotification: false,
  volume: 80,
  soundAssetPath: 'assets/audio/adhan/default.mp3',
);

/// The adhan has to be heard whatever the recitation is waiting for.
void main() {
  setUpAll(() {
    registerAudioServiceFallbacks();
    registerFallbackValue(_reciter);
    registerFallbackValue(_moshaf);
  });

  late FakeAudioStreamHandles handles;
  late TawaqAudioService service;
  late _MockRepository repository;
  late RecitationController recitation;
  late PrayerAlertCoordinator alerts;
  late List<String> opened;
  late Completer<SurahTiming?> timing;
  late Storage<String, String> storage;

  setUp(() async {
    storage = Storage<String, String>.inMemory();
    handles = buildFakeAudioPlayer();
    opened = [];
    when(() => handles.player.open(any(), play: any(named: 'play'))).thenAnswer(
      (call) async => opened.add((call.positionalArguments.first as Media).uri),
    );
    service = TawaqAudioService(player: handles.player);

    timing = Completer();
    repository = _MockRepository();
    when(() => repository.timing(any(), any()))
        .thenAnswer((_) => timing.future);
    when(
      () => repository.resolveSurahUri(
        reciter: any(named: 'reciter'),
        moshaf: any(named: 'moshaf'),
        surah: any(named: 'surah'),
        surahName: any(named: 'surahName'),
        persist: any(named: 'persist'),
        cancellationToken: any(named: 'cancellationToken'),
        onProgress: any(named: 'onProgress'),
      ),
    ).thenAnswer((_) async => (uri: _surahUrl, progress: null));

    final mushaf = _MockMushaf();
    when(mushaf.ensureReady).thenAnswer((_) async {});

    final container = ProviderContainer(
      overrides: [
        tawaqAudioServiceProvider.overrideWithValue(service),
        recitationRepositoryProvider.overrideWithValue(repository),
        recitationSettingsProvider.overrideWith(_Settings.new),
        settingsStorageProvider.overrideWith((ref) async => storage),
        localeProvider.overrideWith(_English.new),
        quranMushafControllerProvider.overrideWithValue(mushaf),
        selectedRecitationProvider.overrideWith((ref) async => null),
      ],
    );
    await container.read(localeProvider.future);
    recitation = container.read(recitationControllerProvider.notifier);
    alerts = PrayerAlertCoordinator(
      channels: [
        SoundAlertChannel(
          adhanPlayer: container.read(adhanAudioControllerProvider.notifier),
          onCaptureRecitationVolume: () async => service.volume,
          onSuspend: recitation.suspendForAlert,
          onRestoreRecitationVolume: service.setVolume,
          onResume: recitation.resumeAfterAlert,
        ),
      ],
      playbackStream: service.stateStream,
      currentPlayback: () => service.state,
      soundSafetyCap: const Duration(minutes: 8),
    );
    addTearDown(() async {
      await alerts.dispose();
      container.dispose();
      await handles.dispose();
      await service.dispose();
    });
    await pumpEventQueue();
  });

  Future<void> expectAdhanPlaysAndCloses() async {
    await alerts.dispatch(_adhan).timeout(const Duration(seconds: 2));
    expect(opened.last, contains('adhan/default.mp3'));
    verify(handles.player.play).called(1);

    // Anything the recitation was waiting for arrives during the adhan.
    timing.complete(null);
    handles.seekCompleted.add(null);
    await pumpEventQueue();
    expect(opened.last, contains('adhan/default.mp3'));
    verifyNever(handles.player.play);

    await alerts.dismiss().timeout(const Duration(seconds: 2));
    expect(alerts.isActive, isFalse);

    // The recitation the adhan interrupted is loaded again and plays.
    await pumpEventQueue();
    expect(opened.last, _surahUrl);
    handles.seekCompleted.add(null);
    await pumpEventQueue();
    verify(handles.player.play).called(1);
  }

  test('while the recitation timing request never answers', () async {
    await recitation.playSurah(reciter: _reciter, moshaf: _moshaf, surah: 1);
    await pumpEventQueue();
    verify(() => repository.timing(1, 1)).called(1);
    expect(opened, isEmpty);

    await expectAdhanPlaysAndCloses();
  });

  test('the resumed surah does not wait for older requests', () async {
    // Every surah's timing request hangs on its own.
    final requests = <int>[];
    when(() => repository.timing(any(), any())).thenAnswer((call) {
      requests.add(call.positionalArguments.first as int);
      return requests.length == 1 ? timing.future : Future.value();
    });
    const wide = Moshaf(
      id: 1,
      name: 'Hafs',
      server: 'https://example.com/',
      surahList: [1, 2, 3],
      surahTotal: 3,
      timingReadId: 1,
    );
    await recitation.playSurah(reciter: _reciter, moshaf: wide, surah: 1);
    await pumpEventQueue();
    await recitation.skipSurahNext();
    await recitation.skipSurahNext();

    await alerts.dispatch(_adhan).timeout(const Duration(seconds: 2));
    await alerts.dismiss().timeout(const Duration(seconds: 2));
    await pumpEventQueue();
    expect(requests, [1, 3]);
    expect(opened.last, _surahUrl);
    expect(recitation.state.surah, 3);
  });

  test('while the recitation audio never finishes loading', () async {
    timing.complete(null);
    await recitation.playSurah(reciter: _reciter, moshaf: _moshaf, surah: 1);
    await pumpEventQueue();
    expect(opened, [_surahUrl]);
    expect(service.state, isA<PlaybackLoading>());
    timing = Completer();

    await expectAdhanPlaysAndCloses();
  });

  test('quitting during playback saves the position', () async {
    timing.complete(null);
    await recitation.playSurah(reciter: _reciter, moshaf: _moshaf, surah: 1);
    await pumpEventQueue();
    handles.seekCompleted.add(null);
    setFakePlayerState(
      handles.player,
      const PlayerState(
        playback: mpv.PlaybackState(
          playWhenReady: true,
          position: Duration(seconds: 42),
          duration: Duration(minutes: 1),
        ),
      ),
    );
    handles.playWhenReady.add(true);
    handles.position.add(const Duration(seconds: 42));
    await pumpEventQueue();

    await recitation.flushPlaybackCheckpoint();
    final saved = await storage.read('RecitationSettingsNotifier');
    expect(saved?.data, contains('42000'));
  });
}
