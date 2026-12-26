import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/gen/fonts.gen.dart';

/// Typography helpers for Quran study-panel prose (tafsir and translations).
///
/// Uses scaled [FTypography] tokens from the app theme so content respects
/// the global app text-size setting.
abstract final class StudyPanelTextStyles {
  /// Viewport-bucket base style for Arabic tafsir commentary.
  ///
  /// Typography is chosen from discrete breakpoint tiers so split-pane resize
  /// does not recompute styles on every pixel of container width. Pass
  /// [containerWidth] when the style is scoped to a study-panel column.
  static TextStyle tafsirBase({
    required BuildContext context,
    required FTypography typography,
    required FColors colors,
    double? containerWidth,
  }) {
    final base = containerWidth != null
        ? responsiveValueForWidth(
            context,
            containerWidth,
            belowSm: typography.body.md,
            sm: typography.body.md,
            md: typography.body.lg,
          )
        : responsiveValue(
            context,
            belowSm: typography.body.md,
            sm: typography.body.md,
            md: typography.body.lg,
          );

    return base.copyWith(
      color: colors.foreground,
      fontFamily: FontFamily.uthmanTN,
      height: 1.8,
    );
  }

  /// Body style for a translation paragraph.
  static TextStyle translation({
    required BuildContext context,
    required FTypography typography,
    required FColors colors,
    required QuranEdition source,
    double? containerWidth,
  }) {
    final base = containerWidth != null
        ? responsiveValueForWidth(
            context,
            containerWidth,
            belowSm: typography.body.md,
            sm: typography.body.md,
            md: typography.body.lg,
          )
        : typography.body.md;
    final style = base.copyWith(
      color: colors.foreground,
      height: source.languageCode == 'ur' ? 2.0 : 1.6,
      fontStyle: FontStyle.normal,
    );
    final fontFamily = fontFor(source.languageCode);
    return fontFamily == null ? style : style.copyWith(fontFamily: fontFamily);
  }

  /// Bundled font for a language whose letters the app's own font lacks.
  ///
  /// Null keeps the app's font, which falls back to the system's.
  static String? fontFor(String languageCode) => switch (languageCode) {
    'bn' || 'as' => FontFamily.notoSansBengali,
    'zh' || 'ja' => FontFamily.notoSansSC,
    'ru' ||
    'ky' ||
    'tg' ||
    'uz' ||
    'mk' ||
    'sr' ||
    'vi' ||
    'yo' => FontFamily.notoSans,
    'ur' => FontFamily.notoNastaliqUrdu,
    _ => null,
  };
}
