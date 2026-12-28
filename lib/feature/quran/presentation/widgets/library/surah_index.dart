import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/theme.dart';

/// Every surah in Mushaf order, opened at the one being read.
class SurahIndex extends HookConsumerWidget {
  /// Creates a [SurahIndex].
  const new({required this.onOpened, super.key});

  /// Called after a surah opens in the reader.
  final VoidCallback onOpened;

  static const _rowHeight = 56.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    final surahs = useFuture(useMemoized(controller.getAllSurahs, [controller]))
        .data;
    final opened = ref.watch(openedSurahProvider);
    final open = useListenableSelector(
      controller.page,
      () => controller.surahInView(opened: opened),
    );
    final scroll = useMemoized(
      () => ScrollController(
        initialScrollOffset: math.max(0, (open ?? 1) - 3) * _rowHeight,
      ),
    );
    useEffect(() => scroll.dispose, [scroll]);
    if (surahs == null) return const Center(child: FCircularProgress());

    return ScrollEdgeFade(
      color: context.theme.colors.card,
      child: ListView.builder(
        key: const ValueKey('surah-index'),
        controller: scroll,
        // The text of a row starts where the cards of the other tabs do.
        padding: const EdgeInsets.symmetric(
          horizontal: TawaqDialogShell.gutter - AppSpacing.sm,
        ),
        itemExtent: _rowHeight,
        itemCount: surahs.length,
        itemBuilder: (context, index) => _SurahRow(
          surah: surahs[index],
          selected: surahs[index].number == open,
          onPress: () async {
            final surah = surahs[index].number;
            ref.read(openedSurahProvider.notifier).set(surah);
            await controller.jumpToSurah(surah);
            onOpened();
          },
        ),
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  const new({
    required this.surah,
    required this.selected,
    required this.onPress,
  });

  final Surah surah;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final muted = theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final name = AyahReferenceLogic.surahName(
      surah,
      surah.number,
      preferArabic: Localizations.localeOf(context).languageCode == 'ar',
      fallbackName: '',
    );
    final ayat = surah.ayahCount;
    final page = surah.startPage;
    final details = [
      if (ayat != null) localizedDigits(l10n, l10n.shareVerseCount(ayat)),
      if (page != null) l10n.pageLabel(page),
    ];

    return FTappable(
      onPress: onPress,
      selected: selected,
      semanticsLabel: [name, ...details].join(', '),
      excludeSemantics: true,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedBox(
          duration: theme.durations.instant,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? theme.surfaces.selected
                : colors.foreground.withValues(
                    alpha: states.contains(FTappableVariant.hovered) ? 0.05 : 0,
                  ),
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  localizedDigits(l10n, '${surah.number}'),
                  textAlign: TextAlign.center,
                  style: theme.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.primary : colors.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SurahNameText(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.md.copyWith(
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (details.isNotEmpty) Text(details.first, style: muted),
                  ],
                ),
              ),
              if (page != null)
                Text(localizedDigits(l10n, '$page'), style: muted),
            ],
          ),
        ),
      ),
    );
  }
}
