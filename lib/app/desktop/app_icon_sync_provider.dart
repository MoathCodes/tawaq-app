import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/desktop/desktop_app_icon.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/theme/app_icon.dart';

/// Shows an icon outside the app. Tests replace it.
final desktopAppIconProvider = Provider<Future<void> Function(AppIcon)>(
  (ref) => showDesktopAppIcon,
);

/// Keeps the icon outside the app in step with [appIconProvider], from the
/// start and after every change.
final appIconSyncProvider = Provider.autoDispose<void>((ref) {
  final show = ref.read(desktopAppIconProvider);
  final log = ref.read(loggerProvider);
  AppIcon? wanted;
  var busy = false;

  // One at a time, so that quick changes always end on the last one.
  Future<void> run() async {
    if (busy) return;
    busy = true;
    AppIcon? shown;
    while (shown != wanted) {
      shown = wanted;
      try {
        await show(shown!);
      } on Object catch (error, stack) {
        log.w('Could not show the app icon', error: error, stackTrace: stack);
      }
    }
    busy = false;
  }

  ref.listen(appIconProvider, (_, icon) {
    wanted = icon;
    unawaited(run());
    unawaited(
      ref.read(tawaqAudioServiceProvider).showArtwork(icon.picture(512)),
    );
  }, fireImmediately: true);
});
