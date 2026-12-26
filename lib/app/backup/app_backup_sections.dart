import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/app/backup/box_backup_section.dart';
import 'package:tawaq/app/backup/settings_backup_sections.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/hadith/data/models/hadith_favorite.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_local_provider.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/prayer/domain/completion_dedup.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/quran/data/models/quran_note.dart';
import 'package:tawaq/feature/quran/data/sources/khatmahs.dart';
import 'package:tawaq/feature/quran/data/sources/quran_bookmarks.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:timezone/timezone.dart';

/// Every Hive box the app itself opens, with what a backup does about it.
///
/// `packages/mushaf_reader` opens further boxes. They hold bundled Quran text.
const kHiveBoxesInBackup = <String, String>{
  'riverpod_persist': 'Included: settings and Fortress favourites.',
  'prayer_completions': 'Included: prayer history.',
  'quran_ayah_notes': 'Included: reflections.',
  kQuranBookmarksBox: 'Included.',
  kKhatmahsBox: 'Included.',
  kOwnAdhkarBox: 'Included.',
  kTasbihCountsBox: 'Included.',
  'hadith_favorites': 'Included: saved hadiths.',
  'hadith_recent_searches': 'Left out: the last 12 searches, not saved work.',
  'prayer_completions_meta': 'Left out: marks a one-time repair on this disk.',
};

const _maxHiveKey = 0xFFFFFFFF;

/// Builds every backup section.
///
/// [ref] is null while recovering before the app starts. [prayerLocation]
/// gives the timezone that decides which day a logged prayer belongs to.
List<BackupSection> buildAppBackupSections({
  required Storage<String, String> settings,
  Ref? ref,
  Location? Function()? prayerLocation,
}) {
  Future<void> reload(ProviderOrFamily provider) async =>
      ref?.invalidate(provider);

  return [
    SettingsBackupSection(settings, ref),
    FortressBackupSection(settings, ref),
    BoxBackupSection<int, PrayerCompletion>(
      id: BackupSectionId.prayerHistory,
      box: Box('prayer_completions'),
      keyFromWire: intKeyBetween(0, _maxHiveKey),
      encode: (row) => {
        ...row.toJson(),
        'completionTime': _instantToWire(row.completionTime),
      },
      decode: _prayerCompletion,
      merge: (current, incoming) =>
          mergePrayerHistory(current, incoming, prayerLocation?.call() ?? UTC),
      refresh: () => reload(prayerCompletionStoreProvider),
    ),
    BoxBackupSection<int, QuranNote>(
      id: BackupSectionId.quranNotes,
      box: Box('quran_ayah_notes'),
      keyFromWire: intKeyBetween(1, kLastQuranAyahId),
      encode: (note) => {
        'text': note.text,
        'createdAt': _instantToWire(note.createdAt),
        'updatedAt': _instantToWire(note.updatedAt),
      },
      decode: (_, json) {
        final note = QuranNote.fromJson(json! as Map<String, dynamic>);
        return note.copyWith(
          createdAt: note.createdAt.toLocal(),
          updatedAt: note.updatedAt.toLocal(),
        );
      },
      merge: _mergeNotes,
      refresh: () => reload(quranNotesStoreProvider),
    ),
    BoxBackupSection<String, QuranBookmark>(
      id: BackupSectionId.quranBookmarks,
      box: Box(kQuranBookmarksBox),
      keyFromWire: (wire) => wire,
      encode: (bookmark) => {
        ...bookmark.toJson(),
        'createdAt': _instantToWire(bookmark.createdAt),
      },
      decode: (key, json) {
        final bookmark = QuranBookmark.fromJson(json! as Map<String, dynamic>);
        if (!bookmark.isValid || bookmark.key != key) {
          throw FormatException('Impossible bookmark', key);
        }
        return bookmark.copyWith(createdAt: bookmark.createdAt.toLocal());
      },
      refresh: () => reload(quranBookmarksStoreProvider),
    ),
    BoxBackupSection<String, Khatmah>(
      id: BackupSectionId.khatmahs,
      box: Box(kKhatmahsBox),
      keyFromWire: (wire) => wire,
      encode: (plan) => {
        ...plan.toJson(),
        'marks': [for (final mark in plan.marks) mark.toJson()],
      },
      decode: (key, json) {
        final plan = Khatmah.fromJson(json! as Map<String, dynamic>);
        if (plan.id != key || !isKhatmahValid(plan)) {
          throw FormatException('Impossible khatmah', key);
        }
        return plan;
      },
      merge: mergeKhatmahs,
      refresh: () => reload(khatmahStoreProvider),
    ),
    BoxBackupSection<String, dynamic>(
      id: BackupSectionId.hadithFavorites,
      box: Box('hadith_favorites'),
      keyFromWire: (wire) => wire,
      // The app keeps entries it cannot read, so the backup carries the stored
      // text as it is. Two older shapes become the JSON the app also reads.
      encode: (value) => switch (value) {
        final String text => text,
        final HadithFavorite old => jsonEncode(old.toJson()),
        _ => jsonEncode(value),
      },
      decode: (_, json) => json! as String,
      refresh: () => reload(hadithFavoritesStoreProvider),
    ),
    BoxBackupSection<String, OwnDhikr>(
      id: BackupSectionId.ownAdhkar,
      box: Box(kOwnAdhkarBox),
      keyFromWire: (wire) => wire,
      encode: (dhikr) => dhikr.toJson(),
      decode: (key, json) {
        final dhikr = OwnDhikr.fromJson(json! as Map<String, dynamic>);
        if (!dhikr.isValid || dhikr.key != key) {
          throw FormatException('Impossible dhikr', key);
        }
        return dhikr;
      },
      refresh: () => reload(ownAdhkarStoreProvider),
    ),
    BoxBackupSection<String, TasbihCount>(
      id: BackupSectionId.tasbihCounts,
      box: Box(kTasbihCountsBox),
      keyFromWire: (wire) => wire,
      encode: _tasbihToWire,
      decode: (key, json) {
        final row = TasbihCount.fromJson(json! as Map<String, dynamic>);
        if (!row.isValid || row.key != key) {
          throw FormatException('Impossible tasbih count', key);
        }
        return row.copyWith(lastUsedAt: row.lastUsedAt.toLocal());
      },
      merge: mergeTasbihCounts,
      refresh: () => reload(tasbihCountsStoreProvider),
    ),
  ];
}

Map<String, dynamic> _tasbihToWire(TasbihCount row) => {
  ...row.toJson(),
  'lastUsedAt': _instantToWire(row.lastUsedAt),
};

/// Adds missing phrases. A phrase counted on both sides keeps the count used
/// last and the larger totals.
///
/// The two totals are not added up: the file may hold the same counts as this
/// computer, and restoring it twice would double them.
BackupItems mergeTasbihCounts(BackupItems current, BackupItems incoming) {
  TasbihCount decode(Object? json) =>
      TasbihCount.fromJson(json! as Map<String, dynamic>);
  final merged = {...current};
  for (final MapEntry(:key, :value) in incoming.entries) {
    if (!current.containsKey(key)) {
      merged[key] = value;
      continue;
    }
    final ours = decode(current[key]);
    final theirs = decode(value);
    final (last, other) = theirs.lastUsedAt.isAfter(ours.lastUsedAt)
        ? (theirs, ours)
        : (ours, theirs);
    final day = other.day.compareTo(last.day) > 0 ? other.day : last.day;
    merged[key] = _tasbihToWire(
      last.copyWith(
        total: math.max(last.total, other.total),
        day: day,
        dayCount: math.max(last.countOn(day), other.countOn(day)),
      ),
    );
  }
  return merged;
}

/// Local times carry no zone in ISO text, so instants are written in UTC.
String _instantToWire(DateTime instant) => DateTime.fromMicrosecondsSinceEpoch(
  instant.microsecondsSinceEpoch,
  isUtc: true,
).toIso8601String();

PrayerCompletion _prayerCompletion(int key, Object? json) {
  final row = PrayerCompletion.fromJson(json! as Map<String, dynamic>);
  // The app refuses to start with a legacy missed row in its history.
  if (row.status == CompletionStatus.missed) {
    throw FormatException('A missed prayer is not a completion', key);
  }
  return row.copyWith(id: key, completionTime: row.completionTime.toLocal());
}

/// Adds logged prayers for days and prayers that have none in [current].
///
/// Row keys are counters that mean nothing across computers, so added rows get
/// new ones.
BackupItems mergePrayerHistory(
  BackupItems current,
  BackupItems incoming,
  Location location,
) {
  Map<int, PrayerCompletion> decode(BackupItems items) => {
    for (final entry in items.entries)
      int.parse(entry.key): _prayerCompletion(
        int.parse(entry.key),
        entry.value,
      ),
  };
  final here = decode(current);
  final logged = {
    for (final row in here.values) completionGroupKey(row, location),
  };
  var nextKey = here.keys.fold(-1, (max, key) => key > max ? key : max) + 1;
  final merged = {...current};
  // The highest key is the row the app shows when a prayer has several.
  final rows = decode(incoming).entries.toList()
    ..sort((a, b) => b.key.compareTo(a.key));
  for (final MapEntry(:key, :value) in rows) {
    if (!logged.add(completionGroupKey(value, location))) continue;
    merged['$nextKey'] = {
      ...incoming['$key']! as Map<String, dynamic>,
      'id': nextKey,
    };
    nextKey++;
  }
  return merged;
}

/// Adds missing reflections. Where both sides wrote about the same ayah, the
/// result holds both texts, newest first.
BackupItems _mergeNotes(BackupItems current, BackupItems incoming) {
  final merged = {...current};
  for (final MapEntry(:key, :value) in incoming.entries) {
    final here = current[key];
    if (here == null) {
      merged[key] = value;
      continue;
    }
    final ours = QuranNote.fromJson(here as Map<String, dynamic>);
    final theirs = QuranNote.fromJson(value! as Map<String, dynamic>);
    if (ours.text.contains(theirs.text)) continue;
    final (newer, older) = theirs.updatedAt.isAfter(ours.updatedAt)
        ? (theirs, ours)
        : (ours, theirs);
    merged[key] = {
      'text': newer.text.contains(older.text)
          ? newer.text
          : '${newer.text}\n\n${older.text}',
      'createdAt': _instantToWire(
        ours.createdAt.isBefore(theirs.createdAt)
            ? ours.createdAt
            : theirs.createdAt,
      ),
      'updatedAt': _instantToWire(newer.updatedAt),
    };
  }
  return merged;
}

/// Adds missing khatmahs. The same plan on both sides keeps the furthest
/// progress, unless it was started again on this computer since the backup.
/// Only one plan can be active, and this computer's stays.
BackupItems mergeKhatmahs(BackupItems current, BackupItems incoming) {
  Khatmah decode(Object? json) =>
      Khatmah.fromJson(json! as Map<String, dynamic>);
  final merged = {...current};
  for (final key in incoming.keys.where(current.containsKey)) {
    final ours = decode(current[key]);
    final theirs = decode(incoming[key]);
    if (!ours.isCompleted &&
        ours.startDay == theirs.startDay &&
        (theirs.isCompleted || theirs.readThrough > ours.readThrough)) {
      merged[key] = incoming[key];
    }
  }
  var hasActive = merged.values.any((json) => !decode(json).isCompleted);
  for (final MapEntry(:key, :value) in incoming.entries) {
    if (current.containsKey(key)) continue;
    final active = !decode(value).isCompleted;
    if (active && hasActive) continue;
    merged[key] = value;
    hasActive = hasActive || active;
  }
  return merged;
}
