import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/edition_select.dart';

/// Chooses the translation shown in the study panel.
class TranslationSourceSelector extends ConsumerWidget {
  /// Creates a [TranslationSourceSelector].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => EditionSelect(
    kind: .translation,
    selected: ref.watch(
      quranScreenSettingsProvider.select(
        (settings) =>
            settings.value?.selectedTranslation ?? kDefaultTranslation,
      ),
    ),
    onSelected: (edition) => ref
        .read(quranScreenSettingsProvider.notifier)
        .setSelectedTranslation(edition),
  );
}
