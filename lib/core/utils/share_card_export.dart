import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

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

/// Saves one file called [name] in [directory]. [write] makes it.
///
/// It is made in a hidden folder and moved once it is whole, so a stopped
/// export or a full disk never leaves half a file behind.
Future<File> saveFile(
  Directory directory,
  String name,
  String extension,
  Future<void> Function(File made) write,
) => inStagingFolder(directory, (staging) async {
  final made = File(p.join(staging.path, 'export.$extension'));
  await write(made);
  return await made.rename(unusedFile(directory, name, extension).path);
});

/// Runs [work] in a hidden folder inside [directory] that is gone afterwards.
Future<T> inStagingFolder<T>(
  Directory directory,
  Future<T> Function(Directory staging) work,
) async {
  final staging = await directory.createTemp('.tawaq-export-');
  try {
    return await work(staging);
  } finally {
    if (staging.existsSync()) await staging.delete(recursive: true);
  }
}

/// Encodes [image] as a PNG file and frees it.
Future<Uint8List> pngOf(ui.Image image) async {
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('PNG encoding failed');
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    image.dispose();
  }
}

/// [name] with a direction of its own, and with its number ranges kept from
/// turning round: after Arabic letters "2-4" would show as "4-2".
String readableFileName(String name) {
  final numbers = name.replaceAllMapped(
    RegExp(r'\d+(?:[-/.]\d+)+'),
    (match) => '\u2066${match[0]}\u2069',
  );
  return '\u2068$numbers\u2069';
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
    description: Text(
      // The title says what kind of file it is.
      readableFileName(
        inFolder
            ? p.basename(file.parent.path)
            : p.basenameWithoutExtension(file.path),
      ),
    ),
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
