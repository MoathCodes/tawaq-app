import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/desktop_tray_service.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:window_manager/window_manager.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

Future<void>? _shutdownFuture;
var _readyToExit = false;

/// Whether Tawaq is quitting. It stays true once the window is gone.
bool get isDesktopShuttingDown => _shutdownFuture != null;

/// A failed reflection flush keeps the window open and offers a real retry.
final desktopQuitFailureProvider = NotifierProvider<DesktopQuitFailure, bool>(
  DesktopQuitFailure.new,
);

class DesktopQuitFailure extends Notifier<bool> {
  @override
  bool build() => false;
  void setFailed(bool value) => state = value;
}

/// Ordered teardown for desktop quit paths (window close, tray quit).
///
/// Single-flight: concurrent quit callers await the same teardown. Force-shuts
/// down prayer alerts, stops and disposes audio, removes the tray icon, then
/// destroys the native window.
///
/// [tray] must be passed when called from [DesktopTrayService] itself —
/// reading [desktopTrayServiceProvider] through that provider's [Ref]
/// asserts ("A provider cannot depend on itself").
Future<void> shutdownDesktop(Ref ref, {DesktopTrayService? tray}) {
  if (!isDesktopPlatform) return Future<void>.value();
  return _shutdownFuture ??= _runShutdownDesktop(ref, tray: tray).whenComplete(
    () {
      // Only a quit that failed to save may be asked for again.
      if (!_readyToExit) _shutdownFuture = null;
    },
  );
}

/// Answers the macOS request to quit, from Cmd+Q or from [shutdownDesktop]
/// destroying the window.
///
/// Flutter ends the app at once when a second request comes before the first
/// answer. So this never waits: it refuses, and the shutdown it starts asks
/// again when everything is saved.
AppExitResponse answerMacExitRequest(Ref ref) {
  if (_readyToExit) return AppExitResponse.exit;
  unawaited(shutdownDesktop(ref));
  return AppExitResponse.cancel;
}

Future<void> _runShutdownDesktop(Ref ref, {DesktopTrayService? tray}) async {
  ref.read(desktopQuitFailureProvider.notifier).setFailed(false);
  try {
    await ref.read(quranNotesStoreProvider.notifier).flush();
  } catch (error, stack) {
    ref
        .read(loggerProvider)
        .e(
          'Quit deferred: reflection write failed',
          error: error,
          stackTrace: stack,
        );
    ref.read(desktopQuitFailureProvider.notifier).setFailed(true);
    await windowManager.show();
    return;
  }
  final log = ref.read(loggerProvider);
  // A step that fails or hangs must not leave the app running without a window.
  Future<void> step(String name, Future<void> Function() run) async {
    try {
      await run().timeout(const Duration(seconds: 3));
    } on Object catch (error, stack) {
      log.w('Quit: $name failed', error: error, stackTrace: stack);
    }
  }

  if (ref.exists(recitationControllerProvider)) {
    await step(
      'recitation position',
      ref.read(recitationControllerProvider.notifier).flushPlaybackCheckpoint,
    );
  }
  await step(
    'alerts',
    () => ref.read(prayerAlertDispatcherProvider.notifier).forceShutdown(),
  );
  // Stop via the service (no lease owner) so recitation or adhan both halt,
  // then dispose so mpv / lease timers cannot linger past window destroy.
  final audio = ref.read(tawaqAudioServiceProvider);
  await step('audio stop', () => audio.stop(force: true));
  await step('audio dispose', audio.dispose);
  final DesktopTrayService trayService =
      tray ?? ref.read(desktopTrayServiceProvider);
  await step('tray', trayService.dispose);
  _readyToExit = true;
  ref.read(nativeWindowStateProvider.notifier).close();
  await windowManager.destroy();
}
