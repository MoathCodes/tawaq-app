import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_study_routes.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_download_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/tafsir_text.dart';

import '../../../support/quran_study_harness.dart';

final _mujahid = QuranEditions.byId('mujahid')!;
final _library = editionLibraryLocation(.tafsir);

Finder _row(QuranEdition edition) => find.byKey(ValueKey(edition.id));

Finder _inRow(QuranEdition edition, Finder finder) =>
    find.descendant(of: _row(edition), matching: finder);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await prepareMushafData();
    await loadStudyFonts();
  });

  group('library', () {
    Future<void> download(WidgetTester tester, QuranStudyHarness page) async {
      await tester.ensureVisible(_row(_mujahid));
      await tester.tap(_inRow(_mujahid, find.text('Download')));
      await page.settle(tester, rounds: 30);
    }

    testWidgets('downloads, uses and deletes a tafsir', (tester) async {
      final page = await QuranStudyHarness.pump(tester, path: _library);
      await download(tester, page);
      expect(_inRow(_mujahid, find.text('Use')), findsOneWidget);

      await tester.tap(_inRow(_mujahid, find.text('Use')));
      await page.settle(tester);
      expect(_inRow(_mujahid, find.text('In use')), findsOneWidget);

      final delete = _inRow(_mujahid, find.byIcon(FLucideIcons.trash2));
      final dialog = find.byType(TawaqDialogShell);
      Future<void> open() async {
        await tester.tap(delete);
        await tester.pumpAndSettle();
        expect(dialog, findsOneWidget);
      }

      for (final close in <Future<void> Function()>[
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () => tester.tapAt(const Offset(20, 20)),
        () => tester.tap(find.text('Cancel')),
      ]) {
        await open();
        await close();
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(_inRow(_mujahid, find.text('In use')), findsOneWidget);
        expect(page.path, kEditionLibraryPath);
      }

      await open();
      await tester.tap(
        find.descendant(of: dialog, matching: find.byType(FButton)).last,
      );
      await page.settle(tester);
      await tester.pumpAndSettle();
      expect(_inRow(_mujahid, find.text('Download')), findsOneWidget);
      // The study panel falls back to a text that is still here.
      expect(
        page.container.read(quranScreenSettingsProvider).value!.selectedTafsir,
        kDefaultTafsir,
      );
    });

    testWidgets('names the publisher and version of a translation', (
      tester,
    ) async {
      final page = await QuranStudyHarness.pump(
        tester,
        path: editionLibraryLocation(.translation),
      );
      await page.settle(tester);
      for (final text in [
        'Issued by Noor International Center.',
        'QuranEnc.com · Version 1.1.2',
      ]) {
        expect(
          _inRow(kDefaultTranslation, find.textContaining(text)),
          findsOneWidget,
        );
      }
    });

    testWidgets('says when it is offline and tries again', (tester) async {
      final page = await QuranStudyHarness.pump(tester, path: _library);
      page.publisher.offline = true;
      await download(tester, page);
      expect(
        page.container.read(editionLibraryProvider).value!.transfers['mujahid'],
        isA<EditionTransferFailed>(),
      );
      await page.capture(tester, 'library-offline');

      page.publisher.offline = false;
      await tester.tap(
        find.descendant(
          of: _inRow(_mujahid, find.byType(EditionDownloadControl)),
          matching: find.byType(FButton),
        ),
      );
      await page.settle(tester, rounds: 30);
      expect(_inRow(_mujahid, find.text('Use')), findsOneWidget);
    });

    testWidgets('searches in either language and says when nothing matches', (
      tester,
    ) async {
      final page = await QuranStudyHarness.pump(tester, path: _library);
      for (final query in ['muqatil', 'مقاتل']) {
        await tester.enterText(find.byType(EditableText), query);
        await tester.pumpAndSettle();
        expect(find.text('Tafsir Muqatil ibn Sulayman'), findsOneWidget);
        expect(find.text('Tafsir Al-Baghawi'), findsNothing);
      }
      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pumpAndSettle();
      expect(_row(_mujahid), findsNothing);
      await page.capture(tester, 'library-no-matches');
    });

    testWidgets('Escape and the back arrow return to the Quran', (
      tester,
    ) async {
      final page = await QuranStudyHarness.pump(tester, path: _library);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(page.path, '/quran');
      page.router.push<void>(_library).ignore();
      await page.settle(tester);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(page.path, '/quran');
    });
  });

  group('reader', () {
    String at(int sura, int aya) => tafsirReaderLocation(sura: sura, aya: aya);

    testWidgets('shows the ayah and its tafsir, and compares two', (
      tester,
    ) async {
      final page = await QuranStudyHarness.pump(tester, path: at(1, 2));
      expect(find.byType(TafsirPartView), findsWidgets);
      expect(find.text('Tafsir Al-Muyassar'), findsOneWidget);

      await tester.tap(find.byIcon(FLucideIcons.columns2));
      await page.settle(tester);
      expect(find.text('Al-Mukhtasar fi al-Tafsir'), findsOneWidget);
      await page.capture(tester, 'reader-compare-en');
      await tester.tap(find.byIcon(FLucideIcons.x));
      await page.settle(tester);
      expect(find.text('Al-Mukhtasar fi al-Tafsir'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(page.path, '/quran');
    });

    testWidgets('offers the download when the chosen tafsir is missing', (
      tester,
    ) async {
      final page = await QuranStudyHarness.pump(tester, path: at(1, 1));
      page.container
          .read(quranScreenSettingsProvider.notifier)
          .setSelectedTafsir(_mujahid);
      await page.settle(tester);
      expect(find.byType(EditionDownloadPrompt), findsOneWidget);
      await page.capture(tester, 'reader-missing');
      await tester.tap(
        find.descendant(
          of: find.byType(EditionDownloadPrompt),
          matching: find.byType(FButton),
        ),
      );
      await page.settle(tester, rounds: 30);
      expect(find.byType(EditionDownloadPrompt), findsNothing);
      expect(find.byType(TafsirPartView), findsWidgets);
    });
  });

  // Overflow fails the test, so these also guard the narrow and large layouts.
  group('fits', () {
    final books = {
      'library': _library,
      'translations': editionLibraryLocation(.translation),
      'reader': tafsirReaderLocation(sura: 2, aya: 282),
    };
    for (final (language, theme, size, scale) in [
      ('en', ThemeMode.light, const Size(1440, 900), 1.0),
      ('ar', ThemeMode.dark, const Size(1440, 900), 1.0),
      ('ar', ThemeMode.light, const Size(900, 700), 1.0),
      ('en', ThemeMode.light, const Size(480, 760), 1.5),
    ]) {
      for (final MapEntry(key: name, value: path) in books.entries) {
        final label = '$name $language ${theme.name} ${size.width.round()}';
        testWidgets(label, (tester) async {
          final page = await QuranStudyHarness.pump(
            tester,
            path: path,
            language: language,
            theme: theme,
            size: size,
            textScale: scale,
          );
          if (name == 'reader') {
            page.container
                .read(quranScreenSettingsProvider.notifier)
                .setSelectedTafsir(QuranEditions.byId('ibnKathir')!);
            await page.settle(tester, rounds: 20);
          }
          await page.capture(tester, label.replaceAll(' ', '-'));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
