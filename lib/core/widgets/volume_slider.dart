import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// A volume slider (0–100) whose local value is synced to a persisted volume
/// and whose preview updates continuously while dragging.
///
/// [persistedVolume] is the authoritative volume from settings. The slider's
/// local value mirrors it via [useEffect] whenever it changes externally, so
/// the thumb always reflects the persisted value (e.g. when volume is changed
/// from another surface, reset, or migrated). External changes do **not**
/// emit preview writes — they only resync the displayed position.
///
/// During a drag, [onPreview] is called on every value change so playback can
/// follow the thumb in real time. On release, [onCommit] persists the final
/// value.
///
/// Shared by the recitation drawer and the adhan settings section so both
/// have identical sync behaviour, and so the logic is testable without a live
/// audio service or Riverpod scope.
class PersistedVolumeSlider extends HookWidget {
  /// Creates a [PersistedVolumeSlider].
  const new({
    required this.persistedVolume,
    required this.onPreview,
    required this.onCommit,
    this.enabled = true,
    super.key,
  });

  /// The authoritative persisted volume (0–100).
  final double persistedVolume;

  /// Called on every value change while dragging (0–100).
  final ValueChanged<double> onPreview;

  /// Persists the final volume (0–100) when the user releases the slider.
  final ValueChanged<double> onCommit;

  /// Whether the slider is enabled.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Local state mirrors the persisted value; updated by the effect below
    // whenever the authoritative value changes from outside this widget.
    final volumeState = useState<double>(persistedVolume);
    final theme = context.theme;
    final colors = theme.colors;

    useEffect(() {
      volumeState.value = persistedVolume;
      return null;
    }, [persistedVolume]);

    final normalizedVolume = (volumeState.value / 100).clamp(0.0, 1.0);
    final l10n = AppLocalizations.of(context);
    String percentAt(double position) {
      final text = '${(position * 100).round()}%';
      return l10n == null ? text : localizedDigits(l10n, text);
    }

    final slider = FSlider(
      enabled: enabled,
      tooltipBuilder: (_, position) => Text(percentAt(position)),
      semanticFormatterCallback: (value) => percentAt(value.max),
      semanticValueFormatterCallback: percentAt,
      control: FSliderControl.liftedContinuous(
        value: FSliderValue(max: normalizedVolume),
        onChange: (value) {
          final next = (value.max * 100).clamp(0, 100).toDouble();
          volumeState.value = next;
          onPreview(next);
        },
      ),
      // A quick click ends before the slider is rebuilt, and its own value is
      // then still the old one.
      onEnd: (_) => onCommit(volumeState.value),
    );
    final percent = (normalizedVolume * 100).round();
    return Row(
      spacing: AppSpacing.md,
      children: [
        Icon(
          switch (percent) {
            0 => FLucideIcons.volumeX,
            < 50 => FLucideIcons.volume1,
            _ => FLucideIcons.volume2,
          },
          size: 18,
          color: colors.mutedForeground,
        ),
        Expanded(child: slider),
        SizedBox(
          width: 40,
          child: Text(
            percentAt(normalizedVolume),
            textAlign: TextAlign.end,
            style: theme.typography.body.xs.copyWith(
              color: colors.mutedForeground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
