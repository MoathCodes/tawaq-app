import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/tafsir_markup_parser.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/tafsir_text.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  var opened = 0;

  Future<void> show(
    WidgetTester tester,
    List<TafsirDocument> documents, {
    int characters = 6000,
    Locale locale = const Locale('en'),
  }) {
    opened = 0;
    return tester.pumpWidget(
      FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TafsirExcerpt(
                documents: documents,
                baseStyle: const TextStyle(fontSize: 14),
                characters: characters,
                onOpenReader: () => opened++,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a paragraph is one selectable run in one selection area', (
    tester,
  ) async {
    await show(tester, [
      TafsirMarkupParser.parse(
        'لقوله تعالى: <span class="book-ayah">﴿ولقد آتيناك﴾</span> '
        '<span class="surah-ref">[الحجر: 87]</span> والله أعلم.',
      ),
    ]);
    expect(find.byType(ScopedSelectableRichText), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    final text = tester
        .widget<ScopedSelectableRichText>(find.byType(ScopedSelectableRichText))
        .textSpan
        .toPlainText();
    expect(text, 'لقوله تعالى: ﴿ولقد آتيناك﴾ [الحجر: 87] والله أعلم.');
  });

  testWidgets('a long commentary stops early and offers the rest', (
    tester,
  ) async {
    final document = TafsirMarkupParser.parse(
      List.generate(40, (i) => 'فقرة رقم $i من الكلام').join('\n'),
    );
    await show(tester, [document], characters: 100);
    expect(find.byType(ScopedSelectableRichText).evaluate().length, lessThan(8));
    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets('says which ayat it covers and where it is printed', (
    tester,
  ) async {
    await show(tester, [
      TafsirMarkupParser.parse(
        'كلام',
        firstAya: 5,
        lastAya: 9,
        volume: 2,
        page: 31,
      ),
    ]);
    expect(find.text('Ayat 5 to 9 · Vol. 2, p. 31'), findsOneWidget);
  });

  testWidgets('footnotes open and close', (tester) async {
    await show(tester, [
      TafsirMarkupParser.parse(
        'نص<a class="foot-note">(1)</a>'
        '<div class="foot-notes">(1) انظر الطبري</div>',
      ),
    ], locale: const Locale('ar'));
    expect(find.textContaining('انظر الطبري'), findsNothing);
    await tester.tap(find.text('الحواشي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('انظر الطبري'), findsOneWidget);
    await tester.tap(find.text('الحواشي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('انظر الطبري'), findsNothing);
  });

  testWidgets('verse keeps both halves of each line', (tester) async {
    await show(tester, [
      TafsirMarkupParser.parse(
        'مقدمة<table class="poem"><tr><td>صدر البيت</td><td>عجز البيت</td></tr>'
        '</table>خاتمة',
      ),
    ]);
    expect(find.text('صدر البيت'), findsOneWidget);
    expect(find.text('عجز البيت'), findsOneWidget);
  });
}
