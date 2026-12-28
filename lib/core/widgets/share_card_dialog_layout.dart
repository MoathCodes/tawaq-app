import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/theme/theme.dart';

/// The dialog a card is made in: its picture, its options, and what to do
/// with it.
class ShareCardDialog extends StatelessWidget {
  /// Creates a [ShareCardDialog].
  const new({
    required this.title,
    required this.child,
    required this.actions,
    super.key,
  });

  /// What is shared.
  final String title;

  /// A [ShareCardDialogLayout], and anything to report under it.
  final Widget child;

  /// The buttons, the main one last.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => TawaqDialogShell(
    title: title,
    width: 960,
    maxHeight: 680,
    action: DialogActions(actions),
    child: child,
  );
}

/// Shared preview/settings arrangement used by image share-card dialogs.
///
/// The feature supplies the preview and settings widgets. This widget only
/// standardizes the interaction model and responsive layout.
class ShareCardDialogLayout extends StatelessWidget {
  const new({required this.preview, required this.settings, super.key});

  final Widget preview;
  final Widget settings;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final preview = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.surfaces.chrome,
        borderRadius: theme.radii.md,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(child: this.preview),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= theme.breakpoints.sm;
        if (!sideBySide) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Quran's preview contains an Expanded reading viewport. Give
                // every preview a bounded height before putting the stacked
                // preview/settings composition in its scrolling body.
                SizedBox(
                  height: constraints.hasBoundedHeight
                      ? (constraints.maxHeight * 0.5).clamp(0.0, 240.0)
                      : 240,
                  child: preview,
                ),
                const SizedBox(height: AppSpacing.lg),
                settings,
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: preview),
            const SizedBox(width: AppSpacing.xl),
            SizedBox(
              width: 280,
              child: ScrollEdgeFade(
                color: theme.colors.card,
                child: SingleChildScrollView(child: settings),
              ),
            ),
          ],
        );
      },
    );
  }
}
