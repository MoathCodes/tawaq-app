/// The kinds of user data a backup file holds. The names are the wire keys.
enum BackupSectionId {
  /// App preferences, including the prayer location.
  settings,

  /// Logged prayers.
  prayerHistory,

  /// Quran reflections.
  quranNotes,

  /// Quran bookmarks.
  quranBookmarks,

  /// Khatmah plans, active and finished.
  khatmahs,

  /// Saved hadiths.
  hadithFavorites,

  /// Favourite Muslim Fortress chapters.
  fortressFavorites,

  /// Adhkar the user wrote.
  ownAdhkar,

  /// Tasbih counts and totals.
  tasbihCounts,
}

/// JSON-ready contents of one section, keyed by each item's durable key.
typedef BackupItems = Map<String, Object?>;

/// Reads, checks and writes one kind of user data.
///
/// The app layer implements this for each feature, so the backup feature never
/// depends on another feature's storage.
abstract interface class BackupSection {
  /// Which part of the file this section owns.
  BackupSectionId get id;

  /// Everything stored now.
  Future<BackupItems> read();

  /// Throws a [FormatException] unless every item can be restored.
  void validate(BackupItems items);

  /// Adds [incoming] to [current] without losing anything in [current].
  BackupItems merge(BackupItems current, BackupItems incoming);

  /// Makes storage hold exactly [items], flushed to disk.
  Future<void> write(BackupItems items);

  /// Shows what is now stored in the running app.
  Future<void> refresh();
}
