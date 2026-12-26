import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/settings/domain/use_cases/calculation_method_form.dart';
import 'package:timezone/data/latest_all.dart' as tz;

CalculationMethodFieldValues _values(
  CalculationMethod method, {
  double? fajrAngle,
}) {
  final base = calculationMethodFieldValues(method);
  return CalculationMethodFieldValues(
    fajrAngle: fajrAngle ?? base.fajrAngle,
    ishaAngle: base.ishaAngle,
    ishaInterval: base.ishaInterval,
    maghribAngle: base.maghribAngle,
    madhab: base.madhab,
    highLatitudeRule: base.highLatitudeRule,
    adjustments: base.adjustments,
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  test('angles the engine rejects are never built', () {
    const base = CalculationMethod.egyptian;
    for (final angle in [0.0, -1.0, 45.0]) {
      expect(
        () => buildCalculationMethod(
          base: base,
          values: _values(base, fajrAngle: angle),
        ),
        throwsArgumentError,
      );
    }
    expect(
      buildCalculationMethod(
        base: base,
        values: _values(base, fajrAngle: 12),
      ).fajrAngle,
      12,
    );
    expect(
      () => buildCalculationMethod(
        base: CalculationMethod.other,
        values: _values(CalculationMethod.other),
      ),
      throwsArgumentError,
    );
  });

  test('reset returns an edited method to its preset', () {
    expect(
      calculationMethodPreset(
        CalculationMethod.egyptian.copyWith(
          fajrAngle: 12,
          madhab: Madhab.hanafi,
        ),
      ),
      CalculationMethod.egyptian,
    );
    expect(
      calculationMethodPreset(CalculationMethod.other),
      CalculationMethod.ummAlQura,
    );
  });

  test('a saved empty method is reported instead of replaced', () {
    final settings = PrayerSettings.defaultSettings();
    expect(settings.isMethodReady, isTrue);
    final saved = PrayerSettings.fromJson(
      settings.copyWith(method: CalculationMethod.other).toJson(),
    );
    expect(saved.method, isA<OtherCalculationMethod>());
    expect(saved.isMethodReady, isFalse);
  });
}
