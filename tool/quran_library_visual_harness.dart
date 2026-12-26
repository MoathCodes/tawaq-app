/// Captures bookmarks, khatmah and backup in the real app with sample data.
///
/// Run it in a compositor of its own, and with its own data folder:
///
///   XDG_DATA_HOME=$(mktemp -d) REVIEW_DIR=/tmp/library-review \
///     WLR_BACKENDS=headless sway -c <config that execs the built app>
///
/// Build it with:
///
///   fvm flutter build linux --debug -t tool/quran_library_visual_harness.dart
///
/// `LOOKS=ar-dark-1600,ar-light-900` captures only those.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/app_composition.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/feature/backup/presentation/backup_provider.dart';
import 'package:tawaq/feature/onboarding/presentation/providers/onboarding_state_provider.dart';
import 'package:tawaq/feature/quran/data/sources/khatmahs.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_bookmarks_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';
import 'package:tawaq/feature/settings/data/models/app_text_scale.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/main.dart';
import 'package:timezone/data/latest.dart' as tz;

final _output = Directory(Platform.environment['REVIEW_DIR']!);

/// Answers the file windows, which a script cannot operate.
class _FixedPicker implements BackupFilePicker {
  String path = '${_output.path}/sample.tawaq-backup';

  @override
  Future<String?> chooseSavePath({
    required String suggestedName,
    required String typeLabel,
  }) async => path;

  @override
  Future<String?> chooseFile({required String typeLabel}) async => path;
}

typedef _Look = ({
  String name,
  Size size,
  String locale,
  ThemeMode mode,
  AppTextScale scale,
});

const _looks = <_Look>[
  (
    name: 'en-light-1600',
    size: Size(1600, 1000),
    locale: 'en',
    mode: ThemeMode.light,
    scale: AppTextScale.normal,
  ),
  (
    name: 'ar-dark-1600',
    size: Size(1600, 1000),
    locale: 'ar',
    mode: ThemeMode.dark,
    scale: AppTextScale.normal,
  ),
  (
    name: 'ar-light-900',
    size: Size(900, 700),
    locale: 'ar',
    mode: ThemeMode.light,
    scale: AppTextScale.normal,
  ),
  (
    name: 'en-dark-900-large',
    size: Size(900, 700),
    locale: 'en',
    mode: ThemeMode.dark,
    scale: AppTextScale.extraLarge,
  ),
];

Future<void> main() async {
  try {
    await _run();
    exit(0);
  } on Object catch (error, stack) {
    stderr.writeln('HARNESS FAILED $error\n$stack');
    exit(1);
  }
}

Future<void> _run() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await _output.create(recursive: true);
  final picker = _FixedPicker();
  runApp(
    ProviderScope(
      overrides: [
        ...appComposition,
        backupFilePickerProvider.overrideWithValue(picker),
      ],
      child: const AppBootstrap(),
    ),
  );
  final app = LiveWidgetController(WidgetsBinding.instance);
  Future<void> wait([int milliseconds = 700]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));
  Future<void> until(bool Function() ready, String what) async {
    for (var i = 0; i < 300 && !ready(); i++) {
      await wait(100);
    }
    if (!ready()) throw StateError('Never saw $what');
  }

  final errors = <String>[];
  var current = 'start';
  // Printing the whole details would lay the tree out again, mid-layout.
  FlutterError.onError = (details) =>
      errors.add('$current: ${details.exceptionAsString()}');

  await wait();
  final container = ProviderScope.containerOf(
    app.element(find.byType(AppBootstrap)),
  );
  await container.read(onboardingStateProvider.future);
  await container.read(onboardingStateProvider.notifier).finish();
  // Providers nobody listens to are paused, and the clock would never tick.
  container.listen(calendarTodayProvider, (_, _) {});
  await until(() => container.read(calendarTodayProvider) != null, 'a date');
  final router = container.read(appRouterProvider);
  final reader = container.read(quranMushafControllerProvider);

  final only = Platform.environment['LOOKS']?.split(',');
  for (final look in _looks) {
    if (only != null && !only.contains(look.name)) continue;
    final l10n = lookupAppLocalizations(Locale(look.locale));
    await Process.run('swaymsg', [
      'output HEADLESS-1 resolution '
          '${look.size.width.toInt()}x${look.size.height.toInt()}',
    ]);
    container.read(localeProvider.notifier).setLocale(Locale(look.locale));
    container.read(themeProvider.notifier)
      ..setThemeMode(look.mode)
      ..setAppTextScale(look.scale);
    await until(
      () => WidgetsBinding.instance.renderViews.first.size == look.size,
      'a window of ${look.size}',
    );
    await wait(1200);

    Future<void> shoot(String name) async {
      current = '${look.name}-$name';
      await wait();
      final view = WidgetsBinding.instance.renderViews.first;
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        Offset.zero & view.size,
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('${_output.path}/${look.name}-$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
      stdout.writeln('Captured ${look.name}-$name');
      await File('${_output.path}/errors.txt')
          .writeAsString(errors.join('\n\n'));
    }

    Future<void> press(Finder finder) async {
      await until(() => finder.evaluate().isNotEmpty, '$finder');
      await app.ensureVisible(finder.first);
      await wait(200);
      await app.tap(finder.first);
      await wait();
    }

    Finder icon(String name) => find.byWidgetPredicate(
      (widget) => widget is FButton && widget.semanticsLabel == name,
    );
    Future<void> close() async {
      await app.tap(icon(l10n.close).last);
      await wait();
    }

    final bookmarks = container.read(quranBookmarksStoreProvider.notifier);
    final saved = await container.read(quranBookmarksStoreProvider.future);
    for (final bookmark in saved.values) {
      await bookmarks.remove(bookmark);
    }
    Future<void> usePlan(List<Khatmah> plans) async {
      final source = container.read(khatmahsSourceProvider);
      for (final id in (await source.getAll()).keys) {
        await source.delete(id);
      }
      for (final plan in plans) {
        await source.put(plan);
      }
      container.invalidate(khatmahStoreProvider);
      await container.read(khatmahStoreProvider.future);
    }

    await usePlan([]);
    await container.read(quranNotesStoreProvider.future);
    await container
        .read(quranNotesStoreProvider.notifier)
        .save(262, look.locale == 'ar' ? 'ملاحظة' : 'A note');
    container.read(quranSelectedAyahIdProvider.notifier).select(null);
    router.go('/quran');
    await wait(2500);
    reader.jumpToPage(42);
    await wait(1200);

    await press(icon(l10n.quranBookmarkLibraryTitle));
    await shoot('bookmarks-empty');
    await press(find.text(l10n.khatmahTab));
    await shoot('khatmah-setup');
    await close();

    // Page 42 holds ayah 255 of Al-Baqarah.
    void select(int? ayahId) {
      container.read(quranSelectedAyahIdProvider.notifier).select(ayahId);
      reader.selectAyah(ayahId);
    }

    select(262);
    await wait();
    await press(find.byIcon(FLucideIcons.ellipsis));
    await press(find.byType(AyahBookmarkButton));
    await shoot('reader-ayah-bookmarked');
    await press(find.text(l10n.quranBookmarkEdit));
    await shoot('bookmark-editor');
    await close();
    await wait(5000);

    final now = DateTime.now();
    for (final (index, (kind, target, color, label))
        in <(QuranBookmarkKind, int, QuranBookmarkColor, String?)>[
          (QuranBookmarkKind.ayah, 262, QuranBookmarkColor.accent, null),
          (
            QuranBookmarkKind.page,
            293,
            QuranBookmarkColor.blue,
            look.locale == 'ar' ? 'ورد الجمعة' : 'Friday reading',
          ),
          (
            QuranBookmarkKind.ayah,
            2150,
            QuranBookmarkColor.green,
            look.locale == 'ar' ? 'موضع حفظي' : 'My memorization',
          ),
          (QuranBookmarkKind.ayah, 4914, QuranBookmarkColor.rose, null),
        ].indexed) {
      await bookmarks.save(
        QuranBookmark(
          kind: kind,
          target: target,
          createdAt: now.subtract(Duration(hours: index)),
          color: color,
          label: label,
        ),
      );
    }
    select(null);
    await press(icon(l10n.quranBookmarkLibraryTitle));
    await shoot('bookmarks');
    await press(icon(l10n.quranBookmarkRemove));
    await shoot('bookmark-removed');
    await press(find.text(l10n.quranBookmarkUndo));

    final today = container.read(calendarTodayProvider)!;
    String day(int offset) => khatmahDayToWire(addKhatmahDays(today, offset));
    Khatmah plan({
      required int startedDaysAgo,
      required List<(int, int)> marks,
      KhatmahCatchUp catchUp = KhatmahCatchUp.keepFinishDate,
      String id = 'sample',
      int? finishedDaysAgo,
    }) => Khatmah(
      id: id,
      startPage: 1,
      startDay: day(-startedDaysAgo),
      dayEnds: khatmahEndsForDays(startPage: 1, days: 30),
      catchUp: catchUp,
      marks: [
        for (final (daysAgo, page) in marks)
          KhatmahMark(day: day(-daysAgo), throughPage: page),
      ],
      completedDay: finishedDaysAgo == null ? null : day(-finishedDaysAgo),
    );
    final finished = [
      plan(
        id: 'first',
        startedDaysAgo: 120,
        marks: [(95, 604)],
        finishedDaysAgo: 95,
      ),
      plan(
        id: 'second',
        startedDaysAgo: 80,
        marks: [(50, 604)],
        finishedDaysAgo: 50,
      ),
    ];
    await usePlan([
      plan(startedDaysAgo: 2, marks: [(2, 21), (1, 42)]),
      ...finished,
    ]);
    Future<void> reopenKhatmah() async {
      await close();
      await press(icon(l10n.quranBookmarkLibraryTitle));
      await press(find.text(l10n.khatmahTab));
    }

    await reopenKhatmah();
    await shoot('khatmah-on-track');
    await press(find.text(l10n.khatmahMarkToday));
    await reopenKhatmah();
    await shoot('khatmah-today-done');
    await usePlan([
      plan(startedDaysAgo: 9, marks: [(9, 21), (7, 60)]),
      ...finished,
    ]);
    await reopenKhatmah();
    await shoot('khatmah-behind');
    await press(find.text(l10n.khatmahRestart));
    await shoot('khatmah-restart-confirm');
    await close();
    await usePlan([
      plan(startedDaysAgo: 29, marks: [(0, 604)]),
      ...finished,
    ]);
    await reopenKhatmah();
    await shoot('khatmah-all-read');
    await close();

    router.go('/settings?tab=backup');
    await wait(1500);
    await shoot('backup');
    picker.path = '${_output.path}/sample-${look.name}.tawaq-backup';
    await press(find.text(l10n.backupCreate));
    await shoot('backup-saved');
    await wait(5000);
    await press(find.text(l10n.backupRestore));
    await shoot('backup-review-merge');
    await press(find.text(l10n.backupReplace));
    await shoot('backup-review-replace');
    await press(find.text(l10n.backupApplyReplace));
    await wait(1500);
    await shoot('backup-restored');
    await wait(5000);
    picker.path = '${_output.path}/not-a-backup.txt';
    await File(picker.path).writeAsString('hello');
    await press(find.text(l10n.backupRestore));
    await shoot('backup-refused');
  }
  // The real file windows open too. Whoever runs this answers them.
  if (Platform.environment['REAL_FILE_WINDOWS'] == '1') {
    stdout.writeln('Save window open');
    final saved = await const BackupFilePicker().chooseSavePath(
      suggestedName: 'tawaq-review.tawaq-backup',
      typeLabel: 'Tawaq backup',
    );
    stdout.writeln('Save window gave $saved');
  }
  stdout.writeln('Done with ${errors.length} layout errors');
}
