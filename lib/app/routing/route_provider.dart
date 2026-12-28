// The GoRouter setup reads BuildContext for localization and error widgets.
// ignore_for_file: avoid_build_context_in_providers

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/onboarding/onboarding_screen.dart';
import 'package:tawaq/app/routing/not_found_screen.dart';
import 'package:tawaq/app/shell/page_shell.dart';
import 'package:tawaq/app/shell/shell_feature_layer.dart';
import 'package:tawaq/app/today/today_adhkar_card.dart';
import 'package:tawaq/app/today/today_quran_card.dart';
import 'package:tawaq/core/bootstrap/app_init_providers.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/feature/about/presentation/about_dialog.dart';
import 'package:tawaq/feature/about/presentation/screens/about_screen.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/screens/hadith_screen.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/screens/muslim_fortress_screen.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/screens/tasbih_screen.dart';
import 'package:tawaq/feature/onboarding/presentation/providers/onboarding_state_provider.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_calendar_screen.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_log_screen.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_study_routes.dart';
import 'package:tawaq/feature/quran/presentation/screens/edition_library_screen.dart';
import 'package:tawaq/feature/quran/presentation/screens/quran_screen.dart';
import 'package:tawaq/feature/quran/presentation/screens/tafsir_reader_screen.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/feature/settings/presentation/screens/settings_screen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/tawaq_icons.dart';

part 'route_provider.g.dart';

/// Route for the first-run onboarding screen.
@TypedGoRoute<OnboardingRoute>(path: '/onboarding')
@immutable
class OnboardingRoute extends GoRouteData with $OnboardingRoute {
  /// Creates the onboarding route.
  const new();

  @override
  /// Builds the onboarding screen.
  Widget build(BuildContext context, GoRouterState state) {
    return const OnboardingScreen();
  }
}

/// Shell route that hosts the app's primary navigation destinations.
@TypedShellRoute<AppShellRoute>(
  routes: [
    TypedGoRoute<PrayerRoute>(
      path: '/prayer',
      routes: [
        TypedGoRoute<PrayerCalendarRoute>(path: 'calendar'),
        TypedGoRoute<PrayerLogRoute>(path: 'log'),
      ],
    ),
    TypedGoRoute<QuranRoute>(path: '/quran'),
    TypedGoRoute<TafsirReaderRoute>(path: kTafsirReaderPath),
    TypedGoRoute<EditionLibraryRoute>(path: kEditionLibraryPath),
    TypedGoRoute<HadithRoute>(path: '/hadith'),
    TypedGoRoute<MuslimFortressRoute>(
      path: kFortressPath,
      routes: [TypedGoRoute<TasbihRoute>(path: 'tasbih')],
    ),
    TypedGoRoute<SettingsRoute>(path: '/settings'),
    TypedGoRoute<AboutRoute>(path: '/about'),
  ],
)
class AppShellRoute extends ShellRouteData {
  /// Creates the application shell route.
  const new();

  @override
  /// Builds the shell around the nested navigator.
  Widget builder(BuildContext context, GoRouterState state, Widget navigator) {
    return PageShell(
      titleBarCenter: const ShellTitleBarCenter(),
      contentWrapper: (child) => ShellContentWrapper(child: child),
      contentOverlay: const ShellContentOverlay(),
      child: navigator,
    );
  }
}

/// Shared route base for app navigation metadata and page transitions.
abstract class AppNavigationRoute extends GoRouteData {
  /// Creates a navigation route.
  const new();

  /// The icon shown in navigation chrome for this route.
  IconData get icon;

  /// Returns the localized label for this route.
  String localizedLabel(AppLocalizations? localization);

  /// The current route location.
  String get path => location;

  /// Whether this destination can be activated from shell navigation.
  ///
  /// When false, shell chrome shows the route but disables its control.
  bool get navigationEnabled => true;

  /// Activates this destination from shell navigation.
  ///
  /// Defaults to navigating to the route. Override to run a custom action —
  /// e.g. showing a dialog — instead of changing the current route.
  void activate(BuildContext context) => go(context);

  /// Whether this route or one of its sub-routes matches [location].
  bool containsLocation(String? location) =>
      location != null && (path == location || location.startsWith('$path/'));

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return NoTransitionPage<void>(
      key: state.pageKey,
      child: build(context, state),
    );
  }
}

/// Route for Today, the opening page.
@immutable
class PrayerRoute extends AppNavigationRoute with $PrayerRoute {
  /// Creates the prayer route.
  const new();

  @override
  /// The prayer route icon.
  IconData get icon => TawaqIcons.prayer;

  @override
  /// Returns the localized Today label.
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.todayPage, 'اليوم');

  @override
  /// Builds the prayer screen.
  Widget build(BuildContext context, GoRouterState state) {
    return PrayerScreen(
      onSetLocation: () =>
          const SettingsRoute(tab: kSettingsLocationTabKey).push<void>(context),
      onSetMethod: () =>
          const SettingsRoute(tab: kSettingsPrayerTimesTabKey)
              .push<void>(context),
      onOpenCalendar: () => const PrayerCalendarRoute().go(context),
      onOpenLog: (day) => PrayerLogRoute(
        day: day == null ? null : calendarDayKeyFromDate(day),
      ).go(context),
      companions: const [TodayQuranCard(), TodayAdhkarCard()],
    );
  }
}

/// Route for the prayer times calendar, opened from the prayer screen.
@immutable
class PrayerCalendarRoute extends GoRouteData with $PrayerCalendarRoute {
  /// Creates the prayer calendar route.
  const new();

  @override
  /// Shows the calendar without a transition, like the other destinations.
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return NoTransitionPage<void>(
      key: state.pageKey,
      child: PrayerCalendarScreen(
        onBack: () => const PrayerRoute().go(context),
        onSetLocation: () =>
            const SettingsRoute(tab: kSettingsLocationTabKey)
                .push<void>(context),
        onSetMethod: () =>
            const SettingsRoute(tab: kSettingsPrayerTimesTabKey)
                .push<void>(context),
      ),
    );
  }
}

/// Route for the prayer log, opened from Today.
@immutable
class PrayerLogRoute extends GoRouteData with $PrayerLogRoute {
  /// Creates the prayer log route.
  const new({this.day});

  /// Day to show first, as a `yyyymmdd` key. Null shows today.
  final int? day;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      NoTransitionPage<void>(
        key: state.pageKey,
        child: PrayerLogScreen(
          day: day,
          onBack: () => const PrayerRoute().go(context),
          onSetLocation: () =>
              const SettingsRoute(tab: kSettingsLocationTabKey)
                  .push<void>(context),
          onSetMethod: () =>
              const SettingsRoute(tab: kSettingsPrayerTimesTabKey)
                  .push<void>(context),
        ),
      );
}

/// Route for the Quran screen.
@immutable
class QuranRoute extends AppNavigationRoute with $QuranRoute {
  /// Creates the Quran route.
  const new({this.page});

  /// Optional Quran page to open; null opens the default page.
  final int? page;

  @override
  /// The Quran route icon.
  IconData get icon => TawaqIcons.quran;

  @override
  /// Returns the localized Quran label.
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.quran, 'القرآن');

  @override
  /// Builds the Quran screen.
  Widget build(BuildContext context, GoRouterState state) {
    return QuranScreen(
      page: page,
      onPageChanged: (nextPage) => QuranRoute(page: nextPage).replace(context),
    );
  }
}

/// Route for reading one ayah's tafsir at full size, above the Quran page.
@immutable
class TafsirReaderRoute extends GoRouteData with $TafsirReaderRoute {
  /// Creates the route for [sura]:[aya].
  const new({this.sura = 1, this.aya = 1});

  /// Surah number.
  final int sura;

  /// Ayah number within the surah.
  final int aya;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      NoTransitionPage<void>(
        key: state.pageKey,
        child: TafsirReaderScreen(
          sura: sura,
          aya: aya,
          onBack: () => _backToQuran(context),
        ),
      );
}

/// Route for choosing and downloading tafsirs and translations.
@immutable
class EditionLibraryRoute extends GoRouteData with $EditionLibraryRoute {
  /// Creates the route, open on [kind].
  const new({this.kind = QuranEditionKind.tafsir});

  /// Which list is shown first.
  final QuranEditionKind kind;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      NoTransitionPage<void>(
        key: state.pageKey,
        child: EditionLibraryScreen(
          kind: kind,
          onBack: () => _backToQuran(context),
        ),
      );
}

/// Returns to the page below, or to the Quran when opened by address.
void _backToQuran(BuildContext context) =>
    context.canPop() ? context.pop() : const QuranRoute().go(context);

/// Route for the hadith screen.
@immutable
class HadithRoute extends AppNavigationRoute with $HadithRoute {
  /// Creates the hadith route.
  const new();

  @override
  /// The hadith route icon.
  IconData get icon => TawaqIcons.hadith;

  @override
  /// Returns the localized hadith label.
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.hadith, 'الأحاديث');

  @override
  void activate(BuildContext context) {
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(hadithSessionControllerProvider.notifier).openSearchHome();
    go(context);
  }

  @override
  /// Builds the hadith page.
  Widget build(BuildContext context, GoRouterState state) {
    return const HadithPage();
  }
}

/// Route for the Muslim Fortress screen.
@immutable
class MuslimFortressRoute extends AppNavigationRoute with $MuslimFortressRoute {
  /// Creates the Muslim Fortress route.
  const new({this.fromToday = false});

  /// Whether reading began on Today, and so ends there.
  final bool fromToday;

  @override
  IconData get icon => TawaqIcons.fortress;

  @override
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.muslimFortress, 'حصن المسلم');

  @override
  /// Comes back to the open chapter, or leaves it when already here.
  void activate(BuildContext context) {
    if (GoRouter.of(context).state.uri.path == path) {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(fortressScreenControllerProvider.notifier).showHome();
    }
    go(context);
  }

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return MuslimFortressScreen(
      onReadingClosed: fromToday ? () => const PrayerRoute().go(context) : null,
    );
  }
}

/// Route for the tasbih counter, opened from the Fortress.
@immutable
class TasbihRoute extends GoRouteData with $TasbihRoute {
  /// Creates the tasbih route.
  const new({this.fromToday = false});

  /// Whether the counter was opened from Today, and so goes back there.
  final bool fromToday;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      NoTransitionPage<void>(
        key: state.pageKey,
        child: TasbihScreen(
          onBack: () => fromToday
              ? const PrayerRoute().go(context)
              : const MuslimFortressRoute().go(context),
        ),
      );
}

/// Route for the settings screen.
@immutable
class SettingsRoute extends AppNavigationRoute with $SettingsRoute {
  /// Creates the settings route.
  const new({this.tab});

  /// Optional settings tab wire id; null restores the persisted checkpoint.
  final String? tab;

  @override
  /// The settings route icon.
  IconData get icon => TawaqIcons.settings;

  @override
  /// Returns the localized settings label.
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.settings, 'الإعدادات');

  @override
  /// Builds the settings screen.
  Widget build(BuildContext context, GoRouterState state) {
    return SettingsScreen(
      tabKey: tab,
      onTabChanged: (nextTab) => SettingsRoute(tab: nextTab).replace(context),
    );
  }
}

/// Route for the about screen.
@immutable
class AboutRoute extends AppNavigationRoute with $AboutRoute {
  /// Creates the about route.
  const new();

  @override
  /// The about route icon.
  IconData get icon => FLucideIcons.info;

  @override
  /// Returns the localized about label.
  String localizedLabel(AppLocalizations? localization) =>
      _labelLocalization(localization?.about, 'عن التطبيق');

  @override
  /// Opens the about dialog instead of navigating to a route.
  void activate(BuildContext context) => unawaited(showAboutAppDialog(context));

  @override
  /// Builds the about screen (fallback for direct `/about` navigation).
  Widget build(BuildContext context, GoRouterState state) {
    return const AboutScreen();
  }
}

/// Configures the root [GoRouter] used by the application shell.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(appBootstrapReadyProvider, (_, _) => refresh.value++)
    ..listen(onboardingStateProvider, (_, _) => refresh.value++)
    ..listen(onboardingNeededProvider, (_, _) => refresh.value++);

  final onboardingPath = const OnboardingRoute().location;

  final appRouter = GoRouter(
    routes: $appRoutes,
    initialLocation: const PrayerRoute().location,
    refreshListenable: refresh,
    redirect: (context, state) {
      final bootstrap = ref.read(appBootstrapReadyProvider);
      if (!bootstrap.hasValue) return null;

      final onOnboarding = state.matchedLocation == onboardingPath;
      final onboarding = ref.read(onboardingStateProvider);
      final prayer = ref.read(prayerSettingsProvider);

      // Stay put until gate state hydrates. Do not send returning users to
      // /onboarding during the loading gap (hot restart / cold start).
      if (onboarding.isLoading || !prayer.hasValue) {
        return null;
      }

      final needed = ref.read(onboardingNeededProvider);
      if (needed && !onOnboarding) return onboardingPath;
      if (!needed && onOnboarding) return const PrayerRoute().location;
      return null;
    },
    errorPageBuilder: (context, state) {
      ref.read(loggerProvider).w('Could not open route', error: state.error);
      return NoTransitionPage(
        key: state.pageKey,
        child: const NotFoundScreen(),
      );
    },
  );
  ref
    ..onDispose(appRouter.dispose)
    ..onDispose(refresh.dispose);
  return appRouter;
}

/// Main shell navigation destinations.
const kMainRoutes = <AppNavigationRoute>[
  PrayerRoute(),
  QuranRoute(),
  HadithRoute(),
  MuslimFortressRoute(),
];

/// Secondary shell destinations (settings, about).
const kSecondaryRoutes = <AppNavigationRoute>[SettingsRoute(), AboutRoute()];

/// Returns the localized label if available,
///  otherwise returns the initial label.
String _labelLocalization(String? localization, String initialLabel) =>
    localization ?? initialLabel;
