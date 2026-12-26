// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/hijri_adjustment_settings.dart';

import '../prayer/calendar/prayer_page_harness.dart';

void main() {
  setUpAll(preparePrayerPages);

  for (final (language, zero, ahead, behind) in [
    ('en', 'No change', '2 days ahead', '2 days behind'),
    ('ar', 'بلا تعديل', 'متقدم يومين', 'متأخر يومين'),
  ]) {
    testWidgets('moves the Hijri date two days at most in $language', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        language: language,
        path: '/prayer',
        size: const Size(900, 760),
        prayerPage: (_) => const HijriAdjustmentSettings(),
      );
      String value() => tester
          .widget<Text>(find.byKey(const ValueKey('hijri-adjustment-value')))
          .data!;
      int saved() => page.container
          .read(prayerSettingsProvider)
          .requireValue
          .hijriAdjustmentDays;
      Future<void> tap(IconData icon, int times) async {
        for (var i = 0; i < times; i++) {
          await tester.tap(find.byIcon(icon));
          await pumpFrames(tester);
        }
      }

      expect(value(), zero);
      final before = page.container.read(hijriClockProvider);

      await tap(FLucideIcons.plus, 4);
      expect((value(), saved()), (ahead, 2));
      final after = page.container.read(hijriClockProvider);
      expect(after, isNot(before));
      // The line under the buttons shows the new date at once.
      expect(find.textContaining(after), findsOneWidget);

      await tap(FLucideIcons.minus, 6);
      expect((value(), saved()), (behind, -2));

      await tap(FLucideIcons.plus, 2);
      expect((value(), saved()), (zero, 0));
      expect(page.container.read(hijriClockProvider), before);
    });
  }
}
