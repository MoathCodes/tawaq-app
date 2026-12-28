import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tawaq/core/utils/reveal_folder.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Runs [write] in the folder for exported files: Downloads, or Documents when
/// there is none.
///
/// When that folder cannot be written to, the person chooses another one. If
/// they choose none, the error is thrown on.
Future<T> exportFiles<T>(Future<T> Function(Directory directory) write) async {
  try {
    return await write(
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory(),
    );
  } on FileSystemException {
    final chosen = await getDirectoryPath();
    if (chosen == null) rethrow;
    return await write(Directory(chosen));
  }
}

/// A file in [directory] that does not exist yet, so an earlier export the user
/// may have edited is never overwritten.
File unusedFile(Directory directory, String name, String extension) {
  var file = File(p.join(directory.path, '$name.$extension'));
  for (var i = 2; file.existsSync(); i++) {
    file = File(p.join(directory.path, '$name ($i).$extension'));
  }
  return file;
}

/// Tells the user [file] was saved and offers to open its folder.
///
/// With [inFolder] it is one of several in a folder of their own, and the
/// folder is named instead.
void showSavedFileToast({
  required BuildContext context,
  required File file,
  required String title,
  required Color primaryColor,
  required AppLocalizations l10n,
  bool inFolder = false,
}) {
  showFToast(
    context: context,
    icon: Icon(FLucideIcons.circleCheck, color: primaryColor),
    title: Text(title),
    description: Text(p.basename(inFolder ? file.parent.path : file.path)),
    suffixBuilder: (toastContext, _) => FButton(
      variant: .outline,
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
