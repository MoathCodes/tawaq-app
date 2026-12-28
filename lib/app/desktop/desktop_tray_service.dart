import 'dart:async';
import 'dart:io';

import 'package:desktop_tray/desktop_tray.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/platform.dart';

part 'desktop_tray_service.g.dart';

/// System tray integration for desktop platforms.
@Riverpod(keepAlive: true)
DesktopTrayService desktopTrayService(Ref ref) {
  final service = DesktopTrayService(ref);
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
}

/// Manages tray icon, menu, and events.
class DesktopTrayService with DesktopTrayListener {
  /// Creates [DesktopTrayService].
  new(this._ref);

  final Ref _ref;
  bool _initialized = false;
  Future<void>? _initialization;
  bool _alerting = false;
  (String, String)? _lastTooltip;

  /// Whether a panel shows the icon now, so that a hidden window can come back.
  Future<bool> checkAvailable() async {
    await ensureInitialized();
    return _initialized && await desktopTray.checkAvailable();
  }

  /// Sets up the tray icon and listener.
  ///
  /// On Linux the icon waits for a panel, which can start after the app. Menu
  /// content is applied separately via [applyMenu].
  Future<void> ensureInitialized() async {
    if (!isDesktopPlatform || _initialized) return;
    final pending = _initialization;
    if (pending != null) return await pending;
    final initialization = _initialize();
    _initialization = initialization;
    try {
      await initialization;
    } finally {
      _initialization = null;
    }
  }

  Future<void> _initialize() async {
    final log = _ref.read(loggerProvider);
    desktopTray.addListener(this);
    try {
      await _setIcon();
      _initialized = true;
    } on Exception catch (error, stackTrace) {
      desktopTray.removeListener(this);
      await desktopTray.destroy();
      log.w(
        '[DesktopTrayService] Tray initialization failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Shows the icon of an alert while [alerting], else the usual one.
  Future<void> applyIcon({required bool alerting}) async {
    if (alerting == _alerting) return;
    _alerting = alerting;
    if (_initialized) await _setIcon();
  }

  /// Linux and macOS colour a plain shape to suit the panel. Windows shows the
  /// picture as it is, so there it brings its own background.
  Future<void> _setIcon() {
    final name = switch (Platform.operatingSystem) {
      'linux' when _alerting => 'tawaq_tray_alert-symbolic.svg',
      'linux' => 'tawaq_tray-symbolic.svg',
      'macos' when _alerting => 'tray_template_alert.png',
      'macos' => 'tray_template.png',
      _ when _alerting => 'tray_icon_alert.png',
      _ => 'tray_icon.png',
    };
    return desktopTray.setIcon(
      'assets/images/$name',
      needsAttention: _alerting,
      isTemplate: true,
    );
  }

  /// Applies the tray context menu.
  Future<void> applyMenu(TrayMenu menu) async {
    if (!_initialized) return;
    await desktopTray.setContextMenu(menu);
  }

  /// Refreshes the tooltip, with [description] below it where panels show one.
  Future<void> applyTooltip(String tooltip, {String description = ''}) async {
    if (!_initialized || (tooltip, description) == _lastTooltip) return;
    _lastTooltip = (tooltip, description);
    await desktopTray.setToolTip(tooltip, description: description);
  }

  @override
  void onTrayIconMouseUp() {
    // A menu bar icon on macOS opens its menu, whichever button is used.
    if (Platform.isMacOS) {
      unawaited(desktopTray.popUpContextMenu());
      return;
    }
    unawaited(_ref.read(desktopWindowControllerProvider).showMainWindow());
  }

  @override
  void onTrayIconRightMouseUp() {
    // Linux panels display the exported dbusmenu themselves.
    if (Platform.isLinux) return;
    unawaited(desktopTray.popUpContextMenu());
  }

  /// Removes tray icon and listener.
  Future<void> dispose() async {
    await _initialization;
    if (!_initialized) return;
    desktopTray.removeListener(this);
    await desktopTray.destroy();
    _initialized = false;
    _lastTooltip = null;
  }
}
