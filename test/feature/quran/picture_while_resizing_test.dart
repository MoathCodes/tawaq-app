import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/picture_while_resizing.dart';

void main() {
  testWidgets('a page is laid out once after its room stops changing', (
    tester,
  ) async {
    final laidOut = <Size>[];
    Widget page(double width, {Object content = 1}) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: width,
          height: 400,
          child: PictureWhileResizing(
            contentKey: content,
            child: LayoutBuilder(
              builder: (context, constraints) {
                laidOut.add(constraints.biggest);
                return const SizedBox.expand(key: ValueKey('page'));
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(page(600));
    for (var width = 580.0; width >= 500; width -= 20) {
      await tester.pumpWidget(page(width));
    }
    expect(laidOut.toSet(), {const Size(600, 400)});
    // Meanwhile it is drawn as wide as its room.
    expect(
      tester.getRect(find.byKey(const ValueKey('page'))).width,
      closeTo(500, 1),
    );

    await tester.pumpAndSettle();
    expect(laidOut.last, const Size(500, 400));

    // Other content does not wait.
    await tester.pumpWidget(page(450, content: 2));
    expect(laidOut.last, const Size(450, 400));
    await tester.pumpAndSettle();
  });
}
