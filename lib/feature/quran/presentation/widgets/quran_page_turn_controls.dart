import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_reading_shortcuts.dart';
import 'package:tawaq/theme/theme.dart';

/// Page arrows at the two edges of the reader.
///
/// They appear while the pointer is over the page and stay out of the way of
/// the text otherwise. A mushaf turns right to left in every language, so the
/// next page is always the left arrow.
class QuranPageTurnControls extends HookWidget {
  /// Creates the page arrows around [child].
  const new({required this.controller, required this.child, super.key});

  /// Reader whose pages are turned.
  final MushafReaderController controller;

  /// The reading surface.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hovering = useState(false);
    final l10n = context.l10n;
    return MouseRegion(
      onEnter: (_) => hovering.value = true,
      onExit: (_) => hovering.value = false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          ListenableBuilder(
            listenable: controller.page,
            builder: (context, _) {
              final page = controller.currentPage;
              final last = page + controller.pagesPerViewport - 1;
              return Stack(
                children: [
                  _PageArrow(
                    alignment: Alignment.centerLeft,
                    icon: FLucideIcons.chevronLeft,
                    label: l10n.shortcutQuranPageNextLabel,
                    visible: hovering.value && last < MushafConstants.pageCount,
                    onPress: () => turnMushafPage(controller, 1),
                  ),
                  _PageArrow(
                    alignment: Alignment.centerRight,
                    icon: FLucideIcons.chevronRight,
                    label: l10n.shortcutQuranPagePrevLabel,
                    visible: hovering.value && page > 1,
                    onPress: () => turnMushafPage(controller, -1),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PageArrow extends StatelessWidget {
  const new({
    required this.alignment,
    required this.icon,
    required this.label,
    required this.visible,
    required this.onPress,
  });

  final Alignment alignment;
  final IconData icon;
  final String label;
  final bool visible;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return Align(
      alignment: alignment,
      // The arrow keys already turn pages, so Tab skips a hidden arrow.
      child: ExcludeFocus(
        excluding: !visible,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: AppTooltip(
                tipBuilder: (_, _) => Text(label),
                child: FTappable(
                  semanticsLabel: label,
                  onPress: onPress,
                  builder: (context, states, _) => Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: states.contains(FTappableVariant.hovered)
                          ? colors.primary
                          : colors.card,
                      border: Border.all(color: theme.surfaces.hairline),
                      boxShadow: theme.surfaces.cardShadow,
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      // The mushaf always turns right to left, so its arrows
                      // keep their side in both languages.
                      textDirection: TextDirection.ltr,
                      color: states.contains(FTappableVariant.hovered)
                          ? colors.primaryForeground
                          : colors.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
