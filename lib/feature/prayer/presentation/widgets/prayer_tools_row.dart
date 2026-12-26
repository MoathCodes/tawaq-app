import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens the prayer calendar and the Qibla page from the Prayer screen.
class PrayerToolsRow extends StatelessWidget {
  /// Creates a [PrayerToolsRow].
  const new({
    required this.onOpenCalendar,
    required this.onOpenQibla,
    super.key,
  });

  /// Opens the calendar.
  final VoidCallback? onOpenCalendar;

  /// Opens the Qibla page.
  final VoidCallback? onOpenQibla;

  @override
  Widget build(BuildContext context) => NonSelectable(
    child: Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: FButton(
            key: const ValueKey('prayer-open-calendar'),
            variant: .outline,
            onPress: onOpenCalendar,
            prefix: const Icon(FLucideIcons.calendarDays),
            child: Text(context.l10n.prayerCalendarOpen),
          ),
        ),
        Expanded(
          child: FButton(
            key: const ValueKey('prayer-open-qibla'),
            variant: .outline,
            onPress: onOpenQibla,
            prefix: const Icon(FLucideIcons.compass),
            child: Text(context.l10n.qiblaOpen),
          ),
        ),
      ],
    ),
  );
}
