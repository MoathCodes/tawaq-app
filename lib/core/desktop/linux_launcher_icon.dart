import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart' show AssetBundle;
import 'package:path/path.dart' as p;
import 'package:tawaq/theme/app_icon_files.dart';

/// The icon of the installed launcher, which docks and menus show.
///
/// A launcher names its icon (`Icon=tawaq`) and the desktop looks for that name
/// in the person's own data folder before the system's. So a copy there wins
/// over the one that a package installed, and needs no permission.
class LinuxLauncherIcon {
  /// Creates the launcher icon for a process with this [environment].
  const new({required this.environment, required this.assets});

  /// The environment of the process.
  final Map<String, String> environment;

  /// Where the pictures come from.
  final AssetBundle assets;

  static const _theme = 'icons/hicolor';

  String? get _dataHome {
    final configured = environment['XDG_DATA_HOME'];
    if (configured != null && p.isAbsolute(configured)) return configured;
    final home = environment['HOME'];
    return home == null || home.isEmpty ? null : p.join(home, '.local/share');
  }

  Iterable<String> get _systemFolders {
    final configured = environment['XDG_DATA_DIRS'];
    return (configured == null || configured.isEmpty
            ? '/usr/local/share:/usr/share'
            : configured)
        .split(':')
        .where((folder) => folder.isNotEmpty);
  }

  static String _file(String folder, int size) =>
      p.join(folder, _theme, '${size}x$size', 'apps', 'tawaq.png');

  /// Shows [icon] on the launcher, and returns whether that changed anything.
  ///
  /// Every size is replaced, because a desktop takes the size it needs from
  /// whichever folder has it. Without an installed launcher nothing is written.
  Future<bool> show(AppIcon icon) async {
    final own = _dataHome;
    if (own == null) return false;
    final system = [
      for (final folder in _systemFolders)
        if (!p.equals(folder, own)) folder,
    ];
    if (![own, ...system].any(
      (folder) =>
          File(p.join(folder, 'applications/tawaq.desktop')).existsSync(),
    )) {
      return false;
    }

    // The package already has this one, so the person's folder can be clean.
    final packaged =
        icon == AppIcon.standard &&
        system.any((folder) => File(_file(folder, 256)).existsSync());
    final changes = <File, Uint8List?>{};
    for (final size in AppIconFiles.sizes) {
      final file = File(_file(own, size));
      final now = file.existsSync() ? await file.readAsBytes() : null;
      final next = packaged
          ? null
          : (await assets.load(icon.picture(size))).buffer.asUint8List();
      if (!listEquals(now, next)) changes[file] = next;
    }
    if (changes.isEmpty) return false;

    // Desktops look again when the top folder has changed. Preparing the files
    // there does that, and lets each one replace the old in a single step.
    final theme = Directory(p.join(own, _theme));
    await theme.create(recursive: true);
    final staging = await theme.createTemp('.tawaq-');
    try {
      for (final MapEntry(key: file, value: bytes) in changes.entries) {
        if (bytes == null) {
          await file.delete();
          continue;
        }
        final ready = File(p.join(staging.path, 'icon.png'));
        await ready.writeAsBytes(bytes);
        await file.parent.create(recursive: true);
        await ready.rename(file.path);
      }
    } finally {
      await staging.delete(recursive: true);
    }
    return true;
  }
}
