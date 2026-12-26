import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/package_metadata_provider.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/backup/presentation/backup_labels.dart';
import 'package:tawaq/theme/theme.dart';

/// How a restore the user confirmed ended.
enum RestoreOutcome {
  /// The data is restored.
  restored,

  /// It failed, and the data is as it was before.
  rolledBack,

  /// It failed, and the next start puts the data back.
  interrupted,
}

/// Shows what [plan] holds and applies it once the user confirms.
///
/// Returns null when the user closes it without restoring.
Future<RestoreOutcome?> showRestoreDialog(
  BuildContext context,
  BackupService service,
  RestorePlan plan,
) => showDialog<RestoreOutcome>(
  context: context,
  builder: (_) => RestoreDialog(service: service, plan: plan),
);

/// Review of a backup file before it is restored.
class RestoreDialog extends HookConsumerWidget {
  /// Creates a [RestoreDialog].
  const new({required this.service, required this.plan, super.key});

  /// Applies the plan.
  final BackupService service;

  /// The checked file.
  final RestorePlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final muted = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final mode = useState(RestoreMode.merge);
    final applying = useState(false);
    final made = DateFormat.yMMMMd(l10n.localeName).add_jm()
      ..useNativeDigits = false;

    Future<void> apply() async {
      applying.value = true;
      final log = ref.read(loggerProvider);
      RestoreOutcome outcome;
      try {
        final metadata = await ref.read(packageMetadataProvider.future);
        await service.restore(plan, mode.value, appVersion: metadata.version);
        outcome = RestoreOutcome.restored;
      } on RestoreInterruptedException catch (error, stack) {
        log.e('Restore was not undone', error: error, stackTrace: stack);
        outcome = RestoreOutcome.interrupted;
      } on Object catch (error, stack) {
        // Anything else failed before the first write or was rolled back.
        log.e('Restore failed', error: error, stackTrace: stack);
        outcome = RestoreOutcome.rolledBack;
      }
      if (context.mounted) Navigator.of(context).pop(outcome);
    }

    return PopScope(
      // Closing now would hide how the restore ends.
      canPop: !applying.value,
      child: TawaqDialogShell(
        title: l10n.backupReviewTitle,
        subtitle: l10n.backupMadeOn(
          made.format(plan.document.createdAt.toLocal()),
          plan.document.appVersion,
        ),
        width: 600,
        scrollableBody: true,
        footer: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: applying.value
                    ? Semantics(
                        liveRegion: true,
                        child: Text(l10n.backupApplying, style: muted),
                      )
                    : const SizedBox.shrink(),
              ),
              FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                onPress: applying.value
                    ? null
                    : () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
              FButton(
                variant: mode.value == RestoreMode.replace
                    ? .destructive
                    : .primary,
                mainAxisSize: MainAxisSize.min,
                onPress: applying.value ? null : () => unawaited(apply()),
                child: Text(switch (mode.value) {
                  RestoreMode.merge => l10n.backupApplyMerge,
                  RestoreMode.replace => l10n.backupApplyReplace,
                }),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              FSelectTileGroup<RestoreMode>(
                enabled: !applying.value,
                control: FMultiValueControl.lifted(
                  value: {mode.value},
                  onChange: (selection) => mode.value =
                      selection.where((v) => v != mode.value).firstOrNull ??
                      mode.value,
                ),
                children: [
                  FSelectTile(
                    value: RestoreMode.merge,
                    title: Text(l10n.backupMerge),
                    subtitle: Text(
                      l10n.backupMergeHint,
                      maxLines: 6,
                      style: muted,
                    ),
                  ),
                  FSelectTile(
                    value: RestoreMode.replace,
                    title: Text(l10n.backupReplace),
                    subtitle: Text(
                      l10n.backupReplaceHint,
                      maxLines: 6,
                      style: muted,
                    ),
                  ),
                ],
              ),
              _Counts(plan: plan, mode: mode.value),
              Text(l10n.backupSafetyNote, style: muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const new({required this.plan, required this.mode});

  final RestorePlan plan;
  final RestoreMode mode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.theme;
    final style = theme.typography.body.sm;
    final head = style.copyWith(color: theme.colors.mutedForeground);

    Widget cell(String text, TextStyle style, {bool isName = false}) => Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.sm,
        end: AppSpacing.md,
      ),
      child: Text(
        text,
        style: style,
        textAlign: isName ? TextAlign.start : TextAlign.end,
      ),
    );

    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {0: FlexColumnWidth(2)},
      border: TableBorder(
        horizontalInside: BorderSide(color: theme.colors.border),
      ),
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            cell(l10n.backupColumnFile, head),
            cell(l10n.backupColumnHere, head),
            cell(l10n.backupColumnAfter, head),
          ],
        ),
        for (final id in BackupSectionId.values)
          TableRow(
            children: [
              cell(id.label(l10n), style, isName: true),
              // Settings are one set of choices, so a count would say nothing.
              if (id == BackupSectionId.settings) ...[
                const SizedBox.shrink(),
                const SizedBox.shrink(),
                cell(
                  mode == RestoreMode.merge
                      ? l10n.backupSettingsKept
                      : l10n.backupSettingsReplaced,
                  style.copyWith(fontWeight: FontWeight.w600),
                ),
              ] else ...[
                cell('${plan.countIn(id) ?? '–'}', style),
                cell('${plan.countHere(id)}', style),
                cell(
                  '${plan.countAfter(id, mode)}',
                  style.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
