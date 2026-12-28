import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/desktop/alerts/muted_prayers_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/desktop_window_controller.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/feature/about/data/new_version_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completion_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

part 'tray_actions.g.dart';

/// What the rows of the tray menu do.
@Riverpod(keepAlive: true)
TrayActions trayActions(Ref ref) => TrayActions(ref);

/// Runs a tray row through the same owners the window uses.
class TrayActions {
  /// Creates [TrayActions].
  const new(this._ref);

  final Ref _ref;

  /// Shows the window, or hides it when it is showing.
  void toggleWindow() {
    final controller = _ref.read(desktopWindowControllerProvider);
    final visible = _ref.read(nativeWindowStateProvider).value?.visible ?? true;
    unawaited(
      visible ? controller.hideMainWindow() : controller.showMainWindow(),
    );
  }

  /// Shows the window at [location].
  void open(String location) {
    _ref.read(appRouterProvider).go(location);
    unawaited(_ref.read(desktopWindowControllerProvider).showMainWindow());
  }

  /// Opens the Quran at [page], from under the listening view if it is open.
  void readQuran(int page) {
    _ref.read(listeningViewProvider.notifier).close();
    open(QuranRoute(page: page).location);
  }

  /// Starts reading [chapter], as Today does.
  void readAdhkar(FortressCategory chapter) {
    _ref.read(fortressScreenControllerProvider.notifier)
      ..openChapter(chapter.chapterId)
      ..startFocusReading();
    open(const MuslimFortressRoute(fromToday: true).location);
  }

  /// Logs how [prayer] was prayed.
  void log(PrayerOnDay prayer, CompletionStatus status) => unawaited(
    _ref
        .read(prayerCompletionActionsProvider.notifier)
        .setPrayerStatus(
          prayer: prayer.prayer,
          completionDay: dateFromCalendarDayKey(prayer.dayKey),
          status: status,
        ),
  );

  /// Silences the adhan of [prayer] this once, or lets it sound again.
  void toggleMuted(PrayerOnDay prayer) =>
      _ref.read(mutedPrayersProvider.notifier).toggle(prayer);

  /// Ends the alert that is showing or sounding.
  void stopAlert() =>
      unawaited(_ref.read(prayerAlertDispatcherProvider.notifier).dismiss());

  /// Plays or pauses the recitation.
  void toggleRecitation() => unawaited(
    _ref.read(recitationControllerProvider.notifier).togglePlayPause(),
  );

  /// Opens the page a newer version is downloaded from.
  void getNewVersion() {
    final page = _ref.read(newVersionProvider).value?.page;
    if (page != null) unawaited(_ref.read(externalLinkLauncherProvider)(page));
  }

  /// Quits Tawaq.
  void quit() =>
      unawaited(_ref.read(desktopWindowControllerProvider).quit());
}
