import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/models/study_panel_text_styles.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/tafsir_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_download_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_in_surah_select.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_search_result_item.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/edition_select.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/surah_selector.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/tafsir_text.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// Page width from which two tafsirs fit side by side.
const _compareWidth = 860.0;

/// Reads the tafsir of one ayah at full size, alone or beside another tafsir.
///
/// It shows the ayah selected on the Quran page and moves that selection, so
/// going back lands on the ayah last read here.
class TafsirReaderScreen extends HookConsumerWidget {
  /// Creates the reader, open on [sura]:[aya].
  const new({
    required this.sura,
    required this.aya,
    required this.onBack,
    super.key,
  });

  final int sura;
  final int aya;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final initialId = Ayah.globalIdFor(surah: sura, ayahInSurah: aya) ?? 1;
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(quranSelectedAyahIdProvider.notifier).select(initialId);
      });
      return null;
    }, [initialId]);

    final ayah = ref.watch(quranSelectedAyahProvider).value;
    final navigation = useStudyAyahNavigation(ref);
    final comparing = useState(false);
    final other = useState<QuranEdition?>(null);
    final selected = ref.watch(
      quranScreenSettingsProvider.select(
        (settings) => settings.value?.selectedTafsir ?? kDefaultTafsir,
      ),
    );
    final surahNumber = ayah?.surahNumber ?? sura;
    final ayahNumber = ayah?.numberInSurah ?? aya;

    Future<void> goTo(int surah, int number) async {
      final id = Ayah.globalIdFor(surah: surah, ayahInSurah: number);
      if (id == null) return;
      final target = await ref.read(quranMushafControllerProvider).getAyah(id);
      if (context.mounted) await jumpToQuranAyah(ref, target);
    }

    // Opens on the other book the reader is most likely to want beside this.
    QuranEdition comparison() =>
        other.value ??
        QuranEditions.tafsirs.firstWhere(
          (edition) => edition.isBundled && edition != selected,
        );

    return AppShortcutScope(
      shortcuts: {AppShortcut.quranAyahNext, AppShortcut.quranAyahPrev},
      handlers: {
        AppShortcut.quranAyahNext: () => unawaited(navigation.navigateAyah(1)),
        AppShortcut.quranAyahPrev: () => unawaited(navigation.navigateAyah(-1)),
      },
      child: PageKeys(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): onBack},
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final canCompare = constraints.maxWidth >= _compareWidth;
              final compare = comparing.value && canCompare;
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: compare ? 1400 : 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: [
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FButton.icon(
                            variant: .ghost,
                            onPress: onBack,
                            child: Icon(
                              // Mirrors itself in right-to-left layouts.
                              FLucideIcons.arrowLeft,
                              semanticLabel: l10n.back,
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: SurahSearchSelect(
                              value: surahNumber,
                              label: QuranSemantics.surahFieldName(l10n),
                              showLabel: false,
                              onChanged: (surah) => unawaited(goTo(surah, 1)),
                            ),
                          ),
                          AyahInSurahSelect(
                            surah: surahNumber,
                            ayah: ayahNumber,
                            label: l10n.ayahLabel,
                            onChanged: (number) =>
                                unawaited(goTo(surahNumber, number)),
                          ),
                          if (canCompare)
                            FButton(
                              size: .sm,
                              variant: compare ? .secondary : .ghost,
                              mainAxisSize: .min,
                              prefix: Icon(
                                compare
                                    ? FLucideIcons.x
                                    : FLucideIcons.columns2,
                              ),
                              onPress: () => comparing.value = !comparing.value,
                              child: Text(
                                compare
                                    ? l10n.tafsirCompareClose
                                    : l10n.tafsirCompare,
                              ),
                            ),
                        ],
                      ),
                      if (ayah != null)
                        _AyahCard(ayah, maxHeight: constraints.maxHeight * 0.3),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.md,
                          children: [
                            Expanded(
                              child: _TafsirColumn(
                                sura: surahNumber,
                                aya: ayahNumber,
                                edition: selected,
                                onSelected: ref
                                    .read(quranScreenSettingsProvider.notifier)
                                    .setSelectedTafsir,
                              ),
                            ),
                            if (compare)
                              Expanded(
                                child: _TafsirColumn(
                                  sura: surahNumber,
                                  aya: ayahNumber,
                                  edition: comparison(),
                                  onSelected: (edition) =>
                                      other.value = edition,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AyahCard extends ConsumerWidget {
  const new(this.ayah, {required this.maxHeight});

  final Ayah ayah;

  /// Al-Baqarah 282 fills a page; the commentary must stay in view.
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surah = ref
        .watch(quranMushafControllerProvider)
        .getSurahSync(ayah.surahNumber);
    final name = AyahReferenceLogic.surahName(
      surah,
      ayah.surahNumber,
      preferArabic: context.isArabic,
      fallbackName: '',
    );
    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              ScopedSelectableText(
                ayahSearchPreviewText(ayah),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: theme.typography.body.xl2.copyWith(
                  fontFamily: FontFamily.uthmanicHafs,
                  height: 1.9,
                ),
              ),
              SurahNameWithSuffix(
                surahName: name,
                suffix: localizedDigits(
                  context.l10n,
                  ' • ${context.l10n.ayahLabel} ${ayah.numberInSurah}',
                ),
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tafsir with its own source picker and scroll position.
class _TafsirColumn extends HookConsumerWidget {
  const new({
    required this.sura,
    required this.aya,
    required this.edition,
    required this.onSelected,
  });

  final int sura;
  final int aya;
  final QuranEdition edition;
  final ValueChanged<QuranEdition> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(tafsirForAyahProvider(edition, sura, aya));
    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          EditionSelect(
            kind: .tafsir,
            selected: edition,
            onSelected: onSelected,
          ),
          Expanded(
            child: switch (documents) {
              AsyncValue(value: final documents, hasValue: true)
                  when documents != null && documents.isNotEmpty =>
                _TafsirList(
                  key: ValueKey((edition.id, sura, aya)),
                  documents: documents,
                ),
              AsyncValue(isLoading: true) => const Center(
                child: FCircularProgress(),
              ),
              AsyncError() => _Status(
                message: context.l10n.errorLoadingTafsir,
                onRetry: () =>
                    ref.invalidate(editionPassagesProvider(edition, sura, aya)),
              ),
              AsyncValue(value: null) => SingleChildScrollView(
                child: EditionDownloadPrompt(edition: edition),
              ),
              _ => _Status(message: context.l10n.noTafsirAvailable),
            },
          ),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const new({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.md,
    children: [
      Text(
        message,
        style: context.theme.typography.body.sm.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
      if (onRetry != null)
        FButton(
          size: .sm,
          variant: .secondary,
          mainAxisSize: .min,
          onPress: onRetry,
          child: Text(context.l10n.retryAction),
        ),
    ],
  );
}

class _TafsirList extends HookWidget {
  const new({required this.documents, super.key});

  final List<TafsirDocument> documents;

  @override
  Widget build(BuildContext context) {
    final parts = useMemoized(() => tafsirParts(documents), [documents]);
    return LayoutBuilder(
      builder: (context, constraints) => TafsirTheme(
        baseStyle: StudyPanelTextStyles.tafsirBase(
          context: context,
          typography: context.theme.typography,
          colors: context.theme.colors,
          containerWidth: constraints.maxWidth,
        ),
        child: DesktopSelectionArea(
          child: ListView.builder(
            padding: const EdgeInsetsDirectional.only(
              end: AppSpacing.md,
              bottom: AppSpacing.xl,
            ),
            itemCount: parts.length,
            itemBuilder: (_, index) => TafsirPartView(parts[index]),
          ),
        ),
      ),
    );
  }
}
