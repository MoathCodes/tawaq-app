import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Placeholder categories shown while Hisn data loads.
///
/// [count] is the number of skeleton rows to synthesize.
List<FortressCategory> fortressCategoryPlaceholders({
  required AppLocalizations l10n,
  int count = 8,
}) {
  return List.generate(
    count,
    (i) => FortressCategory(
      chapterId: -i - 1,
      title: l10n.loading,
      recurrence: HisnRecurrence.daily,
      supplicationCount: 0,
    ),
  );
}
