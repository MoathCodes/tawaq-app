import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/iqamah_draft_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/calculation_method_selector.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/custom_parameters_content.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/hijri_adjustment_settings.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/widgets/prayer_iqamah_tile.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/theme.dart';

/// Calculation method, custom parameters, and time format controls.
class PrayerCalculationSettings extends ConsumerWidget {
  /// Creates [PrayerCalculationSettings].
  const new({this.duringSetup = false, super.key});

  /// Setup shows the time format earlier, with the location controls, and
  /// leaves the Hijri date for later.
  final bool duringSetup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final method = ref.watch(
      prayerSettingsProvider.select(
        (value) => value.value?.method ?? CalculationMethod.ummAlQura,
      ),
    );
    final l10n = context.l10n;

    return SettingsRows(
      children: [
        if (!duringSetup) const PrayerTimeFormatSettings(),
        SettingsRow(
          title: l10n.calculationMethod,
          control: buildCalculationMethodSelector(context, ref, method),
        ),
        const CustomParametersAccordion(),
        if (!duringSetup) const HijriAdjustmentSettings(),
      ],
    );
  }
}

/// Time-format row, also shown with the location controls during setup.
class PrayerTimeFormatSettings extends ConsumerWidget {
  /// Creates [PrayerTimeFormatSettings].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(prayerSettingsProvider);
    return SettingsSwitch(
      label: context.l10n.use24HourFormat,
      enabled: settings.hasValue,
      value: settings.value?.is24Hours ?? false,
      onChange: (value) => ref
          .read(prayerSettingsProvider.notifier)
          .set24HourFormat(value: value),
    );
  }
}

/// Iqamah offset editors.
class PrayerIqamahSettings extends HookConsumerWidget {
  /// Creates [PrayerIqamahSettings].
  const new({this.showSaveButton = false, super.key});

  /// When true, shows a save action for unsaved iqamah drafts (settings screen).
  final bool showSaveButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unsavedPrayers = ref.watch(
      iqamahDraftProvider.select((draft) => draft.unsavedPrayers),
    );
    final draft = ref.read(iqamahDraftProvider.notifier);
    final l10n = context.l10n;

    useEffect(() {
      final listeners = <Prayer, VoidCallback>{};
      for (final prayer in kIqamahDraftPrayers) {
        void listener() {
          if (!draft.focusNode(prayer).hasFocus) {
            draft.save(context, prayer);
          }
        }

        draft.focusNode(prayer).addListener(listener);
        listeners[prayer] = listener;
      }

      return () {
        for (final entry in listeners.entries) {
          draft.focusNode(entry.key).removeListener(entry.value);
        }
      };
    }, const []);

    final saveButton = showSaveButton
        ? NonSelectable(
            child: AppTooltip(
              tipBuilder: (ctx, ctrl) => Text(l10n.save),
              child: FButton(
                variant: unsavedPrayers.isEmpty ? .outline : .primary,
                prefix: const Icon(FLucideIcons.save, size: 16),
                semanticsTooltip: l10n.save,
                style: const FButtonStyleDelta.delta(
                  contentStyle: FButtonContentStyleDelta.delta(
                    padding: EdgeInsetsGeometryDelta.value(
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                onPress: unsavedPrayers.isEmpty
                    ? null
                    : () => draft.saveAll(context),
                child: Text(l10n.save),
              ),
            ),
          )
        : null;

    return SettingsSection(
      title: l10n.iqamahAdjustment,
      subtitle: l10n.iqamahAfterAdhan,
      suffix: saveButton,
      child: SettingsRows(
        children: [
          for (final prayer in kIqamahDraftPrayers)
            PrayerIqamahTile(
              key: ValueKey(prayer),
              prayer: prayer,
              allowSigned: false,
            ),
        ],
      ),
    );
  }
}

/// Prayer time calculation and iqamah settings.
class PrayerTimeSettings extends StatelessWidget {
  /// Creates [PrayerTimeSettings].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xl,
      children: [
        SettingsSection(
          title: l10n.timeSectionTitle,
          subtitle: l10n.timeSectionSubtitle,
          child: const PrayerCalculationSettings(),
        ),
        const PrayerIqamahSettings(showSaveButton: true),
      ],
    );
  }
}
