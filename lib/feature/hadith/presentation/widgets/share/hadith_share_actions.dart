import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_dialog.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_text.dart';
import 'package:tawaq/theme/theme.dart';

/// Consistent, independent actions after the source text and ruling.
class HadithShareActions extends StatelessWidget {
  const new({
    required this.hadith,
    this.favoriteButton,
    this.trailingAction,
    this.iconsOnly = false,
    super.key,
  });

  final DetailedHadith hadith;
  final Widget? favoriteButton;
  final Widget? trailingAction;

  /// Drops the visible labels, for a list where every row repeats them.
  final bool iconsOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget action({
      required IconData icon,
      required String label,
      required VoidCallback onPress,
    }) => iconsOnly
        ? AppTooltip(
            tipBuilder: (_, _) => Text(label),
            child: FButton.icon(
              variant: .ghost,
              semanticsLabel: label,
              onPress: onPress,
              child: Icon(
                icon,
                size: 18,
                color: context.theme.colors.mutedForeground,
              ),
            ),
          )
        : FButton(
            mainAxisSize: MainAxisSize.min,
            size: .sm,
            variant: .ghost,
            prefix: Icon(icon, size: 16),
            semanticsLabel: label,
            onPress: onPress,
            child: Flexible(child: Text(label)),
          );
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        action(
          icon: FLucideIcons.share2,
          label: l10n.hadithShare,
          onPress: () => showHadithShareDialog(context, hadith),
        ),
        action(
          icon: FLucideIcons.copy,
          label: l10n.menuCopyText,
          onPress: () async {
            try {
              await Clipboard.setData(
                ClipboardData(text: hadithShareText(hadith, l10n)),
              );
              if (context.mounted) {
                showFToast(context: context, title: Text(l10n.hadithCopied));
              }
            } on Object {
              if (context.mounted) {
                showFToast(
                  context: context,
                  title: Text(l10n.hadithCopyFailed),
                );
              }
            }
          },
        ),
        ?favoriteButton,
        ?trailingAction,
      ],
    );
  }
}
