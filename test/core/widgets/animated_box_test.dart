import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
    bool chosen = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: FTheme(
        data: buildAppTheme(
          palette: AppPalette.neutral,
          themeMode: mode,
          touch: false,
          textScale: 1,
        ),
        motion: const FThemeMotion(duration: Duration.zero),
        child: Builder(
          builder: (context) => AnimatedBox(
            duration: const Duration(milliseconds: 100),
            decoration: BoxDecoration(
              color: chosen
                  ? context.theme.colors.primary
                  : context.theme.colors.card,
            ),
          ),
        ),
      ),
    ),
  );

  Color shown(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(find.byType(DecoratedBox).last).decoration
              as BoxDecoration)
          .color!;
  FColors colors(WidgetTester tester) =>
      tester.element(find.byType(AnimatedBox)).theme.colors;

  testWidgets('a new theme colours the box at once', (tester) async {
    await pump(tester);
    final light = shown(tester);
    await pump(tester, mode: ThemeMode.dark);
    await tester.pump(const Duration(milliseconds: 1));
    expect(colors(tester).card, isNot(light));
    expect(shown(tester), colors(tester).card);
  });

  testWidgets('a new state eases in, also after a new theme', (tester) async {
    await pump(tester);
    await pump(tester, mode: ThemeMode.dark);
    await tester.pumpAndSettle();
    await pump(tester, mode: ThemeMode.dark, chosen: true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(shown(tester), isNot(colors(tester).card));
    expect(shown(tester), isNot(colors(tester).primary));
    await tester.pumpAndSettle();
    expect(shown(tester), colors(tester).primary);
  });

  test('boxes that change colour are AnimatedBoxes', () {
    final plain = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('core/widgets/animated_box.dart') &&
            file.readAsStringSync().contains('AnimatedContainer('))
          file.path,
    ];
    expect(
      plain,
      isEmpty,
      reason:
          'Use AnimatedBox: an AnimatedContainer shows the old '
          'theme behind the new text while it catches up.',
    );
  });
}
