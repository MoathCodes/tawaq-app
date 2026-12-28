import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_images.dart';
import 'package:tawaq/theme/theme.dart';

/// Compact prayer glyph for schedule rows.
class PrayerIcon extends StatelessWidget {
  /// Creates a [PrayerIcon].
  const new({
    required this.prayer,
    required this.isActive,
    required this.colors,
    super.key,
  });

  /// The prayer whose icon to display.
  final Prayer prayer;

  /// Whether this prayer is the currently active one.
  final bool isActive;

  /// Theme colors for styling.
  final FColors colors;

  static const _size = 36.0;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? colors.primary : colors.muted,
          borderRadius: theme.radii.md,
        ),
        child: Icon(
          prayer.icon,
          color: isActive ? colors.primaryForeground : colors.foreground,
          size: theme.typography.body.lg.fontSize,
        ),
      ),
    );
  }
}
