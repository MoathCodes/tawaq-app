import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_mushaf_style.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/surah_header_panel.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  setUpAll(() async {
    await MushafReaderLibrary.ensureInitialized();
    for (final font in ['QCF4_604', 'QCF4_BSML']) {
      final loader = FontLoader('packages/mushaf_reader/$font')
        ..addFont(
          rootBundle.load('packages/mushaf_reader/assets/otf_fonts/$font.otf'),
        );
      await loader.load();
    }
  });

  FThemeData themeOf(AppPalette palette, ThemeMode mode) => buildAppTheme(
    palette: palette,
    themeMode: mode,
    touch: false,
    textScale: 1,
  );

  testWidgets('every surah on a page opens with a panel in the theme colours', (
    tester,
  ) async {
    for (final palette in AppPalette.values) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final theme = themeOf(palette, mode);
        await tester.pumpWidget(
          MaterialApp(
            home: MushafPage(page: 604, style: buildQuranMushafStyle(theme)),
          ),
        );
        await tester.pumpAndSettle();
        final panels = tester.widgetList<SurahHeaderPanel>(
          find.byType(SurahHeaderPanel),
        );
        expect(panels, hasLength(3));
        for (final panel in panels) {
          expect(panel.colors, theme.colors, reason: '$palette $mode');
        }
        // The package's own banner has fixed colours.
        expect(find.byType(SvgPicture), findsNothing);
      }
    }
  });

  testWidgets('a new palette repaints the panel', (tester) async {
    CustomPainter painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(SurahHeaderPanel),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    Future<CustomPainter> show(AppPalette palette) async {
      await tester.pumpWidget(
        SurahHeaderPanel(
          width: 400,
          colors: themeOf(palette, ThemeMode.light).colors,
          name: const SizedBox(),
        ),
      );
      return painter();
    }

    final sage = await show(AppPalette.sage);
    expect((await show(AppPalette.sage)).shouldRepaint(sage), isFalse);
    expect((await show(AppPalette.manuscript)).shouldRepaint(sage), isTrue);
  });

  testWidgets('every name fits in the plate, at any width and text size', (
    tester,
  ) async {
    final style = buildQuranMushafStyle(
      themeOf(AppPalette.manuscript, ThemeMode.light),
    );
    tester.view
      ..physicalSize = const Size(1000, 400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (width, scale) in [(120.0, 1.0), (400.0, 1.0), (900.0, 2.0)]) {
      for (var surah = 1; surah <= 114; surah++) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Center(
                child: SurahHeaderWidget.fromSurahNumber(
                  surah,
                  width: width,
                  styleModifier: style.headerSurahNameStyleModifier,
                  builder: style.surahHeaderBuilder,
                ),
              ),
            ),
          ),
        );
        final panel = tester.getRect(find.byType(SurahHeaderPanel));
        final name = tester.getRect(find.byType(RichText));
        expect(panel.width, width);
        expect(name.center.dx, closeTo(panel.center.dx, 0.5));
        expect(name.center.dy, closeTo(panel.center.dy, 0.5));
        // The straight part of the plate, between its two pointed ends.
        expect(name.width, lessThan(width * 168 / 400), reason: 'surah $surah');
      }
    }
  });
}
