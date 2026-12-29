// Independent fixture scope; no app storage or remote requests.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/feature/hadith/data/repository/hadith_repository.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_persisted_settings.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_screen_settings_provider.dart';
import 'package:tawaq/feature/hadith/presentation/screens/hadith_screen.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_inauthentic.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Repository extends Mock implements HadithRepository {}

class _Settings extends HadithScreenSettingsNotifier {
  @override
  Future<HadithPersistedSettings> build() async =>
      const HadithPersistedSettings();
}

// Synthetic fixtures. None of this is religious content.
const _record = DetailedHadith(
  hadith: 'Fixture record',
  rawi: 'Fixture narrator',
  mohdith: 'Fixture scholar',
  mohdithId: '256',
  book: 'Fixture book',
  bookId: '6216',
  numberOrPage: '7',
  grade: 'Fixture grade',
  hadithId: 'fixture',
);

InauthenticNarration _saying(int n, {bool alternative = false}) =>
    InauthenticNarration(
      id: '$n',
      text: 'Fixture saying $n',
      ruling: 'Fixture ruling $n',
      uri: Uri.parse('https://dorar.net/fake-hadith/$n'),
      content: const SourcedDocument(
        sourceHtml: '',
        sourceText: '',
        contentHash: '',
        blocks: [],
      ),
      hasAuthenticAlternative: alternative,
    );

const _edition = SourceEdition(
  title: 'صحيح الاختبار',
  author: 'مؤلف الاختبار',
  editor: 'بدون',
  publisher: 'دار الاختبار',
  edition: 'الأولى',
  year: EditionDate(
    raw: '1422هـ',
    components: [],
    status: DateParseStatus.absent,
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  late _Repository repository;
  late List<Uri> opened;

  setUpAll(
    () => registerFallbackValue(
      CategoryBrowseParams(categoryId: CategoryId('1')),
    ),
  );
  setUp(() {
    repository = _Repository();
    opened = [];
  });

  Future<HadithSessionController> pumpDesk(
    WidgetTester tester, {
    Size size = const Size(1200, 860),
  }) async {
    final container = ProviderContainer(
      overrides: [
        hadithRepositoryProvider.overrideWith((ref) async => repository),
        hadithScreenSettingsProvider.overrideWith(_Settings.new),
        hadithFavoritesProvider.overrideWith((ref) async => []),
        hadithTopicRootsProvider.overrideWith(
          (ref) async => const ApiResponse(
            data: <ThematicRoot>[],
            metadata: SearchMetadata(),
          ),
        ),
        hadithTopicChildrenProvider.overrideWith(
          (ref, parent) async => const ApiResponse(
            data: <ThematicCategory>[],
            metadata: SearchMetadata(),
          ),
        ),
        hadithInauthenticAlternativesProvider.overrideWith(
          (ref, id) async => ApiResponse(
            data: AuthenticAlternatives(
              source: _saying(1, alternative: true),
              hadiths: const [_record],
            ),
            metadata: const SearchMetadata(),
          ),
        ),
        hadithEditionsProvider.overrideWith((ref) async => [_edition]),
        hadithExplanationSourcesProvider.overrideWith((ref) async => []),
        hadithScholarBiographiesProvider.overrideWith(
          (ref) async => const [
            ScholarBiography(
              name: 'Fixture scholar',
              biography: 'Fixture life',
            ),
          ],
        ),
        hadithScholarProvider.overrideWith(
          (ref, id) async => MohdithInfo(
            name: 'Fixture scholar',
            mohdithId: id,
            info: 'Fixture life of $id',
          ),
        ),
        hadithBookProvider.overrideWith(
          (ref, id) async => BookInfo(
            name: 'Fixture book',
            bookId: id,
            author: 'Fixture author',
            reviewer: 'بدون',
            publisher: 'Fixture house',
            edition: 'First',
            editionYear: 'بدون',
          ),
        ),
        externalLinkLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (_, child) => FToaster(child: child!),
            // The app's shell puts every page in a selection area.
            home: const SelectionArea(child: Scaffold(body: HadithPage())),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container.read(hadithSessionControllerProvider.notifier);
  }

  testWidgets('a saying is never shown or copied without its ruling', (
    tester,
  ) async {
    when(() => repository.browseInauthentic(any())).thenAnswer(
      (call) async => ApiResponse(
        data: [_saying(1, alternative: true), _saying(2)],
        metadata: const SearchMetadata(totalPages: 3),
      ),
    );
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData')
          copied = (call.arguments as Map)['text'] as String;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = await pumpDesk(tester);
    await controller.openInauthentic();
    await tester.pumpAndSettle();
    expect(find.text('Fixture ruling 1'), findsOneWidget);
    expect(find.text('Fixture ruling 2'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('hadith-ruling-negative')),
      findsNWidgets(2),
    );

    await tester.tap(find.text('Fixture saying 1'));
    await tester.pumpAndSettle();
    final pane = find.byType(HadithInauthenticPane);
    expect(
      find.descendant(of: pane, matching: find.text('Fixture ruling 1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: pane, matching: find.text('Fixture record')),
      findsOneWidget,
    );
    // In the list and in the reader, a mouse selection cannot reach the saying.
    final sayings = find.text('Fixture saying 1');
    expect(sayings, findsNWidgets(2));
    for (final saying in sayings.evaluate()) {
      expect(SelectionContainer.maybeOf(saying), isNull);
    }
    await tester.tap(
      find
          .descendant(
            of: pane,
            matching: find.bySemanticsLabel(l10n.menuCopyText),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(copied, contains('Fixture ruling 1'));
    expect(find.text(l10n.hadithInauthenticCopied), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(l10n.hadithOpenOnDorar));
    expect(opened.single.path, '/fake-hadith/1');

    // The authentic hadith opens on top, and Back returns to the saying.
    await tester.tap(
      find.descendant(of: pane, matching: find.text('Fixture record')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HadithInauthenticPane), findsNothing);
    controller.readerBack();
    await tester.pumpAndSettle();
    expect(find.byType(HadithInauthenticPane), findsOneWidget);

    await controller.selectAdjacentResult(1);
    await tester.pumpAndSettle();
    expect(controller.state.selectedHadithKey, 'inauthentic:2');
    await controller.goToPage(2);
    verify(() => repository.browseInauthentic(2)).called(1);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('Escape goes one topic up, as the way back does', (tester) async {
    final controller = await pumpDesk(tester);
    controller.navigateTopics([
      HadithTopicStep(CategorySelector('1'), 'Fixture root'),
    ]);
    await tester.pumpAndSettle();
    expect(controller.state.topicPath, hasLength(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.state.topicPath, isEmpty);
    expect(controller.state.context, isA<TopicsCollection>());
  });

  testWidgets('a topic is narrowed by its own filters and can be widened', (
    tester,
  ) async {
    final asked = <CategoryBrowseParams>[];
    when(() => repository.browseCategory(any())).thenAnswer((call) async {
      final params = call.positionalArguments.single as CategoryBrowseParams;
      asked.add(params);
      return ApiResponse(
        data: params.degrees.isEmpty ? const [_record] : const [],
        metadata: const SearchMetadata(),
      );
    });
    final controller = await pumpDesk(tester);
    await controller.openCategory(
      ThematicCategory(
        id: '1',
        name: 'Fixture topic',
        uri: Uri.https('dorar.net', '/hadith-category/cat/1'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hadithFilterTab));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hadithDegreeWeakHadith));
    await tester.pumpAndSettle();
    expect(asked.last.degrees, [HadithDegree.weakHadith]);
    expect(find.text('${l10n.hadithFilterTab} (1)'), findsOneWidget);
    // The search page keeps its own filters.
    expect(controller.state.filters.degrees, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hadithClearAllFilters));
    await tester.pumpAndSettle();
    expect(asked.last.degrees, isEmpty);
    expect(find.text('Fixture record'), findsOneWidget);
  });

  testWidgets('references are searched without regard to diacritics', (
    tester,
  ) async {
    final controller = await pumpDesk(tester);
    controller.openReferences();
    await tester.pumpAndSettle();
    expect(find.text('صحيح الاختبار'), findsOneWidget);
    // Dorar's word for "none" is left out instead of shown as a name.
    expect(find.text('بدون'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'صَحِيح');
    await tester.pumpAndSettle();
    expect(find.text('صحيح الاختبار'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('صحيح الاختبار'), findsNothing);
    await tester.tap(find.text(l10n.clearSearchAction));
    await tester.pumpAndSettle();
    expect(find.text('صحيح الاختبار'), findsOneWidget);
    await tester.tap(find.text(l10n.hadithReferenceScholars));
    await tester.pumpAndSettle();
    expect(find.text('Fixture life'), findsOneWidget);
  });

  testWidgets('scholar and book cards open from the reader and close', (
    tester,
  ) async {
    final controller = await pumpDesk(tester);
    controller.pushReader(_record);
    await tester.pumpAndSettle();
    for (final (link, body) in [
      ('Fixture scholar', 'Fixture life of 256'),
      ('Fixture book (7)', 'Fixture house'),
    ]) {
      for (final close in ['x', 'escape', 'outside']) {
        await tester.tap(find.text(link));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(body),
          findsOneWidget,
          reason: '$link $close',
        );
        // Dorar's word for "none" is never shown as a value.
        expect(find.textContaining('بدون'), findsNothing);
        switch (close) {
          case 'x':
            await tester.tap(find.bySemanticsLabel(l10n.close).last);
          case 'escape':
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          case _:
            await tester.tapAt(const Offset(5, 5));
        }
        await tester.pumpAndSettle();
        expect(find.textContaining(body), findsNothing, reason: '$link $close');
        expect(controller.state.reader, isNotNull, reason: '$link $close');
      }
    }
  });

  testWidgets('leaving a topic takes its breadcrumbs away', (tester) async {
    final controller = await pumpDesk(tester);
    controller.navigateTopics([
      HadithTopicStep(CategorySelector('1'), 'Fixture topic'),
    ]);
    await tester.pumpAndSettle();
    expect(find.byType(FBreadcrumb), findsOneWidget);
    controller.openReferences();
    await tester.pumpAndSettle();
    expect(find.byType(FBreadcrumb), findsNothing);
  });

  testWidgets('every collection is reachable on a narrow window', (
    tester,
  ) async {
    when(() => repository.browseInauthentic(any())).thenAnswer(
      (_) async =>
          ApiResponse(data: [_saying(1)], metadata: const SearchMetadata()),
    );
    final controller = await pumpDesk(tester, size: const Size(420, 800));
    for (final (label, context) in [
      (l10n.hadithInauthentic, isA<InauthenticCollection>()),
      (l10n.hadithReferences, isA<ReferencesCollection>()),
    ]) {
      await tester.tap(find.byIcon(FLucideIcons.chevronDown).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(controller.state.context, context);
      expect(tester.takeException(), isNull);
    }
  });
}
