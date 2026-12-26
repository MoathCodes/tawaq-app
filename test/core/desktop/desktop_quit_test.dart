import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/app/desktop/desktop_shutdown.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';

class _Notes extends QuranNotesStore {
  _Notes(this.onFlush);
  final Future<void> Function() onFlush;

  @override
  Future<QuranNotesState> build() async => QuranNotesState(const {});

  @override
  Future<void> flush() => onFlush();
}

class _Audio extends Fake implements TawaqAudioService {
  var disposed = 0;

  @override
  Stream<PlaybackState> get stateStream => const Stream.empty();

  @override
  Future<void> stop({
    Duration fadeOut = Duration.zero,
    bool force = false,
    String? owner,
  }) async {}

  @override
  Future<void> dispose() async => disposed++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a quit from outside saves first, and waits when saving fails', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final windowCalls = <String>[];
    final audio = _Audio();
    var flushes = 0;
    var canSave = false;
    late final ProviderContainer container;
    AppExitResponse? answerAfterDestroy;

    const window = MethodChannel('window_manager');
    const tray = MethodChannel('desktop_tray');
    messenger
      ..setMockMethodCallHandler(tray, (_) async => true)
      ..setMockMethodCallHandler(window, (call) async {
        windowCalls.add(call.method);
        if (call.method == 'destroy') {
          // macOS asks again when Tawaq itself ends the app.
          answerAfterDestroy = await container
              .read(desktopWindowControllerProvider)
              .handleExitRequest();
        }
        return call.method.startsWith('is') ? false : null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(tray, null)
        ..setMockMethodCallHandler(window, null);
    });

    container = ProviderContainer(
      overrides: [
        tawaqAudioServiceProvider.overrideWithValue(audio),
        quranNotesStoreProvider.overrideWith(
          () => _Notes(() async {
            flushes++;
            if (!canSave) throw StateError('disk full');
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(desktopWindowControllerProvider);

    expect(await controller.handleExitRequest(), AppExitResponse.cancel);
    expect(container.read(desktopQuitFailureProvider), isTrue);
    expect(windowCalls, contains('show'));
    expect(audio.disposed, 0);

    canSave = true;
    await controller.quit();
    expect(windowCalls, contains('destroy'));
    expect(answerAfterDestroy, AppExitResponse.exit);
    expect(flushes, 2);
    expect(audio.disposed, 1);
  });
}
