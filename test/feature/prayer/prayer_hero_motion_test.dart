// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_card/prayer_card_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_header.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

class _FixedDay extends PrayerDay {
  new(this.snapshot);
  final PrayerDaySnapshot snapshot;

  @override
  Stream<PrayerDaySnapshot> build() => Stream.value(snapshot);
}

/// 26 May 2026 in London, where isha falls after midnight.
PrayerDaySnapshot _london({required int hour, required int minute}) {
  final london = getLocation('Europe/London');
  final now = TZDateTime(london, 2026, 5, 26, hour, minute);
  return PrayerDaySnapshot(
    now: now,
    location: london,
    bundle: computePrayerDayBundle(
      inputs: PrayerTimeInputs(
        method: CalculationMethod.muslimWorldLeague,
        coordinates: Coordinates(51.5074, -0.1278),
        location: london,
        adhanAdjustments: const {},
      ),
      anchorNow: now,
    ),
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  final evening = ValueVariant({Prayer.maghrib, Prayer.isha});
  testWidgets('a prayer that began before fajr belongs to the day before', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final snapshot = _london(hour: 0, minute: 30);
    expect(snapshot.timeline.ishaYesterday.day, 26);
    final requestedDays = <int>{};
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerDayIsLoadingProvider.overrideWithValue(false),
          prayerCalendarDayKeyProvider.overrideWithValue(20260526),
          prayerDayProvider.overrideWith(() => _FixedDay(snapshot)),
          hijriClockProvider.overrideWithValue(''),
          prayerCardCountdownProvider.overrideWithValue('00:08:00'),
          prayerCardStaticProvider.overrideWithValue((
            prayer: evening.currentValue!,
            adhanTime: '12:22 AM',
            iqamahTime: '12:22 AM',
            canSetStatus: true,
            showIqamah: false,
            isCountdown: false,
            referenceTime: snapshot.timeline.ishaYesterday,
          )),
          completionStatusProvider.overrideWith((ref, arguments) {
            requestedDays.add(arguments.$2);
            return null;
          }),
        ],
        child: MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: const Scaffold(body: PrayerHeroHeader()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requestedDays.last, 20260525);
  }, variant: evening);

  for (final (language, hour) in [('en', 0), ('ar', 0), ('en', 14)]) {
    testWidgets(
      'at $hour:30 in $language the sky logs only the night before',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final theme = buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1.2,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              prayerDayIsLoadingProvider.overrideWithValue(false),
              prayerCalendarDayKeyProvider.overrideWithValue(20260526),
              prayerDayProvider.overrideWith(
                () => _FixedDay(_london(hour: hour, minute: 30)),
              ),
              hijriClockProvider.overrideWithValue(''),
              prayerCardCountdownProvider.overrideWithValue('00:29:00'),
              prayerCardStaticProvider.overrideWithValue((
                prayer: hour == 0 ? Prayer.isha : Prayer.dhuhr,
                adhanTime: '11:42 AM',
                iqamahTime: '11:52 AM',
                canSetStatus: true,
                showIqamah: true,
                isCountdown: false,
                referenceTime: DateTime(2026, 10, 5),
              )),
              completionStatusProvider.overrideWith((ref, arguments) => null),
            ],
            child: MaterialApp(
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  size: const Size(1200, 860),
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: FTheme(data: theme, child: child!),
              ),
              home: const Scaffold(body: PrayerHeroHeader()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final trigger = find.descendant(
          of: find.byType(PrayerHeroHeader),
          matching: find.byType(MouseClick),
        );
        if (hour != 0) {
          // The row under the sky logs the prayers of the day.
          expect(trigger, findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
          return;
        }
        expect(trigger, findsOneWidget);
        final animated = find.descendant(
          of: trigger,
          matching: find.byType(AnimatedContainer),
        );
        expect(
          tester.widget<AnimatedContainer>(animated).duration,
          Duration.zero,
        );
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(find.byType(FItem), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      semanticsEnabled: false,
      variant: const TargetPlatformVariant({TargetPlatform.linux}),
    );
  }
}
