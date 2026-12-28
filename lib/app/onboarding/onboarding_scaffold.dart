import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/desktop/widgets/title_bar_drag_area.dart';
import 'package:tawaq/app/desktop/widgets/window_controls.dart';
import 'package:tawaq/core/a11y/a11y.dart';
import 'package:tawaq/core/layout/centered_viewport_shell.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/directional_content_switcher.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/settings/presentation/provider/desktop_settings_provider.dart';
import 'package:tawaq/theme/sky_theme.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

const _titleBarHeight = 44.0;
const _maxWidth = 720.0;

/// The light at each step: setup begins before dawn and ends in the morning.
const _light = [
  SkyTone.dawn,
  SkyTone.sunrise,
  SkyTone.sunrise,
  SkyTone.morning,
  SkyTone.noon,
];

/// The layout of the first-time setup.
///
/// It opens on a whole window of sky. With the first step the sky draws back to
/// the top, the sun comes up, and the choices lie on the paper below.
class OnboardingScaffold extends ConsumerWidget {
  /// Creates [OnboardingScaffold].
  const new({
    required this.stepKey,
    required this.stepIndex,
    required this.stepCount,
    required this.title,
    required this.slideDirection,
    required this.stepContent,
    required this.navigation,
    super.key,
  });

  /// Identity used to reset scrolling and animate step changes.
  final Object stepKey;

  /// Zero-based active step index. The first one is the welcome.
  final int stepIndex;

  /// How many steps there are.
  final int stepCount;

  /// Header title.
  final String title;

  /// Direction for step transitions (`1` = back, `-1` = forward).
  final int slideDirection;

  /// Animated step body.
  final Widget stepContent;

  /// Bottom navigation bar.
  final Widget navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = context.theme;
    final window = MediaQuery.sizeOf(context);
    final short = window.height < 720;
    final welcome = stepIndex == 0;
    final barHeight = isDesktopPlatform ? _titleBarHeight : 0.0;
    final headerHeight =
        barHeight +
        (short ? 104 : 148) * (base.typography.body.sm.fontSize! / 14);

    return DesktopSelectionArea(
      child: FScaffold(
        scaffoldStyle: FScaffoldStyleDelta.delta(
          childPadding: const .value(.zero),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: stepIndex.toDouble()),
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: Curves.easeInOutCubic,
          builder: (context, at, content) {
            final low = at.floor().clamp(0, _light.length - 1);
            final high = at.ceil().clamp(0, _light.length - 1);
            final tone = SkyTone.lerp(_light[low], _light[high], at - low);
            // The sky draws back while the first step comes in.
            final back = at.clamp(0.0, 1.0);
            final risen = at / (_light.length - 1);
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: lerpDouble(window.height, headerHeight, back),
                  child: SkyScene(
                    tone: tone,
                    body: SkyBody.sun,
                    // Still behind the dunes on the first page.
                    at: AlignmentDirectional(
                      lerpDouble(0.1, 0.78, risen)!,
                      lerpDouble(
                        lerpDouble(1.02, 0.45, back),
                        -0.05,
                        ((at - 1) / (_light.length - 2)).clamp(0, 1),
                      )!,
                    ),
                    ground: base.colors.background,
                    duneHeight: lerpDouble(132, 36, back)!,
                  ),
                ),
                Positioned.fill(child: content!),
              ],
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDesktopPlatform)
                _OnSky(tone: _light[stepIndex], child: const _TitleBar()),
              Expanded(
                child: SafeArea(
                  top: !isDesktopPlatform,
                  child: welcome
                      ? _OnSky(
                          tone: _light.first,
                          child: _Welcome(
                            title: title,
                            navigation: navigation,
                            child: stepContent,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: headerHeight - barHeight,
                              child: _OnSky(
                                tone: _light[stepIndex],
                                child: _Header(
                                  title: title,
                                  // The welcome asks for nothing to count.
                                  index: stepIndex - 1,
                                  count: stepCount - 1,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _OnboardingStepViewport(
                                resetTrigger: stepKey,
                                maxWidth: _maxWidth,
                                child: DirectionalContentSwitcher(
                                  currentKey: stepKey,
                                  slideDirection: slideDirection,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.lg,
                                    ),
                                    child: stepContent,
                                  ),
                                ),
                              ),
                            ),
                            _Column(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: navigation,
                              ),
                            ),
                          ],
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

/// Gives [child] the colours that suit [tone].
class _OnSky extends StatelessWidget {
  const new({required this.tone, required this.child});

  final SkyTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) => FTheme(
    data: buildSkyTheme(
      context.theme,
      touch: context.platformVariant.touch,
      tone: tone,
    ),
    child: child,
  );
}

class _TitleBar extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forceMacStyle =
        ref.watch(desktopSettingsProvider).value?.forceMacStyleWindowControls ??
        false;
    return NonSelectable(
      child: SizedBox(
        height: _titleBarHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                const Positioned.fill(child: TitleBarDragArea()),
                Align(
                  alignment: Platform.isMacOS || forceMacStyle
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: WindowControls(forceMacStyle: forceMacStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The column every step keeps to.
class _Column extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: _maxWidth + AppSpacing.lg * 2,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class _Welcome extends StatelessWidget {
  const new({
    required this.title,
    required this.navigation,
    required this.child,
  });

  final String title;
  final Widget navigation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                // Above the horizon, where the sky is dark enough for text.
                constraints.maxHeight * 0.24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xl,
                  children: [
                    SemanticsWrappers.sectionHeader(
                      label: title,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.typography.body.xl5.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ),
                    child,
                    navigation,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const new({required this.title, required this.index, required this.count});

  final String title;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return _Column(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            label: context.l10n.onboardingStepCount(index + 1, count),
            child: SizedBox(
              width: 240,
              child: Row(
                spacing: 6,
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: reduceMotion(context)
                            ? Duration.zero
                            : theme.durations.slow,
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: theme.radii.full,
                          color: i <= index
                              ? theme.colors.primary
                              : theme.colors.foreground.withValues(alpha: 0.28),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SemanticsWrappers.sectionHeader(
            label: title,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.body.xl3.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingStepViewport extends HookWidget {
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
    final controller = useScrollController();
    // Each step starts at its top.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (controller.hasClients) controller.jumpTo(0);
      });
      return null;
    }, [resetTrigger]);
    return ScrollEdgeFade(
      child: CenteredViewportShell.scrollTab(
        maxContentWidth: maxWidth + AppSpacing.lg * 2,
        controller: controller,
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: child,
        ),
      ),
    );
  }
}
