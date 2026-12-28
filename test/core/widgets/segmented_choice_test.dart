import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  const labels = [
    'Explanation of the hadith',
    'Takhrij',
    'Usul al-Hadith',
    'Similar',
    'Authentic alternative',
  ];

  Widget bar(
    double width, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    int value = 0,
    ValueChanged<int>? onChange,
  }) => MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: textScale,
        ),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: SegmentedChoice<int>(
                value: value,
                onChange: onChange ?? (_) {},
                options: [
                  for (final (i, label) in labels.indexed)
                    SegmentedOption(value: i, label: label),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  for (final direction in TextDirection.values) {
    for (final width in [480.0, 620.0, 800.0, 1200.0]) {
      for (final scale in [1.0, 1.2]) {
        testWidgets('no label is cut at $width, ${direction.name}, x$scale', (
          tester,
        ) async {
          await tester.pumpWidget(
            bar(width, direction: direction, textScale: scale),
          );
          final track = tester.getRect(find.byType(SegmentedChoice<int>));
          for (final label in labels) {
            final text = tester.renderObject<RenderParagraph>(find.text(label));
            expect(text.didExceedMaxLines, isFalse, reason: label);
            expect(
              text.size.width,
              greaterThanOrEqualTo(
                text.getMaxIntrinsicWidth(double.infinity) - 1,
              ),
              reason: label,
            );
            final at = tester.getRect(find.text(label));
            expect(at.left, greaterThanOrEqualTo(track.left));
            expect(at.right, lessThanOrEqualTo(track.right));
          }
        });
      }
    }
  }

  testWidgets('a click anywhere on a part chooses it, but not again', (
    tester,
  ) async {
    final picked = <int>[];
    await tester.pumpWidget(bar(1900, onChange: picked.add));
    await tester.tapAt(
      tester.getCenter(find.text('Similar')) + const Offset(50, 8),
    );
    await tester.tap(find.text(labels.first));
    await tester.pumpAndSettle();
    expect(picked, [3]);
  });
}
