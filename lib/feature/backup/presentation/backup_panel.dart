import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/package_metadata_provider.dart';
import 'package:tawaq/core/utils/reveal_folder.dart';
import 'package:tawaq/core/widgets/alert_text.dart';
import 'package:tawaq/core/widgets/settings_rows.dart';
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/domain/backup_document.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/backup/presentation/backup_labels.dart';
import 'package:tawaq/feature/backup/presentation/backup_provider.dart';
import 'package:tawaq/feature/backup/presentation/restore_dialog.dart';
import 'package:tawaq/theme/theme.dart';

/// Saves the user's data to a file and restores it.
class BackupPanel extends HookConsumerWidget {
  /// Creates a [BackupPanel].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final muted = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final busy = useState(false);
    final saving = useState(false);
    final problem = useState<({String title, String? body})?>(null);
    final service = ref.watch(backupServiceProvider).value;
    final hasSafetyCopies = service?.directory.existsSync() ?? false;

    Future<void> run(Future<void> Function(BackupService) action) async {
      if (busy.value) return;
      busy.value = true;
      problem.value = null;
      try {
        await action(await ref.read(backupServiceProvider.future));
      } finally {
        if (context.mounted) {
          busy.value = false;
          saving.value = false;
        }
      }
    }

    /// Opens a system window. Reports a window that cannot open.
    Future<String?> pick(Future<String?> Function(BackupFilePicker) ask) async {
      try {
        return await ask(ref.read(backupFilePickerProvider));
      } on Object catch (error, stack) {
        ref
            .read(loggerProvider)
            .e('File window failed', error: error, stackTrace: stack);
        if (context.mounted) {
          problem.value = (title: l10n.backupPickerFailed, body: null);
        }
        return null;
      }
    }

    Future<void> save(BackupService service) async {
      final day = DateFormat('yyyy-MM-dd', 'en').format(DateTime.now());
      final path = await pick(
        (picker) => picker.chooseSavePath(
          suggestedName: 'tawaq-$day.$kBackupFileExtension',
          typeLabel: l10n.backupFileType,
        ),
      );
      if (path == null || !context.mounted) return;
      saving.value = true;
      try {
        final metadata = await ref.read(packageMetadataProvider.future);
        await service.export(path, appVersion: metadata.version);
        if (!context.mounted) return;
        showFToast(
          context: context,
          icon: Icon(FLucideIcons.circleCheck, color: theme.colors.primary),
          title: Text(l10n.backupSaved),
          description: Text(p.basename(path)),
          suffixBuilder: (toastContext, _) => FButton(
            variant: .secondary,
            onPress: () =>
                unawaited(_openFolder(toastContext, p.dirname(path))),
            child: Text(l10n.openFolder),
          ),
        );
      } on Object catch (error, stack) {
        ref
            .read(loggerProvider)
            .e('Backup failed', error: error, stackTrace: stack);
        if (context.mounted) {
          problem.value = (title: l10n.backupSaveFailed, body: null);
        }
      }
    }

    Future<void> restore(BackupService service) async {
      final path = await pick(
        (picker) => picker.chooseFile(typeLabel: l10n.backupFileType),
      );
      if (path == null || !context.mounted) return;
      final RestorePlan plan;
      try {
        plan = await service.inspect(path);
      } on BackupFileException catch (error) {
        if (context.mounted) {
          problem.value = (
            title: l10n.backupProblemTitle,
            body: '${error.problem.label(l10n)} ${l10n.backupProblemUnchanged}',
          );
        }
        return;
      }
      if (!context.mounted) return;
      final outcome = await showRestoreDialog(context, service, plan);
      if (!context.mounted) return;
      // The restore can switch the language, so read the strings again.
      final text = context.l10n;
      switch (outcome) {
        case null:
          break;
        case RestoreOutcome.restored:
          showFToast(
            context: context,
            icon: Icon(
              FLucideIcons.circleCheck,
              color: context.theme.colors.primary,
            ),
            title: Text(text.backupRestored),
            description: Text(text.backupRestoredHint),
          );
        case RestoreOutcome.rolledBack:
          problem.value = (title: text.backupRestoreRolledBack, body: null);
        case RestoreOutcome.interrupted:
          problem.value = (title: text.backupRestoreInterrupted, body: null);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        FAlert(
          icon: const Icon(FLucideIcons.lock),
          title: AlertText(l10n.backupPrivacyTitle),
          subtitle: AlertText(l10n.backupPrivacyBody),
        ),
        if (problem.value case (:final title, :final body))
          FAlert(
            variant: .destructive,
            title: AlertText(title),
            subtitle: body == null ? null : AlertText(body),
          ),
        SettingsRows(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  l10n.backupIncludes,
                  style: theme.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final section in BackupSectionId.values)
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Icon(
                        FLucideIcons.check,
                        size: 16,
                        color: theme.colors.primary,
                      ),
                      Expanded(
                        child: Text(
                          section.label(l10n),
                          style: theme.typography.body.sm,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.backupExcludes, style: muted),
              ],
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FButton(
                  mainAxisSize: MainAxisSize.min,
                  prefix: const Icon(FLucideIcons.download, size: 16),
                  onPress: busy.value ? null : () => unawaited(run(save)),
                  child: Text(
                    saving.value ? l10n.backupCreating : l10n.backupCreate,
                  ),
                ),
                FButton(
                  variant: .outline,
                  mainAxisSize: MainAxisSize.min,
                  prefix: const Icon(FLucideIcons.upload, size: 16),
                  onPress: busy.value ? null : () => unawaited(run(restore)),
                  child: Text(l10n.backupRestore),
                ),
                if (hasSafetyCopies)
                  FButton(
                    variant: .ghost,
                    mainAxisSize: MainAxisSize.min,
                    prefix: const Icon(FLucideIcons.folderOpen, size: 16),
                    onPress: () => unawaited(
                      _openFolder(context, service!.directory.path),
                    ),
                    child: Text(l10n.backupSafetyCopies),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _openFolder(BuildContext context, String path) async {
  final opened = await revealFolderInFileManager(path);
  if (!opened && context.mounted) {
    showFToast(context: context, title: Text(context.l10n.openFolderFailed));
  }
}
