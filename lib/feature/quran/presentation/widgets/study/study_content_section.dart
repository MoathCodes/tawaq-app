import 'package:flutter_animate/flutter_animate.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/presentation/models/study_panel_text_styles.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/translation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_download_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_labels.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/translation_source_selector.dart';
import 'package:tawaq/theme/theme.dart';

/// Builds a study accordion title row.
Widget studyAccordionTitle(
  BuildContext context, {
  required String label,
  required IconData icon,
  required bool hasSelectedAyah,
  required bool expanded,
}) {
  final colors = context.theme.colors;
  final l10n = context.l10n;
  return QuranSemantics.labeledControl(
    name: label,
    value: hasSelectedAyah
        ? (expanded ? l10n.collapse : null)
        : l10n.selectAyahToSeeContent,
    enabled: hasSelectedAyah,
    button: true,
    excludeChild: true,
    child: StudySectionTitle(
      colors: colors,
      icon: icon,
      text: label,
      muted: !hasSelectedAyah,
    ),
  );
}

/// Shared title row for tafsir and translation accordion sections.
class StudySectionTitle extends StatelessWidget {
  /// Creates a study section title row.
  const new({
    required this.colors,
    required this.icon,
    required this.text,
    this.muted = false,
    super.key,
  });

  /// Theme colors for icon and text.
  final FColors colors;

  /// Leading icon.
  final IconData icon;

  /// Section label.
  final String text;

  /// When true, title uses muted styling.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    return Row(
      children: [
        QuranSemantics.decorative(
          Icon(
            icon,
            size: 16,
            color: muted ? colors.mutedForeground : colors.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          text,
          style: typography.body.sm.copyWith(
            color: muted ? colors.mutedForeground : colors.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Generic async study accordion body with source selector and content slot.
class StudyContentSection<T> extends StatelessWidget {
  /// Creates a study content section.
  const new({
    required this.asyncValue,
    required this.contentKey,
    required this.errorMessage,
    required this.emptyMessage,
    required this.sourceSelector,
    required this.contentBuilder,
    this.missingBuilder,
    this.isEmpty,
    super.key,
  });

  /// Async content for the section.
  final AsyncValue<T?> asyncValue;

  /// Key used to animate content swaps.
  final Object contentKey;

  /// Message shown on load error.
  final String errorMessage;

  /// Message shown when the edition has nothing on this ayah.
  final String emptyMessage;

  /// Whether loaded content holds nothing to show.
  final bool Function(T data)? isEmpty;

  /// Shown when the content is null because it is not downloaded. Without it
  /// null reads as empty.
  final Widget Function()? missingBuilder;

  /// Source picker shown above content (tafsir/translation selector).
  final Widget sourceSelector;

  /// Builds the loaded content widget.
  final Widget Function(T data) contentBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;

    return asyncValue.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _selectorHeader(context, sourceSelector),
          const FCircularProgress(),
        ],
      ),
      error: (_, _) => _statusColumn(
        context,
        _messagePlaceholder(typography, colors, errorMessage),
      ),
      data: (data) {
        final missing = missingBuilder;
        if (data == null && missing != null) {
          return _statusColumn(
            context,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: missing(),
            ),
          );
        }
        if (data == null || (isEmpty?.call(data) ?? false)) {
          return _statusColumn(
            context,
            _messagePlaceholder(typography, colors, emptyMessage),
          );
        }

        final content = Padding(
          key: ValueKey(contentKey),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _selectorHeader(context, sourceSelector),
              contentBuilder(data),
            ],
          ),
        );
        if (reduceMotion(context)) return content;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: content
              .animate()
              .fadeIn(duration: 250.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.02,
                end: 0,
                duration: 250.ms,
                curve: Curves.easeOut,
              ),
        );
      },
    );
  }

  Widget _messagePlaceholder(
    FTypography typography,
    FColors colors,
    String message,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Text(
        message,
        style: typography.body.sm.copyWith(color: colors.mutedForeground),
      ),
    );
  }

  Widget _statusColumn(BuildContext context, Widget status) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [_selectorHeader(context, sourceSelector), status],
  );

  Widget _selectorHeader(BuildContext context, Widget selector) {
    final colors = context.theme.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: AlignmentDirectional.centerStart, child: selector),
          const SizedBox(height: AppSpacing.sm),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.border.withValues(alpha: 0.55),
          ),
        ],
      ),
    );
  }
}

/// Translation accordion body: source selector, loading states, and text.
class TranslationAccordionSection extends ConsumerWidget {
  /// Creates a translation accordion section.
  const new({
    required this.sura,
    required this.aya,
    required this.source,
    required this.enabled,
    required this.narrowPanel,
    super.key,
  });

  /// Surah number for the selected ayah.
  final int sura;

  /// Ayah number within the surah.
  final int aya;

  /// Active translation source from persisted settings.
  final QuranEdition source;

  /// Whether the translation accordion is expanded and should fetch content.
  final bool enabled;

  /// Whether the study panel is narrower than the small breakpoint.
  final bool narrowPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;
    final l10n = context.l10n;
    final sectionMinHeight = narrowPanel ? 72.0 : 120.0;

    final translationAsync = enabled
        ? ref.watch(ayahTranslationProvider(source, sura, aya))
        : const AsyncData<AyahTranslation?>(AyahTranslation(text: ''));

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: sectionMinHeight),
      child: LayoutBuilder(
        builder: (context, constraints) => StudyContentSection<AyahTranslation>(
          asyncValue: translationAsync,
          contentKey: '${source.id}-$sura-$aya',
          errorMessage: l10n.errorLoadingTranslation,
          emptyMessage: l10n.noTranslationAvailable,
          isEmpty: (translation) => translation.text.isEmpty,
          missingBuilder: () => EditionDownloadPrompt(edition: source),
          sourceSelector: const TranslationSourceSelector(),
          contentBuilder: (translation) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              TranslationProse(
                translation: translation,
                source: source,
                style: StudyPanelTextStyles.translation(
                  context: context,
                  typography: typography,
                  colors: colors,
                  source: source,
                  containerWidth: constraints.maxWidth,
                ),
              ),
              TranslationCredit(source),
            ],
          ),
        ),
      ),
    );
  }
}

/// Names who issued a translation, where it comes from and its version.
///
/// QuranEnc allows republishing only with all three.
class TranslationCredit extends ConsumerWidget {
  /// Creates the credit line of [source].
  const new(this.source, {super.key});

  /// The translation shown above.
  final QuranEdition source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final version = source.publisher == .quranEnc
        ? ref.watch(editionVersionProvider(source)).value
        : null;
    final style = context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        if (source.credit(isArabic: context.isArabic) case final credit?)
          Text(credit, style: style),
        Text(
          [
            l10n.editionPublisher(source.publisher),
            if (version != null) l10n.editionVersion(version),
          ].join(' · '),
          style: style,
        ),
      ],
    );
  }
}

/// Renders a translation and the translator's footnotes.
///
/// Direction comes from the selected edition's metadata rather than the
/// interface locale or the first character of the translation.
class TranslationProse extends StatelessWidget {
  /// Creates a translation prose block.
  const new({
    required this.translation,
    required this.source,
    required this.style,
    super.key,
  });

  /// The translated ayah.
  final AyahTranslation translation;

  /// Selected source metadata.
  final QuranEdition source;

  /// Source-aware prose style.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final textDirection = source.isRtl ? TextDirection.rtl : TextDirection.ltr;
    final notes = translation.notes;
    return Directionality(
      key: const ValueKey('translation-prose-direction'),
      textDirection: textDirection,
      child: DesktopSelectionDocument(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScopedSelectableText(
              translation.text,
              style: style,
              textAlign: TextAlign.start,
              textDirection: textDirection,
            ),
            if (notes != null) ...[
              const SizedBox(height: AppSpacing.md),
              ScopedSelectableText(
                notes,
                style: style.copyWith(
                  fontSize: (style.fontSize ?? 16) * 0.85,
                  color: context.theme.colors.mutedForeground,
                ),
                textAlign: TextAlign.start,
                textDirection: textDirection,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
