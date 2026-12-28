import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';

/// The time of day a chapter belongs to, or a book for any other chapter.
IconData fortressChapterIcon(FortressCategory chapter) =>
    switch (chapter.title) {
      final title when title.contains(HisnFeaturedTitles.morning) =>
        FLucideIcons.sun,
      final title when title.contains(HisnFeaturedTitles.evening) =>
        FLucideIcons.sunset,
      final title when title.contains(HisnFeaturedTitles.sleep) =>
        FLucideIcons.moon,
      final title when title.contains(HisnFeaturedTitles.waking) =>
        FLucideIcons.sunrise,
      _ => FLucideIcons.bookOpen,
    };
