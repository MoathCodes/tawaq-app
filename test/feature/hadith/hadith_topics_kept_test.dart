import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/feature/hadith/data/dorar_reader.dart';
import 'package:tawaq/feature/hadith/data/repository/hadith_repository.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';

class _Client extends Mock implements DorarClient {}

class _Categories extends Mock implements CategoryService {}

void main() {
  late _Categories categories;
  late ProviderContainer container;

  setUp(() {
    categories = _Categories();
    final client = _Client();
    when(() => client.categories).thenReturn(categories);
    container = ProviderContainer(
      overrides: [
        dorarReaderProvider.overrideWith(
          (ref) async => DirectDorarReader(client),
        ),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  /// Opens the topics and leaves them again.
  Future<void> visit() async {
    final open = container.listen(hadithTopicRootsProvider, (_, _) {});
    try {
      await container.read(hadithTopicRootsProvider.future);
    } on Exception {
      // The page shows the failure.
    }
    open.close();
    await container.pump();
  }

  test('topics already read are not fetched again on the way back', () async {
    when(categories.getRoots).thenAnswer(
      (_) async => const ApiResponse(data: [], metadata: SearchMetadata()),
    );
    await visit();
    await visit();
    verify(categories.getRoots).called(1);
  });

  test('a failed read is tried again', () async {
    when(categories.getRoots).thenThrow(Exception('offline'));
    await visit();
    await visit();
    verify(categories.getRoots).called(2);
  });
}
