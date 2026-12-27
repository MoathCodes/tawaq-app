import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card_layout.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_result_card.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_source_ruling.dart';
import 'package:tawaq/theme/theme.dart';

/// Dorar's ruling on an entry of its "widespread, not authentic" list.
///
/// The whole list is negative by definition, so the highlight never depends on
/// the wording of one ruling.
class _InauthenticRuling extends StatelessWidget {
  const _InauthenticRuling(this.narration, {this.fitContent = false});
  final InauthenticNarration narration;
  final bool fitContent;
  @override
  Widget build(BuildContext context) => HadithSourceRuling(
    hukm: narration.ruling,
    tone: VerdictTone.negative,
    label: context.l10n.hadithInauthenticRuling,
    fitContent: fitContent,
  );
}

/// One entry of the list. The ruling is always part of the card.
class HadithInauthenticCard extends StatelessWidget {
  const HadithInauthenticCard({
    required this.narration,
    required this.selected,
    required this.onSelect,
    this.focusNode,
    super.key,
  });
  final InauthenticNarration narration;
  final bool selected;
  final VoidCallback onSelect;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    return HadithSelectableCard(
      focusNode: focusNode,
      selected: selected,
      semanticsLabel:
          '${narration.text}\n${l10n.hadithInauthenticRuling}: '
          '${narration.ruling}',
      onSelect: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          NonSelectable(
            child: Text(
              narration.text,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: theme.typography.body.lg.copyWith(height: 1.9),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _InauthenticRuling(narration, fitContent: true),
          ),
          if (narration.hasAuthenticAlternative)
            Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(
                  FLucideIcons.bookOpenCheck,
                  size: 16,
                  color: colors.mutedForeground,
                ),
                Flexible(
                  child: Text(
                    l10n.hadithInauthenticHasAlternative,
                    style: theme.typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Reads one entry, with the authentic hadiths Dorar offers in its place.
class HadithInauthenticPane extends ConsumerWidget {
  const HadithInauthenticPane({
    required this.narration,
    required this.onClose,
    super.key,
  });
  final InauthenticNarration narration;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final alternatives = hadithInauthenticAlternativesProvider(narration.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.copy, size: 16),
              onPress: () => _copy(context),
              child: Text(l10n.menuCopyText),
            ),
            FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.externalLink, size: 16),
              onPress: () =>
                  ref.read(externalLinkLauncherProvider)(narration.uri),
              child: Text(l10n.hadithOpenOnDorar),
            ),
            FButton.icon(
              variant: .ghost,
              semanticsTooltip: l10n.hadithCloseReader,
              onPress: onClose,
              child: const Icon(FLucideIcons.x, size: 16),
            ),
          ],
        ),
        const FDivider(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                // First, so nobody reads a long text before its ruling.
                _InauthenticRuling(narration),
                // Not selectable: a mouse copy would leave the ruling behind.
                NonSelectable(
                  child: Text(
                    narration.text,
                    textDirection: TextDirection.rtl,
                    style: theme.typography.body.xl.copyWith(
                      fontSize: (theme.typography.body.xl.fontSize ?? 20) * 1.2,
                      height: 1.8,
                    ),
                  ),
                ),
                if (narration.hasAuthenticAlternative) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.hadithInauthenticAlternatives,
                      style: theme.typography.body.lg.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  HadithAsyncDetailsSection<ApiResponse<AuthenticAlternatives>>(
                    value: ref.watch(alternatives),
                    onRetry: () {
                      controller.retryInitialization();
                      ref.invalidate(alternatives);
                    },
                    dataBuilder: (response) => response.data.hadiths.isEmpty
                        ? const HadithSectionPlaceholder()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.md,
                            children: [
                              for (final record in response.data.hadiths)
                                HadithResultCard.embedded(
                                  hadith: record,
                                  onSelect: () => controller.pushReader(record),
                                ),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The ruling travels with the text, so a copy cannot pass as a hadith.
  Future<void> _copy(BuildContext context) async {
    final l10n = context.l10n;
    var message = l10n.hadithInauthenticCopied;
    try {
      await Clipboard.setData(
        ClipboardData(
          text:
              '${narration.text}\n'
              '${l10n.hadithInauthenticRuling}: ${narration.ruling}\n'
              '${narration.uri}',
        ),
      );
    } on Object {
      message = l10n.hadithCopyFailed;
    }
    if (context.mounted) showFToast(context: context, title: Text(message));
  }
}
