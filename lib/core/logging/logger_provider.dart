import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';

part 'logger_provider.g.dart';

PrettyPrinter _printer() => PrettyPrinter(
  methodCount: 0,
  errorMethodCount: 20,
  lineLength: 80,
  // Absolute date+time so log lines can be correlated with prayer times.
  dateTimeFormat: DateTimeFormat.dateAndTime,
  // No ANSI colours: the same output is shared with the on-disk log file.
  colors: false,
);

/// Global Logger instance for the application.
///
/// Starts as console-only with the default [DevelopmentFilter] (debug builds
/// only). Call [initFileLogging] once at startup to swap in a build that also
/// writes to a persistent file and emits in release — without it, release
/// builds omit every log. See [logFilePath] for where the file lives.
Logger logger = Logger(printer: _printer());

/// Absolute path of the persistent log file, set by [initFileLogging].
///
/// Resolves to `<app-support>/logs/tawaq.log`, e.g. on Linux
/// `~/.local/share/<app>/logs/tawaq.log`. Null until initialised (or if init
/// failed).
String? logFilePath;

/// Extra destination for log lines in debug builds, set before startup.
LogOutput? debugLogOutput;

/// Wires the global [logger] to also write to a file and to emit in release.
///
/// Call once early in `main` (after the Flutter binding is initialised). The
/// file starts empty on each launch so it stays bounded; the session before it
/// is kept beside it as `tawaq.previous.log`, so a crash can still be read after
/// a restart. Any failure is swallowed so logging never blocks startup; the
/// console logger stays put.
Future<void> initFileLogging() async {
  try {
    final storagePaths = await AppStoragePaths.resolve();
    final file = File('${storagePaths.logs.path}/tawaq.log');
    await file.parent.create(recursive: true);
    // A retried startup calls this again; the open session is not a previous one.
    if (logFilePath == null && file.existsSync()) {
      final previous = File('${storagePaths.logs.path}/tawaq.previous.log');
      if (previous.existsSync()) await previous.delete();
      await file.rename(previous.path);
    }

    logger = Logger(
      // ProductionFilter emits regardless of build mode (gated by [level]),
      // so the file captures logs in release where DevelopmentFilter would not.
      // Keep verbose debug only in kDebugMode; release stays at info+.
      filter: ProductionFilter(),
      level: kDebugMode ? Level.debug : Level.info,
      printer: _printer(),
      output: MultiOutput([
        ConsoleOutput(),
        FileOutput(file: file, overrideExisting: true),
        ?debugLogOutput,
      ]),
    );
    logFilePath = file.path;
    logger.i('File logging initialised at ${file.path}');
  } on Object catch (error, stack) {
    // Keep the console logger; never let logging setup crash startup.
    logger.e(
      'Failed to initialise file logging',
      error: error,
      stackTrace: stack,
    );
  }
}

/// Writes errors nothing else caught to the shared [logger], which reaches the
/// log file in release builds.
void logUncaughtErrors() {
  final presentError = FlutterError.onError;
  FlutterError.onError = (details) {
    presentError?.call(details);
    logger.e(
      'Uncaught Flutter error ${details.context?.toDescription() ?? ''}',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.e('Uncaught error', error: error, stackTrace: stack);
    return true;
  };
}

/// Exposes the shared [Logger] instance to Riverpod widgets and services.
// Wraps the app-wide logger; no route-owned resource.
@Riverpod(keepAlive: true)
Logger loggerNotifier(Ref ref) {
  return logger;
}
