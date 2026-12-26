import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(tz.initializeTimeZones);

  test('the app loads the zone database that has alias names', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("package:timezone/data/latest_all.dart"));
  });

  test('device zones that are aliases of another zone resolve', () {
    for (final name in [
      'Asia/Kuwait',
      'Asia/Bahrain',
      'Asia/Muscat',
      'Asia/Aden',
      'Asia/Kuala_Lumpur',
      'Africa/Addis_Ababa',
      'Africa/Dakar',
      'Asia/Calcutta',
      'Europe/Amsterdam',
      'US/Eastern',
    ]) {
      expect(getLocation(name).name, name);
    }
  });

  test('UTC is accepted only when the clock agrees', () {
    expect(
      verifiedDeviceTimezone('Etc/UTC', deviceOffset: Duration.zero).name,
      'Etc/UTC',
    );
    expect(
      () =>
          verifiedDeviceTimezone('UTC', deviceOffset: const Duration(hours: 3)),
      throwsA(isA<FalseUtcTimezone>()),
    );
    // Another zone is trusted even if this machine's rules are older.
    expect(
      verifiedDeviceTimezone(
        'Africa/Cairo',
        deviceOffset: const Duration(hours: 2),
      ).name,
      'Africa/Cairo',
    );
  });
}
