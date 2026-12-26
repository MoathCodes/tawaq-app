import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/experimental/persist.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/app/desktop/desktop_shutdown.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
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
    Future<void> Function() save = () async => throw StateError('disk full');
    late final ProviderContainer container;
    AppExitResponse? answerAfterDestroy;
    Future<void> sendWindowEvent(String name) =>
        messenger.handlePlatformMessage(
          'window_manager',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('onEvent', {'eventName': name}),
          ),
          (_) {},
        );

    const window = MethodChannel('window_manager');
    const tray = MethodChannel('desktop_tray');
    messenger
      ..setMockMethodCallHandler(tray, (_) async => true)
      ..setMockMethodCallHandler(window, (call) async {
        windowCalls.add(call.method);
        if (call.method == 'destroy') {
          await sendWindowEvent('hide');
          // window_manager reports this close to the app's close handler.
          await container.read(desktopWindowControllerProvider).requestClose();
          // macOS asks again when Tawaq itself ends the app.
          answerAfterDestroy = await container
              .read(desktopWindowControllerProvider)
              .answerExitRequest();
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
        settingsStorageProvider.overrideWith((ref) async => Storage.inMemory()),
        quranNotesStoreProvider.overrideWith(
          () => _Notes(() async {
            flushes++;
            await save();
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(desktopWindowControllerProvider);
    await container.read(nativeWindowStateProvider.future);
    windowCalls.clear();
    await sendWindowEvent('blur');
    await pumpEventQueue();
    expect(windowCalls, contains('isMaximized'));

    // The save fails, so Tawaq stays open and says so.
    expect(await controller.answerExitRequest(), AppExitResponse.cancel);
    await pumpEventQueue();
    expect(container.read(desktopQuitFailureProvider), isTrue);
    expect(windowCalls, contains('show'));
    expect(windowCalls, isNot(contains('destroy')));
    expect(audio.disposed, 0);

    // Cmd+Q twice during a slow save shares one shutdown and never skips it.
    final saving = Completer<void>();
    save = () => saving.future;
    expect(await controller.answerExitRequest(), AppExitResponse.cancel);
    expect(await controller.answerExitRequest(), AppExitResponse.cancel);
    expect(flushes, 2);
    expect(windowCalls, isNot(contains('destroy')));

    saving.complete();
    await controller.quit();
    await pumpEventQueue();
    await controller.requestClose();
    await controller.quit();
    // Closing sends window events. On Linux, any call to a destroyed window
    // crashes the app.
    expect(windowCalls.last, 'destroy');
    expect(windowCalls.where((call) => call == 'destroy'), hasLength(1));
    expect(answerAfterDestroy, AppExitResponse.exit);
    expect(flushes, 2);
    expect(audio.disposed, 1);
  });
}
