// Independent fixture scope; no app storage or remote requests.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_topics.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_desk_breadcrumbs.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Session extends HadithSessionController {
  @override
  HadithSessionState build() =>
      const HadithSessionState(context: TopicsCollection());
}

void main() {
  test('a topic name is one line, with its own words', () {
    expect(topicLabel(' هبة\r\n\n  وهدية '), 'هبة وهدية');
    expect(topicLabel('صلاة'), 'صلاة');
  });

  testWidgets('a long topic builds only the tiles in the window', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        hadithSessionControllerProvider.overrideWith(_Session.new),
        hadithTopicRootsProvider.overrideWith(
          (ref) async => ApiResponse(
            data: [
              for (var i = 0; i < 2000; i++)
                ThematicRoot(value: '$i', name: 'Fixture root $i'),
            ],
            metadata: const SearchMetadata(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: CustomScrollView(slivers: [HadithTopics()])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fixture root 0'), findsOneWidget);
    expect(
      find.textContaining('Fixture root', skipOffstage: false).evaluate(),
      hasLength(lessThan(100)),
    );
  });

  testWidgets(
    'bounded roots, searched categories and breadcrumb ancestors preserve exact selectors',
    (tester) async {
      final roots = [
        for (var i = 0; i < 15; i++)
          ThematicRoot(value: 'selector $i ', name: 'Fixture root $i'),
      ];
      final leaf = ThematicCategory(
        id: 'leaf',
        name: 'Fixture leaf',
        uri: Uri.https('dorar.net', '/hadith-category/cat/leaf'),
      );
      String? requestedSelector;
      String? requestedQuery;
      final container = ProviderContainer(
        overrides: [
          hadithSessionControllerProvider.overrideWith(_Session.new),
          hadithTopicRootsProvider.overrideWith(
            (ref) async =>
                ApiResponse(data: roots, metadata: const SearchMetadata()),
          ),
          hadithTopicChildrenProvider.overrideWith((ref, parent) async {
            requestedSelector = parent.value;
            return ApiResponse(data: [leaf], metadata: const SearchMetadata());
          }),
          hadithTopicSearchProvider.overrideWith((ref, query) async {
            requestedQuery = query;
            return ApiResponse(data: [leaf], metadata: const SearchMetadata());
          }),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.dark,
              touch: false,
              textScale: 1,
            ),
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: HadithDeskBreadcrumbs()),
                    HadithTopics(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Every topic is listed. A list that stops early has no way to the rest.
      expect(find.text('Fixture root 0'), findsOneWidget);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Fixture root 14'),
        200,
        scrollable: list,
      );
      await tester.scrollUntilVisible(
        find.text('Fixture root 0'),
        -200,
        scrollable: list,
      );
      await tester.tap(find.text('Fixture root 0'));
      await tester.pumpAndSettle();
      expect(requestedSelector, 'selector 0 ');
      expect(find.byType(FBreadcrumb), findsOneWidget);
      await tester.tap(find.byIcon(FLucideIcons.listTree));
      await tester.pumpAndSettle();
      expect(
        container.read(hadithSessionControllerProvider).topicPath.length,
        2,
      );
      await tester.tap(find.text('Fixture root 0'));
      await tester.pumpAndSettle();
      expect(
        container.read(hadithSessionControllerProvider).topicPath.length,
        1,
      );
      final query = find.byType(EditableText);
      await tester.enterText(query, 'Fixture query');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(requestedQuery, 'Fixture query');
      expect(find.text('Fixture leaf'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
