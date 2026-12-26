// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/utils/package_metadata_provider.dart';
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/domain/backup_document.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/backup/presentation/backup_panel.dart';
import 'package:tawaq/feature/backup/presentation/backup_provider.dart';
import 'package:tawaq/feature/backup/presentation/restore_dialog.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _MemorySection implements BackupSection {
  new(this.id, this.items);
  @override
  final BackupSectionId id;
  BackupItems items;
  Completer<void>? gate;
  bool fail = false;

  @override
  Future<BackupItems> read() async => {...items};
  @override
  void validate(BackupItems items) {}
  @override
  BackupItems merge(BackupItems current, BackupItems incoming) => {
    ...incoming,
    ...current,
  };
  @override
  Future<void> write(BackupItems items) async {
    await gate?.future;
    if (fail) {
      fail = false;
      throw StateError('private disk diagnostic');
    }
    this.items = items;
  }

  @override
  Future<void> refresh() async {}
}

class _Picker implements BackupFilePicker {
  String? path;
  bool broken = false;
  String? suggestedName;

  @override
  Future<String?> chooseSavePath({
    required String suggestedName,
    required String typeLabel,
  }) async {
    if (broken) throw PlatformException(code: 'no-portal');
    this.suggestedName = suggestedName;
    return path;
  }

  @override
  Future<String?> chooseFile({required String typeLabel}) async => path;
}

void main() {
  late Directory root;
  late _Picker picker;
  late Map<BackupSectionId, _MemorySection> sections;
  late BackupService service;

  setUp(() {
    root = Directory.systemTemp.createTempSync('tawaq-backup-panel-');
    picker = _Picker()..path = p.join(root.path, 'mine.tawaq-backup');
    sections = {
      for (final id in BackupSectionId.values)
        id: _MemorySection(id, {'a': 1, 'b': 2}),
    };
    service = BackupService(
      sections: sections.values.toList(),
      directory: Directory(p.join(root.path, 'safety')),
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'en',
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 900);
    addTearDown(tester.view.reset);
    final theme = buildAppTheme(
      palette: AppPalette.manuscript,
      themeMode: ThemeMode.light,
      touch: false,
      textScale: textScale,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backupServiceProvider.overrideWith((ref) async => service),
          backupFilePickerProvider.overrideWithValue(picker),
          packageMetadataProvider.overrideWith(
            (ref) async => PackageInfo(
              appName: 'Tawaq',
              packageName: 'tawaq',
              version: '9.8.7',
              buildNumber: '1',
            ),
          ),
        ],
        child: FTheme(
          data: theme,
          child: FToaster(
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: theme.toApproximateMaterialTheme(),
              builder: (_, child) =>
                  MaterialUiCompatibilityBridge(child: child!),
              home: const Scaffold(
                body: SingleChildScrollView(child: BackupPanel()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Taps [button], then lets real file work run until [until] shows.
  Future<void> tapAndWait(
    WidgetTester tester,
    Finder button, {
    required Finder until,
  }) async {
    await tester.tap(button);
    for (var i = 0; i < 400 && until.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(until, findsOneWidget);
    // Let the popup or toast finish its entrance.
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> clearToasts(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  Future<void> writeBackup(
    WidgetTester tester, {
    BackupItems items = const {'b': 5, 'c': 6, 'd': 7},
  }) => tester.runAsync(
    () => File(picker.path!).writeAsBytes(
      BackupDocument(
        createdAt: DateTime(2026, 5, 4, 3, 2),
        appVersion: '1.2.3',
        sections: {for (final id in BackupSectionId.values) id: items},
      ).encode(),
    ),
  );

  for (final locale in ['en', 'ar']) {
    testWidgets('warns about the contents and saves a file in $locale', (
      tester,
    ) async {
      await pump(tester, locale: locale);
      final l10n = lookupAppLocalizations(Locale(locale));
      expect(find.text(l10n.backupPrivacyTitle), findsOneWidget);
      expect(find.text(l10n.backupExcludes), findsOneWidget);
      expect(find.text(l10n.backupSafetyCopies), findsNothing);
      await tapAndWait(
        tester,
        find.text(l10n.backupCreate),
        until: find.text(l10n.backupSaved),
      );
      expect(
        picker.suggestedName,
        matches(RegExp(r'^tawaq-\d{4}-\d\d-\d\d\.tawaq-backup$')),
      );
      final document = BackupDocument.decode(
        File(picker.path!).readAsBytesSync(),
      );
      expect(document.appVersion, '9.8.7');
      await clearToasts(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows what the file holds before merging in $locale', (
      tester,
    ) async {
      await writeBackup(tester);
      await pump(tester, locale: locale);
      final l10n = lookupAppLocalizations(Locale(locale));
      await tapAndWait(
        tester,
        find.text(l10n.backupRestore),
        until: find.text(l10n.backupReviewTitle),
      );
      expect(find.textContaining('1.2.3'), findsOneWidget);
      final table = find.byType(Table);
      Finder cell(String text) =>
          find.descendant(of: table, matching: find.text(text));
      final counted = BackupSectionId.values.length - 1;
      expect(cell('3'), findsNWidgets(counted));
      expect(cell('2'), findsNWidgets(counted));
      expect(cell('4'), findsNWidgets(counted), reason: 'after merging');
      expect(cell(l10n.backupSettingsKept), findsOneWidget);
      await tapAndWait(
        tester,
        find.text(l10n.backupApplyMerge),
        until: find.text(l10n.backupRestored),
      );
      expect(find.byType(RestoreDialog), findsNothing);
      expect(sections[BackupSectionId.quranNotes]!.items, {
        'a': 1,
        'b': 2,
        'c': 6,
        'd': 7,
      });
      expect(find.text(l10n.backupSafetyCopies), findsOneWidget);
      await clearToasts(tester);
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in ['en', 'ar']) {
    testWidgets('the panel and the review fit large text in $locale', (
      tester,
    ) async {
      await writeBackup(tester);
      await pump(tester, locale: locale, textScale: 1.4);
      final l10n = lookupAppLocalizations(Locale(locale));
      await tapAndWait(
        tester,
        find.text(l10n.backupRestore),
        until: find.byType(RestoreDialog),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('replace makes the data match the file', (tester) async {
    await writeBackup(tester);
    await pump(tester);
    await tapAndWait(
      tester,
      find.text('Restore from a file'),
      until: find.byType(RestoreDialog),
    );
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    await tapAndWait(
      tester,
      find.text('Replace my data'),
      until: find.text('Your data is restored'),
    );
    expect(sections[BackupSectionId.khatmahs]!.items, {'b': 5, 'c': 6, 'd': 7});
    await clearToasts(tester);
  });

  testWidgets('the review closes with X, outside click, Escape and Cancel '
      'and changes nothing', (tester) async {
    await writeBackup(tester);
    await pump(tester);
    for (final close in <Future<void> Function()>[
      () => tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is FButton && widget.semanticsLabel == 'Close',
        ),
      ),
      () => tester.tapAt(const Offset(4, 450)),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      () => tester.tap(find.text('Cancel')),
    ]) {
      await tapAndWait(
        tester,
        find.text('Restore from a file'),
        until: find.byType(RestoreDialog),
      );
      expect(find.byType(RestoreDialog), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(RestoreDialog), findsNothing);
    }
    expect(sections[BackupSectionId.quranNotes]!.items, {'a': 1, 'b': 2});
    expect(service.directory.existsSync(), isFalse);
  });

  testWidgets('it cannot be closed halfway through', (tester) async {
    await writeBackup(tester);
    await pump(tester);
    final gate = Completer<void>();
    sections[BackupSectionId.settings]!.gate = gate;
    await tapAndWait(
      tester,
      find.text('Restore from a file'),
      until: find.byType(RestoreDialog),
    );
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    await tapAndWait(
      tester,
      find.text('Replace my data'),
      until: find.text('Restoring. Keep Tawaq open.'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.tapAt(const Offset(4, 450));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(RestoreDialog), findsOneWidget);
    gate.complete();
    await tapAndWait(
      tester,
      find.text('Restoring. Keep Tawaq open.'),
      until: find.text('Your data is restored'),
    );
    expect(find.byType(RestoreDialog), findsNothing);
    await clearToasts(tester);
  });

  testWidgets('a failed restore says the data was put back', (tester) async {
    await writeBackup(tester);
    await pump(tester);
    sections[BackupSectionId.hadithFavorites]!.fail = true;
    await tapAndWait(
      tester,
      find.text('Restore from a file'),
      until: find.byType(RestoreDialog),
    );
    await tapAndWait(
      tester,
      find.text('Merge backup'),
      until: find.text(
        'The restore failed partway. Your data was put back as it was.',
      ),
    );
    expect(find.textContaining('private disk'), findsNothing);
    for (final section in sections.values) {
      expect(section.items, {'a': 1, 'b': 2});
    }
  });

  for (final (content, reason) in [
    ('hello', 'This is not a Tawaq backup.'),
    ('{"format":"tawaq-backup","version":9}', 'A newer version of Tawaq'),
    ('{"format":"tawaq-backup","ver', 'The backup is damaged'),
  ]) {
    testWidgets('a refused file says why: $reason', (tester) async {
      File(picker.path!).writeAsStringSync(content);
      await pump(tester);
      await tapAndWait(
        tester,
        find.text('Restore from a file'),
        until: find.text('This file was not restored'),
      );
      expect(find.byType(RestoreDialog), findsNothing);
      expect(find.textContaining(reason), findsOneWidget);
      expect(
        find.textContaining('Nothing on this computer changed.'),
        findsOneWidget,
      );
    });
  }

  testWidgets('cancelling and a broken file window leave the panel usable', (
    tester,
  ) async {
    await pump(tester);
    final path = picker.path;
    picker.path = null;
    await tapAndWait(
      tester,
      find.text('Save a backup'),
      until: find.byType(FAlert),
    );
    picker.broken = true;
    await tapAndWait(
      tester,
      find.text('Save a backup'),
      until: find.text('The file window could not be opened.'),
    );
    picker
      ..broken = false
      ..path = p.join(root.path, 'missing-folder', 'x.tawaq-backup');
    await tapAndWait(
      tester,
      find.text('Save a backup'),
      until: find.textContaining('The backup could not be saved.'),
    );
    picker.path = path;
    await tapAndWait(
      tester,
      find.text('Save a backup'),
      until: find.text('Backup saved'),
    );
    await clearToasts(tester);
  });

  test('a name without the extension never replaces another file', () {
    final typed = p.join(root.path, 'mine');
    expect(withBackupExtension(typed), '$typed.tawaq-backup');
    File('$typed.tawaq-backup').writeAsStringSync('older');
    expect(withBackupExtension(typed), '$typed (2).tawaq-backup');
    expect(
      withBackupExtension('$typed.tawaq-backup'),
      '$typed.tawaq-backup',
      reason: 'the save window already asked about this name',
    );
  });
}
