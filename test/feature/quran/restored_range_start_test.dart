import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/feature/quran/data/repository/recitation_repository.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

import '../../core/audio/fake_audio_player.dart';

class _Mushaf extends Mock implements MushafReaderController {}

class _Repository extends Mock implements RecitationRepository {}

/// "From ayah 2 on", as "Play from here" saves it. It was never paused, so no
/// position is saved.
class _Settings extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async => const RecitationSettings(
    autoSaveRecitations: false,
    lastSurah: 1,
    lastRangeFromSurah: 1,
    lastRangeFromAyah: 2,
  );
}

class _English extends LocaleNotifier {
  @override
  Future<String> build() async => 'en';
}

const _moshaf = Moshaf(
  id: 1,
  name: 'Hafs',
  server: 'https://example.com/',
  surahList: [1],
  surahTotal: 1,
  timingReadId: 1,
);
const _reciter = Reciter(id: 1, name: 'Reciter', moshaf: [_moshaf]);

void main() {
  setUpAll(() {
    registerAudioServiceFallbacks();
    registerFallbackValue(_reciter);
    registerFallbackValue(_moshaf);
  });

  test(
    'a range without an end starts at its first ayah after a restart',
    () async {
      final handles = buildFakeAudioPlayer();
      final service = TawaqAudioService(player: handles.player);
      final repository = _Repository();
      when(() => repository.timing(any(), any())).thenAnswer(
        (_) async => const SurahTiming(
          surah: 1,
          readId: 1,
          ayat: [
            AyahTiming(ayah: 1, startMs: 0, endMs: 5000),
            AyahTiming(ayah: 2, startMs: 5000, endMs: 12000),
          ],
        ),
      );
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
      ).thenAnswer(
        (_) async => (uri: 'https://example.com/1.mp3', progress: null),
      );
      final mushaf = _Mushaf();
      when(mushaf.ensureReady).thenAnswer((_) async {});
      final container = ProviderContainer(
        overrides: [
          tawaqAudioServiceProvider.overrideWithValue(service),
          recitationRepositoryProvider.overrideWithValue(repository),
          recitationSettingsProvider.overrideWith(_Settings.new),
          localeProvider.overrideWith(_English.new),
          quranMushafControllerProvider.overrideWithValue(mushaf),
          selectedRecitationProvider.overrideWith(
            (ref) async => (reciter: _reciter, moshaf: _moshaf),
          ),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await handles.dispose();
        await service.dispose();
      });
      await container.read(localeProvider.future);
      final recitation = container.read(recitationControllerProvider.notifier);
      await pumpEventQueue();

      await recitation.togglePlayPause();
      await pumpEventQueue();
      // The player says the file is open.
      handles.seekCompleted.add(null);
      await pumpEventQueue();

      verify(
        () => handles.player.seek(
          const Duration(seconds: 5),
          relative: any(named: 'relative'),
          exact: any(named: 'exact'),
        ),
      ).called(1);
    },
  );
}
