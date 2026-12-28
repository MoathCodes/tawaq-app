import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/today/today_adhkar_card.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';

import '../../support/fortress_harness.dart';

void main() {
  late HisnClient client;
  setUpAll(() async => client = await openAdhkar());
  tearDownAll(() => client.close());

  final leave = <String, Future<void> Function(WidgetTester)>{
    'X': (tester) => tester.tap(find.byIcon(FLucideIcons.x)),
    'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
  };
  for (final MapEntry(key: name, value: close) in leave.entries) {
    testWidgets('$name ends reading begun on Today back on Today', (
      tester,
    ) async {
      final app = await FortressHarness.pump(
        tester,
        client: client,
        path: '/prayer',
        today: (_) => const Center(
          child: SizedBox(width: 360, height: 240, child: TodayAdhkarCard()),
        ),
      );
      // Twice, so that coming back leaves nothing behind.
      for (var round = 0; round < 2; round++) {
        await tester.tap(find.byKey(const ValueKey('today-adhkar-0')));
        await tester.pumpAndSettle();
        expect(find.byType(FortressFocusReadingView), findsOneWidget);
        await close(tester);
        await tester.pumpAndSettle();
        expect(app.path, '/prayer');
      }
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('a chapter chosen elsewhere shows on a narrow page', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      path: '/prayer',
      size: const Size(560, 850),
      today: (_) => const SizedBox.shrink(),
    );
    app.container
        .read(fortressScreenControllerProvider.notifier)
        .openChapter(28);
    app.router.go(kFortressPath);
    await tester.pumpAndSettle();
    expect(
      find.byType(FortressCategoryDetailView).hitTestable(),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the counter opened from Today goes back there', (tester) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      path: '/prayer',
      today: (_) => const Center(
        child: SizedBox(width: 360, height: 240, child: TodayAdhkarCard()),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('today-tasbih')));
    await tester.pumpAndSettle();
    expect(app.path, kTasbihPath);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(app.path, '/prayer');
    await tester.pump(const Duration(seconds: 1));
  });
}
