import 'dart:async';

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/own/own_dhikr_editor.dart';

/// Reports a dhikr write that did not reach the disk.
void showOwnSaveFailedToast(BuildContext context) => showFToast(
  context: context,
  variant: .destructive,
  icon: const Icon(FLucideIcons.triangleAlert),
  title: Text(context.l10n.fortressOwnSaveFailed),
);

/// The user's dhikr with [id], if it still exists.
OwnDhikr? _find(ProviderContainer container, int id) => container
    .read(ownAdhkarStoreProvider)
    .value
    ?.where((dhikr) => dhikr.id == id)
    .firstOrNull;

/// Removes the dhikr with [id] and offers to put it back.
Future<void> deleteOwnDhikr(BuildContext context, int id) async {
  // The row leaves the list with the dhikr. The toast must not.
  final host = Navigator.of(context).context;
  final container = ProviderScope.containerOf(context, listen: false);
  final store = container.read(ownAdhkarStoreProvider.notifier);
  final dhikr = _find(container, id);
  if (dhikr == null) return;

  Future<void> guard(Future<void> Function() write) async {
    try {
      await write();
    } on Object catch (error, stack) {
      container
          .read(loggerProvider)
          .e('Changing own adhkar failed', error: error, stackTrace: stack);
      if (host.mounted) showOwnSaveFailedToast(host);
      rethrow;
    }
  }

  try {
    await guard(() => store.remove(dhikr));
  } on Object {
    return;
  }
  if (!host.mounted) return;
  showFToast(
    context: host,
    icon: const Icon(FLucideIcons.trash2),
    title: Text(host.l10n.fortressOwnDeleted),
    suffixBuilder: (_, entry) => FButton(
      variant: .outline,
      onPress: () {
        entry.dismiss();
        unawaited(guard(() => store.save(dhikr)).catchError((_) {}));
      },
      child: Text(host.l10n.fortressUndo),
    ),
  );
}

/// Buttons that change one of the user's own adhkar.
class OwnDhikrActions extends ConsumerWidget {
  /// Creates the buttons for the dhikr with [id].
  const new({
    required this.id,
    required this.index,
    required this.total,
    super.key,
  });

  /// The dhikr.
  final int id;

  /// Its place in the list.
  final int index;

  /// Length of the list.
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    Future<void> move(int to) async {
      try {
        await ref.read(ownAdhkarStoreProvider.notifier).move(id, to);
      } on Object catch (error, stack) {
        ref
            .read(loggerProvider)
            .e('Moving a dhikr failed', error: error, stackTrace: stack);
        if (context.mounted) showOwnSaveFailedToast(context);
      }
    }

    Widget button(IconData icon, String label, VoidCallback? onPress) =>
        AppTooltip(
          tipBuilder: (_, _) => Text(label),
          child: FButton.icon(
            size: .sm,
            variant: .ghost,
            semanticsLabel: label,
            onPress: onPress,
            child: Icon(icon, size: 16),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(FLucideIcons.pencil, l10n.fortressOwnEdit, () {
          final dhikr = _find(ProviderScope.containerOf(context), id);
          if (dhikr != null) {
            unawaited(showOwnDhikrEditor(context, dhikr: dhikr));
          }
        }),
        button(
          FLucideIcons.arrowUp,
          l10n.fortressOwnMoveUp,
          index == 0 ? null : () => unawaited(move(index - 1)),
        ),
        button(
          FLucideIcons.arrowDown,
          l10n.fortressOwnMoveDown,
          index == total - 1 ? null : () => unawaited(move(index + 1)),
        ),
        button(
          FLucideIcons.trash2,
          l10n.fortressOwnDelete,
          () => unawaited(deleteOwnDhikr(context, id)),
        ),
      ],
    );
  }
}

/// Opens the editor for a new dhikr.
class AddOwnDhikrButton extends StatelessWidget {
  /// Creates the button.
  const new({this.primary = false, super.key});

  /// Whether this is the main action of its place.
  final bool primary;

  @override
  Widget build(BuildContext context) => FButton(
    variant: primary ? .primary : .outline,
    mainAxisSize: MainAxisSize.min,
    prefix: const Icon(FLucideIcons.plus),
    onPress: () => unawaited(showOwnDhikrEditor(context)),
    child: Text(context.l10n.fortressOwnAdd),
  );
}
