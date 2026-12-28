/// Saves one of every kind of share card, share set, booklet and calendar page.
///
///   SHOTS=/tmp/share flutter run -d linux -t tool/share_gallery.dart
///
/// Press `r` after a change to draw them all again. The hadiths are read from
/// `HADITH`, a JSON list of `DetailedHadith` as Dorar gives them; without it no
/// hadith is drawn. Nothing here opens the app's own data.
library;

import 'dart:convert';
import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/desktop/omarchy_theme_source.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/core/utils/image_pdf_export.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_share_include.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_content.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_share_include.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_content.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_print_page.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/translation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/share/ayah_share_content.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' show getLocation;

final _out = Platform.environment['SHOTS'] ?? '/tmp/share-gallery';
late final HisnClient _hisn;
late final MushafReaderController _mushaf;
final _providers = ProviderContainer();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  useArabicDigitsInTranslations();
  await initializeDateFormatting();
  for (final language in ['ar', 'en']) {
    await GlobalMaterialLocalizations.delegate.load(Locale(language));
  }
  _hisn = await HisnClient.openFromDirectory(
    'packages/hisn_elmoslem/assets/database',
  );
  _omarchy = OmarchyThemeSource().read();
  _mushaf = MushafReaderController();
  await _mushaf.ensureReady();
  runApp(const ProviderScope(child: _Gallery()));
}

class _Gallery extends StatefulWidget {
  const new();

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  @override
  void initState() {
    super.initState();
    _draw();
  }

  @override
  void reassemble() {
    super.reassemble();
    _draw();
  }

  Future<void> _draw() async {
    try {
      await drawGallery();
    } on Object catch (error, stack) {
      debugPrint('GALLERY FAILED $error\n$stack');
    }
    debugPrint('GALLERY DONE');
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

late final OmarchyThemeSnapshot _omarchy;

FThemeData _theme(AppPalette palette, {bool dark = false}) => buildAppTheme(
  omarchyTheme: _omarchy,
  palette: palette,
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  touch: false,
  textScale: 1,
);

/// Whether to draw [name]: every case, or those that match the pattern in the
/// file `only` beside the pictures.
bool _wanted(String name) {
  final only = File('$_out/only');
  return !only.existsSync() ||
      RegExp(only.readAsStringSync().trim()).hasMatch(name);
}

Future<void> _save(
  String name,
  ShareCardContent content,
  ShareCardLook look, {
  String language = 'ar',
  AppPalette palette = AppPalette.manuscript,
  bool dark = false,
  int most = 3,
  double textScale = 1,
}) async {
  if (!_wanted(name)) return;
  final watch = Stopwatch()..start();
  final set = await ShareCardSet.compose(
    content: content,
    colors: ShareCardColors.of(_theme(palette, dark: dark), look),
    l10n: lookupAppLocalizations(Locale(language)),
    textScale: textScale,
  );
  final composed = watch.elapsedMilliseconds;
  var bytes = 0;
  for (var i = 0; i < set.pages.length && i < most; i++) {
    final png = await set.png(i);
    bytes += png.length;
    await File('$_out/$name-${i + 1}.png').writeAsBytes(png);
  }
  debugPrint(
    'CARD $name pages ${set.pages.length} compose ${composed}ms '
    'all ${watch.elapsedMilliseconds}ms ${bytes ~/ 1024}KB',
  );
}

/// Draws every case.
Future<void> drawGallery() async {
  Directory(_out).createSync(recursive: true);
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  Future<ShareCardContent> ayat(
    int surah,
    int from,
    int to, {
    AppLocalizations? l10n,
    int? toSurah,
    bool translated = false,
  }) async {
    final repository = BundledQuranRepository.shared;
    final list = [
      for (var s = surah; s <= (toSurah ?? surah); s++)
        for (
          var i = s == surah ? from : 1;
          i <= (s == (toSurah ?? surah) ? to : MushafConstants.ayahsInSurah(s));
          i++
        )
          await repository.getAyahBySurah(s, i),
    ];
    const edition = kDefaultTranslation;
    final translation = !translated
        ? null
        : AyahShareTranslation(
            texts: [
              for (final meaning
                  in (await _providers
                      .listen(
                        ayatTranslationProvider(
                          edition,
                          surah,
                          from,
                          to,
                        ).future,
                        (_, _) {},
                      )
                      .read())!)
                (text: meaning.text, notes: meaning.notes),
            ],
            credit: edition.label(isArabic: l10n?.localeName != 'en'),
            label: (l10n ?? ar).hadithFieldLabel((l10n ?? ar).translation),
            direction: edition.isRtl ? TextDirection.rtl : TextDirection.ltr,
          );
    return ayahShareContent(
      ayat: list,
      surahs: {
        for (var s = surah; s <= (toSurah ?? surah); s++)
          s: (await _mushaf.getSurah(s))!,
      },
      basmalah: (
        glyphs: await repository.getBasmalah(),
        text: (await repository.getAyahBySurah(1, 1)).textPlain ?? '',
      ),
      l10n: l10n ?? ar,
      showSurahName: true,
      showBasmalah: true,
      showAppName: true,
      translation: translation,
    );
  }

  await _save('quran-kursi', await ayat(2, 255, 255), .night);
  await _save('quran-kursi-paper', await ayat(2, 255, 255), .paper);
  await _save('quran-ikhlas', await ayat(112, 1, 4), .dusk);
  await _save('quran-surahs', await ayat(112, 1, 6, toSurah: 114), .night);
  await _save('quran-many', await ayat(85, 1, 6, toSurah: 114), .day, most: 60);
  await _save('quran-long', await ayat(2, 1, 286), .paper, most: 1);
  await _save('quran-short', await ayat(55, 1, 1), .paper);
  await _save('quran-debt', await ayat(2, 282, 282), .paper);
  await _save(
    'quran-fatihah-meaning',
    await ayat(1, 2, 4, translated: true),
    .night,
  );
  await _save('quran-opening', await ayat(36, 1, 12), .dawn);
  await _save('quran-page', await ayat(18, 1, 10), .dusk, most: 9);
  await _save('quran-baqarah', await ayat(2, 1, 40), .night, most: 9);
  await _save(
    'quran-meaning',
    await ayat(94, 5, 6, l10n: en, translated: true),
    .day,
    language: 'en',
  );
  await _save(
    'quran-meanings',
    await ayat(17, 23, 30, l10n: en, translated: true),
    .paper,
    language: 'en',
    most: 9,
  );
  await _save(
    'quran-debt-meaning',
    await ayat(2, 282, 282, l10n: en, translated: true),
    .night,
    language: 'en',
    most: 9,
  );
  await _save(
    'quran-range-en',
    await ayat(17, 105, 109, l10n: en),
    .night,
    language: 'en',
    palette: .sage,
  );

  final file = Platform.environment['HADITH'];
  if (file != null) {
    final all = [
      for (final json in jsonDecode(File(file).readAsStringSync()) as List)
        DetailedHadith.fromJson(json as Map<String, dynamic>),
    ];
    ShareCardContent hadith(
      int index, [
      AppLocalizations? l10n,
      bool takhrij = false,
    ]) => hadithShareContent(
      hadith: all[index],
      includes: {
        HadithShareInclude.appName,
        if (takhrij) HadithShareInclude.takhrij,
      },
      l10n: l10n ?? ar,
    );
    await _save('hadith-intentions', hadith(20), .paper);
    for (final look in ShareCardLook.values) {
      await _save('hadith-weak-${look.name}', hadith(65), look);
      for (final palette in AppPalette.values) {
        await _save(
          'hadith-ruling-${palette.name}-${look.name}',
          hadith(80),
          look,
          palette: palette,
        );
      }
    }
    await _save('hadith-weak-en', hadith(63, en), .dusk, language: 'en');
    await _save('hadith-takhrij', hadith(65, null, true), .paper);
    await _save('hadith-verdict-long', hadith(67), .dusk);
    await _save('hadith-verdict-longest', hadith(89), .day);
    await _save('hadith-unmarked', hadith(33), .dawn);
    await _save('hadith-fabricated', hadith(55), .dusk);
    await _save('hadith-fabricated-long', hadith(40), .night, most: 9);
    await _save('hadith-weakest', hadith(44), .paper, most: 40);
    await _save('hadith-two', hadith(97), .day);
    await _save('hadith-long', hadith(62), .day);
    await _save('hadith-longest', hadith(58), .paper, most: 40);
    await _save('hadith-en', hadith(48, en), .dawn, language: 'en');
  }

  final repository = FortressRepository(_hisn);
  final chapters = repository.loadChapters();
  final morning = chapters.firstWhere(
    (chapter) => chapter.title.contains(HisnFeaturedTitles.morning),
  );
  final items = repository.loadDuas(morning.chapterId);
  final every = [
    for (final chapter in chapters) ...repository.loadDuas(chapter.chapterId),
  ]..sort((a, b) => a.text.length.compareTo(b.text.length));
  ShareCardContent adhkar(
    List<FortressDuaItem> items,
    String title, {
    bool booklet = false,
    AppLocalizations? l10n,
    Set<FortressShareInclude> more = const {},
  }) => fortressShareContent(
    items: items,
    title: title,
    booklet: booklet,
    includes: {
      FortressShareInclude.repetition,
      FortressShareInclude.virtue,
      FortressShareInclude.appName,
      ...more,
    },
    commentary: {
      if (more.isNotEmpty)
        for (final item in items)
          item.contentId: repository.loadCommentaryForContent(item.contentId),
    },
    l10n: l10n ?? ar,
  );
  await _save(
    'adhkar-short',
    adhkar([every.first], every.first.category),
    .paper,
  );
  await _save('adhkar-one', adhkar([items[3]], morning.title), .dawn);
  await _save(
    'adhkar-count',
    adhkar([
      items.firstWhere((item) => item.targetCount == 100),
    ], morning.title),
    .dusk,
  );
  await _save(
    'adhkar-longest',
    adhkar([every.last], every.last.category),
    .night,
  );
  await _save(
    'adhkar-en',
    adhkar([items[5]], morning.title, l10n: en),
    .day,
    language: 'en',
  );
  await _save(
    'adhkar-sharh',
    adhkar([items[3]], morning.title, more: const {.sharh, .hadith}),
    .paper,
    most: 9,
  );
  for (final look in ShareCardLook.values) {
    await _save(
      'booklet-look-${look.name}',
      adhkar(items, morning.title, booklet: true),
      look,
      most: 3,
    );
  }
  final sleep = chapters.firstWhere(
    (chapter) => chapter.title.contains(HisnFeaturedTitles.sleep),
  );
  await _save(
    'adhkar-surahs',
    adhkar([repository.loadDuas(sleep.chapterId).first], sleep.title),
    .night,
    most: 9,
  );
  await _save(
    'booklet-sleep-en',
    adhkar(
      repository.loadDuas(sleep.chapterId),
      sleep.title,
      booklet: true,
      l10n: en,
    ),
    .night,
    language: 'en',
    most: 40,
  );
  // The longest titles, on a cover and above a card.
  final titled = [...chapters]
    ..sort((a, b) => b.title.length.compareTo(a.title.length));
  final waking = chapters.firstWhere(
    (chapter) => chapter.title.contains(HisnFeaturedTitles.waking),
  );
  for (final (name, chapter) in [
    ('waking', waking),
    ('longest', titled.first),
    ('long', titled[9]),
  ]) {
    final duas = repository.loadDuas(chapter.chapterId);
    await _save(
      'title-$name-booklet',
      adhkar(duas, chapter.title, booklet: true),
      .dawn,
    );
    await _save('title-$name-card', adhkar([duas.first], chapter.title), .day);
  }
  await _save(
    'booklet-small',
    adhkar(items, morning.title, booklet: true),
    .paper,
    most: 40,
    textScale: 0.8,
  );
  await _save(
    'booklet-bigger',
    adhkar(items, morning.title, booklet: true),
    .day,
    most: 60,
    textScale: 1.3,
  );
  await _save(
    'booklet',
    adhkar(items, morning.title, booklet: true),
    .dawn,
    most: 20,
  );
  await _save(
    'booklet-large',
    adhkar(items, morning.title, booklet: true),
    .dawn,
    most: 60,
    textScale: 1.6,
  );
  await _save(
    'booklet-paper',
    adhkar(items, morning.title, booklet: true),
    .paper,
    most: 4,
  );

  Future<void> calendar(
    String name,
    String language,
    PrayerCalendarPaging paging,
    int year,
    int number, {
    AppPalette palette = AppPalette.manuscript,
    Coordinates? at,
    String zone = 'Asia/Riyadh',
    String? place,
    String notes = '',
  }) async {
    if (!_wanted(name)) return;
    final month = PrayerCalendarMonth(
      paging: paging,
      year: year,
      month: number,
    );
    final watch = Stopwatch()..start();
    final page = PrayerCalendarPrintPage(
      month: month,
      place: place ?? (language == 'ar' ? 'الرياض' : 'Riyadh'),
      notes: notes,
      days: computePrayerCalendarMonth(
        inputs: PrayerTimeInputs(
          method: PrayerSettings.defaultSettings().method,
          coordinates: at ?? Coordinates(24.7136, 46.6753),
          location: getLocation(zone),
        ),
        month: month,
      ),
      labels: PrayerCalendarLabels(lookupAppLocalizations(Locale(language))),
      timeFormat: DateFormat.jm(language),
      theme: _theme(palette),
    );
    final png = File('$_out/$name.png');
    await png.writeAsBytes(await page.png());
    await ImagePdfExport().run(
      count: 1,
      draw: (_) => page.image(),
      destination: '$_out/$name.pdf',
      pageSize: PrayerCalendarPrintPage.pageSize,
      onProgress: (_) {},
    );
    debugPrint(
      'CARD $name ${watch.elapsedMilliseconds}ms ${png.lengthSync() ~/ 1024}KB',
    );
  }

  for (final palette in AppPalette.values) {
    for (final look in ShareCardLook.values) {
      for (final dark in [false, true]) {
        await _save(
          'palette-${palette.name}-${look.name}-${dark ? 'dark' : 'light'}',
          await ayat(108, 1, 3),
          look,
          palette: palette,
          dark: dark,
        );
      }
    }
  }

  await calendar(
    'calendar-hard',
    'en',
    .gregorian,
    2026,
    6,
    palette: .neutral,
    at: Coordinates(69.6492, 18.9553),
    zone: 'Europe/Berlin',
    place: 'Tromsø, Troms og Finnmark, Norway · Muslim World League',
    notes:
        '${PrayerCalendarLabels(en).hijriAdjustment(-2)} '
        '${en.prayerCalendarEstimatedHint}',
  );
  for (final palette in AppPalette.values) {
    await calendar(
      'calendar-palette-${palette.name}',
      'ar',
      .gregorian,
      2027,
      3,
      palette: palette,
      place: 'مكة المكرمة، منطقة مكة المكرمة · أم القرى',
    );
  }
  await calendar('calendar-dec-ar', 'ar', .gregorian, 2026, 12);
  await calendar('calendar-feb-en', 'en', .gregorian, 2026, 2, palette: .sage);
  await calendar('calendar-hijri', 'ar', .hijri, 1448, 9);
}
