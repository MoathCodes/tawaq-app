import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/today/today_adhkar_card.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/adhkar_day_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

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
    await tester.tap(find.byIcon(FLucideIcons.x));
    await tester.pumpAndSettle();
    expect(app.path, '/prayer');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the counter has the keyboard after a reading', (tester) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      path: '/prayer',
      today: (_) => const Center(
        child: SizedBox(width: 360, height: 240, child: TodayAdhkarCard()),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('today-adhkar-0')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(app.path, '/prayer');

    await tester.tap(find.byKey(const ValueKey('today-tasbih')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(app.counts.rows.values.single.count, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(app.path, '/prayer');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a reading still open below leaves the counter its keys', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      path: '/prayer',
      today: (_) => const SizedBox.shrink(),
    );
    app.container.read(fortressScreenControllerProvider.notifier)
      ..openChapter(28)
      ..startFocusReading();
    app.router.go(kTasbihPath);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(app.counts.rows.values.single.count, 1);

    // The reading takes the keyboard once it is on top.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(app.path, kFortressPath);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(FortressFocusReadingView), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the page gets the keyboard back from the listening view', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      path: '/prayer',
      today: (_) => const SizedBox.shrink(),
    );
    final listening = app.container.read(listeningViewProvider.notifier);
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    // The tray opens the reading a second time, from under the view.
    for (var round = 0; round < 2; round++) {
      app.container.read(fortressScreenControllerProvider.notifier)
        ..openChapter(28)
        ..startFocusReading();
      listening.close();
      app.router.go('$kFortressPath?from-today=true');
      await tester.pumpAndSettle();
      expect(find.byType(FortressFocusReadingView), findsOneWidget);
      if (round == 0) {
        listening.open();
        await tester.pumpAndSettle();
      }
    }
    await press(LogicalKeyboardKey.escape);
    expect(app.path, '/prayer');

    // So does the end of a reading.
    app.container
        .read(fortressScreenControllerProvider.notifier)
        .startFocusReading(initialIndex: 0);
    app.router.go('$kFortressPath?from-today=true');
    await tester.pumpAndSettle();
    bool done() =>
        app.container.read(chapterProgressProvider(28))?.done ?? false;
    for (var i = 0; i < 20 && !done(); i++) {
      await press(LogicalKeyboardKey.space);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }
    expect(done(), isTrue);
    listening.open();
    await tester.pumpAndSettle();
    listening.close();
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.escape);
    expect(app.path, '/prayer');

    app.router.go('$kTasbihPath?from-today=true');
    await tester.pumpAndSettle();
    listening.open();
    await tester.pumpAndSettle();
    listening.close();
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.space);
    expect(app.counts.rows.values.single.count, 1);
    await press(LogicalKeyboardKey.escape);
    expect(app.path, '/prayer');
    await tester.pump(const Duration(seconds: 1));
  });
}
