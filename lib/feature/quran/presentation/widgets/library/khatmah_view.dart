import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/alert_text.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_labels.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_setup.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/theme.dart';

/// The active khatmah or the form for a new one, then the finished ones.
class KhatmahView extends HookConsumerWidget {
  /// Creates a [KhatmahView].
  const new({required this.onOpened, super.key});

  /// Called after a page opens in the reader.
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scroll = useScrollController();
    final shelf = ref.watch(khatmahStoreProvider);
    if (shelf.hasError && !shelf.hasValue) {
      return Center(
        child: ErrorStatePanel(
          message: context.l10n.khatmahLoadFailed,
          retryLabel: context.l10n.retryAction,
          onRetry: () => ref.invalidate(khatmahStoreProvider),
        ),
      );
    }
    final value = shelf.value;
    final status = ref.watch(khatmahStatusProvider);
    final active = value?.active;
    if (value == null || (active != null && status == null)) {
      return const Center(child: FCircularProgress());
    }
    return SingleChildScrollView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(
        TawaqDialogShell.gutter,
        0,
        TawaqDialogShell.gutter,
        TawaqDialogShell.gutter,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xl,
        children: [
          if (active == null)
            const KhatmahSetup()
          else
            _ActiveKhatmah(plan: active, status: status!, onOpened: onOpened),
          if (value.completed.isNotEmpty)
            _CompletedKhatmahs(khatmahs: value.completed),
        ],
      ),
    );
  }
}

/// Runs a khatmah change and reports a failed write.
Future<bool> _change(BuildContext context, Future<void> Function() run) async {
  try {
    await run();
    return true;
  } on Object {
    if (context.mounted) showKhatmahSaveFailedToast(context);
    return false;
  }
}

class _ActiveKhatmah extends ConsumerWidget {
  const new({required this.plan, required this.status, required this.onOpened});

  final Khatmah plan;
  final KhatmahStatus status;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;
    final store = ref.read(khatmahStoreProvider.notifier);
    final muted = typography.body.sm.copyWith(color: colors.mutedForeground);
    final percent = (plan.pagesRead * 100) ~/ plan.totalPages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        StaticCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          backgroundColor: colors.background,
          child: plan.allRead
              ? _FinishCard(plan: plan)
              : _PortionCard(plan: plan, status: status, onOpened: onOpened),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.khatmahProgress(plan.pagesRead, plan.totalPages),
                    style: typography.body.sm,
                  ),
                ),
                Text(localizedDigits(l10n, '$percent%'), style: muted),
              ],
            ),
            FDeterminateProgress(
              value: plan.pagesRead / plan.totalPages,
              semanticsLabel: l10n.khatmahProgress(
                plan.pagesRead,
                plan.totalPages,
              ),
            ),
            if (plan.marks.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FButton(
                  variant: .ghost,
                  mainAxisSize: MainAxisSize.min,
                  prefix: const Icon(FLucideIcons.undo2, size: 16),
                  onPress: () =>
                      unawaited(_change(context, store.undoLastMark)),
                  child: Text(l10n.khatmahUndoMark),
                ),
              ),
          ],
        ),
        if (!plan.allRead) ...[
          Wrap(
            spacing: AppSpacing.xxl,
            runSpacing: AppSpacing.md,
            children: [
              _Fact(
                label: l10n.khatmahStatus,
                value: switch (status.standing) {
                  KhatmahStanding.onTrack => l10n.khatmahOnTrack,
                  KhatmahStanding.behind => l10n.khatmahBehind(status.pagesOff),
                  KhatmahStanding.ahead => l10n.khatmahAhead(status.pagesOff),
                },
              ),
              _Fact(
                label: l10n.khatmahTimeLeft,
                value: l10n.khatmahDaysLeft(status.daysLeft),
              ),
              _Fact(
                label: l10n.khatmahFinishDate,
                value: khatmahDateLabel(l10n, status.finishDay),
              ),
            ],
          ),
          if (status.finishDatePassed)
            FAlert(
              icon: const Icon(FLucideIcons.info),
              title: AlertText(l10n.khatmahDatePassed),
            )
          else
            _MissedDays(plan: plan),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.rotateCcw, size: 16),
              onPress: () => unawaited(_restart(context, ref)),
              child: Text(l10n.khatmahRestart),
            ),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.trash2, size: 16),
              onPress: () => unawaited(_delete(context, ref)),
              child: Text(l10n.khatmahDelete),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _restart(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final store = ref.read(khatmahStoreProvider.notifier);
    final confirmed = await confirmKhatmahChange(
      context,
      title: l10n.khatmahRestartTitle,
      body: l10n.khatmahRestartBody(plan.startPage),
      action: l10n.khatmahRestart,
    );
    if (!confirmed || !context.mounted) return;
    if (await _change(context, store.restart) && context.mounted) {
      _showUndoToast(context, l10n.khatmahRestarted, plan);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final store = ref.read(khatmahStoreProvider.notifier);
    // This view gives way to the setup form, so the toast needs another host.
    final host = Navigator.of(context).context;
    final confirmed = await confirmKhatmahChange(
      context,
      title: l10n.khatmahDeleteTitle,
      body: l10n.khatmahDeleteBody,
      action: l10n.khatmahDelete,
    );
    if (!confirmed || !context.mounted) return;
    if (await _change(context, () => store.remove(plan)) && host.mounted) {
      _showUndoToast(host, l10n.khatmahDeleted, plan);
    }
  }
}

/// Offers to put [before] back as it was.
void _showUndoToast(BuildContext context, String title, Khatmah before) {
  final store = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(khatmahStoreProvider.notifier);
  showFToast(
    context: context,
    title: Text(title),
    suffixBuilder: (toastContext, entry) => FButton(
      variant: .outline,
      onPress: () async {
        entry.dismiss();
        try {
          await store.putBack(before);
        } on Object {
          if (context.mounted) showKhatmahSaveFailedToast(context);
        }
      },
      child: Text(context.l10n.quranBookmarkUndo),
    ),
  );
}

class _PortionCard extends ConsumerWidget {
  const new({required this.plan, required this.status, required this.onOpened});

  final Khatmah plan;
  final KhatmahStatus status;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;
    final store = ref.read(khatmahStoreProvider.notifier);
    final controller = ref.watch(quranMushafControllerProvider);
    final portion = status.portion;
    final pages = portion ?? status.next!;
    final readToday = plan.marks.isNotEmpty && portion == null;

    // Offer the page on screen as a stopping point. The user confirms it.
    final onScreen = controller.pagesPerViewport == 2
        ? controller.currentPages.$2
        : controller.currentPage;
    final offersPageOnScreen =
        onScreen > plan.readThrough &&
        onScreen <= plan.endPage &&
        onScreen != pages.to;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            if (portion == null)
              Icon(FLucideIcons.circleCheck, size: 18, color: colors.primary),
            Expanded(
              child: Text(
                portion != null
                    ? l10n.khatmahToday
                    : readToday
                    ? l10n.khatmahTodayDone
                    : l10n.khatmahNothingDue,
                style: typography.body.sm.copyWith(
                  color: portion == null
                      ? colors.foreground
                      : colors.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          portion != null
              ? khatmahPagesLabel(l10n, pages)
              : l10n.khatmahNextPortion(khatmahPagesLabel(l10n, pages)),
          style: (portion != null ? typography.body.xl2 : typography.body.md)
              .copyWith(fontWeight: FontWeight.w600),
        ),
        _SurahSpan(pages: pages),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FButton(
              variant: portion != null ? .primary : .outline,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.check, size: 16),
              onPress: () => unawaited(
                _change(context, () => store.markThrough(pages.to)),
              ),
              child: Text(
                portion != null ? l10n.khatmahMarkToday : l10n.khatmahMarkNext,
              ),
            ),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () {
                setQuranSelectedAyah(ref, null);
                controller.jumpToPage(pages.from);
                onOpened();
              },
              child: Text(l10n.khatmahOpenPage(pages.from)),
            ),
            if (offersPageOnScreen)
              FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                onPress: () => unawaited(
                  _change(context, () => store.markThrough(onScreen)),
                ),
                child: Text(l10n.khatmahMarkThroughPage(onScreen)),
              ),
          ],
        ),
      ],
    );
  }
}

class _FinishCard extends ConsumerWidget {
  const new({required this.plan});

  final Khatmah plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final typography = theme.typography;

    Future<void> finish() async {
      final store = ref.read(khatmahStoreProvider.notifier);
      final host = Navigator.of(context).context;
      if (await _change(context, store.finish) && host.mounted) {
        _showUndoToast(host, l10n.khatmahFinished, plan);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          l10n.khatmahAllRead,
          style: typography.body.lg.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          l10n.khatmahAllReadHint,
          style: typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FButton(
          mainAxisSize: MainAxisSize.min,
          onPress: () => unawaited(finish()),
          child: Text(l10n.khatmahFinish),
        ),
      ],
    );
  }
}

class _SurahSpan extends ConsumerWidget {
  const new({required this.pages});

  final KhatmahPages pages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = ref.watch(quranMushafControllerProvider);
    final span = ref
        .watch(khatmahSurahSpanProvider(pages.from, pages.to))
        .value;
    String name(int number) => AyahReferenceLogic.surahName(
      controller.getSurahSync(number),
      number,
      preferArabic: isArabic,
      fallbackName: l10n.surahNameDefault(number),
    );
    return SurahNameText(
      span == null
          ? ''
          : span.first == span.last
          ? name(span.first)
          : l10n.khatmahSurahRange(name(span.first), name(span.last)),
      style: typography.body.md.copyWith(
        color: context.theme.colors.mutedForeground,
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          Text(
            value,
            style: theme.typography.body.md.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MissedDays extends ConsumerWidget {
  const new({required this.plan});

  final Khatmah plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    Text hint(String text) => Text(
      text,
      maxLines: 4,
      style: theme.typography.body.sm.copyWith(
        color: theme.colors.mutedForeground,
      ),
    );
    return FSelectTileGroup<KhatmahCatchUp>(
      label: Text(l10n.khatmahMissedTitle),
      control: FMultiValueControl.lifted(
        value: {plan.catchUp},
        onChange: (selection) {
          final next = selection.where((v) => v != plan.catchUp).firstOrNull;
          if (next == null) return;
          unawaited(
            _change(
              context,
              () => ref.read(khatmahStoreProvider.notifier).setCatchUp(next),
            ),
          );
        },
      ),
      children: [
        FSelectTile(
          value: KhatmahCatchUp.keepFinishDate,
          title: Text(l10n.khatmahKeepDate),
          subtitle: hint(l10n.khatmahKeepDateHint),
        ),
        FSelectTile(
          value: KhatmahCatchUp.keepDailyPortion,
          title: Text(l10n.khatmahKeepPortion),
          subtitle: hint(l10n.khatmahKeepPortionHint),
        ),
      ],
    );
  }
}

class _CompletedKhatmahs extends ConsumerWidget {
  const new({required this.khatmahs});

  final List<Khatmah> khatmahs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.khatmahCompletedCount(khatmahs.length),
          style: theme.typography.body.md.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final khatmah in khatmahs)
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.colors.border)),
            ),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.khatmahCompletedOn(
                          khatmahDateLabel(
                            l10n,
                            khatmahDayFromWire(khatmah.completedDay!),
                          ),
                        ),
                        style: theme.typography.body.sm,
                      ),
                      Text(
                        khatmahPagesLabel(l10n, (
                          from: khatmah.startPage,
                          to: khatmah.endPage,
                        )),
                        style: theme.typography.body.sm.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                AppTooltip(
                  tipBuilder: (_, _) => Text(l10n.khatmahRemoveCompleted),
                  child: FButton.icon(
                    variant: .ghost,
                    semanticsLabel: l10n.khatmahRemoveCompleted,
                    onPress: () => unawaited(_remove(context, ref, khatmah)),
                    child: const Icon(FLucideIcons.trash2, size: 16),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Khatmah khatmah,
  ) async {
    final l10n = context.l10n;
    final host = Navigator.of(context).context;
    final store = ref.read(khatmahStoreProvider.notifier);
    if (await _change(context, () => store.remove(khatmah)) && host.mounted) {
      _showUndoToast(host, l10n.khatmahRemoved, khatmah);
    }
  }
}
