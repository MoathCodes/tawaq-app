import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/desktop_tray_service.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:window_manager/window_manager.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

Future<bool>? _teardown;

/// A failed reflection flush keeps the window open and offers a real retry.
final desktopQuitFailureProvider = NotifierProvider<DesktopQuitFailure, bool>(
  DesktopQuitFailure.new,
);

class DesktopQuitFailure extends Notifier<bool> {
  @override
  bool build() => false;
  void setFailed(bool value) => state = value;
}

/// Saves and stops everything, then destroys the native window (window close,
/// tray quit).
///
/// [tray] must be passed when called from [DesktopTrayService] itself —
/// reading [desktopTrayServiceProvider] through that provider's [Ref]
/// asserts ("A provider cannot depend on itself").
Future<void> shutdownDesktop(Ref ref, {DesktopTrayService? tray}) async {
  if (!isDesktopPlatform) return;
  if (await prepareDesktopQuit(ref, tray: tray)) await windowManager.destroy();
}

/// Ordered teardown before the app ends. Flushes reflections and the recitation
/// position, force-shuts down prayer alerts, disposes audio and the tray icon.
///
/// Runs once: concurrent callers share it, and so does the exit request macOS
/// sends back for the destroyed window. False means that a reflection could not
/// be saved, so the app must stay open.
Future<bool> prepareDesktopQuit(Ref ref, {DesktopTrayService? tray}) async {
  final teardown = _teardown ??= _runTeardown(ref, tray: tray);
  var ready = false;
  try {
    return ready = await teardown;
  } finally {
    if (!ready && identical(_teardown, teardown)) _teardown = null;
  }
}

Future<bool> _runTeardown(Ref ref, {DesktopTrayService? tray}) async {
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
    return false;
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
  return true;
}
