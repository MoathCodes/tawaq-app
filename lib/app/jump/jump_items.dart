import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/app/jump/jump_item.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/tawaq_icons.dart';

/// Most rows one kind of result may take.
const _kMostQuran = 6;
const _kMostAdhkar = 4;
const _kMostPages = 4;

/// A page or an action, with its name in the language not on screen, so either
/// language finds it.
typedef _Entry = ({JumpItem item, String otherName});

/// Rows shown before anything is typed: what to go on with, then the pages.
List<JumpItem> jumpSuggestions(
  AppLocalizations l10n, {
  required int? quranPage,
  required List<FortressCategory> adhkar,
}) => [
  if (quranPage != null)
    JumpItem(
      id: 'continue-quran',
      group: JumpGroup.quran,
      icon: TawaqIcons.quran,
      title: l10n.tafsirContinueReading,
      detail: l10n.pageLabel(quranPage),
      open: (target) => _goToPage(target, quranPage),
    ),
  for (final chapter in adhkar.take(2)) _chapter(chapter),
  for (final (:item, otherName: _) in _pages(l10n).take(8)) item,
];

/// Pages and actions whose name has [query], in either language.
List<JumpItem> jumpPageMatches(
  AppLocalizations l10n,
  String query, {
  required bool canSwitchTheme,
}) {
  final wanted = normalizeArabicForSearch(query.trim().toLowerCase());
  if (wanted.isEmpty) return const [];
  int? rank(_Entry entry) {
    int? best;
    for (final name in [entry.item.title, entry.otherName]) {
      final folded = normalizeArabicForSearch(name.toLowerCase());
      final at = folded.startsWith(wanted)
          ? 0
          : folded.contains(' $wanted')
          ? 1
          : folded.contains(wanted) && wanted.length > 2
          ? 2
          : null;
      if (at != null && (best == null || at < best)) best = at;
    }
    return best;
  }

  final matches = [
    for (final entry in [
      ..._pages(l10n),
      ..._actions(l10n, canSwitchTheme: canSwitchTheme),
    ])
      if (rank(entry) case final rank?) (rank, entry.item),
  ];
  return [
    for (var wantedRank = 0; wantedRank < 3; wantedRank++)
      for (final (rank, item) in matches)
        if (rank == wantedRank) item,
  ].take(_kMostPages).toList();
}

/// Surahs, juzs, pages and verses that [results] found.
List<JumpItem> jumpQuranMatches(
  AppLocalizations l10n,
  MushafReaderController controller,
  List<QuranSearchResult> results,
) {
  // Verses that only share a word come last, and never fill the list.
  final items = <JumpItem>[];
  for (final result in results.take(_kMostQuran)) {
    final surah = result.surah;
    final name = AyahReferenceLogic.surahName(
      surah,
      surah?.number ?? result.number,
      preferArabic: l10n.localeName == 'ar',
      fallbackName: '',
    );
    final number = result.number;
    final page = switch (result.kind) {
      QuranSearchKind.surah => () => controller.getStartPageForSurah(number),
      QuranSearchKind.juz => () => controller.getJuzStartPage(number),
      QuranSearchKind.hizb => () => controller.getHizbStartPage(number),
      QuranSearchKind.page => () async => number,
      QuranSearchKind.ayah => () => controller.getPageForAyah(
        result.ayah!.ayahId,
      ),
    };
    items.add(
      JumpItem(
        id: 'quran-${result.kind.name}-${result.ayah?.ayahId ?? number}',
        group: JumpGroup.quran,
        icon: result.kind == QuranSearchKind.ayah
            ? FLucideIcons.quote
            : TawaqIcons.quran,
        title: switch (result.kind) {
          // The Arabic name already begins with the word.
          QuranSearchKind.surah =>
            l10n.localeName == 'ar' ? name : l10n.quranSurahLabel(name),
          QuranSearchKind.juz => l10n.juzLabel(number),
          QuranSearchKind.hizb => l10n.hizbLabel(number),
          QuranSearchKind.page => l10n.pageLabel(number),
          QuranSearchKind.ayah => l10n.surahAyahInfo(name, number),
        },
        detail: switch (result.kind) {
          QuranSearchKind.surah when surah?.startPage != null => l10n.pageLabel(
            surah!.startPage!,
          ),
          QuranSearchKind.page ||
          QuranSearchKind.juz ||
          QuranSearchKind.hizb when name.isNotEmpty => name,
          _ => null,
        },
        arabicText: result.kind == QuranSearchKind.ayah
            ? result.ayah!.uthmaniText ?? result.ayah!.textPlain
            : null,
        open: (target) => unawaited(_openQuran(target, page, result)),
      ),
    );
  }
  return items;
}

Future<void> _openQuran(
  JumpTarget target,
  Future<int> Function() page,
  QuranSearchResult result,
) async {
  final at = await page();
  if (result.kind == QuranSearchKind.ayah) {
    target.container
        .read(quranSelectedAyahIdProvider.notifier)
        .select(result.ayah!.ayahId);
  }
  if (result.kind == QuranSearchKind.surah) {
    target.container.read(openedSurahProvider.notifier).set(result.number);
  }
  _goToPage(target, at);
}

/// Opens [page] in the reader, from under the listening view if it is open.
void _goToPage(JumpTarget target, int page) {
  target.container.read(listeningViewProvider.notifier).close();
  target.router.go(QuranRoute(page: page).location);
}

/// Chapters, then single supplications, that [results] found.
List<JumpItem> jumpAdhkarMatches(FortressSearchResults results) => [
  for (final chapter in results.titles.take(_kMostAdhkar)) _chapter(chapter),
  for (
    var i = 0;
    i < results.contents.length &&
        i < _kMostAdhkar - results.titles.length.clamp(0, _kMostAdhkar - 1);
    i++
  )
    if (results.contents[i] case final hit)
      JumpItem(
        id: 'dhikr-${hit.item.contentId}',
        group: JumpGroup.adhkar,
        icon: FLucideIcons.quote,
        title: hit.categoryTitle,
        arabicText: hit.item.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
        open: (target) {
          unawaited(
            target.container
                .read(fortressScreenControllerProvider.notifier)
                .selectSearchContent(hit),
          );
          target.router.go(const MuslimFortressRoute().location);
        },
      ),
];

/// Looks [query] up in the hadith service, only once chosen.
JumpItem jumpHadithSearch(AppLocalizations l10n, String query) => JumpItem(
  id: 'hadith-search',
  group: JumpGroup.hadith,
  icon: TawaqIcons.hadith,
  title: l10n.jumpSearchHadith(query),
  open: (target) {
    _onHadith(
      target.container,
      (controller) => controller.searchHadiths(query),
    );
    target.router.go(const HadithRoute().location);
  },
);

/// Prepares the hadith page before it opens.
///
/// Its state lives only while something listens, so this holds on until the
/// page does.
void _onHadith(
  ProviderContainer container,
  FutureOr<void> Function(HadithSessionController) prepare,
) {
  final hold = container.listen(hadithSessionControllerProvider, (_, _) {});
  unawaited(
    Future.sync(
      () => prepare(container.read(hadithSessionControllerProvider.notifier)),
    ).whenComplete(
      () => WidgetsBinding.instance
        ..addPostFrameCallback((_) => hold.close())
        ..scheduleFrame(),
    ),
  );
}

JumpItem _chapter(FortressCategory chapter) => JumpItem(
  id: 'chapter-${chapter.chapterId}',
  group: JumpGroup.adhkar,
  icon: TawaqIcons.fortress,
  title: chapter.title,
  open: (target) {
    target.container
        .read(fortressScreenControllerProvider.notifier)
        .openChapter(chapter.chapterId);
    target.router.go(const MuslimFortressRoute().location);
  },
);

AppLocalizations _other(AppLocalizations l10n) =>
    lookupAppLocalizations(Locale(l10n.localeName == 'ar' ? 'en' : 'ar'));

List<_Entry> _pages(AppLocalizations l10n) {
  final other = _other(l10n);
  _Entry page(
    String id,
    IconData icon,
    String Function(AppLocalizations) name,
    String location, {
    String? detail,
    void Function(ProviderContainer)? before,
  }) => (
    item: JumpItem(
      id: 'page-$id',
      group: JumpGroup.pages,
      icon: icon,
      title: name(l10n),
      detail: detail,
      open: (target) {
        before?.call(target.container);
        target.router.go(location);
      },
    ),
    otherName: name(other),
  );
  return [
    page('today', TawaqIcons.prayer, (l) => l.todayPage, '/prayer'),
    page(
      'calendar',
      FLucideIcons.calendarDays,
      (l) => l.prayerCalendarOpen,
      const PrayerCalendarRoute().location,
    ),
    page(
      'log',
      FLucideIcons.listChecks,
      (l) => l.prayerLog,
      const PrayerLogRoute().location,
    ),
    page(
      'quran',
      TawaqIcons.quran,
      (l) => l.quran,
      const QuranRoute().location,
    ),
    page(
      'hadith',
      TawaqIcons.hadith,
      (l) => l.hadith,
      const HadithRoute().location,
      before: (container) => _onHadith(container, (c) => c.openSearchHome()),
    ),
    page(
      'fortress',
      TawaqIcons.fortress,
      (l) => l.muslimFortress,
      const MuslimFortressRoute().location,
    ),
    page(
      'tasbih',
      FLucideIcons.circleDot,
      (l) => l.fortressTasbih,
      const TasbihRoute().location,
    ),
    page(
      'settings',
      TawaqIcons.settings,
      (l) => l.settings,
      const SettingsRoute().location,
    ),
    for (final tab in visibleTabs())
      page(
        'settings-${tab.key}',
        tab.icon,
        tab.label,
        SettingsRoute(tab: tab.key).location,
        detail: l10n.settings,
      ),
    page(
      'hadith-topics',
      FLucideIcons.library,
      (l) => l.hadithTopics,
      const HadithRoute().location,
      detail: l10n.hadith,
      before: (container) => _onHadith(container, (c) => c.openTopics()),
    ),
    page(
      'hadith-saved',
      FLucideIcons.bookmark,
      (l) => l.bookmarks,
      const HadithRoute().location,
      detail: l10n.hadith,
      before: (container) => _onHadith(container, (c) => c.openBookmarks()),
    ),
  ];
}

List<_Entry> _actions(AppLocalizations l10n, {required bool canSwitchTheme}) {
  final other = _other(l10n);
  return [
    if (canSwitchTheme)
      (
        item: JumpItem(
          id: 'action-theme',
          group: JumpGroup.actions,
          icon: FLucideIcons.sunMoon,
          title: l10n.shortcutToggleThemeLabel,
          open: (target) =>
              target.container.read(themeProvider.notifier).toggleThemeMode(),
        ),
        otherName: other.shortcutToggleThemeLabel,
      ),
    (
      item: JumpItem(
        id: 'action-language',
        group: JumpGroup.actions,
        icon: FLucideIcons.languages,
        title: l10n.shortcutToggleLocaleLabel,
        open: (target) =>
            target.container.read(localeProvider.notifier).toggleLocale(),
      ),
      otherName: other.shortcutToggleLocaleLabel,
    ),
  ];
}
