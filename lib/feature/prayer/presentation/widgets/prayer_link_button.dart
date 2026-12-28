import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';

/// Opens a page under Today where the sidebar does not list it.
class PrayerLinkButton extends StatelessWidget {
  /// Creates a [PrayerLinkButton].
  const new({
    required this.icon,
    required this.label,
    required this.onPress,
    super.key,
  });

  /// Icon of the page.
  final IconData icon;

  /// Name of the page.
  final String label;

  /// Opens the page.
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => NonSelectable(
    child: FButton(
      variant: .outline,
      onPress: onPress,
      prefix: Icon(icon),
      child: Flexible(
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}
