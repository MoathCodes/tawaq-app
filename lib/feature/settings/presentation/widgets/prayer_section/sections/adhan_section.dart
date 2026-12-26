import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/core/widgets/volume_slider.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_sound_preview.dart';
import 'package:tawaq/feature/settings/presentation/adhan_locale_extensions.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/prayer_alert_position_preview.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/theme.dart';

/// Prayer alert notification and sound controls with optional settings chrome.
class PrayerAdhanSettings extends ConsumerWidget {
  /// Creates [PrayerAdhanSettings].
  const new({this.chrome = SettingsChrome.none, super.key});

  /// Whether the section heading is shown.
  final SettingsChrome chrome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ready = ref.watch(adhanSettingsProvider.select((s) => s.hasValue));
    final sound = ref.watch(
      adhanSettingsProvider.select(
        (s) => s.value?.sound ?? AdhanSound.misharyAlafasi,
      ),
    );
    final iqamahSound = ref.watch(
      adhanSettingsProvider.select(
        (s) => s.value?.iqamahSound ?? IqamahSound.misharyAlafasi,
      ),
    );
    final volume = ref.watch(
      adhanSettingsProvider.select((s) => s.value?.volume ?? 80),
    );
    final showAdhanAlert = ref.watch(
      adhanSettingsProvider.select((s) => s.value?.showAdhanAlert ?? true),
    );
    final showOsNotification = ref.watch(
      adhanSettingsProvider.select((s) => s.value?.showOsNotification ?? true),
    );
    final alertPosition = ref.watch(
      adhanSettingsProvider.select(
        (s) => s.value?.alertPosition ?? AdhanAlertPosition.topEnd,
      ),
    );

    final content = SettingsRows(
      children: [
        SettingsRow(
          title: l10n.adhanSoundLabel,
          control: _SoundControl(
            select: FSelect<AdhanSound>(
              enabled: ready,
              contentConstraints: selectPopoverPortalConstraints(context),
              control: .lifted(
                value: sound,
                onChange: (value) {
                  if (value == null) return;
                  ref.read(adhanSettingsProvider.notifier).setSound(value);
                },
              ),
              items: {
                for (final sound in AdhanSound.values)
                  sound.getLocaleName(l10n): sound,
              },
            ),
            preview: AdhanSoundPreviewButton(
              sound: sound,
              label: sound.getLocaleName(l10n),
            ),
          ),
        ),
        SettingsRow(
          title: l10n.iqamahSoundLabel,
          control: _SoundControl(
            select: FSelect<IqamahSound>(
              enabled: ready,
              contentConstraints: selectPopoverPortalConstraints(context),
              control: .lifted(
                value: iqamahSound,
                onChange: (value) {
                  if (value == null) return;
                  ref
                      .read(adhanSettingsProvider.notifier)
                      .setIqamahSound(value);
                },
              ),
              items: {
                for (final sound in IqamahSound.values)
                  sound.getLocaleName(l10n): sound,
              },
            ),
            preview: IqamahSoundPreviewButton(
              sound: iqamahSound,
              label: iqamahSound.getLocaleName(l10n),
            ),
          ),
        ),
        SettingsRow(
          title: l10n.adhanVolumeLabel,
          control: PersistedVolumeSlider(
            enabled: ready,
            persistedVolume: volume,
            onPreview: (_) {},
            onCommit: (v) =>
                ref.read(adhanSettingsProvider.notifier).setVolume(v),
          ),
        ),
        SettingsSwitch(
          enabled: ready,
          value: showOsNotification,
          onChange: (value) => ref
              .read(adhanSettingsProvider.notifier)
              .setShowOsNotification(value: value),
          label: l10n.adhanShowOsNotificationLabel,
        ),
        SettingsSwitch(
          enabled: ready,
          value: showAdhanAlert,
          onChange: (value) => ref
              .read(adhanSettingsProvider.notifier)
              .setShowAdhanAlert(value: value),
          label: l10n.adhanShowAlertLabel,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            SettingsRow(
              title: l10n.adhanAlertPositionLabel,
              control: SegmentedChoice<AdhanAlertPosition>(
                value: alertPosition,
                onChange: ready
                    ? ref.read(adhanSettingsProvider.notifier).setAlertPosition
                    : null,
                options: [
                  SegmentedOption(
                    value: .topStart,
                    label: l10n.adhanAlertPositionTopStart,
                  ),
                  SegmentedOption(
                    value: .center,
                    label: l10n.adhanAlertPositionCenter,
                  ),
                  SegmentedOption(
                    value: .topEnd,
                    label: l10n.adhanAlertPositionTopEnd,
                  ),
                ],
              ),
            ),
            PrayerAlertPositionPreview(
              position: alertPosition,
              enabled: showAdhanAlert,
            ),
          ],
        ),
      ],
    );

    if (chrome == SettingsChrome.none) return content;
    if (!isDesktopPlatform) return const SizedBox.shrink();

    return SettingsSection(
      title: l10n.adhanSectionTitle,
      subtitle: l10n.adhanSectionSubtitle,
      child: content,
    );
  }
}

class _SoundControl extends StatelessWidget {
  const new({required this.select, required this.preview});

  final Widget select;
  final Widget preview;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.sm,
    children: [
      Expanded(child: select),
      preview,
    ],
  );
}
