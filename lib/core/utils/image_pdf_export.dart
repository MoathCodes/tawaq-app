import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pdf;

/// Turns rendered page images into a PDF, one image per page.
///
/// Pages are drawn by Flutter so Arabic shaping and the app's fonts come out
/// exactly as on screen. Owns cancellable PDF decoding, assembly, compression, and disk writing on
/// a worker isolate. Only paths and progress cross the isolate boundary.
class ImagePdfExport {
  final _messages = ReceivePort();
  final _done = Completer<void>();
  Isolate? _worker;
  bool _cancelled = false;

  Future<void> run({
    required List<String> pages,
    required String destination,
    required ({double width, double height}) pageSize,
    required void Function(int) onProgress,
  }) async {
    // Cancellation may arrive while Isolate.spawn is still completing.
    _done.future.ignore();
    _messages.listen((message) {
      if (_done.isCompleted) return;
      switch (message) {
        case int count:
          onProgress(count);
        case 'ready':
          _done.complete();
        case [String error, String _]:
          _done.completeError(StateError(error));
        case null:
          _done.completeError(StateError('PDF worker exited before finishing'));
      }
    });
    try {
      _worker = await Isolate.spawn(
        _writePdf,
        (pages, destination, pageSize, _messages.sendPort),
        onError: _messages.sendPort,
        onExit: _messages.sendPort,
        debugName: 'Image PDF export',
      );
      if (_cancelled) _worker!.kill(priority: Isolate.immediate);
      await _done.future;
    } finally {
      _worker?.kill(priority: Isolate.immediate);
      _worker = null;
      _messages.close();
    }
  }

  void cancel() {
    _cancelled = true;
    _worker?.kill(priority: Isolate.immediate);
    if (!_done.isCompleted) _done.completeError(const ImagePdfCancelled());
  }
}

/// Thrown by [ImagePdfExport.run] after [ImagePdfExport.cancel].
class ImagePdfCancelled implements Exception {
  const ImagePdfCancelled();
}

typedef _PdfRequest = (
  List<String> pages,
  String destination,
  ({double width, double height}) pageSize,
  SendPort messages,
);

Future<void> _writePdf(_PdfRequest request) async {
  final (pages, destination, pageSize, messages) = request;
  final document = pdf.Document();
  for (final (index, path) in pages.indexed) {
    final image = pdf.MemoryImage(await File(path).readAsBytes());
    document.addPage(
      pdf.Page(
        pageFormat: PdfPageFormat(pageSize.width, pageSize.height),
        margin: pdf.EdgeInsets.zero,
        build: (_) => pdf.Image(image, fit: pdf.BoxFit.fill),
      ),
    );
    messages.send(index + 1);
  }
  await File(destination).writeAsBytes(await document.save(), flush: true);
  messages.send('ready');
}
