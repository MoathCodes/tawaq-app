import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/reminder_section.dart';

import '../prayer/calendar/prayer_page_harness.dart';

void main() {
  setUpAll(() async {
    await preparePrayerPages();
    await loadAppFonts();
  });

  for (final (language, width, scale) in [
    ('en', 1100.0, 1.0),
    ('ar', 1100.0, 1.0),
    ('en', 620.0, 1.3),
    ('ar', 620.0, 1.3),
  ]) {
    testWidgets('chooses every reminder in $language at $width', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        language: language,
        path: '/prayer',
        size: Size(width, 1500),
        textScale: scale,
        prayerPage: (_) => const SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: ReminderSettingsSection(),
        ),
      );
      await page.container.read(reminderSettingsProvider.future);
      await pumpFrames(tester);
      ReminderSettings saved() =>
          page.container.read(reminderSettingsProvider).requireValue;
      expect(saved(), ReminderSettings.defaults());

      final switches = find.byType(FSwitch);
      expect(switches, findsNWidgets(7));
      for (var i = 0; i < 7; i++) {
        // The switch itself sits at the start of its row.
        await tester.tapAt(
          language == 'ar'
              ? tester.getTopRight(switches.at(i)) + const Offset(-24, 18)
              : tester.getTopLeft(switches.at(i)) + const Offset(24, 18),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.byWidgetPredicate((w) => w is FSelect<int>));
      await pumpFrames(tester);
      final folder = Platform.environment['TAWAQ_SHOTS'];
      Future<void> capture(String state) async {
        if (folder == null) return;
        await page.capture(
          tester,
          '$folder/reminders-$language-${width.toInt()}-$state.png',
        );
      }

      await capture('open');
      await tester.tap(
        find.text(language == 'ar' ? 'قبله بـ ١٠ دقائق' : '10 minutes before'),
      );
      await pumpFrames(tester);
      await capture('on');
      expect(
        saved(),
        const ReminderSettings(
          beforeAdhanMinutes: 10,
          morningAdhkar: true,
          eveningAdhkar: true,
          fridayKahf: true,
          fastMondayThursday: true,
          fastWhiteDays: true,
          fastAshura: true,
          fastArafah: true,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
