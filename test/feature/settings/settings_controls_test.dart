import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_icon_button.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

// Forui draws its switch with a widget from a package the app does not import.
final _track = find.byWidgetPredicate(
  (widget) => widget.runtimeType.toString() == 'CupertinoSwitch',
);

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: FTheme(
        data: buildAppTheme(
          palette: AppPalette.manuscript,
          themeMode: ThemeMode.light,
          touch: false,
          textScale: 1,
        ),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 700, child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('every control ends on the same edge ($direction)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          direction: direction,
          SettingsRows(
            children: [
              SettingsSwitch(label: 'Switch', value: true, onChange: (_) {}),
              SettingsRow(
                title: 'Choice',
                control: SegmentedChoice<int>(
                  key: const ValueKey('choice'),
                  value: 1,
                  onChange: (_) {},
                  options: const [
                    SegmentedOption(value: 1, label: 'One'),
                    SegmentedOption(value: 2, label: 'Two'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      final choice = tester.getRect(find.byKey(const ValueKey('choice')));
      // The switch paints its track 4 px inside its own box.
      final track = tester.getRect(_track).deflate(4);
      if (direction == TextDirection.ltr) {
        expect(track.right, closeTo(choice.right, 0.5));
      } else {
        expect(track.left, closeTo(choice.left, 0.5));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a click on the name toggles the switch', (tester) async {
    bool? changed;
    await tester.pumpWidget(
      _host(
        SettingsRows(
          children: [
            SettingsSwitch(
              label: 'Launch at login',
              value: false,
              onChange: (value) => changed = value,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Launch at login'));
    expect(changed, isTrue);
  });

  testWidgets('segments report only a new choice', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _host(
        SegmentedChoice<int>(
          value: 1,
          onChange: picks.add,
          options: const [
            SegmentedOption(value: 1, label: 'One'),
            SegmentedOption(value: 2, label: 'Two'),
          ],
        ),
      ),
    );
    await tester.tap(find.text('One'));
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(picks, [2]);
  });

  testWidgets('the theme icon settles upright', (tester) async {
    await tester.pumpWidget(
      _host(
        const AnimatedIconButton(
          primaryIcon: FLucideIcons.sun,
          secondaryIcon: FLucideIcons.moon,
          isSecondaryActive: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rotation = tester.widget<RotationTransition>(
      find.ancestor(
        of: find.byIcon(FLucideIcons.moon),
        matching: find.byType(RotationTransition),
      ),
    );
    expect(rotation.turns.value, 0);
  });
}
