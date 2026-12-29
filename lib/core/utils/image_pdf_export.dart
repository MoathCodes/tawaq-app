import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdf/pdf.dart';

/// Turns drawn pages into a PDF, one image per page.
///
/// Pages are drawn by Flutter so Arabic shaping and the app's fonts come out
/// exactly as on screen. A worker isolate compresses them and writes the file.
/// It gets the pixels as they were drawn: packing each page as a PNG first, only
/// to unpack it again, took longer than everything else together.
class ImagePdfExport {
  final _messages = ReceivePort();
  final _done = Completer<void>();
  Isolate? _worker;
  bool _cancelled = false;

  /// Pages that are drawn but not yet compressed. Each is 13 MB.
  static const _waiting = 2;

  /// Writes [count] pages of [pageSize] points to [destination]. [draw] gives
  /// each one, without transparency.
  Future<void> run({
    required int count,
    required Future<ui.Image> Function(int index) draw,
    required String destination,
    required ({double width, double height}) pageSize,
    required void Function(int done) onProgress,
  }) async {
    // Cancellation may arrive while Isolate.spawn is still completing.
    _done.future.ignore();
    final started = Completer<SendPort>();
    var packed = 0;
    var room = Completer<void>();
    _messages.listen((message) {
      if (_done.isCompleted) return;
      switch (message) {
        case final SendPort pages:
          started.complete(pages);
        case final int done:
          packed = done;
          room.complete();
          room = Completer<void>();
          onProgress(done);
        case 'ready':
          _done.complete();
        case final FileSystemException error:
          _done.completeError(error);
        case [final String error, String _]:
          _done.completeError(StateError(error));
        case null:
          _done.completeError(StateError('PDF worker exited before finishing'));
      }
    });
    // Waits for the worker, or throws what stopped it.
    Future<T> orStopped<T>(Future<T> step) =>
        Future.any([step, _done.future.then((_) => step)]);
    try {
      _worker = await Isolate.spawn(
        _writePdf,
        (destination, pageSize, _messages.sendPort),
        onError: _messages.sendPort,
        onExit: _messages.sendPort,
        debugName: 'Image PDF export',
      );
      if (_cancelled) _worker!.kill(priority: Isolate.immediate);
      final pages = await orStopped(started.future);
      for (var index = 0; index < count; index++) {
        while (index - packed >= _waiting) {
          await orStopped(room.future);
        }
        final image = await draw(index);
        try {
          final pixels = (await image.toByteData())!;
          if (_cancelled) throw const ImagePdfCancelled();
          pages.send((
            image.width,
            image.height,
            TransferableTypedData.fromList([pixels]),
          ));
        } finally {
          image.dispose();
        }
      }
      pages.send(null);
      await _done.future;
    } finally {
      _worker?.kill(priority: Isolate.immediate);
      _worker = null;
      _messages.close();
    }
  }

  /// Stops [run], which then throws [ImagePdfCancelled].
  void cancel() {
    _cancelled = true;
    _worker?.kill(priority: Isolate.immediate);
    if (!_done.isCompleted) _done.completeError(const ImagePdfCancelled());
  }
}

/// Thrown by [ImagePdfExport.run] after [ImagePdfExport.cancel].
class ImagePdfCancelled implements Exception {
  /// Creates the exception.
  const new();
}

typedef _PdfRequest = (
  String destination,
  ({double width, double height}) pageSize,
  SendPort messages,
);

Future<void> _writePdf(_PdfRequest request) async {
  final (destination, pageSize, messages) = request;
  final document = PdfDocument(deflate: zlib.encode);
  final format = PdfPageFormat(pageSize.width, pageSize.height);
  final pages = ReceivePort();
  messages.send(pages.sendPort);
  var done = 0;
  await for (final page in pages) {
    if (page is! (int, int, TransferableTypedData)) break;
    final (width, height, pixels) = page;
    final packed = _packed(pixels.materialize().asUint8List());
    // The one constructor that takes bytes which are compressed already. They
    // are not a JPEG, so the filter is named again.
    final image = PdfImage.jpegStream(
      document,
      width: width,
      height: height,
      length: packed.length,
      write: (output) => output.putBytes(packed),
    )..params['/Filter'] = const PdfName('/FlateDecode');
    PdfPage(
      document,
      pageFormat: format,
    ).getGraphics().drawImage(image, 0, 0, format.width, format.height);
    messages.send(++done);
  }
  pages.close();
  final bytes = await document.save();
  try {
    await File(destination).writeAsBytes(bytes, flush: true);
    messages.send('ready');
  } on FileSystemException catch (error) {
    // An uncaught error arrives as text only, and the caller has to know that
    // it was the disk to offer another folder.
    messages.send(error);
  }
}

/// The colours of [pixels] without their alpha, compressed.
Uint8List _packed(Uint8List pixels) {
  final colours = Uint8List(pixels.length ~/ 4 * 3);
  for (var from = 0, to = 0; from < pixels.length; from += 4) {
    colours[to++] = pixels[from];
    colours[to++] = pixels[from + 1];
    colours[to++] = pixels[from + 2];
  }
  final packed = zlib.encode(colours);
  return packed is Uint8List ? packed : Uint8List.fromList(packed);
}
