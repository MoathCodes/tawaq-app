import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/theme.dart';

/// The same geometry for loaded cards and initial loading placeholders.
class HadithCardFrame extends StatelessWidget {
  const HadithCardFrame({
    required this.child,
    this.surface,
    this.border,
    super.key,
  });
  final Widget child;
  final Color? surface;
  final Color? border;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: surface ?? context.theme.colors.card,
      border: Border.all(color: border ?? context.theme.colors.border),
      borderRadius: context.theme.radii.lg,
    ),
    child: child,
  );
}

/// A card that opens in the reader, for collections other than hadith records.
class HadithSelectableCard extends StatelessWidget {
  const HadithSelectableCard({
    required this.semanticsLabel,
    required this.selected,
    required this.onSelect,
    required this.child,
    this.focusNode,
    super.key,
  });
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onSelect;
  final FocusNode? focusNode;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // Static: a card this wide must not shrink while it is pressed.
    return FTappable.static(
      focusNode: focusNode,
      selected: selected,
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      onPress: onSelect,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: HadithCardFrame(
            surface: selected
                ? Color.alphaBlend(
                    colors.primary.withValues(alpha: .03),
                    colors.card,
                  )
                : hovered
                ? colors.secondary.withValues(alpha: .35)
                : colors.card,
            border: selected
                ? colors.primary
                : hovered
                ? colors.mutedForeground
                : context.theme.surfaces.hairline,
            child: child,
          ),
        );
      },
    );
  }
}

class HadithAttributionLayout extends StatelessWidget {
  const HadithAttributionLayout({
    required this.wide,
    required this.compact,
    super.key,
  });
  final List<Widget> wide;
  final List<Widget> compact;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) => constraints.maxWidth < 520
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: compact,
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [for (final field in wide) Expanded(child: field)],
          ),
  );
}
