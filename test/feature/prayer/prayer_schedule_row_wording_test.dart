// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_ar.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/l10n/app_localizations_en.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/timezone.dart' as tz;

class _Snapshot extends Fake implements PrayerDaySnapshot {
  new(this.now);

  @override
  final tz.TZDateTime now;
}

void main() {
  // The digits come from the dates of the app's own languages. A plain test
  // has no app that loads them.
  setUpAll(() async {
    for (final delegate in appLocalizationsDelegates) {
      await delegate.load(const Locale('ar'));
    }
  });

  Future<void> pump(
    WidgetTester tester, {
    required int hour,
    required bool isToday,
    Prayer? current,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          completionStatusProvider.overrideWith((ref, args) => null),
          prayerMinuteSnapshotProvider.overrideWithValue(
            _Snapshot(tz.TZDateTime.utc(2026, 10, 6, 10)),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: Scaffold(
              body: SchedulePrayerRow(
                row: PrayerScheduleRow(
                  prayer: Prayer.dhuhr,
                  prayerTime: DateTime.utc(2026, 10, 6, hour),
                  formattedAdhanTime: '12:00 PM',
                ),
                isToday: isToday,
                currentPrayer: current,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a highlighted prayer that has not started counts down', (
    tester,
  ) async {
    await pump(tester, hour: 12, isToday: true, current: Prayer.sunrise);
    expect(find.text('in 2h 0m'), findsOneWidget);
    expect(find.text('Current prayer'), findsNothing);
  });

  testWidgets('the running prayer is named as current', (tester) async {
    await pump(tester, hour: 9, isToday: true, current: Prayer.dhuhr);
    expect(find.text('Current prayer'), findsOneWidget);
  });

  testWidgets('another day shows no elapsed or remaining time', (tester) async {
    await pump(tester, hour: 8, isToday: false);
    expect(find.textContaining('ago'), findsNothing);
    expect(find.textContaining('in '), findsNothing);
  });

  test('digits follow the interface language', () {
    expect(localizedDigits(AppLocalizationsAr(), '80%'), '٨٠٪');
    expect(localizedDigits(AppLocalizationsEn(), '80%'), '80%');
  });
}
