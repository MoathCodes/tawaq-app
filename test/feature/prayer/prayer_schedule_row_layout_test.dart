// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_icon.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_status_chips.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  for (final language in ['ar', 'en']) {
    for (final width in [320.0, 700.0]) {
      testWidgets('iqamah keeps row rhythm at $width in $language', (
        tester,
      ) async {
        final heights = <double>[];
        for (final iqamah in [null, '12:29 PM']) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                completionStatusProvider.overrideWith((ref, args) => null),
                prayerMinuteSnapshotProvider.overrideWithValue(null),
              ],
              child: MaterialApp(
                locale: Locale(language),
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: FTheme(
                  data: buildAppTheme(
                    palette: AppPalette.manuscript,
                    themeMode: ThemeMode.dark,
                    touch: false,
                    textScale: width == 320 ? 1.5 : 1,
                  ),
                  child: Scaffold(
                    body: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: width,
                        child: SchedulePrayerRow(
                          row: PrayerScheduleRow(
                            prayer: Prayer.dhuhr,
                            prayerTime: DateTime(2026, 10, 6, 12),
                            formattedAdhanTime: '12:19 PM',
                            formattedIqamahTime: iqamah,
                          ),
                          isToday: false,
                          currentPrayer: null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          heights.add(tester.getSize(find.byType(SchedulePrayerRow)).height);
          expect(tester.takeException(), isNull);
        }
        if (width == 700) expect(heights[1], heights[0]);
      });
    }
  }

  for (final language in ['ar', 'en']) {
    testWidgets('a prayer takes one line beside the statistics ($language)', (
      tester,
    ) async {
      // The list's share of a 1000 px window.
      tester.view
        ..physicalSize = const Size(475, 700)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final iqamah in [null, '12:29 PM']) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(iqamah),
            overrides: [
              completionStatusProvider.overrideWith(
                (ref, args) => CompletionStatus.jamaah,
              ),
              prayerMinuteSnapshotProvider.overrideWithValue(null),
            ],
            child: MaterialApp(
              locale: Locale(language),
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
                  body: Column(
                    children: [
                      SchedulePrayerRow(
                        row: PrayerScheduleRow(
                          prayer: Prayer.dhuhr,
                          prayerTime: DateTime(2026, 10, 6, 12),
                          formattedAdhanTime: '12:19 PM',
                          formattedIqamahTime: iqamah,
                        ),
                        isToday: true,
                        currentPrayer: null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final icon = tester.getRect(find.byType(PrayerIcon));
        final time = tester.getRect(find.text('12:19 PM'));
        expect(
          time.top < icon.bottom && icon.top < time.bottom,
          isTrue,
          reason: 'The time stands beside the name.',
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final language in ['ar', 'en']) {
    testWidgets('the choices of every row start at one place ($language)', (
      tester,
    ) async {
      final day = DateTime(2026, 10, 6);
      final rows = [
        for (final (prayer, hour, adhan, iqamah) in [
          (Prayer.fajr, 4, '4:19 AM', '4:39 AM'),
          (Prayer.dhuhr, 12, '11:39 AM', '11:59 AM'),
          (Prayer.asr, 15, '3:00 PM', null),
        ])
          PrayerScheduleRow(
            prayer: prayer,
            prayerTime: day.add(Duration(hours: hour)),
            formattedAdhanTime: adhan,
            formattedIqamahTime: iqamah,
          ),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            completionStatusProvider.overrideWith((ref, args) => null),
            prayerMinuteSnapshotProvider.overrideWithValue(null),
          ],
          child: MaterialApp(
            locale: Locale(language),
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
                body: Column(
                  children: [
                    for (final row in rows)
                      SchedulePrayerRow(
                        row: row,
                        rows: rows,
                        isToday: false,
                        currentPrayer: null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chips = find.byType(ScheduleStatusChips);
      expect(chips, findsNWidgets(3));
      final ends = {
        for (var i = 0; i < 3; i++)
          language == 'ar'
              ? tester.getRect(chips.at(i)).left
              : tester.getRect(chips.at(i)).right,
      };
      expect(ends, hasLength(1));
    });
  }
}
