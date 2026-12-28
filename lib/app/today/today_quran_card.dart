import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/today_card.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_labels.dart';
import 'package:tawaq/theme/tawaq_icons.dart';
import 'package:tawaq/theme/theme.dart';

/// The page reading goes on from: the last one opened, unless today's khatmah
/// portion is due and that page lies outside it.
int todayQuranPage({required int lastPage, KhatmahPages? portion}) =>
    portion == null || (lastPage >= portion.from && lastPage <= portion.to)
    ? lastPage
    : portion.from;

/// Goes on reading the Quran, with today's khatmah portion when there is one.
class TodayQuranCard extends HookConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final lastPage = ref.watch(
      quranScreenSettingsProvider.select((s) => s.value?.lastPageNumber),
    );
    final plan = ref.watch(
      khatmahStoreProvider.select((shelf) => shelf.value?.active),
    );
    final portion = ref.watch(khatmahStatusProvider)?.portion;
    final controller = ref.watch(quranMushafControllerProvider);
    final page = lastPage == null
        ? null
        : todayQuranPage(lastPage: lastPage, portion: portion);
    final info = useFuture(
      useMemoized(() => page == null ? null : controller.getPageInfo(page), [
        controller,
        page,
      ]),
    ).data;

    void open() => QuranRoute(page: page).go(context);

    return TodayCard(
      icon: TawaqIcons.quran,
      title: l10n.quran,
      onPress: open,
      child: page == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48,
                  child: info == null
                      ? null
                      : Row(
                          spacing: AppSpacing.md,
                          children: [
                            SurahNameWidget.fromSurahNumber(
                              info.surahNumbers.last,
                              fontSize: 34,
                              // The glyphs reach past the font's own line.
                              textStyle: TextStyle(
                                color: colors.foreground,
                                height: 1.4,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final line in [
                                    l10n.pageLabel(page),
                                    l10n.juzLabel(info.juzNumber),
                                  ])
                                    Text(
                                      line,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.body.sm.copyWith(
                                        height: 1.35,
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
                const Spacer(),
                if (plan != null) ...[
                  Text(
                    portion == null
                        ? l10n.khatmahTodayDone
                        : '${l10n.khatmahToday}: ${khatmahPagesLabel(l10n, portion)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.xs.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FDeterminateProgress(
                    value: plan.pagesRead / plan.totalPages,
                    semanticsLabel: l10n.khatmahProgress(
                      plan.pagesRead,
                      plan.totalPages,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                FButton(
                  key: const ValueKey('today-quran-continue'),
                  onPress: open,
                  child: Text(
                    page == 1
                        ? l10n.fortressStartReading
                        : l10n.tafsirContinueReading,
                  ),
                ),
              ],
            ),
    );
  }
}
