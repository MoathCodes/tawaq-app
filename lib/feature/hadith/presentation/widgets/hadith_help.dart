import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';

/// A filter's name, with [help] behind a button where the name is not enough.
class HadithFieldLabel extends StatelessWidget {
  const HadithFieldLabel({required this.label, this.help, super.key});
  final String label;
  final String? help;
  @override
  Widget build(BuildContext context) {
    final help = this.help;
    final name = Text(
      label,
      style: context.theme.typography.body.sm.copyWith(
        fontWeight: FontWeight.w500,
      ),
    );
    return ConstrainedBox(
      // As high with a button as without, so every name is as near its field.
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          Expanded(child: name),
          if (help != null)
            AppTooltip(
              tipBuilder: (_, _) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(help),
              ),
              builder: (_, controller, _) => FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: '$label: $help',
                onPress: controller.toggle,
                child: Icon(
                  FLucideIcons.circleHelp,
                  size: 15,
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
