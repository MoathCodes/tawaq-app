import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/sheet_surface.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final atEnd in [true, false]) {
      testWidgets('the edge shows over a sheet with its own background, '
          '${direction.name}, at the ${atEnd ? 'end' : 'start'}', (
        tester,
      ) async {
        const boundary = ValueKey('boundary');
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
                child: RepaintBoundary(
                  key: boundary,
                  child: SizedBox(
                    width: 40,
                    height: 10,
                    child: SheetSurface(
                      atEnd: atEnd,
                      child: const ColoredBox(color: Color(0xFFFFFFFF)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final render = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundary),
        );
        final (left, right) = (await tester.runAsync(() async {
          final image = await render.toImage();
          final bytes = (await image.toByteData())!;
          image.dispose();
          int pixel(int x) => bytes.getUint32((5 * 40 + x) * 4);
          return (pixel(0), pixel(39));
        }))!;
        const covered = 0xFFFFFFFF;
        final edgeOnLeft = atEnd == (direction == TextDirection.ltr);
        expect(left, edgeOnLeft ? isNot(covered) : covered);
        expect(right, edgeOnLeft ? covered : isNot(covered));
      });
    }
  }
}
