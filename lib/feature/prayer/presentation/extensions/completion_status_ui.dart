import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Logged statuses cycled by the today prayer tracker chip.
const List<CompletionStatus> kTrackerCycleStatuses = [
  CompletionStatus.jamaah,
  CompletionStatus.onTime,
  CompletionStatus.late,
];

/// Presentation helpers for [CompletionStatus] badges and labels.
extension CompletionStatusUi on CompletionStatus {
  /// Next status when tapping the today tracker chip.
  ///
  /// Returns `null` when late or a legacy missed status should be cleared.
  CompletionStatus? get trackerCycleNext {
    if (this == CompletionStatus.missed) return null;
    if (this == CompletionStatus.none) {
      return CompletionStatus.jamaah;
    }
    final index = kTrackerCycleStatuses.indexOf(this);
    if (index == -1) {
      return CompletionStatus.jamaah;
    }
    if (index == kTrackerCycleStatuses.length - 1) {
      return null;
    }
    return kTrackerCycleStatuses[index + 1];
  }

  /// Returns the color of the badge for this status.
  ///
  /// One hue in clearly separate steps, so neighbouring bars and legend dots
  /// can be told apart: solid primary, then two lighter tints.
  Color getBadgeColor(FColors colors) {
    return switch (this) {
      CompletionStatus.jamaah => colors.primary,
      CompletionStatus.onTime => Color.lerp(colors.card, colors.primary, 0.58)!,
      CompletionStatus.late => Color.lerp(colors.card, colors.primary, 0.22)!,
      CompletionStatus.missed => Color.lerp(
        colors.card,
        colors.mutedForeground,
        0.2,
      )!,
      CompletionStatus.none => Colors.transparent,
    };
  }

  /// Returns the icon for this status.
  IconData? getIcon() {
    return switch (this) {
      CompletionStatus.jamaah => FLucideIcons.users,
      CompletionStatus.onTime => FLucideIcons.checkCheck,
      CompletionStatus.late => FLucideIcons.clock,
      CompletionStatus.missed => FLucideIcons.circleX,
      CompletionStatus.none => null,
    };
  }

  /// Returns the localized name of this status.
  String getLocaleName(AppLocalizations locale) {
    return switch (this) {
      CompletionStatus.jamaah => locale.jamaah,
      CompletionStatus.onTime => locale.onTime,
      CompletionStatus.late => locale.late,
      CompletionStatus.missed => locale.missed,
      CompletionStatus.none => '',
    };
  }
}
