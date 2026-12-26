import 'dart:io';
import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/desktop/widgets/title_bar_drag_area.dart';
import 'package:tawaq/app/desktop/widgets/window_controls.dart';
import 'package:tawaq/core/a11y/a11y.dart';
import 'package:tawaq/core/layout/centered_viewport_shell.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/directional_content_switcher.dart';
import 'package:tawaq/core/widgets/scroll_overflow_hint_viewport.dart';
import 'package:tawaq/feature/settings/presentation/provider/desktop_settings_provider.dart';
import 'package:tawaq/gen/assets.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// Shared onboarding layout — header, animated step body, and navigation.
class OnboardingScaffold extends ConsumerWidget {
  /// Creates [OnboardingScaffold].
  const new({
    required this.stepKey,
    required this.stepIndex,
    required this.stepNames,
    required this.title,
    required this.subtitle,
    required this.slideDirection,
    required this.stepContent,
    required this.navigation,
    this.onStepSelected,
    super.key,
  });

  /// Identity used to reset scrolling and animate step changes.
  final Object stepKey;

  /// Zero-based active step index.
  final int stepIndex;

  /// Short name of every step, in order.
  final List<String> stepNames;

  /// Reopens an earlier step. Null while setup is being saved.
  final ValueChanged<int>? onStepSelected;

  /// Header title.
  final String title;

  /// Header subtitle.
  final String subtitle;

  /// Direction for step transitions (`1` = back, `-1` = forward).
  final int slideDirection;

  /// Animated step body.
  final Widget stepContent;

  /// Bottom navigation bar.
  final Widget navigation;

  /// Below this width the step list folds into a progress bar.
  static const _railBreakpoint = 920.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktopSettings = ref.watch(desktopSettingsProvider).value;
    final forceMacStyle = desktopSettings?.forceMacStyleWindowControls ?? false;

    final showDesktopTopBar = isDesktopPlatform;
    final controlsOnLeft = Platform.isMacOS || forceMacStyle;

    return DesktopSelectionArea(
      child: FScaffold(
        scaffoldStyle: FScaffoldStyleDelta.delta(
          childPadding: const .value(.zero),
        ),
        child: Column(
          children: [
            if (showDesktopTopBar)
              NonSelectable(
                child: SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Stack(
                        children: [
                          const Positioned.fill(child: TitleBarDragArea()),
                          Align(
                            alignment: controlsOnLeft
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: WindowControls(forceMacStyle: forceMacStyle),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: SafeArea(
                top: !showDesktopTopBar,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= _railBreakpoint;
                    final step = _StepBody(
                      stepKey: stepKey,
                      title: title,
                      subtitle: subtitle,
                      slideDirection: slideDirection,
                      navigation: navigation,
                      progress: wide
                          ? null
                          : _StepProgress(
                              index: stepIndex,
                              count: stepNames.length,
                            ),
                      child: stepContent,
                    );
                    if (!wide) return step;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.md,
                            bottom: AppSpacing.md,
                          ),
                          child: _StepRail(
                            stepNames: stepNames,
                            stepIndex: stepIndex,
                            onStepSelected: onStepSelected,
                          ),
                        ),
                        Expanded(child: step),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Brand panel with the list of steps, in the colours of the prayer sky.
class _StepRail extends StatelessWidget {
  const new({
    required this.stepNames,
    required this.stepIndex,
    required this.onStepSelected,
  });

  final List<String> stepNames;
  final int stepIndex;
  final ValueChanged<int>? onStepSelected;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final surfaces = theme.surfaces;

    return Container(
      width: 288,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: theme.radii.xl,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [surfaces.skyTop, surfaces.skyBottom],
        ),
      ),
      child: CustomScrollView(
        slivers: [
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    ExcludeSemantics(
                      child: Assets.images.appIcon.image(
                        width: 40,
                        height: 40,
                        cacheWidth: 120,
                      ),
                    ),
                    Text(
                      'توّاق',
                      style: theme.typography.body.xl2.copyWith(
                        color: surfaces.skyInk,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              for (final (index, name) in stepNames.indexed)
                _StepRailItem(
                  name: name,
                  number: index + 1,
                  done: index < stepIndex,
                  current: index == stepIndex,
                  onPress: index < stepIndex && onStepSelected != null
                      ? () => onStepSelected!(index)
                      : null,
                ),
            ],
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _RailSun(progress: stepIndex / (stepNames.length - 1)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A sun that climbs from the horizon to its height as setup advances.
class _RailSun extends StatelessWidget {
  const new({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final surfaces = context.theme.surfaces;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress),
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          size: const Size(double.infinity, 150),
          painter: _RailSunPainter(
            progress: value,
            line: surfaces.skyInkMuted,
            sun: surfaces.skyAccent,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _RailSunPainter extends CustomPainter {
  const new({
    required this.progress,
    required this.line,
    required this.sun,
    required this.rtl,
  });

  final double progress;
  final Color line;
  final Color sun;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final horizon = size.height - 16;
    // Half a day's path: the horizon at one side, noon at the other.
    Offset at(double t) => Offset(
      16 + (size.width - 32) * t,
      horizon - (horizon - 28) * math.sin(t * math.pi / 2),
    );
    Path arc(double end) {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i <= 40; i++) {
        final point = at(end * i / 40);
        path.lineTo(point.dx, point.dy);
      }
      return path;
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(0, horizon),
        Offset(size.width, horizon),
        stroke..color = line.withValues(alpha: 0.35),
      )
      ..drawPath(arc(1), stroke)
      ..drawPath(arc(progress), stroke..color = sun);

    final center = at(progress);
    canvas
      ..drawCircle(
        center,
        26,
        Paint()
          ..shader = RadialGradient(
            colors: [sun.withValues(alpha: 0.4), sun.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: 26)),
      )
      ..drawCircle(center, 9, Paint()..color = sun);
  }

  @override
  bool shouldRepaint(_RailSunPainter old) =>
      old.progress != progress ||
      old.line != line ||
      old.sun != sun ||
      old.rtl != rtl;
}

class _StepRailItem extends StatelessWidget {
  const new({
    required this.name,
    required this.number,
    required this.done,
    required this.current,
    required this.onPress,
  });

  final String name;
  final int number;
  final bool done;
  final bool current;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final l10n = context.l10n;
    final reached = done || current;
    final duration = reduceMotion(context)
        ? Duration.zero
        : theme.durations.normal;

    return FTappable(
      selected: current,
      semanticsLabel: name,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: duration,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: surfaces.skyInk.withValues(
              alpha: current
                  ? 0.12
                  : states.contains(FTappableVariant.hovered)
                  ? 0.07
                  : 0,
            ),
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              AnimatedContainer(
                duration: duration,
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surfaces.skyAccent.withValues(alpha: reached ? 1 : 0),
                  border: Border.all(
                    color: reached
                        ? surfaces.skyAccent
                        : surfaces.skyInkMuted.withValues(alpha: 0.5),
                  ),
                ),
                child: done
                    ? Icon(FLucideIcons.check, size: 16, color: surfaces.skyTop)
                    : Text(
                        localizedDigits(l10n, '$number'),
                        style: theme.typography.body.sm.copyWith(
                          color: current
                              ? surfaces.skyTop
                              : surfaces.skyInkMuted,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
              ),
              Expanded(
                child: Text(
                  name,
                  style: theme.typography.body.md.copyWith(
                    color: reached ? surfaces.skyInk : surfaces.skyInkMuted,
                    fontWeight: current ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const new({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          localizedDigits(
            context.l10n,
            context.l10n.onboardingStepCount(index + 1, count),
          ),
          style: theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        FDeterminateProgress(value: (index + 1) / count),
      ],
    );
  }
}

/// Title, scrolling choices and pinned navigation of the open step.
class _StepBody extends StatelessWidget {
  const new({
    required this.stepKey,
    required this.title,
    required this.subtitle,
    required this.slideDirection,
    required this.navigation,
    required this.progress,
    required this.child,
  });

  final Object stepKey;
  final String title;
  final String subtitle;
  final int slideDirection;
  final Widget navigation;
  final Widget? progress;
  final Widget child;

  static const _maxWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: _maxWidth + AppSpacing.xl * 2,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: progress == null ? AppSpacing.xl : AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (progress case final progress?) ...[
                progress,
                const SizedBox(height: AppSpacing.lg),
              ] else
                const SizedBox(height: AppSpacing.lg),
              SemanticsWrappers.sectionHeader(
                label: title,
                child: Text(
                  title,
                  style: theme.typography.body.xl2.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: theme.typography.body.md.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: _OnboardingStepViewport(
                  resetTrigger: stepKey,
                  maxWidth: _maxWidth,
                  child: DirectionalContentSwitcher(
                    currentKey: stepKey,
                    slideDirection: slideDirection,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      child: child,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: navigation,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingStepViewport extends StatelessWidget {
  const new({
    required this.resetTrigger,
    required this.maxWidth,
    required this.child,
  });

  final Object resetTrigger;
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScrollOverflowHintViewport(
      resetTrigger: resetTrigger,
      builder: (controller) => CenteredViewportShell.scrollTab(
        maxContentWidth: maxWidth,
        controller: controller,
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}
