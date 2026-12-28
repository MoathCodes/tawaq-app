import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:desktop_tray/desktop_tray.dart';
import 'package:flutter_riverpod/experimental/persist.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show GlobalMaterialLocalizations, Locale;
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/app/desktop/alerts/muted_prayers_provider.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/tray_actions.dart';
import 'package:tawaq/app/desktop/tray_menu.dart';
import 'package:tawaq/core/desktop/window_state_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/about/data/new_version_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/onboarding/presentation/providers/onboarding_state_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

class _Mushaf extends Mock implements MushafReaderController;

class _Page extends QuranScreenSettingsNotifier {
  new(this.page);
  final int page;

  @override
  Future<QuranScreenState> build() async =>
      QuranScreenState.initial().copyWith(lastPageNumber: page);
}

class _Language extends LocaleNotifier {
  new(this.language);
  final String language;

  @override
  Future<String> build() async => language;
}

class _Alerts extends AdhanSettingsNotifier {
  new(this.settings);
  final AdhanSettings settings;

  @override
  Future<AdhanSettings> build() async => settings;
}

class _Window extends NativeWindowState {
  @override
  Future<NativeWindowSnapshot> build() async =>
      const NativeWindowSnapshot(visible: false, maximized: false);
}

class _Completions extends PrayerCompletionStore {
  new(this.logged);
  final Map<int, List<PrayerCompletion>> logged;

  @override
  Future<Map<int, List<PrayerCompletion>>> build() async => logged;
}

class _Recitation extends Fake implements RecitationViewState {
  new({required this.isPlaying});

  @override
  final bool isPlaying;
  @override
  bool get canPlay => true;
  @override
  bool get isEnded => false;
  @override
  final RecitationSessionState session = const RecitationState(surah: 18);
}

/// Writes down what each row asks for.
class _Actions extends Fake implements TrayActions {
  final done = <Object>[];

  @override
  void open(String location) => done.add(location);
  @override
  void readQuran(int page) => done.add(('quran', page));
  @override
  void readAdhkar(FortressCategory chapter) =>
      done.add(('adhkar', chapter.chapterId));
  @override
  void log(PrayerOnDay prayer, CompletionStatus status) =>
      done.add((prayer, status));
  @override
  void toggleMuted(PrayerOnDay prayer) => done.add(('mute', prayer));
  @override
  void toggleRecitation() => done.add('recitation');
  @override
  void stopAlert() => done.add('stop');
  @override
  void toggleWindow() => done.add('window');
  @override
  void quit() => done.add('quit');
}

const _morning = FortressCategory(
  chapterId: 27,
  title: 'أذكار الصباح',
  recurrence: null,
  supplicationCount: 24,
);

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    // The date symbols the app runs with.
    await GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
    useArabicDigitsInTranslations();
  });

  late _Actions actions;

  /// Builds the tray as it is at [now], at the Riyadh settings by default.
  Future<ProviderContainer> trayAt(
    TZDateTime now, {
    String language = 'en',
    Coordinates? place,
    AdhanSettings? alerts,
    Map<int, List<PrayerCompletion>> logged = const {},
    int page = 293,
    bool playing = false,
    bool settingUp = false,
    PrayerSetupStep? missing,
    NewVersion? newVersion,
  }) async {
    actions = _Actions();
    final mushaf = _Mushaf();
    when(() => mushaf.getSurahSync(18)).thenReturn(
      Surah(
        number: 18,
        glyph: '',
        hasBasmalah: true,
        nameArabic: 'سورة الكهف',
        nameEnglish: 'Al-Kahf',
      ),
    );
    final settings = PrayerSettings.defaultSettings().copyWith(
      coordinates: place ?? Coordinates(24.7136, 46.6753),
      location: now.location,
    );
    final container = ProviderContainer(
      overrides: [
        appClockProvider.overrideWith((ref) => Stream.value(now)),
        settingsStorageProvider.overrideWith((ref) async => Storage.inMemory()),
        effectivePrayerSettingsProvider.overrideWithValue(
          missing == null ? settings : null,
        ),
        prayerSetupNeededProvider.overrideWithValue(missing),
        onboardingNeededProvider.overrideWithValue(settingUp),
        localeProvider.overrideWith(() => _Language(language)),
        adhanSettingsProvider.overrideWith(
          () => _Alerts(alerts ?? AdhanSettings.defaults()),
        ),
        prayerCompletionStoreProvider.overrideWith(() => _Completions(logged)),
        nativeWindowStateProvider.overrideWith(_Window.new),
        newVersionProvider.overrideWith((ref) async => newVersion),
        quranScreenSettingsProvider.overrideWith(() => _Page(page)),
        khatmahStatusProvider.overrideWithValue(null),
        quranMushafControllerProvider.overrideWithValue(mushaf),
        fortressRecommendedCategoriesProvider.overrideWithValue([_morning]),
        recitationViewProvider.overrideWithValue(
          _Recitation(isPlaying: playing),
        ),
        trayActionsProvider.overrideWithValue(actions),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(trayMenuProvider, (_, _) {})
      ..listen(trayStatusProvider, (_, _) {})
      ..listen(trayTimesProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return container;
  }

  TZDateTime riyadh(int day, int hour, [int minute = 0]) =>
      TZDateTime(getLocation('Asia/Riyadh'), 2026, 6, day, hour, minute);

  Iterable<String?> keys(TrayMenu menu) => menu.items.map((item) => item.key);
  List<String> labels(TrayMenuItem? item) => [
    for (final child in item!.children!)
      if (child.label.isNotEmpty) child.label,
  ];

  test('the menu holds what is next, what is due, and what to go on with', () async {
    final tray = await trayAt(riyadh(10, 13));
    final menu = tray.read(trayMenuProvider);
    expect(keys(menu), [
      'status',
      'log',
      'line-1',
      'quran',
      'adhkar',
      'recitation',
      'line-2',
      'window',
      'quit',
    ]);
    expect(menu.rtl, isFalse);
    expect(
      menu.findByKey('status')!.label,
      matches(RegExp(r'^Asr · 3:1\d\sPM · in 2h 1\dm$')),
    );
    expect(menu.findByKey('log')!.label, 'Log Dhuhr');
    expect(labels(menu.findByKey('log')), ['Jamaah', 'On time', 'Late']);
    expect(menu.findByKey('quran')!.label, 'Continue reading · Page 293');
    expect(menu.findByKey('recitation')!.label, 'Play Al-Kahf');
    expect(menu.findByKey('window')!.label, 'Show Tawaq');

    final times = menu.findByKey('status')!.children!;
    expect(
      {for (final row in times.take(5)) row.key: row.disabled},
      {
        'time-fajr': true,
        'time-dhuhr': true,
        'time-asr': false,
        'time-maghrib': false,
        'time-isha': false,
      },
    );
  });

  test('every row does its own thing', () async {
    final tray = await trayAt(riyadh(10, 13));
    final menu = tray.read(trayMenuProvider);
    void press(String key) => menu.findByKey(key)!.onSelected!();
    press('time-maghrib');
    press('mute-asr-20260610');
    press('log-jamaah-dhuhr-20260610');
    press('quran');
    press('adhkar');
    press('recitation');
    press('window');
    press('quit');
    expect(actions.done, [
      '/prayer',
      ('mute', (prayer: Prayer.asr, dayKey: 20260610)),
      ((prayer: Prayer.dhuhr, dayKey: 20260610), CompletionStatus.jamaah),
      ('quran', 293),
      ('adhkar', 27),
      'recitation',
      'window',
      'quit',
    ]);
  });

  test('a press on a menu left open never reaches the next prayer', () async {
    final before = (await trayAt(riyadh(10, 13))).read(trayMenuProvider);
    final after = (await trayAt(riyadh(10, 16))).read(trayMenuProvider);
    final old = [
      ...before.findByKey('log')!.children!,
      before.findByKey('mute-asr-20260610')!,
    ];
    expect(after.findByKey('log')!.label, 'Log Asr');
    for (final row in old) {
      expect(after.findByKey(row.key!), isNull);
    }
  });

  test('Arabic reads from right to left with one set of digits', () async {
    final tray = await trayAt(
      riyadh(10, 13),
      language: 'ar',
      playing: true,
    );
    final menu = tray.read(trayMenuProvider);
    expect(menu.rtl, isTrue);
    expect(menu.findByKey('log')!.label, 'تسجيل صلاة الظهر');
    expect(menu.findByKey('mute-asr-20260610')!.label, 'كتم تنبيهات العصر');
    expect(menu.findByKey('quran')!.label, 'متابعة القراءة · صفحة ٢٩٣');
    expect(menu.findByKey('recitation')!.label, 'إيقاف سورة الكهف مؤقتًا');
    final latin = RegExp('[A-Za-z0-9]');
    for (final item in menu.items) {
      expect(item.label, isNot(contains(latin)));
      for (final child in item.children ?? const <TrayMenuItem>[]) {
        expect(child.label, isNot(contains(latin)));
      }
    }
    expect(tray.read(trayStatusProvider), isNot(contains(latin)));
  });

  test('after isha and after midnight the next prayer is fajr', () async {
    for (final now in [riyadh(10, 23), riyadh(11, 0), riyadh(11, 1)]) {
      final menu = (await trayAt(now)).read(trayMenuProvider);
      expect(menu.findByKey('status')!.label, startsWith('Fajr · 3:3'));
      expect(menu.findByKey('log')!.label, 'Log Isha');
      menu.findByKey('log-late-isha-20260610')!.onSelected!();
      menu.findByKey('mute-fajr-20260611')!.onSelected!();
      expect(actions.done, [
        ((prayer: Prayer.isha, dayKey: 20260610), CompletionStatus.late),
        ('mute', (prayer: Prayer.fajr, dayKey: 20260611)),
      ]);
    }
  });

  test('on Friday dhuhr is Jumuah everywhere', () async {
    final before = await trayAt(riyadh(12, 9));
    final menu = before.read(trayMenuProvider);
    expect(menu.findByKey('status')!.label, startsWith('Jumuah'));
    expect(menu.findByKey('time-dhuhr')!.label, startsWith('Jumuah'));
    expect(menu.findByKey('mute-dhuhr-20260612')!.label, 'Mute Jumuah alerts');
    final after = await trayAt(riyadh(12, 13));
    expect(after.read(trayMenuProvider).findByKey('log')!.label, 'Log Jumuah');
  });

  test('a logged prayer needs no row', () async {
    final tray = await trayAt(
      riyadh(10, 13),
      logged: {
        20260610: [
          PrayerCompletion(
            id: 1,
            prayer: Prayer.dhuhr,
            completionTime: DateTime.utc(2026, 6, 9, 21),
            status: CompletionStatus.onTime,
            dayKey: 20260610,
          ),
        ],
      },
    );
    expect(tray.read(trayMenuProvider).findByKey('log'), isNull);
  });

  test('mute is offered only for an adhan that would sound', () async {
    Future<TrayMenuItem?> mute(AdhanSettings alerts) async => (await trayAt(
      riyadh(10, 13),
      alerts: alerts,
    )).read(trayMenuProvider).findByKey('mute-asr-20260610');
    final usual = AdhanSettings.defaults();
    expect((await mute(usual))!.checked, isFalse);
    expect(await mute(usual.copyWith(muteAll: true)), isNull);
    expect(
      await mute(
        adhanSettingsWithMode(
          usual,
          PrayerAlertKind.adhan,
          Prayer.asr,
          ScheduleAlertMode.notifyOnly,
        ),
      ),
      isNull,
    );

    final tray = await trayAt(riyadh(10, 13));
    const asr = (prayer: Prayer.asr, dayKey: 20260610);
    tray.read(mutedPrayersProvider.notifier).toggle(asr);
    expect(
      tray.read(trayMenuProvider).findByKey('mute-asr-20260610')!.checked,
      isTrue,
    );
    tray.read(mutedPrayersProvider.notifier).toggle(asr);
    expect(
      tray.read(trayMenuProvider).findByKey('mute-asr-20260610')!.checked,
      isFalse,
    );
  });

  test('during an alert only the alert and the app are left', () async {
    final tray = await trayAt(riyadh(10, 13));
    void start(PrayerAlertKind kind, {required bool sound}) => tray
        .read(prayerAlertSessionStateProvider.notifier)
        .start(
          PrayerAlertEvent(
            kind: kind,
            prayer: Prayer.asr,
            scheduledTime: riyadh(10, 15, 15),
            playSound: sound,
            showInApp: true,
            showOsNotification: true,
            volume: 50,
          ),
        );

    start(PrayerAlertKind.adhan, sound: true);
    var menu = tray.read(trayMenuProvider);
    expect(keys(menu), ['status', 'stop', 'line-1', 'window', 'quit']);
    expect(menu.findByKey('status')!.label, 'Adhan — Asr');
    expect(menu.findByKey('stop')!.label, 'Stop adhan');
    expect(tray.read(trayStatusProvider), 'Adhan — Asr');
    menu.findByKey('stop')!.onSelected!();
    expect(actions.done, ['stop']);

    start(PrayerAlertKind.iqamah, sound: true);
    menu = tray.read(trayMenuProvider);
    expect(menu.findByKey('status')!.label, 'Iqamah — Asr');
    expect(menu.findByKey('stop')!.label, 'Stop');

    start(PrayerAlertKind.adhan, sound: false);
    menu = tray.read(trayMenuProvider);
    expect(menu.findByKey('stop')!.label, 'Dismiss');
  });

  test('without a location the first row leads to it', () async {
    final tray = await trayAt(
      riyadh(10, 13),
      missing: PrayerSetupStep.location,
    );
    final menu = tray.read(trayMenuProvider);
    expect(keys(menu).take(3), ['setup', 'line-1', 'quran']);
    expect(menu.findByKey('setup')!.label, 'Set your location');
    menu.findByKey('setup')!.onSelected!();
    expect(actions.done, ['/settings?tab=location']);
    expect(tray.read(trayStatusProvider), isNull);
    expect(tray.read(trayTimesProvider), isEmpty);
  });

  test('during first-run setup only the app itself is left', () async {
    final tray = await trayAt(
      riyadh(10, 13),
      settingUp: true,
      missing: PrayerSetupStep.location,
    );
    expect(keys(tray.read(trayMenuProvider)), ['window', 'quit']);
  });

  test('a polar day without times shows none', () async {
    final tray = await trayAt(
      TZDateTime(getLocation('Europe/Oslo'), 2026, 5, 18, 12),
      place: Coordinates(69.65, 18.96),
    );
    expect(tray.read(prayerTimesGapProvider), isNotNull);
    expect(keys(tray.read(trayMenuProvider)).first, 'quran');
    expect(tray.read(trayStatusProvider), isNull);
  });

  test('page one starts reading, and a newer version is offered', () async {
    final tray = await trayAt(
      riyadh(10, 13),
      page: 1,
      newVersion: (name: '1.2.0', page: Uri.https('example.com')),
    );
    final menu = tray.read(trayMenuProvider);
    expect(menu.findByKey('quran')!.label, 'Start reading · Page 1');
    expect(menu.findByKey('new-version')!.label, 'Get Tawaq 1.2.0');
    expect(keys(menu).last, 'quit');
  });

  test('the tooltip lists the day with the next prayer in bold', () async {
    final tray = await trayAt(riyadh(10, 13));
    final times = tray.read(trayTimesProvider);
    expect(times.split(' · '), hasLength(5));
    expect(RegExp(r'<b>Asr 3:1\d\sPM</b>').hasMatch(times), isTrue);
    expect('<b>'.allMatches(times), hasLength(1));
  });
}
