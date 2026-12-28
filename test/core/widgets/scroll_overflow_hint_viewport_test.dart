import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/scroll_overflow_hint_viewport.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

Widget _host({
  required double contentHeight,
  Object? resetTrigger,
  bool reducedMotion = false,
}) => FTheme(
  data: buildAppTheme(
    palette: AppPalette.manuscript,
    themeMode: ThemeMode.light,
    touch: false,
    textScale: 1,
  ),
  child: MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
      child: child!,
    ),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SizedBox(
        height: 300,
        child: ScrollOverflowHintViewport(
          resetTrigger: resetTrigger,
          builder: (controller) => SingleChildScrollView(
            controller: controller,
            child: SizedBox(
              height: contentHeight,
              child: const Text('content'),
            ),
          ),
        ),
      ),
    ),
  ),
);

double _fadeOpacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

ScrollController _controller(WidgetTester tester) => tester
    .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
    .controller!;

void main() {
  for (final reducedMotion in [false, true]) {
    testWidgets('the edge fades until the end is reached, '
        'reduced motion $reducedMotion', (tester) async {
      await tester.pumpWidget(
        _host(contentHeight: 900, reducedMotion: reducedMotion),
      );
      await tester.pumpAndSettle();
      expect(_fadeOpacity(tester), 1);
      final controller = _controller(tester);
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(_fadeOpacity(tester), 0);
    });
  }

  testWidgets('late content and step changes update metrics without a scroll', (
    tester,
  ) async {
    await tester.pumpWidget(_host(contentHeight: 100, resetTrigger: 1));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester), 0);
    await tester.pumpWidget(_host(contentHeight: 900, resetTrigger: 1));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester), 1);
    _controller(tester).jumpTo(200);
    await tester.pumpWidget(_host(contentHeight: 900, resetTrigger: 2));
    await tester.pumpAndSettle();
    expect(_controller(tester).offset, 0);
  });
}
