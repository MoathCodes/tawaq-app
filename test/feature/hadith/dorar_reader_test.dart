import 'dart:io';
import 'dart:isolate';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/feature/hadith/data/database/hadith_local_database.dart';
import 'package:tawaq/feature/hadith/data/dorar_reader.dart';
import 'package:tawaq/feature/hadith/data/repository/hadith_repository.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';

class _Local extends Mock implements HadithLocalDatabase {}

/// Accepts what could travel to the worker, without asking Dorar.
class _Border implements DorarReader {
  int passed = 0;

  @override
  Future<T> read<T>(DorarRequest<T> request) async {
    final port = ReceivePort();
    port.sendPort.send(request);
    await port.first;
    passed++;
    throw const DorarNetworkException('not asked');
  }
}

void main() {
  group('the worker', () {
    late DorarWorker worker;
    late Directory directory;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('dorar_reader');
      worker = DorarWorker(directory, rest: const Duration(milliseconds: 50));
    });
    tearDown(() async {
      worker.stop();
      await directory.delete(recursive: true);
    });

    test('answers away from the isolate that draws', () async {
      expect(
        await worker.read((_) async => Isolate.current.debugName),
        'dorar',
      );
    });

    test('rests when nothing is asked, and starts again', () async {
      Future<int> isolate() =>
          worker.read((_) async => Isolate.current.hashCode);
      final first = await isolate();
      expect(await isolate(), first);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(await isolate(), isNot(first));
    });

    test('keeps the kind of failure, which decides what the page says', () {
      expect(
        worker.read((dorar) => dorar.getSharhById('')),
        throwsA(isA<DorarValidationException>()),
      );
    });

    test('fails instead of waiting when an answer cannot travel', () {
      expect(worker.read<Object>((_) async => ReceivePort()), throwsStateError);
    });
  });

  test('every question the pages ask can travel to the worker', () async {
    final border = _Border();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [dorarReaderProvider.overrideWith((ref) async => border)],
    );
    addTearDown(container.dispose);
    final record = HadithRecordId('1');
    final topic = CategorySelector('1');
    final repository = HadithRepository.lazy(
      client: () => throw UnimplementedError(),
      reader: () async => border,
      local: _Local(),
      log: Logger(level: Level.off),
    );
    final questions = <Future<Object?> Function()>[
      () => container.read(hadithSharhProvider(SharhId('1')).future),
      () => container.read(hadithUsulProvider(record).future),
      for (final kind in RelatedHadithKind.values)
        () => container.read(hadithRelatedProvider(record, kind).future),
      () => container.read(hadithAsbabProvider(record).future),
      () => container.read(hadithTopicRootsProvider.future),
      () => container.read(hadithTopicChildrenProvider(topic).future),
      () => container.read(hadithTopicSearchProvider('نية').future),
      () => container.read(hadithInauthenticAlternativesProvider('1').future),
      () => container.read(hadithEditionsProvider.future),
      () => container.read(hadithExplanationSourcesProvider.future),
      () => container.read(hadithScholarBiographiesProvider.future),
      () => container.read(hadithScholarProvider('1').future),
      () => container.read(hadithBookProvider('1').future),
      () => repository.searchDetailed(HadithSearchParams(value: 'نية')),
      () => repository.searchProse(const SharhTextSearchParams(value: 'نية')),
      () => repository.browseInauthentic(1),
    ];
    for (final ask in questions) {
      await expectLater(ask(), throwsA(isA<DorarNetworkException>()));
    }
    expect(border.passed, questions.length);
  });
}
