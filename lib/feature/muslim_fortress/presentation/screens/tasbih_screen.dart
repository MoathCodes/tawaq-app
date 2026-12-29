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
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/core/widgets/page_shell/page_cover.dart';
import 'package:tawaq/core/widgets/page_shell/use_whole_page.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/tasbih_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_dua_content.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/bead_ring.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/tasbih_phrase_picker.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/tasbih_target_dialog.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/sky_theme.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

const _contentWidth = 640.0;
const _presetTargets = [33, 99, 100];

/// Counts one phrase, with a target, today's total and a lifetime total.
class TasbihScreen extends HookConsumerWidget {
  /// Creates the tasbih page.
  const new({required this.onBack, super.key});

  /// Goes back to where the page was opened. Also runs on Escape.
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

    useWholePage(ref);
    final base = context.theme;
    final touch = context.platformVariant.touch;
    final tone = SkyTone.palette(base.surfaces);
    final theme = useMemoized(
      () => buildSkyTheme(base, touch: touch, tone: tone),
      [base, touch],
    );
    final row = ref.watch(
      tasbihCountsStoreProvider.select(
        (all) => phrase == null ? null : all.value?[phrase.contentId],
      ),
    );
    final target = row?.target ?? kDefaultTasbihTarget;
    final round = target == 0 ? 0.0 : (row?.inRound ?? 0) / target;

    return PageKeys(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onBack},
      child: FTheme(
        data: theme,
        // The light comes up as the round fills.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: 1.5 - 0.7 * round),
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 1200),
          curve: Curves.easeInOutCubic,
          builder: (context, height, child) =>
              SkyStage(tone: tone, at: Alignment(0, height), child: child!),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    FButton.icon(
                      variant: .ghost,
                      semanticsLabel: l10n.back,
                      onPress: onBack,
                      child: const Icon(FLucideIcons.x),
                    ),
                    Expanded(
                      child: Text(
                        l10n.fortressTasbih,
                        style: theme.typography.body.md.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (phrase != null)
                      FButton(
                        variant: .ghost,
                        mainAxisSize: MainAxisSize.min,
                        prefix: const Icon(FLucideIcons.listChecks),
                        onPress: () => unawaited(choose(phrase.contentId)),
                        child: Text(l10n.fortressTasbihChange),
                      ),
                  ],
                ),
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

    final onTop = PageCover.isOnTop(context);
    useEffect(() {
      if (!onTop) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) dial.requestFocus();
      });
      return null;
    }, [id, onTop]);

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
    final phraseText = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        FortressDhikrText(
          phrase.text,
          textAlign: TextAlign.center,
          style: theme.typography.body.xl3.copyWith(
            fontFamily: FontFamily.uthmanTN,
            fontSize: phrase.text.length > 120 ? 26 : 44,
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

    final rounds = row?.rounds ?? 0;
    Widget ring(double size) => BeadRing(
      size: size,
      focusNode: dial,
      count: count,
      inRound: inRound,
      target: target,
      semanticsLabel: target == 0
          ? '$count'
          : l10n.fortressCountProgress(inRound, target),
      onPress: countOnce,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: size * 0.18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              child: Text(
                localizedDigits(l10n, '$inRound'),
                style: theme.typography.body.xl3.copyWith(
                  fontSize: size * .24,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  height: 1.15,
                ),
              ),
            ),
            if (target != 0)
              Text(localizedDigits(l10n, '/ $target'), style: muted),
            // Keeps its line while empty, so the first round moves nothing.
            Text(
              target == 0 || rounds == 0
                  ? ''
                  : localizedDigits(l10n, l10n.fortressTasbihRounds(rounds)),
              textAlign: TextAlign.center,
              style: theme.typography.body.xs.copyWith(
                color: theme.colors.primary,
              ),
            ),
          ],
        ),
      ),
    );

    final controls = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.md,
      children: [
        AppTooltip(
          tipBuilder: (_, _) => Text(l10n.fortressUndoCount),
          child: FButton.icon(
            key: const ValueKey('tasbih-undo'),
            variant: .outline,
            semanticsLabel: l10n.fortressUndoCount,
            onPress: count == 0 ? null : undo,
            child: const Icon(FLucideIcons.undo2),
          ),
        ),
        _TargetMenu(
          target: target,
          onChosen: (chosen) =>
              unawaited(run((store) => store.setTarget(id, chosen))),
          onOther: () => unawaited(chooseTarget()),
        ),
        AppTooltip(
          tipBuilder: (_, _) => Text(l10n.fortressTasbihReset),
          child: FButton.icon(
            key: const ValueKey('tasbih-reset'),
            variant: .outline,
            semanticsLabel: l10n.fortressTasbihReset,
            onPress: count == 0 ? null : () => unawaited(reset()),
            child: const Icon(FLucideIcons.rotateCcw),
          ),
        ),
      ],
    );
    final totals = Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.xl,
      runSpacing: AppSpacing.xs,
      children: [
        _Total(
          label: l10n.fortressTasbihToday,
          value: row?.countOn(today) ?? 0,
        ),
        _Total(label: l10n.fortressTasbihTotal, value: row?.total ?? 0),
      ],
    );
    Widget counter(double size) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ring(size),
        const SizedBox(height: AppSpacing.lg),
        controls,
        const SizedBox(height: AppSpacing.lg),
        totals,
      ],
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: onKey,
      child: LayoutBuilder(
        builder: (context, box) {
          const pad = EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          );
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          // What the counter needs under its ring.
          final below = 120 * scale;
          Widget words(BoxConstraints space) => SingleChildScrollView(
            padding: pad,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, space.maxHeight - pad.vertical),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _contentWidth),
                  child: phraseText,
                ),
              ),
            ),
          );
          // A low, wide window has its room at the sides.
          if (box.maxHeight < 640 && box.maxWidth >= 720) {
            final size = math.min(
              box.maxWidth * 0.42,
              box.maxHeight - below - pad.vertical,
            );
            return Row(
              children: [
                Expanded(child: LayoutBuilder(builder: (_, b) => words(b))),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: pad,
                      child: counter(math.max(180, size)),
                    ),
                  ),
                ),
              ],
            );
          }
          final size = math
              .min(box.maxWidth - pad.horizontal, box.maxHeight * 0.48)
              .clamp(200.0, 440.0);
          // The ring stays in place while a long phrase scrolls above it.
          // Without room for that, the whole page scrolls.
          if (box.maxHeight < size + below + 150 * scale) {
            return SingleChildScrollView(
              padding: pad,
              child: Column(
                spacing: AppSpacing.xl,
                children: [phraseText, counter(size)],
              ),
            );
          }
          return Column(
            children: [
              Expanded(child: LayoutBuilder(builder: (_, b) => words(b))),
              counter(size),
              const SizedBox(height: AppSpacing.xl),
            ],
          );
        },
      ),
    );
  }
}

/// How far a round goes. The usual ones are one press away.
class _TargetMenu extends StatelessWidget {
  const new({
    required this.target,
    required this.onChosen,
    required this.onOther,
  });

  final int target;
  final ValueChanged<int> onChosen;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String name(int target) => target == 0
        ? l10n.fortressTasbihNoTarget
        : localizedDigits(l10n, '$target');
    final custom = target != 0 && !_presetTargets.contains(target);
    return PopoverFocus(
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        groupId: focus,
        // The button is at the foot of the page.
        menuAnchor: .bottomCenter,
        childAnchor: .topCenter,
        menuBuilder: (_, popover, _) {
          FItem item(String label, VoidCallback onPress, {bool on = false}) =>
              FItem(
                selected: on,
                title: Text(label),
                suffix: on ? const Icon(FLucideIcons.check) : null,
                onPress: () {
                  unawaited(popover.hide());
                  onPress();
                },
              );
          return [
            FItemGroup(
              children: [
                for (final preset in [..._presetTargets, 0])
                  item(
                    name(preset),
                    () => onChosen(preset),
                    on: preset == target,
                  ),
                item(l10n.fortressTasbihOther, onOther, on: custom),
              ],
            ),
          ];
        },
        builder: (context, controller, _) => FButton(
          key: const ValueKey('tasbih-target'),
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          suffix: const Icon(FLucideIcons.chevronDown),
          onPress: () => focus.toggle(controller),
          child: Text('${l10n.fortressTasbihTarget}: ${name(target)}'),
        ),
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
    return MergeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          Text(
            label,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          Text(
            localizedDigits(context.l10n, '$value'),
            style: theme.typography.body.md.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
