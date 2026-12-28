import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/adhkar_day.dart';

/// How many of a chapter's adhkar are finished today.
class FortressProgressCount extends StatelessWidget {
  /// Creates the count.
  const new(this.progress, {super.key});

  /// Today's reading of the chapter.
  final ChapterProgress progress;

  @override
  Widget build(BuildContext context) => Text(
    localizedDigits(
      context.l10n,
      '${progress.finished} / ${progress.remaining.length}',
    ),
    textDirection: TextDirection.ltr,
    style: context.theme.typography.body.lg.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
