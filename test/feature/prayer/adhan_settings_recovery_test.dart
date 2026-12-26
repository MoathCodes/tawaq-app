import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';

void main() {
  test('one value from a later version keeps the other alert settings', () {
    final saved = AdhanSettings.defaults()
        .copyWith(
          muteAll: true,
          volume: 25,
          adhanModes: {Prayer.fajr: ScheduleAlertMode.off},
        )
        .toJson();
    final json = {
      ...saved,
      'enabled': {...saved['enabled'] as Map<String, Object?>, 'witr': 'sound'},
      'sound': 'a_future_adhan',
      'iqamahSound': 'a_future_iqamah',
      'alertPosition': 'bottom_end',
    };

    final settings = AdhanSettings.fromJson(json);

    expect(settings.muteAll, isTrue);
    expect(settings.volume, 25);
    expect(settings.adhanModes, {Prayer.fajr: ScheduleAlertMode.off});
    expect(settings.sound, AdhanSound.misharyAlafasi);
    expect(settings.iqamahSound, IqamahSound.misharyAlafasi);
    expect(settings.alertPosition, AdhanAlertPosition.topEnd);
  });
}
