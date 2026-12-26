import 'package:tawaq/feature/backup/domain/backup_document.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Names a section of the backup for the user.
extension BackupSectionLabel on BackupSectionId {
  /// Localized name.
  String label(AppLocalizations l10n) => switch (this) {
    BackupSectionId.settings => l10n.backupSectionSettings,
    BackupSectionId.prayerHistory => l10n.backupSectionPrayerHistory,
    BackupSectionId.quranNotes => l10n.backupSectionQuranNotes,
    BackupSectionId.quranBookmarks => l10n.backupSectionQuranBookmarks,
    BackupSectionId.khatmahs => l10n.backupSectionKhatmahs,
    BackupSectionId.hadithFavorites => l10n.backupSectionHadithFavorites,
    BackupSectionId.fortressFavorites => l10n.backupSectionFortressFavorites,
    BackupSectionId.ownAdhkar => l10n.fortressOwnAdhkar,
    BackupSectionId.tasbihCounts => l10n.backupSectionTasbih,
  };
}

/// Explains to the user why a file was refused.
extension BackupProblemLabel on BackupProblem {
  /// Localized explanation.
  String label(AppLocalizations l10n) => switch (this) {
    BackupProblem.foreign => l10n.backupProblemForeign,
    BackupProblem.newerVersion => l10n.backupProblemNewer,
    BackupProblem.damaged => l10n.backupProblemDamaged,
    BackupProblem.unreadable => l10n.backupProblemUnreadable,
  };
}
