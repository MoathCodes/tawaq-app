import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_reader_frame.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_actions.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_result_card.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_source_ruling.dart';
import 'package:tawaq/theme/theme.dart';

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
    final l10n = context.l10n;
    return HadithCard(
      text: narration.text,
      focusNode: focusNode,
      selected: selected,
      semanticsLabel:
          '${narration.text}\n${l10n.hadithInauthenticRuling}: '
          '${narration.ruling}',
      onSelect: onSelect,
      ruling: HadithSourceRuling(
        hukm: narration.ruling,
        tone: VerdictTone.negative,
        fitContent: true,
      ),
      actions: HadithInauthenticActions(narration: narration),
      note: narration.hasAuthenticAlternative
          ? HadithNote(
              icon: FLucideIcons.bookOpenCheck,
              text: l10n.hadithHasAuthenticAlternative,
            )
          : null,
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
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final provider = hadithInauthenticAlternativesProvider(narration.id);
    final alternatives = narration.hasAuthenticAlternative
        ? ref.watch(provider)
        : null;
    return HadithReaderFrame(
      scrollKey: InauthenticSelection.keyFor(narration),
      onClose: onClose,
      ready: !(alternatives?.isLoading ?? false),
      actions: HadithInauthenticActions(narration: narration, inReader: true),
      children: [
        // The whole list is negative by definition, so the highlight never
        // depends on the wording of one ruling.
        HadithSourceRuling(
          hukm: narration.ruling,
          tone: VerdictTone.negative,
          label: l10n.hadithInauthenticRuling,
        ),
        // Not selectable: a mouse copy would leave the ruling behind.
        NonSelectable(
          child: Text(
            narration.text,
            textDirection: TextDirection.rtl,
            style: hadithReaderTextStyle(context),
          ),
        ),
        if (alternatives != null)
          HadithReaderSections(
            labels: [l10n.hadithAuthenticAlternative],
            active: 0,
            onChange: (_) {},
            body: HadithAsyncDetailsSection<ApiResponse<AuthenticAlternatives>>(
              value: alternatives,
              onRetry: () {
                controller.retryInitialization();
                ref.invalidate(provider);
              },
              dataBuilder: (response) => response.data.hadiths.isEmpty
                  ? const HadithSectionPlaceholder()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.lg,
                      children: [
                        for (final record in response.data.hadiths)
                          HadithResultCard(
                            hadith: record,
                            isSelected: false,
                            onSelect: () => controller.pushReader(record),
                          ),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}
