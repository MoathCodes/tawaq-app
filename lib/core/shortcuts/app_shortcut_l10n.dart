import 'package:tawaq/core/shortcuts/app_shortcut.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Localized labels for [ShortcutDef] entries.
extension ShortcutDefL10n on ShortcutDef {
  /// Localized action label.
  String label(AppLocalizations l10n) => switch (id) {
    'toggleTheme' => l10n.shortcutToggleThemeLabel,
    'toggleLocale' => l10n.shortcutToggleLocaleLabel,
    'openSettings' => l10n.shortcutOpenSettingsLabel,
    'jump' => l10n.shortcutJumpLabel,
    'focusSearch' => l10n.shortcutFocusSearchLabel,
    'quranPageNext' => l10n.shortcutQuranPageNextLabel,
    'quranPagePrev' => l10n.shortcutQuranPagePrevLabel,
    'quranPageNextSpace' => l10n.shortcutQuranPageNextSpaceLabel,
    'quranZoomIn' => l10n.shortcutQuranZoomInLabel,
    'quranZoomOut' => l10n.shortcutQuranZoomOutLabel,
    'quranZoomReset' => l10n.shortcutQuranZoomResetLabel,
    'quranAyahNext' => l10n.shortcutQuranAyahNextLabel,
    'quranAyahPrev' => l10n.shortcutQuranAyahPrevLabel,
    'quranBookmark' => l10n.quranBookmarkShortcutLabel,
    'quranLibrary' => l10n.quranContents,
    'quranFocusMode' => l10n.quranFocusMode,
    'fortressCount' => l10n.shortcutFortressCountLabel,
    'fortressUndo' => l10n.shortcutFortressUndoLabel,
    'fortressThikrNext' => l10n.shortcutFortressThikrNextLabel,
    'fortressThikrPrev' => l10n.shortcutFortressThikrPrevLabel,
    'hadithResultNext' => l10n.shortcutHadithResultNextLabel,
    'hadithResultPrev' => l10n.shortcutHadithResultPrevLabel,
    'hadithFilters' => l10n.shortcutHadithFiltersLabel,
    'hadithFocusSearch' => l10n.shortcutHadithSearchLabel,
    _ => id,
  };
}

/// Localized category titles for the settings reference list.
extension AppShortcutCategoryL10n on AppShortcutCategory {
  /// Localized category title.
  String title(AppLocalizations l10n) => switch (this) {
    AppShortcutCategory.global => l10n.shortcutCategoryGlobal,
    AppShortcutCategory.quran => l10n.shortcutCategoryQuran,
    AppShortcutCategory.fortress => l10n.shortcutCategoryFortress,
    AppShortcutCategory.hadith => l10n.shortcutCategoryHadith,
  };
}
