import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/onboarding/onboarding_scaffold.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  final themes = {
    for (final textScale in [1.0, 1.35])
      textScale: buildAppTheme(
        palette: AppPalette.manuscript,
        themeMode: ThemeMode.light,
        touch: false,
        textScale: textScale,
      ),
  };

  Future<void> show(
    WidgetTester tester,
    int step, {
    required Size size,
    String language = 'en',
    double textScale = 1,
    bool still = false,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: still),
              child: FTheme(
                data: themes[textScale]!,
                child: OnboardingScaffold(
                  stepKey: step,
                  stepIndex: step,
                  stepCount: 5,
                  title: 'Title $step',
                  slideDirection: 1,
                  stepContent: SizedBox(
                    height: 900,
                    child: Text('Content $step'),
                  ),
                  navigation: Text('Buttons $step'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final (language, size, textScale) in [
    ('en', const Size(1440, 900), 1.0),
    ('ar', const Size(800, 600), 1.0),
    ('en', const Size(800, 600), 1.35),
  ]) {
    testWidgets('every step fits, there and back, in $language at '
        '${size.width.round()} with text at $textScale', (tester) async {
      for (final step in [0, 1, 2, 3, 4, 3, 0]) {
        await show(
          tester,
          step,
          size: size,
          language: language,
          textScale: textScale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'step $step');
        final buttons = tester.getRect(find.text('Buttons $step'));
        expect(find.text('Title $step'), findsOneWidget);
        expect(find.text('Content $step'), findsOneWidget);
        if (step > 0) {
          // The buttons stay in view however long the step is.
          expect(buttons.bottom, lessThanOrEqualTo(size.height));
          expect(
            tester.getRect(find.text('Title $step')).bottom,
            lessThan(tester.getRect(find.text('Content $step')).top),
          );
        }
      }
    });
  }

  testWidgets('with reduced motion the next step is there at once', (
    tester,
  ) async {
    await show(tester, 0, size: const Size(1440, 900), still: true);
    await show(tester, 1, size: const Size(1440, 900), still: true);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Content 0'), findsNothing);
    final sky = tester.getRect(find.byType(SkyScene));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(SkyScene)), sky);
  });
}
