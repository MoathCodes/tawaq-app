import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/shell/covered_page.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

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
}
