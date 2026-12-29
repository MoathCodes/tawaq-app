import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/surah_header_panel.dart';
import 'package:tawaq/theme/app_theme_builder.dart';

part 'quran_mushaf_style.g.dart';

/// The wash behind a highlighted ayah on [paper].
Color quranHighlightColor(FThemeData theme, {Color? paper}) => Color.alphaBlend(
  theme.colors.primary.withValues(alpha: 0.18),
  paper ?? theme.colors.background,
);

/// Builds the themed [MushafStyle] used by the Quran reader layouts.
///
/// Zoom above [kMushafZoomFitPage] lerps toward width-fit (vertical scroll OK).
/// [paper] is what the text lies on, the page background unless given.
MushafStyle buildQuranMushafStyle(
  FThemeData theme, {
  double zoom = kMushafZoomDefault,
  Color? paper,
}) => MushafStyle(
  scale: MushafScale(readingBoost: clampMushafZoom(zoom)),
  ayahStyleModifier: (s) => s.copyWith(color: theme.colors.foreground),
  juzStyleModifier: (s) => s.copyWith(color: theme.colors.mutedForeground),
  pageNumberStyleModifier: (s) =>
      s.copyWith(color: theme.colors.mutedForeground),
  surahNameStyleModifier: (s) =>
      s.copyWith(color: theme.colors.mutedForeground),
  basmalahStyleModifier: (s) => s.copyWith(color: theme.colors.foreground),
  // A wash behind the ink, like a marker, so the ayah stays readable. Opaque
  // because neighbouring glyph runs overlap and would double a translucent one.
  activeAyahStyleModifier: (s) => s.copyWith(
    backgroundColor: quranHighlightColor(theme, paper: paper),
    color: theme.colors.foreground,
  ),
  // One em high, so the panel can centre the letters.
  headerSurahNameStyleModifier: (s) =>
      s.copyWith(color: theme.colors.foreground, height: 1),
  surahHeaderBuilder: (_, width, name) =>
      SurahHeaderPanel(width: width, colors: theme.colors, name: name),
);

/// Stable mushaf style keyed by palette, brightness, and mushaf zoom.
@riverpod
MushafStyle mushafStyle(Ref ref) {
  final theme = ref.watch(appThemeDataProvider);
  final zoom = ref.watch(
    quranScreenSettingsProvider.select(
      (v) => v.value?.mushafZoom ?? kMushafZoomDefault,
    ),
  );
  return buildQuranMushafStyle(theme, zoom: zoom, paper: theme.colors.card);
}
