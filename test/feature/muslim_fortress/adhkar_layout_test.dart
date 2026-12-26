import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_dialog.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_study_panel.dart';

import '../../support/fortress_harness.dart';
import '../../support/quran_study_harness.dart' show loadStudyFonts;

/// Every page at every width, in both languages, with long text and large
/// type. An overflow fails the test. `TAWAQ_SHOTS` saves the pictures.
void main() {
  late HisnClient client;
  setUpAll(() async {
    await loadStudyFonts();
    client = await openAdhkar();
  });
  tearDownAll(() => client.close());

  final own = [
    ownDhikr(0, 'نص قصير كتبه المستخدم', repeat: 7, note: 'بعد الفجر'),
    ownDhikr(
      1,
      'نص طويل كتبه المستخدم ليظهر في أكثر من سطر. ' * 9,
      repeat: 1000,
      source: 'كتاب من مكتبتي، الصفحة 12',
      note: 'ملاحظة طويلة لا تتسع في سطر واحد. ' * 4,
    ),
    ownDhikr(2, 'An English note the user keeps with the others.'),
  ];
  final counts = [
    TasbihCount(
      phraseId: 111,
      count: 217,
      target: 100,
      total: 1234567,
      day: '2026-03-01',
      dayCount: 217,
      lastUsedAt: DateTime(2026, 3),
    ),
  ];

  for (final (width, height, theme, scale) in [
    (1440.0, 900.0, ThemeMode.light, 1.0),
    (900.0, 700.0, ThemeMode.dark, 1.0),
    (480.0, 800.0, ThemeMode.light, 1.0),
    (1440.0, 900.0, ThemeMode.dark, 1.5),
    (480.0, 800.0, ThemeMode.dark, 1.5),
  ]) {
    for (final language in ['en', 'ar']) {
      final name = '$language-${width.round()}-${theme.name}-$scale';

      Future<FortressHarness> open(
        WidgetTester tester, {
        String path = kFortressPath,
        FortressSidebarTab tab = FortressSidebarTab.collections,
      }) => FortressHarness.pump(
        tester,
        client: client,
        path: path,
        language: language,
        size: Size(width, height),
        theme: theme,
        textScale: scale,
        own: own,
        counts: counts,
        settings: FortressScreenState(
          sidebarTab: tab,
          favoriteChapterIds: const [kOwnAdhkarChapterId, 1101, 27],
          defaultBookmarksSeeded: true,
        ),
      );

      testWidgets('collections, own adhkar and search at $name', (
        tester,
      ) async {
        final app = await open(tester);
        await app.capture(tester, 'browse-$name');
        expect(tester.takeException(), isNull);

        final session = app.container.read(
          fortressScreenControllerProvider.notifier,
        );
        for (final chapter in [1001, 1101, 1301, kOwnAdhkarChapterId]) {
          session.openChapter(chapter);
          await tester.pumpAndSettle();
          await app.capture(tester, 'chapter-$chapter-$name');
          expect(tester.takeException(), isNull, reason: '$chapter');
        }
        final more = find.descendant(
          of: find.byType(FortressDuaPreviewCard).first,
          matching: find.byIcon(FLucideIcons.chevronDown),
        );
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        await app.capture(tester, 'expanded-$name');
        expect(tester.takeException(), isNull);
        if (width >= 900) {
          session.setQuery('المستخدم');
          await tester.pumpAndSettle();
          await app.capture(tester, 'search-$name');
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('focus reading at $name', (tester) async {
        final app = await open(tester);
        final session = app.container.read(
          fortressScreenControllerProvider.notifier,
        );
        for (final (chapter, index) in [
          (1001, 5),
          (1101, 3),
          (kOwnAdhkarChapterId, 1),
        ]) {
          session
            ..openChapter(chapter)
            ..startFocusReading(initialIndex: index);
          await tester.pumpAndSettle();
          await app.capture(tester, 'focus-$chapter-$name');
          expect(tester.takeException(), isNull, reason: '$chapter');
        }
      });

      testWidgets('source and sharing at $name', (tester) async {
        final app = await open(tester);
        final l10n = app.l10n;
        final session = app.container.read(
          fortressScreenControllerProvider.notifier,
        );
        // Ibn Uthaymeen's book gives no reference for its 15th dhikr.
        for (final (chapter, index) in [
          (1201, 14),
          (1301, 0),
          (kOwnAdhkarChapterId, 1),
        ]) {
          session
            ..openChapter(chapter)
            ..startFocusReading(initialIndex: index);
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.fortressSourceReference).first);
          await tester.pumpAndSettle();
          expect(
            find.textContaining(l10n.fortressNoReference),
            chapter == 1201 ? findsWidgets : findsNothing,
          );
          if (chapter == 1301) {
            // The grading has its own line below the hadith numbers.
            final grading = l10n.fortressGrading('صحيح');
            final line = find.descendant(
              of: find.byType(FortressStudyPanel),
              matching: find.textContaining(grading, findRichText: true),
            );
            expect(line, findsOneWidget);
            expect(
              tester.widget<RichText>(line).text.toPlainText(),
              isNot(contains('11657')),
            );
          }
          await app.capture(tester, 'source-$chapter-$name');
          expect(tester.takeException(), isNull, reason: '$chapter');
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.fortressShare));
          await tester.pumpAndSettle();
          expect(find.byType(FortressShareDialog), findsOneWidget);
          await app.capture(tester, 'share-$chapter-$name');
          expect(tester.takeException(), isNull, reason: '$chapter');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(FortressShareDialog), findsNothing);
        }
      });

      testWidgets('tasbih and its dialogs at $name', (tester) async {
        final app = await open(tester, path: kTasbihPath);
        await app.capture(tester, 'tasbih-$name');
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text(app.l10n.fortressTasbihChange));
        await tester.tap(find.text(app.l10n.fortressTasbihChange));
        await tester.pumpAndSettle();
        await app.capture(tester, 'phrases-$name');
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(app.l10n.fortressTasbihWrite));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(EditableText).first, own[1].text);
        await tester.pumpAndSettle();
        await app.capture(tester, 'editor-$name');
        expect(tester.takeException(), isNull);
        expect(find.byType(FTextField), findsWidgets);
      });
    }
  }

  test('fixture ids are ones the app can write', () {
    expect(own.every((OwnDhikr dhikr) => dhikr.isValid), isTrue);
    expect(counts.every((row) => row.isValid), isTrue);
  });
}
