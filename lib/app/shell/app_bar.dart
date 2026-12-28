import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/app/jump/jump_box.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/core/widgets/shell_a11y.dart';
import 'package:tawaq/core/widgets/shortcuts/shortcut_hint.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/location_section/location_controls.dart';
import 'package:tawaq/feature/settings/presentation/widgets/theme_mode_button.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Compact shell actions (location, date, language, theme) laid out for the
/// title bar.
///
/// Returns a locale-directional row with [dragArea] as a draggable spacer in
/// the middle, so these controls share the title bar row with the window
/// controls instead of occupying a separate header row.
class ShellAppBar extends ConsumerWidget {
  /// Creates a new instance of [ShellAppBar].
  const new({required this.dragArea, super.key});

  /// The draggable window region placed between the leading and trailing
  /// action clusters.
  final Widget dragArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationName = ref.watch(
      prayerSettingsProvider.select((s) => s.value?.locationName),
    );
    final theme = context.theme;
    final showThemeModeButton = ref.watch(
      themeProvider.select((s) => s.value?.appPalette != AppPalette.omarchy),
    );

    final isArabic = context.l10n.localeName == 'ar';
    final colors = theme.colors;
    final languageLabel = isArabic
        ? context.l10n.switchToEnglish
        : context.l10n.switchToArabic;

    // The title bar is forced LTR so the window controls keep a fixed side;
    // restore the locale direction for these actions.
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Row(
        children: [
          ConstrainedBox(
            // The player sits in the middle, so a wide window has room to
            // spell the date out at every text size.
            constraints: BoxConstraints(
              maxWidth: isLessThan(context, FBreakpoint.lg) ? 200 : 300,
            ),
            child: _PlaceAndDate(locationName: locationName),
          ),
          Expanded(child: dragArea),
          Row(
            spacing: AppSpacing.xs,
            children: [
              // Wider windows have it at the top of the sidebar.
              if (isLessThan(context, FBreakpoint.sm))
                ShortcutTooltip(
                  shortcut: AppShortcut.jump,
                  child: FButton.icon(
                    key: const ValueKey('title-bar-search'),
                    variant: .ghost,
                    size: FButtonSizeVariant.xs,
                    semanticsLabel: context.l10n.jumpOpen,
                    onPress: () => toggleJumpBox(context),
                    child: Icon(
                      FLucideIcons.search,
                      size: 16,
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
              ShortcutTooltip(
                shortcut: AppShortcut.toggleLocale,
                child: FButton.icon(
                  variant: .ghost,
                  size: FButtonSizeVariant.xs,
                  semanticsLabel: languageLabel,
                  onPress: () =>
                      ref.read(localeProvider.notifier).toggleLocale(),
                  child: Icon(
                    FLucideIcons.languages,
                    size: 16,
                    color: colors.mutedForeground,
                  ),
                ),
              ),
              if (showThemeModeButton) const ThemeModeButton(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Where and when: the place prayer times use, and today's Hijri date.
class _PlaceAndDate extends ConsumerWidget {
  const new({required this.locationName});

  final String? locationName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final hijriDate = ref.watch(hijriClockProvider);
    final name = locationName;
    final place = name == null || name.isEmpty
        ? null
        : ref.watch(prayerSetupNeededProvider) == PrayerSetupStep.location
        ? context.l10n.prayerLocationRequiredTitle
        : resolveLocationDisplayName(context.l10n, name);

    return MouseClick(
      semanticsLabel: [
        ?place,
        if (hijriDate.isNotEmpty) hijriDate,
        ShellA11y.openLocationSettings(context.l10n),
      ].join(', '),
      onClick: () =>
          const SettingsRoute(tab: kSettingsLocationTabKey).go(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.sm,
          children: [
            Icon(FLucideIcons.mapPin, size: 18, color: colors.primary),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (place != null)
                    Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  if (hijriDate.isNotEmpty)
                    Text(
                      hijriDate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.xs.copyWith(
                        color: colors.mutedForeground,
                        height: 1.25,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
