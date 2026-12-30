import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/shell/page_entrance.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  Future<GoRouter> show(WidgetTester tester, {bool reduced = false}) async {
    Page<void> page(BuildContext _, GoRouterState state) =>
        NoTransitionPage(
          key: state.pageKey,
          child: ArrivesLater(frame: 2, child: Text(state.uri.toString())),
        );
    final router = GoRouter(
      initialLocation: '/a',
      routes: [
        ShellRoute(
          builder: (_, _, child) => PageEntrance(child: child),
          routes: [
            GoRoute(path: '/a', pageBuilder: page),
            GoRoute(path: '/b', pageBuilder: page),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.dark,
              touch: false,
              textScale: 1,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  double opacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find.descendant(
          of: find.byType(PageEntrance),
          matching: find.byType(Opacity),
        ),
      )
      .opacity;

  testWidgets('another page settles in, the same page stays still', (
    tester,
  ) async {
    final router = await show(tester);
    expect(opacity(tester), 1);

    router.go('/a?page=2');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('/a?page=2'), findsOneWidget);
    expect(opacity(tester), 1);

    router.go('/b');
    await tester.pump();
    for (var frame = 0; frame < 2; frame++) {
      expect(find.text('/b'), findsNothing);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('/b'), findsOneWidget);
    expect(opacity(tester), lessThan(0.6));
    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
  });

  testWidgets('with reduced motion a page is there whole and still at once', (tester) async {
    final router = await show(tester, reduced: true);
    router.go('/b');
    await tester.pump();
    // The fade that would hide a page filling up is off, so it comes whole.
    expect(find.text('/b'), findsOneWidget);
    expect(opacity(tester), 1);
  });
}
