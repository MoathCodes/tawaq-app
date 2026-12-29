import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';

void main() {
  Widget list({ScrollController? controller}) => ArrivingList(
    child: ListView.builder(
      controller: controller,
      scrollCacheExtent: const ScrollCacheExtent.pixels(0),
      itemCount: 100,
      itemExtent: 10,
      itemBuilder: (_, i) => Text('$i'),
    ),
  );
  Widget host(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: SizedBox(width: 200, height: 300, child: child)),
  );
  int rows(WidgetTester tester) => tester.widgetList(find.byType(Text)).length;

  testWidgets('a list outside a page change has all its rows at once', (
    tester,
  ) async {
    await tester.pumpWidget(host(list()));
    expect(rows(tester), 30);
  });

  testWidgets('an arriving page fills its list from the top, then rests', (
    tester,
  ) async {
    final frames = ArrivalFrames();
    addTearDown(frames.dispose);
    await tester.pumpWidget(host(PageArrival(notifier: frames, child: list())));
    expect(rows(tester), 30);

    // The next page, whose list is a new one.
    frames.start();
    final seen = <int>[];
    await tester.pumpWidget(
      host(
        PageArrival(
          notifier: frames,
          child: KeyedSubtree(key: const ValueKey(2), child: list()),
        ),
      ),
    );
    seen.add(rows(tester));
    while (tester.binding.hasScheduledFrame) {
      await tester.pump();
      seen.add(rows(tester));
    }
    expect(seen, [0, 10, 20, 30, 30]);
    expect(find.text('0'), findsOneWidget);
    expect(tester.getSize(find.byType(ListView)).height, 300);
  });

  testWidgets('an open page is left alone when another one arrives', (
    tester,
  ) async {
    final frames = ArrivalFrames();
    final controller = ScrollController();
    addTearDown(frames.dispose);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        PageArrival(
          notifier: frames,
          child: list(controller: controller),
        ),
      ),
    );
    controller.jumpTo(400);
    await tester.pump();

    frames.start();
    while (tester.binding.hasScheduledFrame) {
      await tester.pump();
      expect(rows(tester), 30);
      expect(controller.offset, 400);
    }
  });

  testWidgets('a view inside a page has rows from its first frame', (
    tester,
  ) async {
    await tester.pumpWidget(host(ArrivingView(child: list())));
    expect(rows(tester), 10);
    await tester.pumpAndSettle();
    expect(rows(tester), 30);
  });
}
