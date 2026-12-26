import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';

/// Builds the backup controls. The app layer supplies them, because backups
/// reach across every feature.
final settingsBackupPanelProvider = Provider<WidgetBuilder>(
  (ref) =>
      (_) => const SizedBox.shrink(),
);

/// Backup settings tab body.
class SettingsBackupTab extends ConsumerWidget {
  /// Creates [SettingsBackupTab].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SettingsSection(
      title: l10n.backupSectionTitle,
      subtitle: l10n.backupSectionSubtitle,
      child: ref.watch(settingsBackupPanelProvider)(context),
    );
  }
}
