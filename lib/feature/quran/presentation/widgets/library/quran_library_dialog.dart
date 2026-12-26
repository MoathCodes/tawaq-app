import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmarks_view.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_view.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens bookmarks and the khatmah plan above the reader.
Future<void> showQuranLibrary(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const QuranLibraryDialog(),
);

/// Bookmarks and khatmah in one dialog.
class QuranLibraryDialog extends HookWidget {
  /// Creates a [QuranLibraryDialog].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tab = useState(0);
    void close() => Navigator.of(context).pop();

    return TawaqDialogShell(
      title: l10n.quranBookmarkLibraryTitle,
      width: 720,
      headerBottom: NonSelectable(
        child: FTabs(
          style: context.theme.tabs.compact,
          control: FTabControl.lifted(
            index: tab.value,
            onChange: (index) => tab.value = index,
          ),
          children: [
            FTabEntry(
              label: Text(l10n.quranBookmarkTab),
              child: const SizedBox.shrink(),
            ),
            FTabEntry(
              label: Text(l10n.khatmahTab),
              child: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      // The lists scroll to the dialog's edge and bring their own gutter.
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: dialogConstraints(context, preferredHeight: 620).maxHeight,
        child: tab.value == 0
            ? BookmarksView(onOpened: close)
            : KhatmahView(onOpened: close),
      ),
    );
  }
}
