import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/collapsible_horizontal_split_pane.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Counts how often the content of the side pane starts.
class _Starts extends StatefulWidget {
  const new(this.onStart);
  final VoidCallback onStart;

  @override
  State<_Starts> createState() => _StartsState();
}

class _StartsState extends State<_Starts> {
  @override
  void initState() {
    super.initState();
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: ValueKey('side'));
}

void main() {
  for (final (name, onLeft) in [('left', true), ('right', false)]) {
    testWidgets('a panel on the $name collapses and resizes there', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ratios = <double>[];
      var starts = 0;
      final collapsed = ValueNotifier(false);
      addTearDown(collapsed.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: FTheme(
            data: buildAppTheme(
              palette: AppPalette.neutral,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: ValueListenableBuilder(
              valueListenable: collapsed,
              builder: (context, isCollapsed, _) =>
                  CollapsibleHorizontalSplitPane.feature(
                    sidePanelRatio: 0.3,
                    sideOnStart: onLeft,
                    collapsed: isCollapsed,
                    onCollapsedChanged: (value) => collapsed.value = value,
                    onSidePanelRatioChanged: ratios.add,
                    expandSemanticLabel: 'expand',
                    collapseSemanticLabel: 'collapse',
                    sidePane: _Starts(() => starts++),
                    mainPane: const SizedBox.expand(key: ValueKey('main')),
                  ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Rect side() => tester.getRect(find.byKey(const ValueKey('side')));
      Rect main() => tester.getRect(find.byKey(const ValueKey('main')));
      expect(side().width, closeTo(360, 1));
      expect(onLeft ? side().left : side().right, onLeft ? 0 : 1200);
      expect(side().overlaps(main()), isFalse);

      // Towards the main pane the panel grows, on either side.
      await tester.dragFrom(
        Offset(onLeft ? side().right : side().left, 200),
        Offset(onLeft ? 100 : -100, 0),
      );
      await tester.pumpAndSettle();
      expect(ratios.single, inInclusiveRange(0.35, 0.4));

      collapsed.value = true;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('side')), findsNothing);
      expect(onLeft ? main().right : main().left, onLeft ? 1200 : 0);
      expect(main().width, greaterThan(1100));

      // Opening slides one pane in. Its content does not start twice.
      starts = 0;
      collapsed.value = false;
      await tester.pumpAndSettle();
      expect(starts, 1);
    });
  }
}
