import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/desktop_tray_service.dart';
import 'package:tawaq/app/desktop/tray_menu.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/theme/app_icon.dart';

part 'desktop_tray_sync_provider.g.dart';

/// Keeps the tray icon, menu and tooltip in step with the app.
@riverpod
void desktopTraySync(Ref ref) {
  if (!isDesktopPlatform) return;

  final service = ref.read(desktopTrayServiceProvider);
  final alerting = prayerAlertSessionStateProvider.select((it) => it != null);

  void syncIcon() =>
      unawaited(service.applyIcon(alerting: ref.read(alerting)));
  void syncMenu() => unawaited(service.applyMenu(ref.read(trayMenuProvider)));
  void syncTooltip() => unawaited(
    service.applyTooltip(
      ref.read(trayStatusProvider) ?? ref.read(trayTextsProvider).appName,
      description: ref.read(trayTimesProvider),
    ),
  );

  ref
    ..listen(alerting, (_, _) => syncIcon())
    ..listen(appIconProvider, (_, _) => syncIcon())
    ..listen(trayMenuProvider, (_, _) => syncMenu())
    ..listen(trayTextsProvider, (_, _) => syncTooltip())
    ..listen(trayStatusProvider, (_, _) => syncTooltip())
    ..listen(trayTimesProvider, (_, _) => syncTooltip());

  unawaited(() async {
    await service.ensureInitialized();
    if (!ref.mounted) return;
    syncIcon();
    syncMenu();
    syncTooltip();
  }());
}
