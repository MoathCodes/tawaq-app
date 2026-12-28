import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/surfaces.dart';

/// The sky a chapter is read under.
typedef FortressChapterSky = ({
  SkyTone tone,
  SkyBody body,

  /// Where the sun or the moon stands over a landscape.
  AlignmentDirectional at,
});

/// The hour a chapter belongs to, or the palette's own sky for any other.
///
/// The day runs from start to end, as on Today: the sun comes up at the start
/// and goes down at the end.
FortressChapterSky fortressChapterSky(
  FortressCategory chapter,
  AppSurfaces surfaces,
) {
  bool has(String fragment) => chapter.title.contains(fragment);
  if (has(HisnFeaturedTitles.waking)) {
    return (
      tone: SkyTone.dawn,
      body: SkyBody.none,
      at: const AlignmentDirectional(0.1, 0.8),
    );
  }
  if (has(HisnFeaturedTitles.morning)) {
    return (
      tone: SkyTone.sunrise,
      body: SkyBody.sun,
      at: const AlignmentDirectional(0.35, 0.05),
    );
  }
  if (has(HisnFeaturedTitles.evening)) {
    return (
      tone: SkyTone.sunset,
      body: SkyBody.sun,
      at: const AlignmentDirectional(0.7, 0.45),
    );
  }
  if (has(HisnFeaturedTitles.sleep)) {
    return (
      tone: SkyTone.night,
      body: SkyBody.moon,
      at: const AlignmentDirectional(0.75, -0.45),
    );
  }
  return (
    tone: SkyTone.palette(surfaces),
    body: SkyBody.none,
    at: AlignmentDirectional.bottomCenter,
  );
}
