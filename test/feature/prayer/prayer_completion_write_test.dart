// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completion_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _Store extends PrayerCompletionStore {
  final saved = <PrayerCompletion>[];

  @override
  Future<Map<int, List<PrayerCompletion>>> build() async {
    // The real store reads the database here.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return const {};
  }

  @override
  Future<void> save(PrayerCompletion completion) async => saved.add(completion);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('a status is saved when no widget watches the actions', () async {
    final store = _Store();
    final container = ProviderContainer(
      overrides: [
        prayerCompletionStoreProvider.overrideWith(() => store),
        prayerTimeInputsProvider.overrideWithValue(
          PrayerTimeInputs(
            method: CalculationMethod.ummAlQura,
            coordinates: Coordinates(24.7, 46.7),
            location: tz.getLocation('Asia/Riyadh'),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(prayerCompletionActionsProvider.notifier)
        .setPrayerStatus(
          prayer: Prayer.fajr,
          completionDay: DateTime(2026, 10, 6),
          status: CompletionStatus.jamaah,
        );

    expect(store.saved.single.prayer, Prayer.fajr);
    expect(store.saved.single.status, CompletionStatus.jamaah);
  });
}
