import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/page_numbers.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_ar.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  test('long lists always give seven places, around the open page', () {
    expect(pageNumberSlots(page: 1, pages: 3), [1, 2, 3]);
    expect(pageNumberSlots(page: 7, pages: 7), [1, 2, 3, 4, 5, 6, 7]);
    expect(pageNumberSlots(page: 5, pages: 10), [1, null, 4, 5, 6, null, 10]);
    for (var pages = 8; pages <= 12; pages++) {
      for (var page = 1; page <= pages; page++) {
        final slots = pageNumberSlots(page: page, pages: pages);
        final numbers = slots.nonNulls.toList();
        expect(slots, hasLength(7));
        expect(
          numbers,
          containsAll({
            1,
            if (page > 1) page - 1,
            page,
            if (page < pages) page + 1,
            pages,
          }),
        );
        expect(numbers.toSet(), hasLength(numbers.length));
      }
    }
  });

  testWidgets('writes and opens pages in Arabic', (tester) async {
    var page = 1;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: FTheme(
          data: buildAppTheme(
            palette: AppPalette.neutral,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: StatefulBuilder(
            builder: (_, setState) => PageNumbers(
              pages: 10,
              page: page,
              onChange: (value) => setState(() => page = value),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('١٠'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    final ar = AppLocalizationsAr();
    await tester.tap(
      find.bySemanticsLabel(ar.fortressPrevious),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(page, 1);

    await tester.tap(find.bySemanticsLabel(ar.next));
    await tester.pumpAndSettle();
    expect(page, 2);

    await tester.tap(find.text('٥'));
    await tester.pumpAndSettle();
    expect(page, 5);
    expect(find.text('٦'), findsOneWidget);

    await tester.tap(find.text('١٠'));
    await tester.pumpAndSettle();
    expect(page, 10);
  });
}
