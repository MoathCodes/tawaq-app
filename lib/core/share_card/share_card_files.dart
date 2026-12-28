import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/core/utils/image_pdf_export.dart';
import 'package:tawaq/core/utils/share_card_export.dart';

/// Writes the cards of one [ShareCardSet] to disk.
///
/// Files are finished in a folder of their own first, so a stopped or failed
/// export leaves nothing half written behind.
class ShareCardFiles {
  /// Creates a writer for [set]. Its files are called [name].
  new(this.set, {required String name}) : name = safeName(name);

  /// The cards.
  final ShareCardSet set;

  /// File name without an ending.
  final String name;

  ImagePdfExport? _pdf;
  bool _cancelled = false;

  /// Stops at the next card. The running export throws [ShareCardCancelled].
  void cancel() {
    _cancelled = true;
    _pdf?.cancel();
  }

  void _check() {
    if (_cancelled) throw const ShareCardCancelled();
  }

  /// Saves one picture, or a folder of numbered pictures, in [directory].
  Future<List<File>> images(
    Directory directory, {
    void Function(double done)? onProgress,
  }) async {
    if (set.pages.length == 1) {
      final bytes = await set.png(0);
      _check();
      final file = unusedFile(directory, name, 'png');
      await file.writeAsBytes(bytes, flush: true);
      return [file];
    }
    return await _staged(directory, (staging) async {
      final files = await _pages(staging, onProgress ?? (_) {});
      _check();
      final folder = await staging.rename(_unusedFolder(directory).path);
      return [
        for (final file in files)
          File(p.join(folder.path, p.basename(file.path))),
      ];
    });
  }

  /// Saves every card as one PDF in [directory].
  Future<File> pdf(
    Directory directory, {
    void Function(double done)? onProgress,
  }) => _staged(directory, (staging) async {
    final report = onProgress ?? (_) {};
    final files = await _pages(staging, (done) => report(done * 0.6));
    _check();
    final job = _pdf = ImagePdfExport();
    final made = p.join(staging.path, 'cards.pdf');
    try {
      await job.run(
        pages: [for (final file in files) file.path],
        destination: made,
        // Four by five, six inches wide.
        pageSize: (width: 432, height: 540),
        onProgress: (count) => report(0.6 + 0.4 * count / files.length),
      );
    } on ImagePdfCancelled {
      throw const ShareCardCancelled();
    } finally {
      _pdf = null;
    }
    _check();
    return File(made).rename(unusedFile(directory, name, 'pdf').path);
  });

  Future<T> _staged<T>(
    Directory directory,
    Future<T> Function(Directory staging) work,
  ) async {
    final staging = await directory.createTemp('.tawaq-share-');
    try {
      return await work(staging);
    } finally {
      if (staging.existsSync()) await staging.delete(recursive: true);
    }
  }

  Future<List<File>> _pages(
    Directory folder,
    void Function(double done) onProgress,
  ) async {
    final total = set.pages.length;
    final digits = '$total'.length.clamp(2, 4);
    final files = <File>[];
    for (var i = 0; i < total; i++) {
      _check();
      final bytes = await set.png(i);
      final number = '${i + 1}'.padLeft(digits, '0');
      final file = File(p.join(folder.path, '$name $number.png'));
      await file.writeAsBytes(bytes, flush: true);
      files.add(file);
      onProgress((i + 1) / total);
    }
    return files;
  }

  Directory _unusedFolder(Directory directory) {
    var folder = Directory(p.join(directory.path, name));
    for (var i = 2; folder.existsSync(); i++) {
      folder = Directory(p.join(directory.path, '$name ($i)'));
    }
    return folder;
  }

  /// [name] without what a file system refuses, and short enough for one.
  ///
  /// Arabic loses its vowel marks, which nobody types to find a file.
  static String safeName(String name) {
    final clean = name
        .replaceAll(RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u0640]'), '')
        .replaceAll('\u0671', '\u0627')
        .replaceAll(RegExp(r'[/\\\x00-\x1f<>:"|?*]'), '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // Arabic letters take two bytes each, and a name may have 255.
    final short = String.fromCharCodes(clean.runes.take(80)).trim();
    return short.isEmpty ? 'Tawaq' : short;
  }
}
