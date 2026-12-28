// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completion_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_status_chips.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart';

class _FakeBundle extends Fake implements PrayerDayBundle;

final _status = NotifierProvider<_Status, CompletionStatus>(_Status.new);

class _Status extends Notifier<CompletionStatus> {
  @override
  CompletionStatus build() => CompletionStatus.none;

  // The test's stand-in for the prayer log.
  // ignore: use_setters_to_change_properties
  void log(CompletionStatus next) => state = next;
}

class _Actions extends PrayerCompletionActions {
  @override
  Future<void> setPrayerStatus({
    required Prayer prayer,
    required DateTime completionDay,
    required CompletionStatus status,
  }) async => ref.read(_status.notifier).log(status);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  for (final still in [false, true]) {
    testWidgets(
      still
          ? 'with reduced motion a logged prayer settles at once'
          : 'a logged prayer fills with colour, then settles',
      (tester) async {
        final location = getLocation('Asia/Riyadh');
        final theme = buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              completionStatusProvider.overrideWith(
                (ref, args) => ref.watch(_status),
              ),
              prayerCompletionActionsProvider.overrideWith(_Actions.new),
              prayerMinuteSnapshotProvider.overrideWithValue(
                PrayerDaySnapshot(
                  now: TZDateTime(location, 2026, 12, 26, 13),
                  location: location,
                  bundle: _FakeBundle(),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: still),
                child: FTheme(
                  data: theme,
                  child: Center(
                    child: ScheduleStatusChips(
                      prayer: Prayer.dhuhr,
                      completionDay: DateTime(2026, 12, 26),
                      prayerTime: TZDateTime(location, 2026, 12, 26, 12),
                      showLabels: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        double fill() {
          final pill = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('On time').last,
                  matching: find.byType(Container),
                )
                .first,
          );
          return (pill.decoration! as BoxDecoration).color!.a;
        }

        await tester.tap(find.text('On time'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(fill(), still ? closeTo(0.12, 0.01) : greaterThan(0.9));
        await tester.pumpAndSettle();
        expect(fill(), closeTo(0.12, 0.01));
        expect(find.text('On time'), findsOneWidget);
      },
    );
  }
}
