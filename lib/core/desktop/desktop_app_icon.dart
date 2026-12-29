import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/desktop/linux_launcher_icon.dart';
import 'package:tawaq/theme/app_icon_files.dart';
import 'package:window_manager/window_manager.dart';

const _channel = MethodChannel('tawaq/app_icon');

/// Puts [icon] on everything outside the app that stands for the app itself:
/// the window and taskbar on Windows, the Dock on macOS, and the window and
/// launcher on Linux. The tray and the media controls have their own owners.
///
/// Windows and macOS go back to the installed icon when the app closes. A
/// taskbar button that is pinned on Windows keeps the icon of its shortcut.
Future<void> showDesktopAppIcon(AppIcon icon) async {
  switch (Platform.operatingSystem) {
    case 'windows':
      await _channel.invokeMethod<void>(
        'show',
        p.joinAll([
          p.dirname(Platform.resolvedExecutable),
          'data',
          'flutter_assets',
          ...p.posix.split(icon.windowsWindow),
        ]),
      );
    case 'macos':
      final picture = icon == AppIcon.standard
          ? null
          : await rootBundle.load(icon.picture(512));
      await _channel.invokeMethod<void>('show', picture?.buffer.asUint8List());
    case 'linux':
      // Only X11 has an icon on the window itself.
      await windowManager.setIcon(icon.picture(128));
      // A development run must not repaint the installed app.
      if (kDebugMode) return;
      final changed = await LinuxLauncherIcon(
        environment: Platform.environment,
        assets: rootBundle,
      ).show(icon);
      // Omarchy's dock and launcher keep the picture they have until Omarchy
      // draws its own icons again. Without its path set, that command would
      // find no icons to draw and take the drawn ones away.
      if (changed && Platform.environment['OMARCHY_PATH'] != null) {
        await Process.run('omarchy-theme-set-icons', const []);
      }
  }
}
