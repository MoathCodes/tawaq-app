import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/utils/image_pdf_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('image-pdf-worker-');
  });
  tearDown(() => directory.delete(recursive: true));

  Future<ui.Image> page(int index) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(
      const ui.Rect.fromLTWH(0, 0, 8, 6),
      ui.Paint()..color = ui.Color.fromARGB(255, 0x99, 0x77, index),
    );
    return recorder.endRecording().toImage(8, 6);
  }

  Future<File> write(
    int count, {
    ImagePdfExport? job,
    Future<ui.Image> Function(int index)? draw,
    void Function(int done)? onProgress,
  }) async {
    final file = File('${directory.path}/booklet.pdf');
    await (job ?? ImagePdfExport()).run(
      count: count,
      draw: draw ?? page,
      destination: file.path,
      pageSize: (width: 432, height: 540),
      onProgress: onProgress ?? (_) {},
    );
    return file;
  }

  test('every page is written in order with its own colours', () async {
    final progress = <int>[];
    final file = await write(5, onProgress: progress.add);
    final bytes = await file.readAsBytes();
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF-'));
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 5);
    expect(progress, [1, 2, 3, 4, 5]);

    final images = [
      for (final match in RegExp('/Subtype ?/Image').allMatches(text))
        () {
          final start = text.indexOf('stream', match.end);
          final head = text.substring(text.lastIndexOf('obj', start), start);
          expect(head, contains('/FlateDecode'));
          expect(head, contains(RegExp('/Width 8')));
          expect(head, contains(RegExp('/Height 6')));
          final from = text.indexOf('\n', start) + 1;
          final length = int.parse(
            RegExp(r'/Length (\d+)').firstMatch(head)![1]!,
          );
          return zlib.decode(bytes.sublist(from, from + length));
        }(),
    ];
    expect(images, hasLength(5));
    for (final (index, pixels) in images.indexed) {
      expect(pixels, [
        for (var i = 0; i < 48; i++) ...[0x99, 0x77, index],
      ]);
    }
  });

  test('cancelling stops the pages and allows a fresh job', () async {
    final job = ImagePdfExport();
    var drawn = 0;
    await expectLater(
      write(
        100,
        job: job,
        draw: (index) {
          drawn++;
          return page(index);
        },
        onProgress: (_) => job.cancel(),
      ),
      throwsA(isA<ImagePdfCancelled>()),
    );
    expect(drawn, lessThan(10));
    expect(directory.listSync(), isEmpty);
    expect((await write(1)).existsSync(), isTrue);
  });

  test('cancelling before the worker has started is safe', () async {
    final job = ImagePdfExport();
    final result = write(3, job: job);
    job.cancel();
    await expectLater(result, throwsA(isA<ImagePdfCancelled>()));
  });

  test('a page that cannot be drawn ends the export', () async {
    await expectLater(
      write(4, draw: (index) => index == 2 ? throw StateError('') : page(0)),
      throwsA(isA<StateError>()),
    );
  });

  test('a file that cannot be written ends the export', () async {
    await expectLater(
      ImagePdfExport().run(
        count: 1,
        draw: page,
        destination: '${directory.path}/missing/failed.pdf',
        pageSize: (width: 432, height: 540),
        onProgress: (_) {},
      ),
      throwsA(isA<FileSystemException>()),
    );
  });
}
