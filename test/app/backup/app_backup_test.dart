import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/app/backup/app_backup_sections.dart';
import 'package:tawaq/app/backup/settings_backup_sections.dart';
import 'package:tawaq/core/bootstrap/app_init_providers.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/domain/backup_document.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/quran/data/models/quran_note.dart';
import 'package:tawaq/feature/quran/data/sources/khatmahs.dart';
import 'package:tawaq/feature/quran/data/sources/quran_bookmarks.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/settings/data/models/desktop_settings.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tz;

const _version = '1.2.3';

QuranBookmark _bookmark(int ayahId, {String? label}) => QuranBookmark(
  kind: QuranBookmarkKind.ayah,
  target: ayahId,
  createdAt: DateTime(2026, 5, 4, 3, 2),
  color: QuranBookmarkColor.green,
  label: label,
);

Khatmah _khatmah(String id, {int read = 0, String? completedDay}) => Khatmah(
  id: id,
  startPage: 1,
  startDay: '2026-05-01',
  dayEnds: const [300, 604],
  catchUp: KhatmahCatchUp.keepFinishDate,
  marks: [if (read > 0) KhatmahMark(day: '2026-05-01', throughPage: read)],
  completedDay: completedDay,
);

PrayerCompletion _prayer(int id, DateTime time, Prayer prayer) =>
    PrayerCompletion(
      id: id,
      prayer: prayer,
      completionTime: time,
      status: CompletionStatus.jamaah,
    );

QuranNote _note(String text, {int day = 1}) => QuranNote(
  text: text,
  createdAt: DateTime(2026, 5, day),
  updatedAt: DateTime(2026, 5, day, 1),
);

OwnDhikr _dhikr(int number, String text) => OwnDhikr(
  id: kFirstOwnDhikrId + number,
  text: text,
  repeatCount: 7,
  position: number,
  note: 'note',
);

TasbihCount _tasbih({
  int count = 5,
  int total = 50,
  String day = '2026-05-01',
  int dayCount = 5,
  int hour = 1,
}) => TasbihCount(
  phraseId: 86,
  count: count,
  target: 33,
  total: total,
  day: day,
  dayCount: dayCount,
  lastUsedAt: DateTime(2026, 5, 1, hour),
);

/// Fails on [failOnWrite], counted from one, to stand in for a full disk.
class _FailingSection implements BackupSection {
  new(this.inner, {this.failOnWrite = const {1}});
  final BackupSection inner;
  final Set<int> failOnWrite;
  int writes = 0;

  @override
  BackupSectionId get id => inner.id;
  @override
  Future<BackupItems> read() => inner.read();
  @override
  void validate(BackupItems items) => inner.validate(items);
  @override
  BackupItems merge(BackupItems current, BackupItems incoming) =>
      inner.merge(current, incoming);
  @override
  Future<void> refresh() => inner.refresh();
  @override
  Future<void> write(BackupItems items) async {
    if (failOnWrite.contains(++writes)) {
      throw const FileSystemException('disk full');
    }
    await inner.write(items);
  }
}

void main() {
  late Directory root;
  late String file;
  late Directory safety;
  late SettingsStorage settings;

  Future<Box<T>> box<T>(String name) => Hive.openBox<T>(name);

  Future<void> open(String profile) async {
    await Hive.close();
    final directory = Directory(p.join(root.path, profile));
    await directory.create(recursive: true);
    Hive.init(directory.path);
    safety = Directory(p.join(directory.path, 'safety-copies'));
    settings = SettingsStorage.create();
    // Creating the storage starts a clean-up that must not outlive its box.
    await pumpEventQueue();
  }

  BackupService service({
    Ref? ref,
    List<BackupSection> Function(List<BackupSection>)? wrap,
  }) {
    final sections = buildAppBackupSections(settings: settings, ref: ref);
    return BackupService(
      sections: wrap?.call(sections) ?? sections,
      directory: safety,
    );
  }

  /// Everything on disk in the current profile, as the backup sees it.
  Future<String> contents() async {
    final document = await service().snapshot(appVersion: _version);
    return jsonEncode({
      for (final MapEntry(:key, :value) in document.sections.entries)
        key.name: value,
    });
  }

  Future<void> fill() async {
    await flushPersistedValue(settings, 'locale', 'ar');
    await flushPersistedValue(
      settings,
      'ThemeNotifier',
      ThemePrefs.defaults().copyWith(appPalette: AppPalette.sage),
    );
    await flushPersistedValue(
      settings,
      'DesktopSettingsNotifier',
      DesktopSettings.defaults().copyWith(launchAtLogin: true),
    );
    await flushPersistedValue(
      settings,
      'PrayerSettingsNotifier',
      PrayerSettings.defaultSettings(),
    );
    await flushPersistedValue(
      settings,
      kFortressSettingsKey,
      FortressScreenState.initial().copyWith(favoriteChapterIds: [27, 3]),
    );
    await flushPersistedValue(settings, 'OnboardingStateNotifier', {
      'finished': true,
    });
    final prayers = await box<PrayerCompletion>('prayer_completions');
    await prayers.putAll({
      0: _prayer(0, DateTime(2026, 5, 1, 5), Prayer.fajr),
      1: _prayer(1, DateTime(2026, 5, 1, 12, 30), Prayer.dhuhr),
    });
    await (await box<QuranNote>('quran_ayah_notes'))
        .putAll({255: _note('ملاحظة أولى'), 262: _note('Second')});
    await (await box<QuranBookmark>(kQuranBookmarksBox))
        .put('ayah:262', _bookmark(262, label: 'حفظ'));
    await (await box<Khatmah>(kKhatmahsBox)).putAll({
      'done': _khatmah('done', read: 604, completedDay: '2026-05-01'),
      'now': _khatmah('now', read: 120),
    });
    await (await box<dynamic>('hadith_favorites')).put('h1', '{"text":"a"}');
    await (await box<OwnDhikr>(kOwnAdhkarBox))
        .put(_dhikr(1, 'ذكري').key, _dhikr(1, 'ذكري'));
    await (await box<TasbihCount>(kTasbihCountsBox)).put('86', _tasbih());
  }

  setUpAll(() {
    tz.initializeTimeZones();
    Hive.registerAdapters();
  });

  setUp(() async {
    root = await Directory.systemTemp.createTemp('tawaq-backup-');
    file = p.join(root.path, 'mine.$kBackupFileExtension');
    await open('first');
    await fill();
  });

  tearDown(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });

  /// Rewrites the backup file with [change] applied and a fresh checksum.
  Future<void> tamper(
    void Function(Map<BackupSectionId, BackupItems>) change,
  ) async {
    final document = BackupDocument.decode(await File(file).readAsBytes());
    final sections = {
      for (final MapEntry(:key, :value) in document.sections.entries)
        key: {...value},
    };
    change(sections);
    await File(file).writeAsBytes(
      BackupDocument(
        createdAt: document.createdAt,
        appVersion: document.appVersion,
        sections: sections,
      ).encode(),
    );
  }

  test('a backup restored on an empty computer brings everything', () async {
    final before = await contents();
    await service().export(file, appVersion: _version);
    await open('second');
    final target = service();
    final plan = await target.inspect(file);
    expect(plan.document.appVersion, _version);
    expect(plan.countIn(BackupSectionId.prayerHistory), 2);
    expect(plan.countIn(BackupSectionId.quranNotes), 2);
    expect(plan.countIn(BackupSectionId.quranBookmarks), 1);
    expect(plan.countIn(BackupSectionId.khatmahs), 2);
    expect(plan.countIn(BackupSectionId.hadithFavorites), 1);
    expect(plan.countIn(BackupSectionId.fortressFavorites), 2);
    expect(plan.countIn(BackupSectionId.ownAdhkar), 1);
    expect(plan.countIn(BackupSectionId.tasbihCounts), 1);
    expect(plan.countHere(BackupSectionId.quranNotes), 0);
    await target.restore(plan, RestoreMode.replace, appVersion: _version);

    // Opening at login is registered with each system, so it does not travel.
    expect(
      await contents(),
      before
          .replaceFirst('"launchAtLogin":true,', '')
          .replaceFirst('"launchAtLoginHintSeen":false,', ''),
    );
    // Read again from disk with the types the app uses.
    await open('second');
    final notes = await box<QuranNote>('quran_ayah_notes');
    expect(notes.get(255), _note('ملاحظة أولى'));
    final bookmarks = await box<QuranBookmark>(kQuranBookmarksBox);
    expect(bookmarks.get('ayah:262'), _bookmark(262, label: 'حفظ'));
    expect((await box<OwnDhikr>(kOwnAdhkarBox)).values, [_dhikr(1, 'ذكري')]);
    expect((await box<TasbihCount>(kTasbihCountsBox)).get('86'), _tasbih());
    final prayers = await box<PrayerCompletion>('prayer_completions');
    expect(
      prayers.get(1),
      _prayer(1, DateTime(2026, 5, 1, 12, 30), Prayer.dhuhr),
    );
    final khatmahs = await box<Khatmah>(kKhatmahsBox);
    expect(khatmahs.get('now'), _khatmah('now', read: 120));
    expect(
      await settings.read('OnboardingStateNotifier'),
      isNull,
      reason: 'first-run state belongs to each installation',
    );
  });

  test('replace removes what the file does not have', () async {
    await service().export(file, appVersion: _version);
    await (await box<QuranNote>('quran_ayah_notes')).put(1, _note('later'));
    await settings.delete('ThemeNotifier');
    final target = service();
    await target.restore(
      await target.inspect(file),
      RestoreMode.replace,
      appVersion: _version,
    );
    final notes = await box<QuranNote>('quran_ayah_notes');
    expect(notes.keys, [255, 262]);
    expect(await settings.read('ThemeNotifier'), isNotNull);
  });

  test('merge adds what is missing and removes nothing', () async {
    await service().export(file, appVersion: _version);
    await open('second');
    await flushPersistedValue(settings, 'locale', 'en');
    await flushPersistedValue(
      settings,
      kFortressSettingsKey,
      FortressScreenState.initial().copyWith(favoriteChapterIds: [3, 9]),
    );
    final notes = await box<QuranNote>('quran_ayah_notes');
    await notes.putAll({255: _note('Mine', day: 9), 7: _note('Only here')});
    final prayers = await box<PrayerCompletion>('prayer_completions');
    // Same prayer on the same day under another counter value.
    await prayers.put(0, _prayer(0, DateTime(2026, 5, 1, 13), Prayer.dhuhr));
    await (await box<Khatmah>(kKhatmahsBox)).put('mine', _khatmah('mine'));

    await (await box<OwnDhikr>(kOwnAdhkarBox)).putAll({
      _dhikr(1, 'x').key: _dhikr(1, 'Edited here'),
      _dhikr(2, 'x').key: _dhikr(2, 'Only here'),
    });
    final tasbih = await box<TasbihCount>(kTasbihCountsBox);
    await tasbih.put(
      '86',
      _tasbih(count: 2, total: 20, day: '2026-05-02', dayCount: 2, hour: 9),
    );

    final target = service();
    final plan = await target.inspect(file);
    expect(plan.countAfter(BackupSectionId.quranNotes, RestoreMode.merge), 3);
    expect(plan.countAfter(BackupSectionId.quranNotes, RestoreMode.replace), 2);
    await target.restore(plan, RestoreMode.merge, appVersion: _version);

    expect(notes.get(255)!.text, 'Mine\n\nملاحظة أولى');
    expect(notes.get(255)!.createdAt, DateTime(2026, 5));
    expect(notes.get(7), _note('Only here'));
    expect(notes.get(262), _note('Second'));
    expect(
      prayers.values.map((row) => (row.id, row.prayer, row.completionTime)),
      [
        (0, Prayer.dhuhr, DateTime(2026, 5, 1, 13)),
        (1, Prayer.fajr, DateTime(2026, 5, 1, 5)),
      ],
    );
    expect(
      (await box<OwnDhikr>(kOwnAdhkarBox)).values.map((dhikr) => dhikr.text),
      ['Edited here', 'Only here'],
    );
    expect(
      tasbih.get('86'),
      _tasbih(count: 2, day: '2026-05-02', dayCount: 2, hour: 9),
      reason: 'the count used last, and the larger total',
    );
    final khatmahs = await box<Khatmah>(kKhatmahsBox);
    expect(khatmahs.keys.toSet(), {'mine', 'done'}, reason: 'one active plan');
    final state = await target.snapshot(appVersion: _version);
    expect(state.sections[BackupSectionId.fortressFavorites], {
      '3': 0,
      '9': 1,
      '27': 2,
    });
    expect((await settings.read('locale'))!.data, '"en"');

    // Merging the same file again changes nothing.
    final once = await contents();
    await target.restore(
      await target.inspect(file),
      RestoreMode.merge,
      appVersion: _version,
    );
    expect(await contents(), once);
  });

  test(
    'a backup from before own adhkar and tasbih leaves both alone',
    () async {
      await service().export(file, appVersion: _version);
      await tamper(
        (sections) => sections
          ..remove(BackupSectionId.ownAdhkar)
          ..remove(BackupSectionId.tasbihCounts),
      );
      await (await box<QuranNote>('quran_ayah_notes')).clear();
      for (final mode in RestoreMode.values) {
        final target = service();
        final plan = await target.inspect(file);
        expect(plan.countIn(BackupSectionId.ownAdhkar), isNull);
        expect(plan.countAfter(BackupSectionId.ownAdhkar, mode), 1);
        await target.restore(plan, mode, appVersion: _version);
        expect((await box<OwnDhikr>(kOwnAdhkarBox)).values, [
          _dhikr(1, 'ذكري'),
        ]);
        expect((await box<TasbihCount>(kTasbihCountsBox)).get('86'), _tasbih());
        expect((await box<QuranNote>('quran_ayah_notes')).length, 2);
      }
    },
  );

  group('a file that must be refused changes nothing', () {
    Future<void> expectRefused(BackupProblem problem) async {
      final before = await contents();
      await expectLater(
        service().inspect(file),
        throwsA(
          isA<BackupFileException>().having((e) => e.problem, 'why', problem),
        ),
      );
      expect(await contents(), before);
      expect(safety.existsSync(), isFalse);
    }

    setUp(() => service().export(file, appVersion: _version));

    test('a khatmah started again here is not undone by an older backup', () {
      final old = _khatmah('plan', read: 120);
      final restarted = old.copyWith(startDay: '2026-05-20', marks: const []);
      Map<String, Object?> one(Khatmah plan) => {
        'plan': jsonDecode(jsonEncode(plan)),
      };
      expect(mergeKhatmahs(one(restarted), one(old)), one(restarted));
      expect(
        mergeKhatmahs(one(_khatmah('plan', read: 20)), one(old)),
        one(old),
      );
    });

    test('foreign files', () async {
      for (final content in ['hello', '{"a":1}', '[]', '', 'null']) {
        await File(file).writeAsString(content);
        await expectRefused(BackupProblem.foreign);
      }
      await File(file).writeAsBytes([0x89, 0x50, 0x4E, 0x47, 0xFF, 0xFE]);
      await expectRefused(BackupProblem.foreign);
    });

    test('a newer format, whatever else it holds', () async {
      await File(file).writeAsString('{"format":"tawaq-backup","version":2}');
      await expectRefused(BackupProblem.newerVersion);
    });

    test('a cut-off file', () async {
      final bytes = await File(file).readAsBytes();
      await File(file).writeAsBytes(bytes.sublist(0, bytes.length ~/ 2));
      await expectRefused(BackupProblem.damaged);
    });

    test('one changed word', () async {
      final text = await File(file).readAsString();
      await File(file).writeAsString(text.replaceFirst('Second', 'Secret'));
      await expectRefused(BackupProblem.damaged);
    });

    test('a file without a section every backup has', () async {
      await tamper((sections) => sections.remove(BackupSectionId.khatmahs));
      await expectRefused(BackupProblem.damaged);
    });

    test('a missing file', () async {
      await File(file).delete();
      await expectRefused(BackupProblem.unreadable);
    });

    test('a valid checksum over impossible values', () async {
      final original = await File(file).readAsBytes();
      final changes = <void Function(Map<BackupSectionId, BackupItems>)>[
        (s) => s[BackupSectionId.quranNotes]!['6237'] =
            s[BackupSectionId.quranNotes]!['255'],
        (s) => s[BackupSectionId.quranNotes]!['1'] = {'text': 5},
        (s) => s[BackupSectionId.quranBookmarks]!['ayah:1'] =
            s[BackupSectionId.quranBookmarks]!['ayah:262'],
        (s) => s[BackupSectionId.khatmahs]!['other'] =
            s[BackupSectionId.khatmahs]!['now'],
        (s) => s[BackupSectionId.settings]!['locale'] = 'fr',
        (s) => s[BackupSectionId.settings]!['PrayerSettingsNotifier'] = {
          ...s[BackupSectionId.settings]!['PrayerSettingsNotifier']!
              as Map<String, dynamic>,
          'location': 'Mars/Olympus',
        },
        (s) => s[BackupSectionId.prayerHistory]!['0'] = {
          ...s[BackupSectionId.prayerHistory]!['0']! as Map<String, dynamic>,
          'status': 'missed',
        },
        (s) => s[BackupSectionId.hadithFavorites]!['h1'] = 4,
        (s) => s[BackupSectionId.fortressFavorites]!['x'] = 0,
        (s) => s[BackupSectionId.ownAdhkar]!['86'] =
            s[BackupSectionId.ownAdhkar]!.values.single,
        (s) => s[BackupSectionId.tasbihCounts]!['86'] = {
          ...s[BackupSectionId.tasbihCounts]!['86']! as Map<String, dynamic>,
          'total': 1,
        },
      ];
      for (final change in changes) {
        await File(file).writeAsBytes(original);
        await tamper(change);
        await expectRefused(BackupProblem.damaged);
      }
    });
  });

  group('a restore that fails partway', () {
    setUp(() async {
      await service().export(file, appVersion: _version);
      await (await box<QuranNote>('quran_ayah_notes'))
          .putAll({262: _note('Changed later', day: 8), 9: _note('New')});
    });

    List<BackupSection> failing(
      List<BackupSection> sections, {
      Set<int> failOnWrite = const {1},
    }) => [
      for (final section in sections)
        section.id == BackupSectionId.quranBookmarks
            ? _FailingSection(section, failOnWrite: failOnWrite)
            : section,
    ];

    Future<RestorePlan> planWithNewBookmarks(BackupService target) async {
      await tamper((s) => s[BackupSectionId.quranBookmarks]!.clear());
      return target.inspect(file);
    }

    test('puts the data back as it was', () async {
      final before = await contents();
      final target = service(wrap: failing);
      final plan = await planWithNewBookmarks(target);
      await expectLater(
        target.restore(plan, RestoreMode.replace, appVersion: _version),
        throwsA(isA<RestoreRolledBackException>()),
      );
      expect(await contents(), before);
      expect(await service().recover(), isFalse);
    });

    test('is undone on the next start when the app died', () async {
      final before = await contents();
      final target = service(
        wrap: (sections) => failing(sections, failOnWrite: {1, 2}),
      );
      final plan = await planWithNewBookmarks(target);
      await expectLater(
        target.restore(plan, RestoreMode.replace, appVersion: _version),
        throwsA(isA<RestoreInterruptedException>()),
      );
      // The next start is a new process over the same files.
      await open('first');
      expect(await service().recover(), isTrue);
      expect(await contents(), before);
      expect(await service().recover(), isFalse);
    });

    test('does not block the app when the safety copy is unreadable', () async {
      final target = service(
        wrap: (sections) => failing(sections, failOnWrite: {1, 2}),
      );
      final plan = await planWithNewBookmarks(target);
      await expectLater(
        target.restore(plan, RestoreMode.replace, appVersion: _version),
        throwsA(isA<RestoreInterruptedException>()),
      );
      final copy = safety.listSync().whereType<File>().singleWhere(
        (entry) => entry.path.endsWith(kBackupFileExtension),
      );
      await copy.writeAsString('broken');
      await expectLater(
        service().recover(),
        throwsA(isA<UnusableSafetyCopyException>()),
      );
      expect(await service().recover(), isFalse);
    });
  });

  test('the safety copy restores the data from before', () async {
    await service().export(file, appVersion: _version);
    await (await box<QuranNote>('quran_ayah_notes')).put(1, _note('later'));
    final before = await contents();
    final target = service();
    final copy = await target.restore(
      await target.inspect(file),
      RestoreMode.replace,
      appVersion: _version,
    );
    expect(await contents(), isNot(before));
    await target.restore(
      await target.inspect(copy.path),
      RestoreMode.replace,
      appVersion: _version,
    );
    expect(await contents(), before);
  });

  test('only the newest safety copies are kept', () async {
    await service().export(file, appVersion: _version);
    final target = service();
    for (var i = 0; i < BackupService.keptSafetyCopies + 2; i++) {
      await target.restore(
        await target.inspect(file),
        RestoreMode.merge,
        appVersion: _version,
      );
    }
    expect(safety.listSync(), hasLength(BackupService.keptSafetyCopies));
  });

  test('the running app shows restored data and keeps it', () async {
    await service().export(file, appVersion: _version);
    await open('second');
    final serviceProvider = Provider((ref) => service(ref: ref));
    final container = ProviderContainer(
      overrides: [
        hiveCoreInitProvider.overrideWith((ref) async {}),
        settingsStorageProvider.overrideWith((ref) async => settings),
      ],
    );
    addTearDown(container.dispose);
    await container.read(localeProvider.future);
    await container.read(themeProvider.future);
    expect(await container.read(quranBookmarksStoreProvider.future), isEmpty);
    expect(await container.read(quranNotesStoreProvider.future), isEmpty);
    expect((await container.read(khatmahStoreProvider.future)).active, isNull);
    container.read(localeProvider.notifier).setLocale(const Locale('en'));
    await pumpEventQueue();

    final target = container.read(serviceProvider);
    await target.restore(
      await target.inspect(file),
      RestoreMode.replace,
      appVersion: _version,
    );
    expect(container.read(localeProvider).value, 'ar');
    expect(container.read(themeProvider).value!.appPalette, AppPalette.sage);
    expect(
      await container.read(quranBookmarksStoreProvider.future),
      hasLength(1),
    );
    expect(await container.read(quranNotesStoreProvider.future), hasLength(2));
    final khatmahs = await container.read(khatmahStoreProvider.future);
    expect((khatmahs.active?.id, khatmahs.completed.length), ('now', 1));
    // The refreshed stores still take edits.
    await container.read(quranNotesStoreProvider.notifier).save(1, 'after');
    expect(container.read(quranNotesStoreProvider).value![1]!.text, 'after');
    await pumpEventQueue();
    expect((await settings.read('locale'))!.data, '"ar"');
  });

  test('a saved hadith comes back exactly as it was stored', () async {
    final favorites = await box<dynamic>('hadith_favorites');
    await service().export(file, appVersion: _version);
    await favorites.clear();
    final target = service();
    await target.restore(
      await target.inspect(file),
      RestoreMode.replace,
      appVersion: _version,
    );
    expect(favorites.get('h1'), '{"text":"a"}');
  });

  group('every stored thing is accounted for', () {
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    test('settings keys', () {
      // Generated persistence names each entry after its notifier unless the
      // notifier passes a key.
      final found = <String>{};
      for (final file in sources) {
        if (file.path.endsWith('.g.dart')) continue;
        final text = file.readAsStringSync();
        for (final match in RegExp(
          r'@JsonPersist\(\)[\s\S]*?class (\w+)',
        ).allMatches(text)) {
          found.add(match.group(1)!);
        }
      }
      expect(found, isNotEmpty);
      final known = {
        for (final setting in kBackedUpSettings)
          if (setting.key == 'locale') 'LocaleNotifier' else setting.key,
        kFortressSettingsKey,
        ...kSettingsKeysOutsideBackup.keys,
      };
      expect(
        found.difference(known),
        isEmpty,
        reason:
            'Add new persisted settings to kBackedUpSettings, or to '
            'kSettingsKeysOutsideBackup with the reason.',
      );
      expect(known.difference(found), isEmpty);
    });

    test('Hive boxes', () {
      final found = <String>{};
      for (final file in sources) {
        final text = file.readAsStringSync();
        for (final match in RegExp(
          r"(?:Box(?:<[^()]*>)?|openBox(?:<[^()]*>)?|LazyBox(?:<[^()]*>)?)"
          r"\(\s*'([a-z_]+)'",
        ).allMatches(text)) {
          found.add(match.group(1)!);
        }
      }
      expect(found, contains('riverpod_persist'));
      expect(
        found.difference(kHiveBoxesInBackup.keys.toSet()),
        isEmpty,
        reason: 'Add new boxes to kHiveBoxesInBackup with what a backup does.',
      );
    });
  });
}
