import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/audio/audio_track.dart';

import 'fake_audio_player.dart';

final _adhan = AudioTrack.asset(
  id: 'adhan',
  title: 'Adhan',
  assetPath: 'assets/audio/adhan/default.mp3',
);

void main() {
  setUpAll(registerAudioServiceFallbacks);

  test('the sound engine starts with the first sound, not before', () async {
    final handles = buildFakeAudioPlayer();
    var starts = 0;
    final service = TawaqAudioService(
      startPlayer: () {
        starts++;
        return handles.player;
      },
    );
    addTearDown(() async {
      await service.dispose();
      await handles.dispose();
    });

    // What the app does at start and when it tidies up without having played.
    final positions = <Duration>[];
    final listening = service.positionStream.listen(positions.add);
    addTearDown(listening.cancel);
    await service.setVolume(40);
    expect(service.playWhenReady, isFalse);
    await service.stop(force: true);
    await service.pause(force: true);
    await service.release(owner: 'recitation');
    expect(starts, 0);

    await service.play(
      _adhan,
      fadeIn: Duration.zero,
      owner: 'adhan',
      force: true,
    );
    await service.play(
      _adhan,
      fadeIn: Duration.zero,
      owner: 'adhan',
      force: true,
    );
    expect(starts, 1);
    verify(() => handles.player.setVolume(40)).called(greaterThan(0));

    // A listener from before the start hears the engine that started later.
    handles.position.add(const Duration(seconds: 3));
    await pumpEventQueue();
    expect(positions, [const Duration(seconds: 3)]);
  });

  test('closing the app without a sound never starts the engine', () async {
    var starts = 0;
    final service = TawaqAudioService(
      startPlayer: () {
        starts++;
        return buildFakeAudioPlayer().player;
      },
    );
    await service.dispose();
    expect(starts, 0);
  });
}
