import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/widgets/built_once_open.dart';
import 'package:tawaq/core/widgets/column_in_steps.dart';

void main() {
  Widget host(Widget child) =>
      Directionality(textDirection: TextDirection.ltr, child: child);

  testWidgets('a closed section is empty until it opens, and then stays', (
    tester,
  ) async {
    Widget section({required bool open}) =>
        host(BuiltOnceOpen(open: open, child: const Text('inside')));
    await tester.pumpWidget(section(open: false));
    expect(find.text('inside'), findsNothing);
    await tester.pumpWidget(section(open: true));
    expect(find.text('inside'), findsOneWidget);
    // It is still seen while it folds away.
    await tester.pumpWidget(section(open: false));
    expect(find.text('inside'), findsOneWidget);
  });

  testWidgets('sections of a page come one in every frame, in order', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const ColumnInSteps(
          spacing: 0,
          children: [Text('a'), Text('b'), Text('c')],
        ),
      ),
    );
    List<String?> shown() => [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
    ];
    expect(shown(), ['a']);
    await tester.pump();
    expect(shown(), ['a', 'b']);
    await tester.pump();
    expect(shown(), ['a', 'b', 'c']);
    await tester.pumpAndSettle();
    expect(shown(), ['a', 'b', 'c']);
  });

  testWidgets('with reduced motion the sections come together', (tester) async {
    await tester.pumpWidget(
      host(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: ColumnInSteps(
            spacing: 0,
            children: [Text('a'), Text('b'), Text('c')],
          ),
        ),
      ),
    );
    expect(find.byType(Text), findsNWidgets(3));
  });
}
