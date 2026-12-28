import 'dart:async';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_accessibility.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_actions.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_meta_field.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_source_ruling.dart';

/// A hadith record on the shared card.
class HadithResultCard extends ConsumerWidget {
  /// Creates a [HadithResultCard].
  const new({
    required this.hadith,
    super.key,
    this.resultOrdinal,
    this.isFavorite,
    this.isSelected,
    this.onToggleFavorite,
    this.onSelect,
    this.query = '',
    this.focusNode,
  });

  final FocusNode? focusNode;
  final String query;
  final DetailedHadith hadith;

  /// Honest page-local position when the surrounding list has established it.
  final int? resultOrdinal;
  final bool? isFavorite;
  final bool? isSelected;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = hadith.recordKey;
    final bool favorite =
        isFavorite ??
        ref.watch(
          hadithFavoritesProvider.select(
            (saved) => saved.value?.any((r) => r.recordKey == key) ?? false,
          ),
        );
    final bool selected =
        isSelected ??
        ref.watch(
          hadithSessionControllerProvider.select(
            (session) => session.selectedHadithKey == key,
          ),
        );
    return HadithCard(
      text: hadith.hadith,
      query: query,
      focusNode: focusNode,
      selected: selected,
      semanticsLabel: hadithResultRowSemanticsLabel(
        hadith,
        l10n,
        isFavorite: favorite,
        isSelected: selected,
        resultOrdinal: resultOrdinal,
      ),
      onSelect:
          onSelect ??
          () => unawaited(
            ref
                .read(hadithSessionControllerProvider.notifier)
                .selectHadith(hadith),
          ),
      ruling: HadithRulingList(hadith, fitContent: true),
      actions: HadithRecordActions(
        hadith: hadith,
        isFavorite: isFavorite,
        onToggleFavorite: onToggleFavorite,
      ),
      fields: [
        for (final (label, value) in [
          (l10n.hadithNarrator, hadith.rawi),
          (l10n.hadithMuhaddith, hadith.mohdith),
          (
            l10n.hadithSource,
            l10n.hadithSourceCitation(hadith.book, hadith.numberOrPage),
          ),
        ])
          if (hasSourceValue(value))
            HadithMetaField(
              label: label,
              value: value,
              layout: HadithMetaFieldLayout.inline,
            ),
      ],
      // Only what changes how the text is read. The open hadith lists the rest.
      note: hadith.hasAlternateHadithSahih
          ? HadithNote(
              icon: FLucideIcons.bookOpenCheck,
              text: l10n.hadithHasAuthenticAlternative,
            )
          : hadith.explanationId != null &&
                hadith.explanationReference?.relationship ==
                    ContentRelationship.similar
          ? HadithNote(
              icon: FLucideIcons.bookOpenText,
              text: l10n.hadithSimilarExplanation,
            )
          : null,
    );
  }
}
