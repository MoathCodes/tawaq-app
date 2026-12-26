import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// The arrow of an accordion row, centred on the row's title.
///
/// Forui top-aligns the arrow with the title. The arrow is shorter than the
/// text, so it would sit a few pixels too high.
class AccordionChevron extends StatelessWidget {
  /// Creates an [AccordionChevron] for a title set in [titleStyle].
  const new({required this.titleStyle, super.key});

  /// Style of the title beside the arrow.
  final TextStyle titleStyle;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: titleStyle.fontSize! * 1.3,
    child: const Icon(FLucideIcons.chevronDown),
  );
}
