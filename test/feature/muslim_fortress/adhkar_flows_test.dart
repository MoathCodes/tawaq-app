import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/screens/muslim_fortress_screen.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_window.dart';

import '../../support/fortress_harness.dart';

/// Every way a person closes a dialog.
final _closers = <String, Future<void> Function(WidgetTester)>{
  'X': (tester) => tester.tap(
    find
        .descendant(
          of: find.byType(TawaqDialogShell).last,
          matching: find.byIcon(FLucideIcons.x),
        )
        .last,
  ),
  'a click outside': (tester) => tester.tapAt(const Offset(5, 5)),
  'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
  'Back': (tester) => tester.binding.handlePopRoute(),
};

void main() {
  late HisnClient client;
  setUpAll(() async => client = await openAdhkar());
  tearDownAll(() => client.close());

  final dialogs = find.byType(TawaqDialogShell);

  final home = find
      .descendant(
        of: find.byKey(const PageStorageKey('fortress-home')),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  /// Chooses the round length [label] from its menu.
  Future<void> target(WidgetTester tester, String label) async {
    await tester.tap(find.byKey(const ValueKey('tasbih-target')));
    await tester.pumpAndSettle();
    await tap(tester, label);
  }

  Future<void> reset(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('tasbih-reset')));
    await tester.pumpAndSettle();
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('the language changes on the tasbih without errors', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = await FortressHarness.pump(tester, client: client);
    // The Fortress stays open underneath, with its side panel.
    await tap(tester, app.l10n.fortressTasbih);
    expect(app.path, kTasbihPath);
    for (final language in ['ar', 'en']) {
      app.container.read(localeProvider.notifier).setLocale(Locale(language));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: language);
      await tester.pumpAndSettle();
      expect(find.text(app.l10n.fortressTasbihChange), findsOneWidget);
    }
    // Lets the short timers of the closed page run out.
    await tester.pump(const Duration(seconds: 1));
    semantics.dispose();
  });

  for (final language in ['en', 'ar']) {
    testWidgets('tasbih dialogs close every way and open again ($language)', (
      tester,
    ) async {
      final app = await FortressHarness.pump(
        tester,
        client: client,
        path: kTasbihPath,
        language: language,
      );
      for (final label in [
        app.l10n.fortressTasbihChange,
        app.l10n.fortressTasbihOther,
      ]) {
        for (final MapEntry(key: way, value: close) in _closers.entries) {
          await (label == app.l10n.fortressTasbihOther
              ? target(tester, label)
              : tap(tester, label));
          expect(dialogs, findsOneWidget, reason: label);
          await close(tester);
          await tester.pumpAndSettle();
          expect(dialogs, findsNothing, reason: '$label by $way');
          expect(app.path, kTasbihPath, reason: 'the page stays open');
        }
      }
      expect(app.counts.rows, isEmpty, reason: 'closing changes nothing');
      // The page's own Escape goes back to the Fortress.
      await key(tester, LogicalKeyboardKey.escape);
      expect(app.path, kFortressPath);
    });

    testWidgets('the dhikr editor never drops typed text ($language)', (
      tester,
    ) async {
      final app = await FortressHarness.pump(
        tester,
        client: client,
        language: language,
      );
      app.container
          .read(fortressScreenControllerProvider.notifier)
          .openChapter(kOwnAdhkarChapterId);
      await tester.pumpAndSettle();
      expect(find.text(app.l10n.fortressOwnEmptyTitle), findsOneWidget);

      for (final MapEntry(key: way, value: close) in _closers.entries) {
        await tap(tester, app.l10n.fortressOwnAdd);
        expect(dialogs, findsOneWidget);
        await close(tester);
        await tester.pumpAndSettle();
        expect(dialogs, findsNothing, reason: 'empty, by $way');

        await tap(tester, app.l10n.fortressOwnAdd);
        await tester.enterText(find.byType(EditableText).first, 'text');
        await tester.pumpAndSettle();
        await close(tester);
        await tester.pumpAndSettle();
        expect(dialogs, findsNWidgets(2), reason: 'asks first, by $way');
        // Closing the question the same way keeps the text.
        await close(tester);
        await tester.pumpAndSettle();
        expect(find.text('text'), findsOneWidget);
        await tap(tester, app.l10n.cancel);
        await tap(tester, app.l10n.fortressOwnDiscard);
        expect(dialogs, findsNothing);
      }
      expect(app.own.rows, isEmpty);
    });
  }

  testWidgets('own adhkar: add, edit, move, delete, undo, find, read', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      own: [ownDhikr(0, 'الأول'), ownDhikr(1, 'الثاني', repeat: 2)],
    );
    final l10n = app.l10n;
    List<String> texts() => [
      for (final dhikr
          in app.own.rows.values.toList()
            ..sort((a, b) => a.position.compareTo(b.position)))
        dhikr.text,
    ];

    await tap(tester, l10n.fortressOwnAdhkar);
    await tap(tester, l10n.fortressOwnAdd);
    // Nothing to save without a text.
    await tap(tester, l10n.save);
    expect(dialogs, findsOneWidget);
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '  الثالث ');
    await tester.enterText(fields.at(1), '٣٣');
    await tester.enterText(fields.at(2), 'كتاب');
    await tester.enterText(fields.at(3), 'ملاحظة');
    await tester.pumpAndSettle();
    await tap(tester, l10n.save);
    expect(dialogs, findsNothing);
    final added = app.own.rows.values.last;
    expect(
      (added.text, added.repeatCount, added.source, added.note),
      ('الثالث', 33, 'كتاب', 'ملاحظة'),
    );

    await tester.tap(find.byIcon(FLucideIcons.arrowUp).last);
    await tester.pumpAndSettle();
    expect(texts(), ['الأول', 'الثالث', 'الثاني']);

    await tester.tap(find.byIcon(FLucideIcons.pencil).first);
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(0), 'المعدّل');
    await tester.pumpAndSettle();
    await tap(tester, l10n.save);
    expect(texts(), ['المعدّل', 'الثالث', 'الثاني']);

    await tester.tap(find.byIcon(FLucideIcons.trash2).at(1));
    await tester.pumpAndSettle();
    expect(texts(), ['المعدّل', 'الثاني']);
    await tap(tester, l10n.fortressUndo);
    expect(texts(), ['المعدّل', 'الثالث', 'الثاني']);

    // Search without marks finds it, and opens it for counting.
    await tester.tap(find.byKey(const ValueKey('fortress-chapter-back')));
    await tester.pumpAndSettle();
    await tester.enterText(fields.first, 'المعدل');
    // The field starts its wait in the frame after the typing.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(' · ${l10n.fortressOwnNotice}'));
    await tester.pumpAndSettle();
    expect(find.byType(FortressFocusReadingView), findsOneWidget);
    await key(tester, LogicalKeyboardKey.space);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget, reason: 'counted and moved on');

    // Sharing says whose words these are.
    await tap(tester, l10n.fortressShare);
    expect(find.byType(FortressShareWindow), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(MuslimFortressScreen), findsOneWidget);
  });

  testWidgets('own adhkar that cannot be read leave the others usable', (
    tester,
  ) async {
    final app = await FortressHarness.pump(
      tester,
      client: client,
      own: [ownDhikr(0, 'الأول')],
      brokenOwn: true,
    );
    final others = find.text('أدعية من السنة النبوية');
    await tester.scrollUntilVisible(others, 400, scrollable: home);
    expect(others, findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(app.l10n.fortressOwnAdhkar),
      -400,
      scrollable: home,
    );
    await tap(tester, app.l10n.fortressOwnAdhkar);
    expect(find.text(app.l10n.fortressOwnLoadFailed), findsOneWidget);
    app.own.broken = false;
    await tap(tester, app.l10n.fortressRetry);
    expect(find.text('الأول'), findsOneWidget);
  });

  testWidgets('tasbih counts by click and key, with undo, reset and target', (
    tester,
  ) async {
    final app = await FortressHarness.pump(tester, client: client);
    final l10n = app.l10n;
    await tap(tester, l10n.fortressTasbih);
    expect(app.path, kTasbihPath);
    ({int count, int total, int day, int target}) row([String id = '86']) {
      final row = app.counts.rows[id]!;
      return (
        count: row.count,
        total: row.total,
        day: row.dayCount,
        target: row.target,
      );
    }

    final dial = find.byKey(const ValueKey('fortress-counter'));
    await tester.tap(dial);
    await tester.pumpAndSettle();
    expect(row(), (count: 1, total: 1, day: 1, target: 33));
    await key(tester, LogicalKeyboardKey.space);
    await key(tester, LogicalKeyboardKey.enter);
    expect(row().count, 3);
    // A held key counts once.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(row().count, 4);
    await key(tester, LogicalKeyboardKey.backspace);
    expect(row(), (count: 3, total: 3, day: 3, target: 33));

    await reset(tester);
    expect(row(), (count: 0, total: 3, day: 3, target: 33));
    await key(tester, LogicalKeyboardKey.space);
    expect(row().count, 1, reason: 'Space counts after another button');
    await tap(tester, l10n.fortressUndo);
    expect(row(), (count: 4, total: 4, day: 4, target: 33));

    // Undo in the toast still works after leaving the page.
    await reset(tester);
    expect(row().count, 0);
    app.router.go(kFortressPath);
    await tester.pumpAndSettle();
    expect(app.path, isNot(kTasbihPath));
    await tap(tester, l10n.fortressUndo);
    expect(row(), (count: 4, total: 4, day: 4, target: 33));
    await tap(tester, l10n.fortressTasbih);

    // Tab reaches a button, which keeps its own Space.
    await target(tester, l10n.fortressTasbihNoTarget);
    expect(row().target, 0);
    String? focusedLabel() {
      final focused = FocusManager.instance.primaryFocus!.context!;
      final texts = find
          .descendant(
            of: find.byElementPredicate((element) => element == focused),
            matching: find.byType(Text),
          )
          .evaluate();
      return texts.length == 1 ? (texts.single.widget as Text).data : null;
    }

    final button =
        '${l10n.fortressTasbihTarget}: ${l10n.fortressTasbihNoTarget}';
    for (var i = 0; i < 30 && focusedLabel() != button; i++) {
      await key(tester, LogicalKeyboardKey.tab);
    }
    expect(focusedLabel(), button);
    await key(tester, LogicalKeyboardKey.space);
    expect(row().count, 4, reason: 'the button took the key');
    await tap(tester, '99');
    expect(row(), (count: 4, total: 4, day: 4, target: 99));

    await target(tester, l10n.fortressTasbihOther);
    await tester.enterText(find.byType(EditableText).last, '7');
    await tester.pumpAndSettle();
    await tap(tester, l10n.save);
    expect(row().target, 7);
    for (var i = 0; i < 4; i++) {
      await key(tester, LogicalKeyboardKey.space);
    }
    expect(find.text('/ 7'), findsOneWidget);
    expect(row().count % 7, 1, reason: 'a second round');
    expect(find.text(l10n.fortressTasbihRounds(1)), findsOneWidget);

    // Write a phrase, count it, and find it in the user's own adhkar.
    await tap(tester, l10n.fortressTasbihChange);
    await tap(tester, l10n.fortressTasbihWrite);
    await tester.enterText(find.byType(EditableText).first, 'ذكري أنا');
    await tester.pumpAndSettle();
    await tap(tester, l10n.save);
    expect(dialogs, findsNothing);
    expect(find.text('ذكري أنا'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.space);
    expect(row(app.own.rows.keys.single).total, 1);
    expect(row().total, 8, reason: 'the other phrase keeps its own count');

    // Leaving and coming back opens the same phrase with its count.
    await key(tester, LogicalKeyboardKey.escape);
    await tap(tester, l10n.fortressTasbih);
    expect(find.text('ذكري أنا'), findsOneWidget);
    expect(find.text('/ 33'), findsOneWidget);
    expect(row(app.own.rows.keys.single).count, 1);

    // A full disk is reported, and the count shows what is stored.
    app.counts.broken = true;
    await key(tester, LogicalKeyboardKey.space);
    expect(find.text(l10n.fortressTasbihSaveFailed), findsOneWidget);
  });
}
