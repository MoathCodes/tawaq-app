import 'package:tawaq/theme/tawaq_icon_art.dart';

export 'package:tawaq/theme/tawaq_icon_art.dart' show AppIcon;

/// The files of an icon.
extension AppIconFiles on AppIcon {
  static const _folder = 'assets/app_icons';

  /// The widths of the pictures. Linux launchers use the same ones.
  static const sizes = [16, 32, 48, 64, 128, 256, 512];

  /// The picture to show at [pixels] wide.
  String picture(num pixels) {
    final size = sizes.firstWhere((s) => s >= pixels, orElse: () => sizes.last);
    return '$_folder/$id-$size.png';
  }

  /// The window icon on Windows, which an unpinned taskbar button shows too.
  String get windowsWindow => '$_folder/$id.ico';

  /// The tray icon on Windows. The accent fills it while an alert sounds.
  String windowsTray({required bool alerting}) =>
      '$_folder/$id-tray${alerting ? '-alert' : ''}.ico';
}
