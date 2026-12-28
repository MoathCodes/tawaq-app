// Restoring is the one place that sets settings from outside their notifier.
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/core/widgets/page_shell/sidebar_settings_provider.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_persisted_settings.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_screen_state.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/prayer/data/models/prayer_analytics_prefs.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/settings/data/models/desktop_settings.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/desktop_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';

/// Persisted settings that a backup leaves out, and why.
const kSettingsKeysOutsideBackup = <String, String>{
  'OnboardingStateNotifier':
      'Whether first-run setup ran belongs to each installation.',
  'SettingsScreenSettingsNotifier': 'Only remembers the last open tab.',
  'AdhkarDayNotifier': "Only says how far today's adhkar are.",
};

/// Key of the settings entry whose favourites have their own backup section.
const kFortressSettingsKey = 'FortressScreenSettingsNotifier';

/// Restores one persisted settings entry.
class SettingBackup<T> {
  /// Creates a [SettingBackup].
  const new(this.key, this._decode, this._defaults, this._publish);

  /// Storage key of the entry.
  final String key;
  final T Function(Object? json) _decode;
  final T Function() _defaults;
  final Future<void> Function(Ref ref, T value) _publish;

  /// Throws when [json] cannot be decoded.
  void check(Object? json) => _decode(json);

  /// Hands [json], or the default when it is absent, to the running app.
  Future<void> publish(Ref ref, {Object? json}) =>
      _publish(ref, json == null ? _defaults() : _decode(json));
}

/// Runs [update] when [provider] is running, to give it a restored value.
///
/// `persist` reads the disk only when a provider is first created, so
/// invalidating a live one would keep the old value and write it back.
Future<void> _setLive<T>(
  Ref ref,
  ProviderBase<Object?> provider,
  Future<T> Function() update,
) async {
  if (ref.exists(provider)) await update();
}

T Function(Object?) _object<T>(T Function(Map<String, dynamic>) fromJson) =>
    (json) => fromJson(json! as Map<String, dynamic>);

/// Every settings entry that a backup carries.
final kBackedUpSettings = <SettingBackup<Object>>[
  SettingBackup<String>(
    'locale',
    (json) => switch (json) {
      'ar' || 'en' => json! as String,
      _ => throw FormatException('Unknown language', json),
    },
    () => 'en',
    (ref, value) => _setLive(
      ref,
      localeProvider,
      () => ref
          .read(localeProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<ThemePrefs>(
    'ThemeNotifier',
    _object(ThemePrefs.fromJson),
    ThemePrefs.defaults,
    (ref, value) => _setLive(
      ref,
      themeProvider,
      () => ref
          .read(themeProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<bool>(
    'SidebarSettingsNotifier',
    (json) => json! as bool,
    () => false,
    (ref, value) => _setLive(
      ref,
      sidebarSettingsProvider,
      () => ref
          .read(sidebarSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<DesktopSettings>(
    'DesktopSettingsNotifier',
    _object(DesktopSettings.fromJson),
    DesktopSettings.defaults,
    (ref, value) => _setLive(
      ref,
      desktopSettingsProvider,
      () => ref
          .read(desktopSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<PrayerSettings>(
    'PrayerSettingsNotifier',
    _prayerSettings,
    PrayerSettings.defaultSettings,
    (ref, value) async {
      if (!ref.exists(prayerSettingsProvider)) return;
      // Its own setter also drops location lookups that are still running.
      ref.read(prayerSettingsProvider.notifier).setPrayerSettings(value);
    },
  ),
  SettingBackup<AdhanSettings>(
    'AdhanSettingsNotifier',
    _object(AdhanSettings.fromJson),
    AdhanSettings.defaults,
    (ref, value) => _setLive(
      ref,
      adhanSettingsProvider,
      () => ref
          .read(adhanSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<ReminderSettings>(
    'ReminderSettingsNotifier',
    _object(ReminderSettings.fromJson),
    ReminderSettings.defaults,
    (ref, value) => _setLive(
      ref,
      reminderSettingsProvider,
      () => ref
          .read(reminderSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<PrayerAnalyticsPrefs>(
    'PrayerAnalyticsSettingsNotifier',
    _object(PrayerAnalyticsPrefs.fromJson),
    PrayerAnalyticsPrefs.defaults,
    (ref, value) => _setLive(
      ref,
      prayerAnalyticsSettingsProvider,
      () => ref
          .read(prayerAnalyticsSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<QuranScreenState>(
    'QuranScreenSettingsNotifier',
    _object(QuranScreenState.fromJson),
    QuranScreenState.initial,
    (ref, value) => _setLive(
      ref,
      quranScreenSettingsProvider,
      () => ref
          .read(quranScreenSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<RecitationSettings>(
    'RecitationSettingsNotifier',
    _object(RecitationSettings.fromJson),
    RecitationSettings.initial,
    (ref, value) => _setLive(
      ref,
      recitationSettingsProvider,
      () => ref
          .read(recitationSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
  SettingBackup<HadithPersistedSettings>(
    'HadithScreenSettingsNotifier',
    _object(HadithPersistedSettings.fromJson),
    HadithPersistedSettings.initial,
    (ref, value) => _setLive(
      ref,
      hadithScreenSettingsProvider,
      () => ref
          .read(hadithScreenSettingsProvider.notifier)
          .update((_) => value, onError: (_, _) => value),
    ),
  ),
];

PrayerSettings _prayerSettings(Object? json) {
  final settings = PrayerSettings.fromJson(json! as Map<String, dynamic>);
  // The model falls back to Riyadh for an unknown timezone. That is right for
  // a damaged setting, but a restore must not move the user's prayer times.
  if (settings.location.name != (json as Map<String, dynamic>)['location']) {
    throw FormatException('Unknown timezone', json['location']);
  }
  return settings;
}

/// Reads the JSON under [key]. Null when it is missing or unreadable, which is
/// also how the app treats it.
Future<Object?> _readJson(Storage<String, String> storage, String key) async {
  final stored = await storage.read(key);
  if (stored == null) return null;
  try {
    return jsonDecode(stored.data);
  } on FormatException {
    return null;
  }
}

/// Backs up the app's preferences.
class SettingsBackupSection implements BackupSection {
  /// Creates a [SettingsBackupSection].
  const new(this._storage, this._ref);

  final Storage<String, String> _storage;

  /// Null before the app starts, when there is nothing to refresh.
  final Ref? _ref;

  static const _desktopKey = 'DesktopSettingsNotifier';

  @override
  BackupSectionId get id => BackupSectionId.settings;

  @override
  Future<BackupItems> read() async {
    final items = <String, Object?>{};
    for (final setting in kBackedUpSettings) {
      final json = await _readJson(_storage, setting.key);
      if (json == null) continue;
      try {
        setting.check(json);
      } on Object {
        continue;
      }
      items[setting.key] = json;
    }
    return items;
  }

  /// Entries this version does not know are ignored, so a backup survives the
  /// removal of a setting.
  @override
  void validate(BackupItems items) {
    for (final setting in kBackedUpSettings) {
      if (items.containsKey(setting.key)) setting.check(items[setting.key]);
    }
  }

  /// Merging keeps this computer's preferences. Two sets of preferences have
  /// no sum.
  @override
  BackupItems merge(BackupItems current, BackupItems incoming) => current;

  @override
  Future<void> write(BackupItems items) async {
    for (final setting in kBackedUpSettings) {
      var json = items[setting.key];
      if (setting.key == _desktopKey) json = await _keepLoginChoice(json);
      if (json == null) {
        await _storage.delete(setting.key);
      } else {
        await flushPersistedValue(_storage, setting.key, json);
      }
    }
  }

  /// Opening at login is registered with this computer's system. A copied
  /// value would say something the system does not do.
  Future<Object?> _keepLoginChoice(Object? incoming) async {
    final here = await _readJson(_storage, _desktopKey);
    if (here is! Map<String, dynamic>) {
      if (incoming is! Map<String, dynamic>) return incoming;
      return {...incoming}
        ..remove('launchAtLogin')
        ..remove('launchAtLoginHintSeen');
    }
    return {
      ...?(incoming as Map<String, dynamic>?),
      'launchAtLogin': here['launchAtLogin'] ?? false,
      'launchAtLoginHintSeen': here['launchAtLoginHintSeen'] ?? false,
    };
  }

  @override
  Future<void> refresh() async {
    final ref = _ref;
    if (ref == null) return;
    for (final setting in kBackedUpSettings) {
      await setting.publish(ref, json: await _readJson(_storage, setting.key));
    }
  }
}

/// Backs up the favourite Muslim Fortress chapters.
///
/// They live inside the Fortress screen's settings entry. Items are keyed by
/// chapter id and hold the position in the list.
class FortressBackupSection implements BackupSection {
  /// Creates a [FortressBackupSection].
  const new(this._storage, this._ref);

  final Storage<String, String> _storage;
  final Ref? _ref;

  @override
  BackupSectionId get id => BackupSectionId.fortressFavorites;

  Future<FortressScreenState> _load() async {
    final json = await _readJson(_storage, kFortressSettingsKey);
    try {
      return FortressScreenState.fromJson(json! as Map<String, dynamic>);
    } on Object {
      return FortressScreenState.initial();
    }
  }

  @override
  Future<BackupItems> read() async =>
      _positions((await _load()).favoriteChapterIds);

  BackupItems _positions(Iterable<int> ids) => {
    for (final (position, id) in ids.indexed) '$id': position,
  };

  List<int> _ids(BackupItems items) => [
    for (final entry in [
      ...items.entries,
    ]..sort((a, b) => (a.value! as int).compareTo(b.value! as int)))
      int.parse(entry.key),
  ];

  @override
  void validate(BackupItems items) {
    if (_ids(items).any((id) => id < 0)) {
      throw const FormatException('Unknown chapter');
    }
  }

  @override
  BackupItems merge(BackupItems current, BackupItems incoming) =>
      _positions({..._ids(current), ..._ids(incoming)});

  @override
  Future<void> write(BackupItems items) async {
    final state = await _load();
    await flushPersistedValue(
      _storage,
      kFortressSettingsKey,
      state.copyWith(
        favoriteChapterIds: _ids(items),
        // The restored list is the user's choice. Do not seed defaults into it.
        defaultBookmarksSeeded:
            state.defaultBookmarksSeeded || items.isNotEmpty,
      ),
    );
  }

  @override
  Future<void> refresh() async {
    final ref = _ref;
    if (ref == null) return;
    final state = await _load();
    await _setLive(
      ref,
      fortressScreenSettingsProvider,
      () => ref
          .read(fortressScreenSettingsProvider.notifier)
          .update((_) => state, onError: (_, _) => state),
    );
  }
}
