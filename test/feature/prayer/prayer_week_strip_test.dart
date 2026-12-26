// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/schedule_selected_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_schedule_list.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _SelectedDate extends ScheduleSelectedDate {
  @override
  DateTime build() => DateTime(2026, 10, 6);
}

void main() {
  testWidgets('sunrise logged by an older version is not a prayer', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleSelectedDateProvider.overrideWith(_SelectedDate.new),
          prayerCalendarDayKeyProvider.overrideWithValue(20261006),
          hijriAdjustmentDaysProvider.overrideWithValue(0),
          scheduleCurrentPrayerProvider.overrideWithValue(null),
          prayerMinuteSnapshotProvider.overrideWithValue(null),
          prayerScheduleProvider.overrideWith((ref, day) => []),
          prayerCompletionsForDateProvider.overrideWith(
            (ref, day) async => [
              if (day == 20261005)
                for (final prayer in [
                  Prayer.fajr,
                  Prayer.sunrise,
                  Prayer.dhuhr,
                  Prayer.asr,
                  Prayer.maghrib,
                ])
                  PrayerCompletion(
                    id: prayer.index,
                    prayer: prayer,
                    completionTime: DateTime(2026, 10, 5),
                    status: CompletionStatus.onTime,
                  ),
            ],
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
            child: const Scaffold(
              body: SingleChildScrollView(child: PrayerScheduleList()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(
      find.bySemanticsLabel(
        RegExp(RegExp.escape(l10n.prayersLogged('4', '5'))),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(RegExp.escape(l10n.prayersLogged('5', '5'))),
      ),
      findsNothing,
    );
  });
}
