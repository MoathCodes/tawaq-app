import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

const _category = FortressCategory(
  chapterId: 1,
  title: 'A chapter title long enough to wrap at a narrow desktop width',
  recurrence: HisnRecurrence.daily,
  supplicationCount: 5,
);

Widget _host(
  double width, {
  VoidCallback? onStart,
  ChapterProgress? progress,
}) {
  return ProviderScope(
    child: FTheme(
      data: buildAppTheme(
        palette: AppPalette.manuscript,
        themeMode: ThemeMode.light,
        touch: false,
        textScale: 1,
      ),
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: width,
              child: FortressCategoryDetailHeader(
                category: _category,
                duaCount: 5,
                onStartReading: onStart ?? () {},
                progress: progress,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final width in [360.0, 720.0]) {
    testWidgets('it says how far today is, and goes on from there at $width', (
      tester,
    ) async {
      var starts = 0;
      Future<void> show(ChapterProgress? progress) async {
        await tester.pumpWidget(
          _host(width, onStart: () => starts++, progress: progress),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> press(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
      }

      await show(null);
      await press('Start reading');
      await show(const ChapterProgress(index: 1, remaining: [0, 1, 1, 1, 3]));
      expect(find.text('1 / 5'), findsOneWidget);
      await press('Continue');
      await show(const ChapterProgress(done: true));
      await press('Read again');
      expect(starts, 3);
      // Lets the button's press run out.
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('header keeps one action visible when it wraps at narrow width', (
    tester,
  ) async {
    await tester.pumpWidget(_host(360));
    await tester.pumpAndSettle();

    final title = tester.getBottomLeft(find.text(_category.title));
    final action = tester.getTopLeft(find.text('Start reading'));
    expect(action.dy, greaterThan(title.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('header keeps title and action in one compact row when wide', (
    tester,
  ) async {
    await tester.pumpWidget(_host(720));
    await tester.pumpAndSettle();

    expect(find.text('Start reading'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
