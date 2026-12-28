import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// A card of the Today page: what it is about, and the page it leads to.
class TodayCard extends StatelessWidget {
  /// Creates a [TodayCard].
  const new({
    required this.icon,
    required this.title,
    required this.onPress,
    required this.child,
    this.trailing,
    super.key,
  });

  /// Icon beside [title].
  final IconData icon;

  /// Name of the section the card opens.
  final String title;

  /// Opens the section.
  final VoidCallback onPress;

  /// Shown at the end of the title row, before the arrow.
  final Widget? trailing;

  /// The card's content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: theme.radii.xl,
        border: Border.all(color: theme.surfaces.hairline),
        boxShadow: theme.surfaces.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FTappable(
            onPress: onPress,
            semanticsLabel: title,
            excludeSemantics: trailing == null,
            builder: (context, states, _) {
              final hovered = states.contains(FTappableVariant.hovered);
              return FFocusedOutline(
                focused: states.contains(FTappableVariant.primaryFocused),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Icon(icon, size: 18, color: colors.mutedForeground),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      ?trailing,
                      AnimatedSlide(
                        duration: reduceMotion(context)
                            ? Duration.zero
                            : theme.durations.fast,
                        offset: hovered
                            ? Offset(
                                Directionality.of(context) == TextDirection.rtl
                                    ? -0.2
                                    : 0.2,
                                0,
                              )
                            : Offset.zero,
                        child: Icon(
                          FLucideIcons.chevronRight,
                          size: 16,
                          color: hovered
                              ? colors.primary
                              : colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
