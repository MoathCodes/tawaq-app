import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// Ways into the tasbih counter and the user's own adhkar.
class FortressOwnShortcuts extends ConsumerWidget {
  /// Creates the buttons.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      const TasbihButton(),
      FButton(
        variant: .outline,
        mainAxisSize: MainAxisSize.min,
        prefix: const Icon(FLucideIcons.notebookPen),
        onPress: () => ref
            .read(fortressScreenControllerProvider.notifier)
            .openChapter(kOwnAdhkarChapterId),
        child: Text(context.l10n.fortressOwnAdhkar),
      ),
    ],
  );
}

/// Opens the tasbih counter.
class TasbihButton extends StatelessWidget {
  /// Creates the button.
  const new({super.key});

  @override
  Widget build(BuildContext context) => FButton(
    variant: .outline,
    mainAxisSize: MainAxisSize.min,
    prefix: const Icon(FLucideIcons.circleDotDashed),
    onPress: () => context.go(kTasbihPath),
    child: Text(context.l10n.fortressTasbih),
  );
}
