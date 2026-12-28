import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/sky/sky_brush.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// The looks a card can have, each as a small empty card.
class ShareLookPicker extends StatelessWidget {
  /// Creates the picker.
  const new({required this.value, required this.onChange, super.key});

  /// The look in use.
  final ShareCardLook value;

  /// Called with the picked look. Null while it cannot change.
  final ValueChanged<ShareCardLook>? onChange;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        for (final look in ShareCardLook.values)
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 52),
              child: AppTooltip(
                tipBuilder: (_, _) => Text(_name(look, context.l10n)),
                child: FTappable(
                  selected: look == value,
                  semanticsLabel: _name(look, context.l10n),
                  excludeSemantics: true,
                  onPress: onChange == null ? null : () => onChange!(look),
                  builder: (context, states, _) => FFocusedOutline(
                    focused: states.contains(FTappableVariant.primaryFocused),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: theme.radii.md,
                        border: Border.all(
                          width: 2,
                          color: look == value
                              ? theme.colors.primary
                              : states.contains(FTappableVariant.hovered)
                              ? theme.colors.border
                              : const Color(0x00000000),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: theme.radii.sm,
                        child: AspectRatio(
                          aspectRatio: ShareCardSet.size.aspectRatio,
                          child: CustomPaint(
                            painter: _LookPainter(
                              ShareCardColors.of(theme, look),
                              Directionality.of(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static String _name(ShareCardLook look, AppLocalizations l10n) =>
      switch (look) {
        .paper => l10n.shareLookPaper,
        .night => l10n.shareLookNight,
        .dawn => l10n.shareLookDawn,
        .day => l10n.shareLookDay,
        .dusk => l10n.shareLookDusk,
      };
}

class _LookPainter extends CustomPainter {
  const new(this.colors, this.direction);

  final ShareCardColors colors;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height * 0.66;
    final sky = SkyBrush(
      tone: colors.tone,
      colors: colors.surfaces,
      textDirection: direction,
    );
    final light = Offset(size.width / 2, horizon - size.width * 0.12);
    sky
      ..backdrop(canvas, size, horizon: horizon, calm: 0.7)
      ..glow(canvas, light, size.width * 0.7);
    canvas
      ..save()
      ..translate(light.dx, light.dy)
      ..scale(size.width / 76);
    switch (colors.look) {
      case .night:
        sky.moon(canvas, Offset.zero, disc: false);
      case .paper:
        canvas.drawCircle(Offset.zero, 9, Paint()..color = colors.accent);
      case .dawn || .day || .dusk:
        sky.sun(canvas, Offset.zero);
    }
    canvas
      ..restore()
      ..drawRect(
        Rect.fromLTRB(0, horizon, size.width, size.height),
        Paint()..color = colors.ground,
      );
  }

  @override
  bool shouldRepaint(_LookPainter old) =>
      old.colors != colors || old.direction != direction;
}
