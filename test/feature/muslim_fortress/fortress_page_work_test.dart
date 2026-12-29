import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/fortress_favorite_toggle.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_library.dart';

import '../../support/fortress_harness.dart';

/// What the adhkar pages leave out, so they open fast.
void main() {
  late HisnClient client;
  setUpAll(() async => client = await openAdhkar());
  tearDownAll(() => client.close());

  const settings = FortressScreenState(defaultBookmarksSeeded: true);

  testWidgets('a chapter gets its bookmark button when it is pointed at', (
    tester,
  ) async {
    await FortressHarness.pump(tester, client: client, settings: settings);
    final inLibrary = find.descendant(
      of: find.byType(FortressLibrary),
      matching: find.byType(FortressFavoriteToggle),
    );
    expect(inLibrary, findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    // The heading of a shelf is its first text, its first chapter the second.
    final chapter = find
        .descendant(
          of: find.byType(FortressLibrary),
          matching: find.byType(Text),
        )
        .at(1);
    await tester.ensureVisible(chapter);
    await tester.pumpAndSettle();
    await mouse.moveTo(tester.getCenter(chapter));
    await tester.pumpAndSettle();
    expect(inLibrary, findsOneWidget);
  }, semanticsEnabled: false);

  testWidgets('Shift+Tab stops at a bookmark button that was not built yet', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      settings: settings,
    );
    final chapters = find.descendant(
      of: find.byType(FortressLibrary),
      matching: find.bySubtype<FTappable>(),
    );
    // Stand on the second chapter and go back.
    final second = find.descendant(
      of: chapters.at(1),
      matching: find.byType(Text),
    );
    await tester.ensureVisible(second.first);
    await tester.pumpAndSettle();
    Focus.of(tester.element(second.first)).requestFocus();
    await tester.pumpAndSettle();
    final toggles = find.descendant(
      of: find.byType(FortressLibrary),
      matching: find.byType(FortressFavoriteToggle),
    );
    expect(toggles, findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pumpAndSettle();
    // The stop before it is the button of a chapter in the next column.
    expect(toggles, findsNWidgets(2));
    expect(
      primaryFocus!.context!
          .findAncestorWidgetOfExactType<FortressFavoriteToggle>(),
      isNotNull,
    );

    Set<int> saved() => app.container
        .read(fortressScreenSettingsProvider)
        .requireValue
        .favoriteChapterIds
        .toSet();
    final before = saved();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(saved().difference(before), hasLength(1));
  }, semanticsEnabled: false);

  testWidgets('a screen reader started later finds every bookmark button', (
    tester,
  ) async {
    await FortressHarness.pump(tester, client: client, settings: settings);
    expect(find.byType(FortressFavoriteToggle), findsNothing);

    final reader = tester.ensureSemantics();
    await tester.pumpAndSettle();
    expect(find.byType(FortressFavoriteToggle), findsAtLeastNWidgets(5));
    reader.dispose();
  }, semanticsEnabled: false);

  testWidgets('a long chapter builds only the adhkar near the window', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      settings: settings,
    );
    final longest = app.container
        .read(fortressRepositoryProvider)
        .requireValue
        .loadChapters()
        .reduce((a, b) => a.supplicationCount > b.supplicationCount ? a : b);
    app.container
        .read(fortressScreenControllerProvider.notifier)
        .openChapter(longest.chapterId);
    await tester.pumpAndSettle();
    expect(longest.supplicationCount, greaterThan(20));
    expect(
      tester.widgetList(find.byType(FortressDuaPreviewCard)).length,
      inInclusiveRange(1, 12),
    );
  });
}
