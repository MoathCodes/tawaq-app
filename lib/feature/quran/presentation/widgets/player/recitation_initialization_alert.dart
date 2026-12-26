import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// Says that recitation could not be prepared, and offers another try.
class RecitationInitializationAlert extends ConsumerWidget {
  /// Creates the alert.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final error = ref.watch(
      recitationControllerProvider.select((state) => state.initializationError),
    );
    return FAlert(
      variant: .destructive,
      icon: const Icon(FLucideIcons.triangleAlert),
      title: Text(l10n.quranRecitationInitializationFailed),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(error),
          ],
          const SizedBox(height: AppSpacing.md),
          FButton(
            onPress: () => ref
                .read(recitationControllerProvider.notifier)
                .retryInitialization(),
            child: Text(l10n.quranRecitationRetryInitialization),
          ),
        ],
      ),
    );
  }
}
