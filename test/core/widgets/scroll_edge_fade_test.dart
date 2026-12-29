import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  final scroll = ScrollController();
  tearDownAll(scroll.dispose);

  Widget host({required double contentHeight, bool reducedMotion = false}) =>
      FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reducedMotion),
            child: child!,
          ),
          home: Scaffold(
            body: SizedBox(
              height: 300,
              child: ScrollEdgeFade(
                child: SingleChildScrollView(
                  controller: scroll,
                  child: SizedBox(height: contentHeight),
                ),
              ),
            ),
          ),
        ),
      );

  (double, double) edges(WidgetTester tester) {
    double at(String edge) => tester
        .widget<AnimatedOpacity>(
          find.descendant(
            of: find.byKey(ValueKey('scroll-fade-$edge')),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    return (at('top'), at('bottom'));
  }

  for (final reducedMotion in [false, true]) {
    testWidgets('each edge fades while there is more past it, '
        'reduced motion $reducedMotion', (tester) async {
      await tester.pumpWidget(
        host(contentHeight: 900, reducedMotion: reducedMotion),
      );
      await tester.pumpAndSettle();
      expect(edges(tester), (0, 1));
      scroll.jumpTo(200);
      await tester.pumpAndSettle();
      expect(edges(tester), (1, 1));
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(edges(tester), (1, 0));
    });
  }

  testWidgets('content that grows brings the fade without a scroll', (
    tester,
  ) async {
    await tester.pumpWidget(host(contentHeight: 100));
    await tester.pumpAndSettle();
    expect(edges(tester), (0, 0));
    await tester.pumpWidget(host(contentHeight: 900));
    await tester.pumpAndSettle();
    expect(edges(tester), (0, 1));
  });

  for (final direction in TextDirection.values) {
    testWidgets('a sideways list fades at its own ends, $direction', (
      tester,
    ) async {
      final sideways = ScrollController();
      addTearDown(sideways.dispose);
      await tester.pumpWidget(
        FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 300,
                height: 40,
                child: ScrollEdgeFade(
                  axis: Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: sideways,
                    scrollDirection: Axis.horizontal,
                    child: const SizedBox(width: 900),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(edges(tester), (0, 1));
      final list = tester.getRect(find.byType(ScrollEdgeFade));
      final last = tester.getRect(
        find.byKey(const ValueKey('scroll-fade-bottom')),
      );
      expect(last.height, list.height);
      direction == TextDirection.ltr
          ? expect(last.right, list.right)
          : expect(last.left, list.left);
      sideways.jumpTo(600);
      await tester.pumpAndSettle();
      expect(edges(tester), (1, 0));
    });
  }

  testWidgets('a list over a picture fades itself and paints nothing over it', (
    tester,
  ) async {
    await tester.pumpWidget(
      FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
        child: MaterialApp(
          home: ScrollEdgeFade.masked(
            child: SingleChildScrollView(
              controller: scroll,
              child: const SizedBox(height: 2000),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.byKey(const ValueKey('scroll-fade-bottom')), findsNothing);
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    // The same scrollable: its place survives the fade.
    expect(scroll.offset, 400);
    expect(tester.takeException(), isNull);
  });
}
