import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/edition_select.dart';

/// Chooses the tafsir shown in the study panel.
class TafsirSourceSelector extends ConsumerWidget {
  /// Creates a [TafsirSourceSelector].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => EditionSelect(
    kind: .tafsir,
    selected: ref.watch(
      quranScreenSettingsProvider.select(
        (settings) => settings.value?.selectedTafsir ?? kDefaultTafsir,
      ),
    ),
    onSelected: (edition) => ref
        .read(quranScreenSettingsProvider.notifier)
        .setSelectedTafsir(edition),
  );
}
