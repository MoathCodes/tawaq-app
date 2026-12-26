import 'package:material_ui/material_ui.dart';

/// Title or subtitle of an `FAlert` that keeps its gap to the icon in Arabic.
///
/// Forui puts that gap on the left in both directions, so right-to-left text
/// would otherwise touch the icon.
class AlertText extends StatelessWidget {
  /// Creates an [AlertText].
  const new(this.text, {super.key});

  /// The text to show.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: Directionality.of(context) == TextDirection.rtl
        ? const EdgeInsets.only(right: 10)
        : EdgeInsets.zero,
    child: Text(text),
  );
}
