// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart';

class _FakeBundle extends Fake implements PrayerDayBundle;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  for (final (time, live, row, label) in [
    ((9, 0), Prayer.sunrise, (Prayer.dhuhr, 12), '3 hours left'),
    ((12, 30), Prayer.dhuhr, (Prayer.dhuhr, 12), 'Current Prayer'),
    ((0, 15), Prayer.isha, (Prayer.isha, 20), 'Current Prayer'),
    ((2, 0), Prayer.ishaBefore, (Prayer.fajr, 5), '3 hours left'),
    ((23, 30), Prayer.fajrAfter, (Prayer.fajr, 5), '18 hours ago'),
  ]) {
    testWidgets('at $time the ${row.$1.name} row says "$label"', (
      tester,
    ) async {
      final location = getLocation('Asia/Riyadh');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            completionStatusProvider.overrideWith((ref, args) => null),
            prayerMinuteSnapshotProvider.overrideWithValue(
              PrayerDaySnapshot(
                now: TZDateTime(location, 2026, 12, 26, time.$1, time.$2),
                location: location,
                bundle: _FakeBundle(),
              ),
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
                    prayer: row.$1,
                    prayerTime: TZDateTime(location, 2026, 12, 26, row.$2),
                    formattedAdhanTime: '',
                  ),
                  isToday: true,
                  currentPrayer: live,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
    });
  }
}
