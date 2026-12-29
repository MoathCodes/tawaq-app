import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/ayah_selection_actions.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/theme.dart';

/// Header widget for the study panel.
class StudyPanelHeader extends HookConsumerWidget {
  /// Creates a [StudyPanelHeader] instance.
  const new({required this.collapsible, super.key});

  /// Whether the split pane lays its collapse button over the corner.
  final bool collapsible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    useListenable(controller.page);
    final selectedAyah = ref.watch(quranSelectedAyahProvider).value;
    final pageSurah = controller.lastPageInfo?.primarySurahNumber;
    final surahNumber = selectedAyah?.surahNumber ?? pageSurah;
    final navigation = useStudyAyahNavigation(ref);
    final ayahNumber = selectedAyah?.numberInSurah;

    final theme = context.theme;
    final typography = theme.typography;
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final surahName = () {
      final number = surahNumber;
      if (number == null || number <= 0) return l10n.defaultSurahName;
      final surah = controller.getSurahSync(number);
      return AyahReferenceLogic.surahName(
        surah,
        number,
        preferArabic: isArabic,
        fallbackName: '',
      );
    }();

    final atFirstAyah = navigation.currentAyahId == 1;
    final atLastAyah = navigation.currentAyahId == MushafConstants.ayahCount;
    final contextLabelStyle = typography.body.md.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.3,
    );
    final contextLabelWidget = ayahNumber != null
        ? SurahNameWithSuffix(
            surahName: surahName,
            suffix: localizedDigits(l10n, ' • ${l10n.ayahLabel} $ayahNumber'),
            style: contextLabelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : SurahNameText(
            surahName,
            style: contextLabelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
    final headerLabel = ayahNumber != null
        ? '${l10n.studyMode}, ${l10n.surahAyahInfo(surahName, ayahNumber)}'
        : l10n.studyMode;

    Widget step({
      required String name,
      required IconData icon,
      required bool enabled,
      required int delta,
    }) => QuranSemantics.labeledControl(
      name: name,
      button: true,
      enabled: enabled,
      excludeChild: true,
      child: FButton.icon(
        size: .sm,
        onPress: enabled
            ? () => unawaited(navigation.navigateAyah(delta))
            : null,
        variant: .ghost,
        child: QuranSemantics.decorative(Icon(icon, size: 18)),
      ),
    );

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.md,
        collapsible ? 44 : AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            spacing: 2,
            children: [
              Expanded(
                child: QuranSemantics.sectionHeader(
                  label: headerLabel,
                  child: QuranSemantics.decorative(contextLabelWidget),
                ),
              ),
              step(
                name: l10n.back,
                icon: FLucideIcons.arrowLeft,
                enabled: !atFirstAyah,
                delta: -1,
              ),
              step(
                name: l10n.next,
                icon: FLucideIcons.arrowRight,
                enabled: !atLastAyah,
                delta: 1,
              ),
            ],
          ),
          if (selectedAyah != null)
            // Their icons start where the name above them does.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Transform.translate(
                offset: Offset(
                  Directionality.of(context) == TextDirection.rtl ? 9 : -9,
                  0,
                ),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: l10n.ayahActions,
                  child: AyahActionButtons(ayah: selectedAyah),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
