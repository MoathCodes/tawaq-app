import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Short localized duration such as `5h 4m` or `٥ س ٤ د`.
///
/// Rounds up to the next whole minute so a prayer that is 30 seconds away
/// reads `1m` rather than `0m`.
String compactDuration(AppLocalizations l10n, Duration duration) {
  final minutes = (duration.inSeconds / 60).ceil().clamp(0, 1 << 31);
  final hours = minutes ~/ 60;
  final rest = localizedDigits(l10n, '${minutes % 60}');
  if (hours == 0) return l10n.durationMinutesShort(rest);
  return l10n.durationHoursMinutes(localizedDigits(l10n, '$hours'), rest);
}
