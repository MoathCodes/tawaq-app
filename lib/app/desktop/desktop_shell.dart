import 'dart:async';
import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_scheduler_provider.dart';
import 'package:tawaq/app/desktop/alerts/reminder_scheduler_provider.dart';
import 'package:tawaq/app/desktop/app_icon_sync_provider.dart';
import 'package:tawaq/app/desktop/desktop_tray_service.dart';
import 'package:tawaq/app/desktop/desktop_tray_sync_provider.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/core/desktop/launch_at_login_service.dart';
import 'package:tawaq/core/desktop/single_instance.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/feature/quran/presentation/providers/media_session_router_provider.dart';
import 'package:tawaq/feature/settings/data/models/desktop_settings.dart';
import 'package:tawaq/feature/settings/presentation/provider/desktop_settings_provider.dart';
import 'package:window_manager/window_manager.dart';

/// Desktop root that wires tray, window lifecycle, and background adhan.
class DesktopShell extends ConsumerStatefulWidget {
  /// Creates [DesktopShell].
  const new({required this.child, super.key});

  /// App content.
  final Widget child;

  @override
  ConsumerState<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends ConsumerState<DesktopShell>
    with WindowListener {
  AppLifecycleListener? _exitRequests;

  @override
  void initState() {
    super.initState();
    if (!isDesktopPlatform) return;
    windowManager.addListener(this);
    // Elsewhere a quit request is a window close, which may only hide.
    if (Platform.isMacOS) {
      _exitRequests = AppLifecycleListener(
        onExitRequested: ref
            .read(desktopWindowControllerProvider)
            .answerExitRequest,
      );
    }
    unawaited(_bootstrapDesktop());
  }

  Future<void> _bootstrapDesktop() async {
    await windowManager.setPreventClose(true);
    if (!mounted) return;

    final settings = await ref
        .read(desktopSettingsProvider.future)
        .catchError((_) => DesktopSettings.defaults());
    if (!mounted) return;

    unawaited(
      LaunchAtLoginService.syncWithPreference(
        launchAtLogin: settings.launchAtLogin,
      ),
    );

    // Only launch hidden when a tray icon exists to restore the window.
    var launchHidden = settings.launchToTray;
    if (launchHidden) {
      launchHidden = await ref.read(desktopTrayServiceProvider).checkAvailable();
    }

    if (!mounted) return;
    // Native runners apply this decision atomically with launcher activation.
    // A reopen received during hydration always wins over launch-to-tray.
    await completeDesktopActivationBootstrap(launchHidden: launchHidden);
    if (!mounted) return;
    await ref.read(nativeWindowStateProvider.notifier).refresh();
  }

  @override
  void onWindowEvent(String eventName) {
    unawaited(
      ref.read(nativeWindowStateProvider.notifier).refresh(),
    );
  }

  @override
  void dispose() {
    if (isDesktopPlatform) {
      windowManager.removeListener(this);
      _exitRequests?.dispose();
    }
    super.dispose();
  }

  @override
  void onWindowClose() {
    unawaited(ref.read(desktopWindowControllerProvider).requestClose());
  }

  @override
  Widget build(BuildContext context) {
    if (isDesktopPlatform) {
      ref
        ..watch(prayerAlertSchedulerProvider)
        ..watch(reminderSchedulerProvider)
        ..watch(desktopTraySyncProvider)
        ..watch(appIconSyncProvider)
        ..watch(mediaSessionCommandRouterProvider);
    }
    return widget.child;
  }
}
