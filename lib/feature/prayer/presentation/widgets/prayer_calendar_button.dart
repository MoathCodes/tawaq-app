import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';

/// Opens the prayer calendar from the Prayer screen.
class PrayerCalendarButton extends StatelessWidget {
  /// Creates a [PrayerCalendarButton].
  const new({required this.onPress, super.key});

  /// Opens the calendar.
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => NonSelectable(
    child: FButton(
      key: const ValueKey('prayer-open-calendar'),
      variant: .outline,
      onPress: onPress,
      prefix: const Icon(FLucideIcons.calendarDays),
      child: Text(context.l10n.prayerCalendarOpen),
    ),
  );
}
