import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  testWidgets('Escape closes a menu opened with the mouse, every time', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: buildAppTheme(
            palette: AppPalette.neutral,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          // The page holds the focus, as the reader does for its shortcuts.
          child: Focus(
            autofocus: true,
            child: Center(
              child: PopoverFocus(
                builder: (focus) => FPopoverMenu(
                  focusNode: focus,
                  menuBuilder: (_, _, _) => [
                    FItemGroup(
                      children: [
                        FItem(title: const Text('Choice'), onPress: () {}),
                      ],
                    ),
                  ],
                  builder: (_, popover, _) => GestureDetector(
                    onTap: () => focus.toggle(popover),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Choice'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Choice'), findsNothing);
    }
  });

  testWidgets('a click outside only closes the menu', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: buildAppTheme(
            palette: AppPalette.neutral,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: Column(
            children: [
              PopoverFocus(
                builder: (focus) => FPopoverMenu(
                  focusNode: focus,
                  groupId: focus,
                  menuBuilder: (_, popover, _) => [
                    FItemGroup(
                      children: [
                        FItem(
                          title: const Text('Choice'),
                          onPress: () {
                            pressed += 10;
                            popover.hide();
                          },
                        ),
                      ],
                    ),
                  ],
                  builder: (_, popover, _) => GestureDetector(
                    onTap: () => focus.toggle(popover),
                    child: const Text('Open'),
                  ),
                ),
              ),
              const SizedBox(height: 300),
              GestureDetector(
                onTap: () => pressed++,
                child: const Text('Under the menu'),
              ),
            ],
          ),
        ),
      ),
    );
    Future<void> click(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await click('Open');
    await click('Under the menu');
    expect(find.text('Choice'), findsNothing);
    expect(pressed, 0);
    await click('Under the menu');
    expect(pressed, 1);
    // Its own choices and its button still hear the click.
    await click('Open');
    await click('Choice');
    expect(pressed, 11);
    await click('Open');
    await click('Open');
    expect(find.text('Choice'), findsNothing);
  });
}
