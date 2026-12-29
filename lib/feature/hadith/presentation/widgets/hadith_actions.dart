import 'dart:async';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_accessibility.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_window.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_text.dart';

/// What can be done with one hadith, in one order on its card and in the reader.
///
/// The ones every hadith has stand last, so they keep their place when another
/// hadith offers more. The way out to Dorar is in the reader only.
class HadithRecordActions extends ConsumerWidget {
  /// Creates the actions of a hadith record.
  const HadithRecordActions({
    required this.hadith,
    this.isFavorite,
    this.onToggleFavorite,
    this.inReader = false,
    super.key,
  });

  /// The record.
  final DetailedHadith hadith;

  /// Whether it is saved, when the caller already knows.
  final bool? isFavorite;

  /// Replaces saving and removing.
  final VoidCallback? onToggleFavorite;

  /// Whether the actions stand over the open hadith.
  final bool inReader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // This record only, so one new bookmark does not rebuild every card.
    final stored = ref.watch(
      hadithFavoritesProvider.select(
        (saved) =>
            saved.value?.any((r) => r.recordKey == hadith.recordKey) ?? false,
      ),
    );
    final bool favorite = isFavorite ?? stored;
    final webUri = hadith.webUri;
    // On a narrow phone they take a second line.
    return Wrap(
      children: [
        if (hadith.categories.isNotEmpty) _TopicsMenu(hadith),
        _HadithAction(
          icon: FLucideIcons.share2,
          label: l10n.hadithShare,
          onPress: () => showHadithShareDialog(context, hadith),
        ),
        _HadithAction(
          icon: FLucideIcons.copy,
          label: l10n.menuCopyText,
          onPress: () => _copy(
            context,
            text: hadithShareText(hadith, l10n),
            done: l10n.hadithCopied,
          ),
        ),
        _HadithAction(
          icon: favorite ? FLucideIcons.bookmarkCheck : FLucideIcons.bookmark,
          label: favorite ? l10n.menuRemoveBookmark : l10n.menuAddBookmark,
          active: favorite,
          onPress:
              onToggleFavorite ??
              () async {
                try {
                  await ref
                      .read(hadithSessionControllerProvider.notifier)
                      .toggleFavorite(hadith);
                } on Object {
                  if (context.mounted) {
                    showFToast(
                      context: context,
                      title: Text(l10n.hadithBookmarkFailed),
                    );
                  }
                }
              },
        ),
        if (inReader && webUri != null) HadithOpenOnDorar(webUri),
      ],
    );
  }
}

/// What can be done with an entry of the list of sayings that are not authentic.
///
/// Dorar gives these no source, so they cannot be saved or shared as a hadith.
class HadithInauthenticActions extends StatelessWidget {
  /// Creates the actions of [narration].
  const HadithInauthenticActions({
    required this.narration,
    this.inReader = false,
    super.key,
  });

  /// The entry.
  final InauthenticNarration narration;

  /// Whether the actions stand over the open entry.
  final bool inReader;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HadithAction(
          icon: FLucideIcons.copy,
          label: l10n.menuCopyText,
          // The ruling travels with the text, so a copy cannot pass as a
          // hadith.
          onPress: () => _copy(
            context,
            text:
                '${narration.text}\n'
                '${l10n.hadithInauthenticRuling}: ${narration.ruling}\n'
                '${narration.uri}',
            done: l10n.hadithInauthenticCopied,
          ),
        ),
        if (inReader) HadithOpenOnDorar(narration.uri),
      ],
    );
  }
}

/// Opens the page on Dorar that the reader shows.
class HadithOpenOnDorar extends ConsumerWidget {
  /// Creates a link to [uri].
  const HadithOpenOnDorar(this.uri, {super.key});

  /// The page.
  final Uri uri;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _HadithAction(
    icon: FLucideIcons.externalLink,
    label: context.l10n.hadithOpenOnDorar,
    onPress: () => ref.read(externalLinkLauncherProvider)(uri),
  );
}

Future<void> _copy(
  BuildContext context, {
  required String text,
  required String done,
}) async {
  var message = done;
  final failed = context.l10n.hadithCopyFailed;
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } on Object {
    message = failed;
  }
  if (context.mounted) showFToast(context: context, title: Text(message));
}

class _HadithAction extends StatelessWidget {
  const _HadithAction({
    required this.icon,
    required this.label,
    required this.onPress,
    this.active = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPress;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return AppTooltip(
      tipBuilder: (_, _) => Text(label),
      child: FButton.icon(
        variant: .ghost,
        semanticsLabel: label,
        onPress: onPress,
        child: HadithDecorExcludeSemantics(
          child: Icon(
            icon,
            size: 18,
            color: active ? colors.primary : colors.mutedForeground,
          ),
        ),
      ),
    );
  }
}

/// The topics Dorar files the hadith under.
class _TopicsMenu extends ConsumerWidget {
  const _TopicsMenu(this.hadith);
  final DetailedHadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopoverFocus(
    builder: (focus) => FPopoverMenu(
      focusNode: focus,
      groupId: focus,
      // Topic names are long and must read in full.
      style: const .delta(maxWidth: 420),
      menuAnchor: AlignmentDirectional.topEnd,
      childAnchor: AlignmentDirectional.bottomEnd,
      menuBuilder: (_, popover, _) => [
        FItemGroup(
          children: [
            for (final category in hadith.categories)
              FItem(
                title: Text(category.name),
                onPress: () {
                  unawaited(popover.hide());
                  ref
                      .read(hadithSessionControllerProvider.notifier)
                      .openCategory(category.toThematicCategory());
                },
              ),
          ],
        ),
      ],
      builder: (context, popover, _) => _HadithAction(
        icon: FLucideIcons.library,
        label: context.l10n.hadithTopics,
        onPress: () => focus.toggle(popover),
      ),
    ),
  );
}
