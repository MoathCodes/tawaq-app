import 'dart:io';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tawaq/core/utils/clipboard_image.dart';
import 'package:tawaq/core/utils/reveal_folder.dart';
import 'package:tawaq/core/utils/widget_to_image.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Exports a rendered share card as a PNG file or clipboard image.
Future<void> exportShareCardImage({
  required BuildContext context,
  required GlobalKey boundaryKey,
  required AppLocalizations l10n,
  required Color primaryColor,
  required String fileName,
  required bool copyToClipboard,
}) async {
  try {
    final bytes = await captureWidgetToPng(boundaryKey);
    if (bytes == null) {
      if (context.mounted) {
        showFToast(
          context: context,
          title: Text(l10n.shareCouldNotCreateImage),
        );
      }
      return;
    }

    if (copyToClipboard) {
      final error = await copyPngToClipboard(bytes, l10n: l10n);
      if (context.mounted) {
        showFToast(
          context: context,
          title: Text(error ?? l10n.shareImageCopied),
        );
      }
      return;
    }

    final directory = await exportDirectory();
    final file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(bytes);
    if (!context.mounted) return;

    showSavedFileToast(
      context: context,
      file: file,
      title: l10n.shareImageSavedTitle,
      primaryColor: primaryColor,
      l10n: l10n,
    );
  } on Object {
    if (context.mounted) {
      showFToast(context: context, title: Text(l10n.shareImageExportFailed));
    }
  }
}

/// Where exported files go: Downloads, or Documents when there is none.
Future<Directory> exportDirectory() async =>
    await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();

/// Tells the user [file] was saved and offers to open its folder.
void showSavedFileToast({
  required BuildContext context,
  required File file,
  required String title,
  required Color primaryColor,
  required AppLocalizations l10n,
}) {
  showFToast(
    context: context,
    icon: Icon(FLucideIcons.circleCheck, color: primaryColor),
    title: Text(title),
    description: Text(p.basename(file.path)),
    suffixBuilder: (toastContext, _) => FButton(
      variant: .secondary,
      onPress: () async {
        final opened = await revealFolderInFileManager(file.parent.path);
        if (!opened && toastContext.mounted) {
          showFToast(context: toastContext, title: Text(l10n.openFolderFailed));
        }
      },
      child: Text(l10n.openFolder),
    ),
  );
}
