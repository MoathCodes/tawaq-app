import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/app/onboarding/onboarding_scaffold.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_choice.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/widgets/semantics_scale_step_picker.dart';
import 'package:tawaq/feature/onboarding/presentation/providers/onboarding_state_provider.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_images.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/data/models/app_text_scale.dart';
import 'package:tawaq/feature/settings/presentation/adhan_locale_extensions.dart';
import 'package:tawaq/feature/settings/presentation/provider/iqamah_draft_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/adhan_section.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/location_section/location_controls.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/location_section/prayer_location_settings.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/time_section.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/feature/settings/presentation/widgets/theme/app_theme_selector.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/tawaq_icons.dart';
import 'package:tawaq/theme/theme.dart';

part 'onboarding_screen.g.dart';

/// Full-screen first-run onboarding flow.
class OnboardingScreen extends HookConsumerWidget {
  /// Creates [OnboardingScreen].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uiState = ref.watch(onboardingControllerProvider);
    final step = uiState.step;
    final controller = ref.read(onboardingControllerProvider.notifier);
    final appName = l10n.appName;
    final stepDef = onboardingStepDefFor(step, l10n);

    // Keep iqamah draft alive across steps so Continue/Back does not drop edits.
    ref.watch(iqamahDraftProvider);

    final saving = useState(false);
    final saveFailed = useState(false);

    Future<void> finishSetup({required bool applyDraft}) async {
      if (saving.value) return;
      saving.value = true;
      saveFailed.value = false;
      try {
        if (applyDraft) ref.read(iqamahDraftProvider.notifier).commitPending();
        await ref.read(adhanSettingsProvider.future);
        if (!context.mounted) return;
        await ref.read(adhanSettingsProvider.notifier).flush();
        if (!context.mounted) return;
        final finished = await ref
            .read(onboardingStateProvider.notifier)
            .finish();
        if (!finished || !context.mounted) return;
        const PrayerRoute().go(context);
      } on Object catch (error, stack) {
        if (!context.mounted) return;
        ref
            .read(loggerProvider)
            .e('Could not save setup', error: error, stackTrace: stack);
        saveFailed.value = true;
      } finally {
        if (context.mounted) saving.value = false;
      }
    }

    void handleContinue() {
      if (step == OnboardingStep.notifications) {
        ref.read(iqamahDraftProvider.notifier).commitPending();
      }
      if (step.isLast) {
        unawaited(finishSetup(applyDraft: true));
        return;
      }
      controller.next();
    }

    return OnboardingScaffold(
      stepKey: step,
      stepIndex: step.index,
      stepCount: OnboardingStep.values.length,
      title: stepDef.title(l10n, appName),
      slideDirection: uiState.slideDirection,
      stepContent: stepDef.builder(appName),
      navigation: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          if (saveFailed.value)
            FAlert(
              variant: .destructive,
              title: Text(l10n.onboardingSaveFailed),
            ),
          OnboardingNavigationBar(
            step: step,
            onContinue: handleContinue,
            onBack: controller.back,
            onDismiss: () => unawaited(finishSetup(applyDraft: false)),
            busy: saving.value,
          ),
        ],
      ),
    );
  }
}

/// Ordered onboarding steps.
enum OnboardingStep {
  /// Welcome hero.
  welcome,

  /// Prayer location.
  location,

  /// Adhan notifications (desktop).
  notifications,

  /// Theme and text scale.
  theme,

  /// Schedule preview and finish.
  finish;

  /// Whether this is the last step.
  bool get isLast => index == OnboardingStep.values.length - 1;

  /// When true, Continue is blocked until prayer location is ready.
  bool get requiresLocation => this == OnboardingStep.location;
}

/// Metadata and builder for a single onboarding step.
class OnboardingStepDef {
  /// Creates [OnboardingStepDef].
  const new({
    required this.step,
    required this.title,
    required this.builder,
  });

  /// Step identifier.
  final OnboardingStep step;

  /// Header title for this step.
  final String Function(AppLocalizations l10n, String appName) title;

  /// Step body widget.
  final Widget Function(String appName) builder;
}

/// All onboarding steps in display order.
List<OnboardingStepDef> onboardingStepDefs(AppLocalizations l10n) {
  return [
    OnboardingStepDef(
      step: OnboardingStep.welcome,
      title: (l10n, appName) => l10n.onboardingWelcomeTitle(appName),
      builder: (_) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xl,
        children: [OnboardingWelcomeStep(), LocaleChoice()],
      ),
    ),
    OnboardingStepDef(
      step: OnboardingStep.location,
      title: (l10n, _) => l10n.onboardingStepLocation,
      builder: (_) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          OnboardingLocationStep(),
          PrayerCalculationSettings(duringSetup: true),
        ],
      ),
    ),
    OnboardingStepDef(
      step: OnboardingStep.notifications,
      title: (l10n, _) => l10n.onboardingStepNotifications,
      builder: (_) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xl,
        children: [PrayerAdhanSettings(), PrayerIqamahSettings()],
      ),
    ),
    OnboardingStepDef(
      step: OnboardingStep.theme,
      title: (l10n, _) => l10n.onboardingStepTheme,
      builder: (_) => const OnboardingThemeStep(),
    ),
    OnboardingStepDef(
      step: OnboardingStep.finish,
      title: (l10n, _) => l10n.onboardingStepFinish,
      builder: (_) => const OnboardingFinishStep(),
    ),
  ];
}

/// Lookup for [step] in [onboardingStepDefs].
OnboardingStepDef onboardingStepDefFor(
  OnboardingStep step,
  AppLocalizations l10n,
) {
  return onboardingStepDefs(l10n).firstWhere((def) => def.step == step);
}

/// UI state for the onboarding stepper.
class OnboardingControllerState {
  /// Creates [OnboardingControllerState].
  const new({required this.step, required this.slideDirection});

  /// Active onboarding step.
  final OnboardingStep step;

  /// `1` = backward, `-1` = forward (for directional step transitions).
  final int slideDirection;

  /// Initial step.
  static const initial = OnboardingControllerState(
    step: OnboardingStep.welcome,
    slideDirection: -1,
  );
}

/// Ephemeral onboarding navigation state.
@riverpod
class OnboardingController extends _$OnboardingController {
  @override
  OnboardingControllerState build() => OnboardingControllerState.initial;

  /// Advances to the next step.
  void next() {
    if (state.step.isLast) return;
    final nextStep = OnboardingStep.values[state.step.index + 1];
    state = OnboardingControllerState(step: nextStep, slideDirection: -1);
  }

  /// Goes back one step.
  void back() {
    if (state.step == OnboardingStep.welcome) return;
    final previousStep = OnboardingStep.values[state.step.index - 1];
    state = OnboardingControllerState(step: previousStep, slideDirection: 1);
  }

  /// Opens a stage for review without resetting any persisted choice.
  void review(OnboardingStep step) {
    state = OnboardingControllerState(step: step, slideDirection: 1);
  }
}

/// Bottom navigation for onboarding steps.
class OnboardingNavigationBar extends ConsumerWidget {
  /// Creates [OnboardingNavigationBar].
  const new({
    required this.step,
    required this.onContinue,
    required this.onBack,
    required this.onDismiss,
    this.busy = false,
    super.key,
  });

  final bool busy;

  /// Active step.
  final OnboardingStep step;

  /// Called when the user taps Continue / Finish.
  final VoidCallback onContinue;

  /// Called when the user taps Back.
  final VoidCallback onBack;

  /// Called when the user taps Set up later.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canContinue =
        !busy &&
        (!step.requiresLocation ||
            ref.watch(
              prayerSettingsProvider.select(
                (s) => s.value?.isLocationReady ?? false,
              ),
            ));

    final later = FButton(
      variant: .ghost,
      mainAxisSize: MainAxisSize.min,
      onPress: busy ? null : onDismiss,
      child: Text(l10n.onboardingSetUpLater),
    );
    final forward = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 128),
      child: FButton(
        onPress: canContinue ? onContinue : null,
        child: Text(
          busy
              ? l10n.saving
              : step.isLast
              ? l10n.onboardingFinishAction
              : l10n.next,
        ),
      ),
    );
    if (step == OnboardingStep.welcome) {
      return Column(spacing: AppSpacing.sm, children: [forward, later]);
    }

    // Back and Next stay in the same corners on every step; leaving setup is
    // the quiet choice between them.
    return Row(
      spacing: AppSpacing.sm,
      children: [
        FButton(
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: busy ? null : onBack,
          child: Text(l10n.back),
        ),
        const Spacer(),
        if (!step.isLast) later,
        forward,
      ],
    );
  }
}

/// What the app holds, shown on the first onboarding step.
class OnboardingWelcomeStep extends StatelessWidget {
  /// Creates [OnboardingWelcomeStep].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = [
      (TawaqIcons.prayer, l10n.prayerTimes),
      (TawaqIcons.quran, l10n.quran),
      (TawaqIcons.hadith, l10n.hadith),
      (TawaqIcons.fortress, l10n.muslimFortress),
    ];

    final theme = context.theme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.xl,
      runSpacing: AppSpacing.lg,
      children: [
        for (final (icon, name) in sections)
          MergeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.sm,
              children: [
                Icon(icon, size: 32, color: theme.colors.primary),
                Text(
                  name,
                  style: theme.typography.body.md.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Location selection step with the privacy note.
class OnboardingLocationStep extends StatelessWidget {
  /// Creates [OnboardingLocationStep].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const PrayerLocationSettings(
          chrome: SettingsChrome.none,
          compactMap: true,
          beforeAdvanced: PrayerTimeFormatSettings(),
        ),
        _StepNote(
          icon: FLucideIcons.shield,
          text: context.l10n.onboardingLocationTipSubtitle,
        ),
      ],
    );
  }
}

/// Quiet supporting line below a step's choices.
class _StepNote extends StatelessWidget {
  const new({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: theme.colors.mutedForeground),
        ),
        Expanded(
          child: Text(
            text,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

/// Theme palette and app text scale onboarding step.
class OnboardingThemeStep extends ConsumerWidget {
  /// Creates [OnboardingThemeStep].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final appTextScale = ref.watch(
      themeProvider.select((t) => t.value?.appTextScale ?? AppTextScale.normal),
    );
    final themeReady = ref.watch(themeProvider.select((t) => t.hasValue));

    return SettingsRows(
      children: [
        const ColorThemeSelectorContent(),
        SettingsRow(
          title: l10n.appTextSize,
          control: SemanticsScaleStepPicker(
            groupLabel: l10n.appTextSize,
            enabled: themeReady,
            previewSizes: AppTextScale.values
                .map((s) => 14 * s.scalar)
                .toList(),
            labels: [
              l10n.appTextSizeCompact,
              l10n.appTextSizeNormal,
              l10n.appTextSizeLarge,
              l10n.appTextSizeShortExtraLarge,
            ],
            selectedIndex: appTextScale.index,
            onChanged: (i) => ref
                .read(themeProvider.notifier)
                .setAppTextScale(AppTextScale.values[i]),
          ),
        ),
      ],
    );
  }
}

/// Final onboarding step showing today's prayer schedule preview.
class OnboardingFinishStep extends ConsumerWidget {
  /// Creates [OnboardingFinishStep].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final day = ref.watch(prayerDayProvider).value;
    final bundle = day?.bundle;
    final settings = ref.watch(prayerSettingsProvider).value;
    final alerts = ref.watch(adhanSettingsProvider).value;
    String enabled(bool value) => value
        ? l10n.notificationsSummaryEnabled
        : l10n.notificationsSummaryDisabled;

    if (bundle == null) {
      final loading = ref.watch(prayerDayIsLoadingProvider);
      if (loading) {
        return const Center(child: FCircularProgress.loader());
      }
      return FAlert(
        icon: const Icon(FLucideIcons.triangleAlert),
        title: Text(l10n.onboardingFinishPreviewUnavailable),
      );
    }
    final dayKey = ref.watch(prayerCalendarDayKeyProvider);
    final rows = ref.watch(prayerScheduleProvider(dayKey));

    final place = settings == null
        ? ''
        : resolveLocationDisplayName(l10n, settings.locationName);
    final reviewing = ref.read(onboardingControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xl,
      children: [
        SettingsSection(
          title: l10n.todaysSchedule,
          child: SettingsRows(
            children: [
              for (final row in rows)
                _PrayerPreviewRow(
                  icon: row.prayer.icon,
                  label: row.prayer.getLocaleName(l10n, date: day?.now),
                  time: row.formattedAdhanTime,
                ),
            ],
          ),
        ),
        SettingsRows(
          children: [
            _ReviewRow(
              title: l10n.onboardingStepLocation,
              lines: [
                place,
                '${l10n.timezone}: ${settings?.location.name ?? ''}',
                '${l10n.calculationMethod}: ${settings?.method.getLocaleName(l10n) ?? ''}',
              ],
              onEdit: () => reviewing.review(OnboardingStep.location),
            ),
            _ReviewRow(
              title: l10n.onboardingStepNotifications,
              lines: [
                '${l10n.adhanShowAlertLabel}: ${enabled(alerts?.showAdhanAlert ?? false)}',
                '${l10n.adhanShowOsNotificationLabel}: ${enabled(alerts?.showOsNotification ?? false)}',
                if (alerts != null) ...[
                  '${l10n.adhanSoundLabel}: ${alerts.sound.getLocaleName(l10n)} · ${localizedDigits(l10n, '${alerts.volume.round()}%')}',
                  '${l10n.iqamahSoundLabel}: ${alerts.iqamahSound.getLocaleName(l10n)}',
                ],
              ],
              onEdit: () => reviewing.review(OnboardingStep.notifications),
            ),
          ],
        ),
      ],
    );
  }
}

/// Summary of one finished step with a way back to it.
class _ReviewRow extends StatelessWidget {
  const new({required this.title, required this.lines, required this.onEdit});

  final String title;
  final List<String> lines;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SettingsRow(
    title: title,
    subtitle: lines.join('\n'),
    shrinkControl: true,
    control: FButton(
      variant: .outline,
      mainAxisSize: MainAxisSize.min,
      onPress: onEdit,
      prefix: const Icon(FLucideIcons.pencil),
      child: Text(context.l10n.edit),
    ),
  );
}

class _PrayerPreviewRow extends StatelessWidget {
  const new({required this.icon, required this.label, required this.time});

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final style = theme.typography.body.md.copyWith(
      fontWeight: FontWeight.w500,
    );

    return Row(
      spacing: AppSpacing.md,
      children: [
        Icon(icon, size: 20, color: theme.colors.mutedForeground),
        Expanded(child: Text(label, style: style)),
        Text(
          time,
          style: style.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
