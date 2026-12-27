import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/tasbih_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_counter_dial.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_dua_content.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/tasbih_phrase_picker.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/tasbih_target_dialog.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';

const _contentWidth = 640.0;
const _presetTargets = [33, 99, 100];

/// Counts one phrase, with a target, today's total and a lifetime total.
class TasbihScreen extends ConsumerWidget {
  /// Creates the tasbih page.
  const new({required this.onBack, super.key});

  /// Returns to the Fortress. Also runs on Escape.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final phrase = ref.watch(tasbihPhraseProvider);
    final failed =
        phrase == null &&
        (ref.watch(fortressRepositoryProvider).hasError ||
            ref.watch(tasbihCountsStoreProvider).hasError);

    Future<void> choose(int current) async {
      final chosen = await showTasbihPhrasePicker(context, selected: current);
      if (chosen == null || !context.mounted) return;
      await _save(context, (store) => store.select(chosen));
    }

    return PageKeys(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onBack},
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                MergedActionSemantics(
                  label: l10n.back,
                  child: AppTooltip(
                    tipBuilder: (_, _) => Text('${l10n.back} (Esc)'),
                    child: FButton.icon(
                      variant: .ghost,
                      onPress: onBack,
                      // The icon mirrors itself in right-to-left layouts.
                      child: const Icon(FLucideIcons.arrowLeft),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.fortressTasbih,
                    style: context.theme.typography.body.xl.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (phrase != null)
                  FButton(
                    size: .sm,
                    variant: .outline,
                    mainAxisSize: MainAxisSize.min,
                    prefix: const Icon(FLucideIcons.listChecks),
                    onPress: () => unawaited(choose(phrase.contentId)),
                    child: Text(l10n.fortressTasbihChange),
                  ),
              ],
            ),
            Expanded(
              child: phrase != null
                  ? _TasbihCounter(phrase: phrase)
                  : failed
                  ? Center(
                      child: ErrorStatePanel(
                        message: l10n.fortressTasbihLoadFailed,
                        retryLabel: l10n.fortressRetry,
                        onRetry: () {
                          reloadFortress(ref);
                          ref
                            ..invalidate(tasbihCountsBoxProvider)
                            ..invalidate(tasbihCountsStoreProvider);
                        },
                      ),
                    )
                  : const Center(child: FCircularProgress.loader()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Runs [change] and reports it when the disk refuses it.
Future<bool> _save(
  BuildContext context,
  Future<void> Function(TasbihCountsStore) change,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final log = container.read(loggerProvider);
  try {
    await change(container.read(tasbihCountsStoreProvider.notifier));
    return true;
  } on Object catch (error, stack) {
    log.e('Saving a tasbih count failed', error: error, stackTrace: stack);
    if (!context.mounted) return false;
    showFToast(
      context: context,
      variant: .destructive,
      icon: const Icon(FLucideIcons.triangleAlert),
      title: Text(context.l10n.fortressTasbihSaveFailed),
    );
    return false;
  }
}

class _TasbihCounter extends HookConsumerWidget {
  const new({required this.phrase});

  final FortressDuaItem phrase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final id = phrase.contentId;
    final dial = useFocusNode(debugLabel: 'Tasbih counter');
    final row = ref.watch(
      tasbihCountsStoreProvider.select((all) => all.value?[id]),
    );
    final today = ref.watch(tasbihTodayProvider);
    final count = row?.count ?? 0;
    final target = row?.target ?? kDefaultTasbihTarget;
    final inRound = row?.inRound ?? 0;

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) dial.requestFocus();
      });
      return null;
    }, [id]);

    // Space and Enter count again after any other control was used.
    Future<bool> run(Future<void> Function(TasbihCountsStore) change) {
      dial.requestFocus();
      return _save(context, change);
    }

    void countOnce() {
      unawaited(HapticFeedback.lightImpact());
      unawaited(run((store) => store.count(id)));
    }

    void undo() => unawaited(run((store) => store.undo(id)));

    Future<void> reset() async {
      final cleared = count;
      // The toast stays when the user leaves this page.
      final host = Navigator.of(context).context;
      final done = await run((store) => store.reset(id));
      if (!done || !host.mounted) return;
      showFToast(
        context: host,
        icon: const Icon(FLucideIcons.rotateCcw),
        title: Text(host.l10n.fortressTasbihResetDone),
        suffixBuilder: (_, entry) => FButton(
          variant: .outline,
          onPress: () {
            entry.dismiss();
            if (context.mounted) dial.requestFocus();
            if (!host.mounted) return;
            unawaited(_save(host, (store) => store.restore(id, cleared)));
          },
          child: Text(host.l10n.fortressUndo),
        ),
      );
    }

    Future<void> chooseTarget() async {
      final chosen = await showTasbihTargetDialog(
        context,
        target: target == 0 ? null : target,
      );
      if (chosen != null) await run((store) => store.setTarget(id, chosen));
    }

    KeyEventResult onKey(FocusNode _, KeyEvent event) {
      final counts =
          event.logicalKey == LogicalKeyboardKey.space ||
          event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter;
      if (!counts && event.logicalKey != LogicalKeyboardKey.backspace) {
        return KeyEventResult.ignored;
      }
      // Another focused button keeps its own Space and Enter.
      final focused = FocusManager.instance.primaryFocus?.context;
      if (counts &&
          !dial.hasPrimaryFocus &&
          focused != null &&
          Actions.maybeFind<ActivateIntent>(focused) != null) {
        return KeyEventResult.ignored;
      }
      // A held key counts once.
      if (event is KeyDownEvent) counts ? countOnce() : undo();
      return KeyEventResult.handled;
    }

    final muted = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final custom = target != 0 && !_presetTargets.contains(target);

    Widget targetButton(String label, bool selected, VoidCallback onPress) =>
        MergedActionSemantics(
          label: label,
          selected: selected,
          child: FButton(
            size: .sm,
            variant: selected ? .primary : .outline,
            mainAxisSize: MainAxisSize.min,
            onPress: onPress,
            child: Text(label),
          ),
        );

    final phraseCard = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        FortressDhikrText(
          phrase.text,
          textAlign: TextAlign.center,
          style: theme.typography.body.xl3.copyWith(
            fontFamily: FontFamily.uthmanTN,
            fontSize: phrase.text.length > 120 ? 24 : 34,
            fontWeight: FontWeight.w400,
            height: 1.7,
          ),
        ),
        Text(
          phrase.isOwn
              ? [l10n.fortressOwnNotice, ?phrase.sourceText(l10n)].join('\n')
              : '${phrase.collection.book(l10n)} · ${phrase.category}\n'
                    '${phrase.sourceText(l10n)}',
          textAlign: TextAlign.center,
          style: muted.copyWith(height: 1.6),
        ),
      ],
    );

    final targets = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        Text(l10n.fortressTasbihTarget, style: muted),
        for (final preset in _presetTargets)
          targetButton(
            localizedDigits(l10n, '$preset'),
            preset == target,
            () => unawaited(run((store) => store.setTarget(id, preset))),
          ),
        targetButton(
          custom ? localizedDigits(l10n, '$target') : l10n.fortressTasbihOther,
          custom,
          () => unawaited(chooseTarget()),
        ),
        targetButton(
          l10n.fortressTasbihNoTarget,
          target == 0,
          () => unawaited(run((store) => store.setTarget(id, 0))),
        ),
      ],
    );

    Widget counter(double size) => Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        targets,
        FortressCounterDial(
          size: size,
          focusNode: dial,
          progress: target == 0 ? 0 : inRound / target,
          semanticsLabel: target == 0
              ? '$count'
              : l10n.fortressCountProgress(inRound, target),
          onPress: countOnce,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: FittedBox(
                child: Text(
                  localizedDigits(l10n, '$inRound'),
                  style: theme.typography.body.xl3.copyWith(
                    fontSize: size * .29,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.1,
                  ),
                ),
              ),
            ),
            if (target != 0)
              Text(
                localizedDigits(l10n, '$inRound / $target'),
                textDirection: TextDirection.ltr,
                style: theme.typography.body.xs.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
          ],
        ),
        Text(
          target == 0
              ? ''
              : localizedDigits(
                  l10n,
                  l10n.fortressTasbihRounds(row?.rounds ?? 0),
                ),
          style: muted,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Flexible(
              child: FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                prefix: const Icon(FLucideIcons.undo2),
                onPress: count == 0 ? null : undo,
                child: Flexible(child: Text(l10n.fortressUndoCount)),
              ),
            ),
            Flexible(
              child: FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                prefix: const Icon(FLucideIcons.rotateCcw),
                onPress: count == 0 ? null : () => unawaited(reset()),
                child: Flexible(child: Text(l10n.fortressTasbihReset)),
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Total(label: l10n.fortressTasbihSinceReset, value: count),
            _Total(
              label: l10n.fortressTasbihToday,
              value: row?.countOn(today) ?? 0,
            ),
            _Total(label: l10n.fortressTasbihTotal, value: row?.total ?? 0),
          ],
        ),
      ],
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: onKey,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.maxHeight < 720 ? 136.0 : 184.0;
          Widget column(Widget child) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _contentWidth),
              child: child,
            ),
          );
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          // The dial stays in place while a long phrase scrolls above it.
          // Without room for that, the whole page scrolls.
          if (box.maxHeight < 560 * scale) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: column(
                Column(
                  spacing: AppSpacing.xl,
                  children: [phraseCard, counter(size)],
                ),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, top) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          top.maxHeight - AppSpacing.md * 2,
                        ),
                      ),
                      child: column(phraseCard),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              column(counter(size)),
              if (box.maxHeight >= 680 * scale)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    l10n.fortressTasbihHint,
                    textAlign: TextAlign.center,
                    style: theme.typography.body.xs.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              localizedDigits(context.l10n, '$value'),
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.typography.body.xs.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
