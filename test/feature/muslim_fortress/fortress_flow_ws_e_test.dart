import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';

void main() {
  group('FortressScreenController unified sidebar search', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() => container.dispose());

    test('session query starts empty', () {
      final state = container.read(fortressScreenControllerProvider);
      expect(state.query, isEmpty);
      expect(state.query.length < fortressSearchMinQueryLength, isTrue);
    });

    test('a search stays for the way back from the chapter it found', () {
      container.read(fortressScreenControllerProvider.notifier)
        ..setQuery(' دعاء ')
        ..openChapter(1);
      var state = container.read(fortressScreenControllerProvider);
      expect((state.query, state.selectedChapterId), ('دعاء', 1));

      container.read(fortressScreenControllerProvider.notifier).closeChapter();
      state = container.read(fortressScreenControllerProvider);
      expect((state.query, state.selectedChapterId), ('دعاء', null));
    });

    test('clearGlobalSearch exits search without clearing selection', () {
      final controller =
          container.read(fortressScreenControllerProvider.notifier)
            ..openChapter(2)
            ..setQuery('نوم');

      expect(container.read(fortressScreenControllerProvider).query, 'نوم');
      expect(
        container.read(fortressScreenControllerProvider).selectedChapterId,
        2,
      );

      controller.clearGlobalSearch();
      final state = container.read(fortressScreenControllerProvider);
      expect(state.query, isEmpty);
      expect(state.selectedChapterId, 2);
    });
  });

  group('FortressScreenController search open without toggle', () {
    test(
      'selectSearchContent enters focus when chapter already selected',
      () async {
        final client = await HisnClient.open();
        addTearDown(client.close);
        final repository = FortressRepository(client);
        final chapters = repository.loadChapters();
        expect(chapters, isNotEmpty);
        final category = chapters.first;
        final duas = repository.loadDuas(category.chapterId);
        expect(duas, isNotEmpty);

        final container = ProviderContainer(
          overrides: [
            fortressRepositoryProvider.overrideWith((ref) async => repository),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(fortressScreenControllerProvider.notifier)
            .openChapter(category.chapterId);
        expect(
          container.read(fortressScreenControllerProvider).selectedChapterId,
          category.chapterId,
        );

        await container
            .read(fortressScreenControllerProvider.notifier)
            .selectSearchContent(
              FortressSearchContentHit(
                chapterId: category.chapterId,
                categoryTitle: category.title,
                item: duas.first,
              ),
            );

        final state = container.read(fortressScreenControllerProvider);
        expect(state.selectedChapterId, category.chapterId);
        expect(state.isFocusMode, isTrue);
        expect(state.focusStartIndex, 0);
      },
    );
  });

  group('FortressScreenController focus empty exit', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() => container.dispose());

    test('startFocusReading + exitFocusMode round-trip', () {
      final controller =
          container.read(fortressScreenControllerProvider.notifier)
            ..openChapter(9)
            ..startFocusReading();

      expect(
        container.read(fortressScreenControllerProvider).isFocusMode,
        isTrue,
      );

      controller.exitFocusMode();
      final state = container.read(fortressScreenControllerProvider);
      expect(state.isFocusMode, isFalse);
      expect(state.selectedChapterId, 9);
    });

    test('reading started from the first view goes back to it', () {
      final controller = container.read(
        fortressScreenControllerProvider.notifier,
      )..readFromHome(9);
      var state = container.read(fortressScreenControllerProvider);
      expect((state.isFocusMode, state.selectedChapterId), (true, 9));
      expect(state.focusStartIndex, isNull, reason: 'goes on where it was');

      controller.exitFocusMode();
      state = container.read(fortressScreenControllerProvider);
      expect((state.isFocusMode, state.selectedChapterId), (false, null));
    });

    test('startFocusReading no-ops without a selected category', () {
      container
          .read(fortressScreenControllerProvider.notifier)
          .startFocusReading();
      expect(
        container.read(fortressScreenControllerProvider).isFocusMode,
        isFalse,
      );
    });
  });
}
