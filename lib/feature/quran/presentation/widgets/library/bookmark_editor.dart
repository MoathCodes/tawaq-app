import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens the label and color editor for [bookmark].
Future<void> showBookmarkEditor(
  BuildContext context,
  QuranBookmark bookmark,
  String place,
) => showDialog<void>(
  context: context,
  builder: (_) => _BookmarkEditor(bookmark: bookmark, place: place),
);

class _BookmarkEditor extends HookConsumerWidget {
  const new({required this.bookmark, required this.place});

  final QuranBookmark bookmark;
  final String place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final label = useTextEditingController(text: bookmark.label);
    final color = useState(bookmark.color);
    final saving = useState(false);

    Future<void> save() async {
      if (saving.value) return;
      saving.value = true;
      final text = label.text.trim();
      try {
        await ref
            .read(quranBookmarksStoreProvider.notifier)
            .save(
              bookmark.copyWith(
                label: text.isEmpty ? null : text,
                color: color.value,
              ),
            );
        if (context.mounted) Navigator.of(context).pop();
      } on Object {
        if (!context.mounted) return;
        saving.value = false;
        showBookmarkSaveFailedToast(context);
      }
    }

    return TawaqDialogShell(
      title: l10n.quranBookmarkEdit,
      subtitle: place,
      width: 420,
      scrollableBody: true,
      footer: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FButton(
              mainAxisSize: MainAxisSize.min,
              onPress: saving.value ? null : save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            FTextField(
              control: FTextFieldControl.managed(controller: label),
              label: Text(l10n.quranBookmarkLabelField),
              hint: l10n.quranBookmarkLabelHint,
              autofocus: true,
              maxLines: 1,
              inputFormatters: [
                LengthLimitingTextInputFormatter(kQuranBookmarkLabelMaxLength),
              ],
              onSubmit: (_) => save(),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  l10n.quranBookmarkColorField,
                  style: theme.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final option in QuranBookmarkColor.values)
                      _ColorChoice(
                        color: option,
                        selected: option == color.value,
                        onPress: () => color.value = option,
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorChoice extends StatelessWidget {
  const new({
    required this.color,
    required this.selected,
    required this.onPress,
  });

  final QuranBookmarkColor color;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final name = color.localizedName(context.l10n);
    final resolved = color.resolve(theme);
    return FTooltip(
      tipBuilder: (_, _) => Text(name),
      child: FTappable(
        semanticsLabel: name,
        selected: selected,
        onPress: onPress,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            border: Border.all(
              color: selected ? resolved : theme.colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Icon(
            selected ? FLucideIcons.bookmarkCheck : FLucideIcons.bookmark,
            size: 20,
            color: resolved,
          ),
        ),
      ),
    );
  }
}
