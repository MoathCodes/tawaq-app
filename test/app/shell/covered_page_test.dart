import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/shell/covered_page.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_drawer.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  testWidgets('the listening view keeps keys and screen readers off the page', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: CoveredPage(
            child: TextButton(
              autofocus: true,
              onPressed: () => pressed++,
              child: const Text('Log a prayer'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    Future<void> pressEnter() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    final view = ProviderScope.containerOf(
      tester.element(find.byType(CoveredPage)),
    ).read(listeningViewProvider.notifier);

    view.open();
    await tester.pumpAndSettle();
    await pressEnter();
    expect(pressed, 0);
    expect(find.semantics.byLabel('Log a prayer'), findsNothing);

    view.close();
    await tester.pumpAndSettle();
    await pressEnter();
    expect(pressed, 1);
    expect(find.semantics.byLabel('Log a prayer'), findsOne);
  });

  for (final (name, page) in <(String, Widget Function(VoidCallback))>[
    (
      'the page',
      (VoidCallback back) => PageKeys(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): back},
        child: const Focus(autofocus: true, child: SizedBox()),
      ),
    ),
    (
      'a panel of the page',
      (VoidCallback back) => CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): back},
        child: const Focus(autofocus: true, child: SizedBox()),
      ),
    ),
  ]) {
    testWidgets('one Escape closes the player and leaves $name alone', (
      tester,
    ) async {
      var left = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: FTheme(
              data: buildAppTheme(
                palette: AppPalette.neutral,
                themeMode: ThemeMode.light,
                touch: false,
                textScale: 1,
              ),
              child: Stack(
                children: [
                  CoveredPage(child: page(() => left++)),
                  Consumer(
                    builder: (_, ref, _) => RecitationDrawerSurface(
                      open: ref.watch(recitationDrawerProvider),
                      onClose: ref
                          .read(recitationDrawerProvider.notifier)
                          .close,
                      child: const SizedBox(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CoveredPage)),
      );
      container.read(recitationDrawerProvider.notifier).open();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(container.read(recitationDrawerProvider), isFalse);
      expect(left, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(left, 1);
    });
  }
}
