import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';

/// The last surah that has begun by [page].
Surah? surahOnMushafPage(MushafReaderController controller, int page) {
  Surah? found;
  for (var number = 1; number <= MushafConstants.surahCount; number++) {
    final surah = controller.getSurahSync(number);
    final start = surah?.startPage;
    if (start == null || start > page) break;
    found = surah;
  }
  return found;
}

/// Runs through the whole Mushaf, and names the place under the thumb.
///
/// It starts on the right in both languages, as the Mushaf does.
class QuranPageSlider extends HookConsumerWidget {
  /// Creates a [QuranPageSlider].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(quranMushafControllerProvider);
    final page = useListenableSelector(
      controller.page,
      () => controller.currentPage,
    );
    // Where the thumb is held. The book opens there once it is let go.
    final held = useState<int?>(null);
    const last = MushafConstants.pageCount;
    double positionOf(int page) => (page - 1) / (last - 1);
    int pageAt(double position) =>
        (position * (last - 1)).round().clamp(0, last - 1) + 1;
    String place(double position) {
      final at = pageAt(position);
      final surah = surahOnMushafPage(controller, at);
      final name = AyahReferenceLogic.surahName(
        surah,
        surah?.number ?? 0,
        preferArabic: Localizations.localeOf(context).languageCode == 'ar',
        fallbackName: '',
      );
      return [if (name.isNotEmpty) name, l10n.pageLabel(at)].join(' • ');
    }

    final direction = Directionality.of(context);
    final colors = context.theme.colors;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: FSlider(
        key: const ValueKey('quran-page-slider'),
        // It says where the reader is. It should not compete with the page.
        style: .delta(
          crossAxisExtent: 4,
          thumbSize: 14,
          activeColor: .delta([
            .all(colors.primary.withValues(alpha: 0.45)),
          ]),
        ),
        tooltipBuilder: (_, position) =>
            Text(place(position), textDirection: direction),
        semanticFormatterCallback: (value) => place(value.max),
        semanticValueFormatterCallback: place,
        control: FSliderControl.liftedContinuous(
          value: FSliderValue(max: positionOf(held.value ?? page)),
          onChange: (value) => held.value = pageAt(value.max),
        ),
        onEnd: (_) {
          final target = held.value;
          held.value = null;
          if (target != null) controller.jumpToPage(target);
        },
      ),
    );
  }
}
