import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tawaq/app/backup/app_backup_sections.dart';
import 'package:tawaq/core/bootstrap/app_init_providers.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/presentation/backup_panel.dart';
import 'package:tawaq/feature/backup/presentation/backup_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/tabs/settings_backup_tab.dart';
import 'package:timezone/timezone.dart';

/// Connects features that must not import each other.
final appComposition = <Override>[
  // Khatmah days follow the calendar at the prayer location.
  calendarWallClockProvider.overrideWith((ref) {
    final zone = ref.watch(
      prayerSettingsProvider.select((settings) {
        final value = settings.value;
        return value == null
            ? null
            : (resolved: value.timezoneResolved, location: value.location);
      }),
    );
    if (zone == null) return null;
    // Until a timezone is known, the device's own date is the best answer.
    if (!zone.resolved) return (instant) => instant.toLocal();
    return (instant) => TZDateTime.from(instant, zone.location);
  }),
  settingsBackupPanelProvider.overrideWithValue((_) => const BackupPanel()),
  backupServiceProvider.overrideWith((ref) async {
    final paths = await AppStoragePaths.resolve();
    return BackupService(
      directory: paths.safetyCopies,
      sections: buildAppBackupSections(
        settings: await ref.watch(settingsStorageProvider.future),
        ref: ref,
        prayerLocation: () => ref.read(prayerSettingsProvider).value?.location,
      ),
      // A reflection still being typed belongs in the backup, and must not be
      // written over restored data afterwards.
      settle: () => ref.read(quranNotesStoreProvider.notifier).flush(),
    );
  }),
  storageRecoveryProvider.overrideWith(
    (ref) => () async {
      final paths = await AppStoragePaths.resolve();
      final service = BackupService(
        directory: paths.safetyCopies,
        sections: buildAppBackupSections(settings: SettingsStorage.create()),
      );
      final log = ref.read(loggerProvider);
      try {
        if (await service.recover()) {
          log.w('An unfinished restore was undone from its safety copy');
        }
      } on UnusableSafetyCopyException catch (error, stack) {
        log.e(
          'An unfinished restore could not be undone',
          error: error,
          stackTrace: stack,
        );
      }
    },
  ),
];
