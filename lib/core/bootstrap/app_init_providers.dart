import 'dart:async';

import 'package:dorar_hadith_flutter/dorar_hadith_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mpv_audio_kit/mpv_audio_kit.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/database/unused_database_copies.dart';
import 'package:tawaq/core/desktop/launch_at_login_service.dart';
import 'package:tawaq/core/desktop/single_instance.dart';
import 'package:tawaq/core/desktop/window_snapshot.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';
import 'package:tawaq/core/storage/legacy_storage_import.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';
import 'package:window_manager/window_manager.dart';

part 'app_init_providers.g.dart';

/// Imports data from earlier versions, then prepares the reader before app Hive
/// hydration, with retryable ownership.
@Riverpod(keepAlive: true)
Future<void> mushafInit(Ref ref) async {
  final storagePaths = await AppStoragePaths.resolve();
  try {
    await importLegacyStorage(storagePaths);
  } on Object catch (error, stack) {
    await initFileLogging();
    logger.e(
      'Could not import data from an earlier version',
      error: error,
      stackTrace: stack,
    );
    rethrow;
  }
  await initFileLogging();
  await MushafReaderLibrary.ensureInitialized(
    storageDirectory: storagePaths.quran,
  );
}

/// Repairs user data before anything reads it. The app layer supplies the work.
final storageRecoveryProvider = Provider<Future<void> Function()>(
  (ref) => () async {},
);

/// Initializes Hive and registers adapters for persisted settings and data.
@Riverpod(keepAlive: true)
Future<void> hiveCoreInit(Ref ref) async {
  await ref.watch(mushafInitProvider.future);
  final storagePaths = await AppStoragePaths.resolve();
  await Hive.initFlutter(storagePaths.hive.path);
  Hive.registerAdapters();
  await ref.read(storageRecoveryProvider)();
}

/// Initializes the Dorar hadith client.
@Riverpod(keepAlive: true)
Future<void> dorarInit(Ref ref) async {
  final storagePaths = await AppStoragePaths.resolve();
  await DorarHadithFlutter.ensureInitialized(
    databaseDirectory: storagePaths.dorar,
  );
}

/// Initializes desktop window manager, notifications, tray hooks, and MPV.
@Riverpod(keepAlive: true)
Future<void> desktopShellInit(Ref ref) async {
  if (!isDesktopPlatform) return;

  MpvAudioKit.ensureInitialized();
  await localNotifier.setup(appName: 'Tawaq');
  await LaunchAtLoginService.setup();
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      center: true,
      backgroundColor: Color(0x00000000),
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      title: kDesktopWindowTitle,
      minimumSize: kDesktopMinimumWindowSize,
    ),
  );
  await windowManager.setMinimumSize(kDesktopMinimumWindowSize);
  // Keep native branding stable across locale changes.
  await windowManager.setTitle(kDesktopWindowTitle);
}

/// Gate for showing the real app after Hive and core settings can hydrate.
@Riverpod(keepAlive: true)
Future<void> appBootstrapReady(Ref ref) async {
  await ref.watch(hiveCoreInitProvider.future);
  if (isDesktopPlatform) {
    await ref.watch(desktopShellInitProvider.future);
  }
  // Starting never waits for this, and a failure is retried next time.
  unawaited(
    AppStoragePaths.resolve().then(deleteUnusedDatabaseCopies).onError((
      error,
      stack,
    ) {
      logger.w(
        'Could not delete old database copies',
        error: error,
        stackTrace: stack,
      );
    }),
  );
}
