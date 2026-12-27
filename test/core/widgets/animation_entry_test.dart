import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Probe extends StatefulWidget {
  const new(this.onOpen);
  final VoidCallback onOpen;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 10);
}

void main() {
  testWidgets('content opens once, not again when the entrance ends', (
    tester,
  ) async {
    var opened = 0;
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: AnimationEntry(
            animateOnce: true,
            onEntranceComplete: () => finished = true,
            child: _Probe(() => opened++),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(kAnimationEntryEffectDuration);
    await tester.pump();

    expect(finished, isTrue);
    expect(opened, 1);
  });
}
