import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mpv_audio_kit/mpv_audio_kit.dart' hide PlaybackState;
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/quran/data/repository/recitation_repository.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

import '../../core/audio/fake_audio_player.dart';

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

Reciter _reciter(int id) => Reciter(
  id: id,
  name: 'Reciter $id',
  moshaf: [
    Moshaf(
      id: id,
      name: 'Hafs',
      server: 'https://example.com/$id/',
      surahList: const [1, 2],
      surahTotal: 2,
      timingReadId: id,
    ),
  ],
);

final _first = _reciter(1);
final _second = _reciter(2);
final _third = _reciter(3);

/// The new reciter's ayah times can take a while to arrive. Nothing the
/// listener does in the meantime may be undone when they do.
void main() {
  setUpAll(() {
    registerAudioServiceFallbacks();
    registerFallbackValue(_first);
    registerFallbackValue(_first.moshaf.single);
  });

  late FakeAudioStreamHandles handles;
  late RecitationController recitation;
  late List<String> opened;
  late Map<int, Completer<SurahTiming?>> timing;

  SurahTiming times(int readId) => SurahTiming(
    surah: 1,
    readId: readId,
    ayat: const [
      AyahTiming(ayah: 1, startMs: 0, endMs: 4000),
      AyahTiming(ayah: 2, startMs: 4500, endMs: 9000),
    ],
  );

  setUp(() async {
    handles = buildFakeAudioPlayer();
    opened = [];
    when(() => handles.player.open(any(), play: any(named: 'play'))).thenAnswer(
      (call) async => opened.add((call.positionalArguments.first as Media).uri),
    );
    final service = TawaqAudioService(player: handles.player);

    timing = {2: Completer(), 3: Completer()};
    final repository = _MockRepository();
    when(() => repository.timing(any(), any())).thenAnswer((call) async {
      final readId = call.positionalArguments[1] as int;
      if (call.positionalArguments.first != 1) return null;
      return timing[readId]?.future ?? times(readId);
    });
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
    ).thenAnswer((call) async {
      final moshaf = call.namedArguments[#moshaf] as Moshaf;
      final surah = call.namedArguments[#surah] as int;
      return (uri: '${moshaf.server}$surah.mp3', progress: null);
    });

    final mushaf = _MockMushaf();
    when(mushaf.ensureReady).thenAnswer((_) async {});

    final container = ProviderContainer(
      overrides: [
        tawaqAudioServiceProvider.overrideWithValue(service),
        recitationRepositoryProvider.overrideWithValue(repository),
        recitationSettingsProvider.overrideWith(_Settings.new),
        settingsStorageProvider.overrideWith(
          (ref) async => Storage<String, String>.inMemory(),
        ),
        localeProvider.overrideWith(_English.new),
        quranMushafControllerProvider.overrideWithValue(mushaf),
        selectedRecitationProvider.overrideWith((ref) async => null),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await handles.dispose();
      await service.dispose();
    });
    await container.read(localeProvider.future);
    recitation = container.read(recitationControllerProvider.notifier);
    await pumpEventQueue();

    await recitation.playSurah(
      reciter: _first,
      moshaf: _first.moshaf.single,
      surah: 1,
    );
    await pumpEventQueue();
    handles.seekCompleted.add(null);
    await pumpEventQueue();
    expect(opened, ['https://example.com/1/1.mp3']);
    final skipped = recitation.skipAyahNext();
    await pumpEventQueue();
    handles.position.add(const Duration(milliseconds: 4500));
    handles.seekCompleted.add(null);
    await skipped;
    expect(recitation.state.currentAyah, 2);
    opened.clear();
  });

  Future<bool?> switchTo(Reciter reciter) =>
      recitation.switchReciter(reciter, reciter.moshaf.single);

  Future<void> settle() async {
    await pumpEventQueue();
    handles.seekCompleted.add(null);
    await pumpEventQueue();
  }

  test('continues the surah with the new reciter', () async {
    final switched = switchTo(_second);
    await pumpEventQueue();
    timing[2]!.complete(times(2));
    await switched;
    await settle();

    expect(opened, ['https://example.com/2/1.mp3']);
    expect(recitation.state.reciter, _second);
  });

  test('stays on the next surah, with the new reciter', () async {
    final switched = switchTo(_second);
    await pumpEventQueue();
    await recitation.skipSurahNext();
    await settle();
    timing[2]!.complete(times(2));
    await switched;
    await settle();

    expect(recitation.state.surah, 2);
    expect(recitation.state.reciter, _second);
    expect(opened, ['https://example.com/2/2.mp3']);
  });

  test('stays stopped', () async {
    final switched = switchTo(_second);
    await pumpEventQueue();
    await recitation.stop();
    await pumpEventQueue();
    timing[2]!.complete(times(2));
    await switched;
    await settle();

    expect(opened, isEmpty);
    expect(recitation.state.userStopped, isTrue);
  });

  test('uses the reciter picked last', () async {
    final second = switchTo(_second);
    await pumpEventQueue();
    final third = switchTo(_third);
    await pumpEventQueue();
    timing[3]!.complete(times(3));
    await third;
    timing[2]!.complete(times(2));
    await second;
    await settle();

    expect(recitation.state.reciter, _third);
    expect(opened, ['https://example.com/3/1.mp3']);
  });
}
