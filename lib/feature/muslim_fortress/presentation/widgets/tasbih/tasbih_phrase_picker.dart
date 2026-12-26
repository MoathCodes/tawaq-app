import 'dart:async';

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/tasbih_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/own/own_dhikr_editor.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_dua_content.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// Lets the user pick or write a phrase. Returns its content id, or null.
Future<int?> showTasbihPhrasePicker(BuildContext context, {int? selected}) =>
    showDialog<int>(
      context: context,
      builder: (_) => _PhrasePicker(selected: selected),
    );

class _PhrasePicker extends ConsumerWidget {
  const new({this.selected});

  final int? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final phrases = ref.watch(tasbihPhrasesProvider);
    final counts = ref.watch(tasbihCountsStoreProvider).value ?? const {};
    final own = phrases.where((phrase) => phrase.isOwn);

    Future<void> write() async {
      final dhikr = await showOwnDhikrEditor(context);
      if (dhikr != null && context.mounted) {
        Navigator.of(context).pop(dhikr.id);
      }
    }

    Widget group(String label, Iterable<FortressDuaItem> items) => FTileGroup(
      label: Text(label),
      divider: FItemDivider.full,
      children: [
        for (final item in items)
          FTile(
            selected: item.contentId == selected,
            title: FortressDhikrText(
              item.text,
              style: theme.typography.body.lg.copyWith(
                fontFamily: FontFamily.uthmanTN,
                height: 1.7,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              l10n.fortressTasbihTotalOf(counts[item.contentId]?.total ?? 0),
            ),
            suffix: item.contentId == selected
                ? const Icon(FLucideIcons.check)
                : null,
            onPress: () => Navigator.of(context).pop(item.contentId),
          ),
      ],
    );

    return TawaqDialogShell(
      title: l10n.fortressTasbihChoose,
      width: 560,
      maxHeight: 720,
      scrollableBody: true,
      footer: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: FButton(
            variant: .outline,
            mainAxisSize: MainAxisSize.min,
            prefix: const Icon(FLucideIcons.plus),
            onPress: () => unawaited(write()),
            child: Text(l10n.fortressTasbihWrite),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xl,
          children: [
            if (own.isNotEmpty) group(l10n.fortressOwnAdhkar, own),
            group(
              l10n.fortressBookHisn,
              phrases.where((phrase) => !phrase.isOwn),
            ),
          ],
        ),
      ),
    );
  }
}
