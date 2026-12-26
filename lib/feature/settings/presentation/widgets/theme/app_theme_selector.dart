import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/desktop/omarchy_theme_source.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/omarchy_theme.dart';
import 'package:tawaq/theme/omarchy_theme_provider.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Light/dark mode and available palette controls.
class ColorThemeSelectorContent extends ConsumerWidget {
  /// Creates [ColorThemeSelectorContent].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMode = ref.watch(
      themeProvider.select((t) => t.value?.themeMode),
    );
    final selectedPalette = ref.watch(
      themeProvider.select((t) => t.value?.appPalette),
    );
    final themeReady = ref.watch(themeProvider.select((t) => t.hasValue));
    final omarchyTheme = ref.watch(omarchyThemeProvider).value;
    final omarchyAvailable = omarchyTheme?.isAvailable == true;
    final omarchySelected =
        selectedPalette == AppPalette.omarchy && omarchyAvailable;
    final effectiveSelectedPalette =
        selectedPalette == AppPalette.omarchy && !omarchyAvailable
        ? AppPalette.manuscript
        : selectedPalette;
    final visiblePalettes = AppPalette.values.where(
      (palette) => palette != AppPalette.omarchy || omarchyAvailable,
    );
    final l10n = context.l10n;
    final notifier = ref.read(themeProvider.notifier);

    return Column(
      spacing: AppSpacing.lg,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsRow(
          title: l10n.themeModeLabel,
          control: SegmentedChoice<ThemeMode>(
            value: selectedMode,
            onChange: themeReady && !omarchySelected
                ? notifier.setThemeMode
                : null,
            options: [
              SegmentedOption(
                value: ThemeMode.system,
                label: l10n.systemThemeLabel,
                icon: FLucideIcons.monitor,
              ),
              SegmentedOption(
                value: ThemeMode.light,
                label: l10n.light,
                icon: FLucideIcons.sun,
              ),
              SegmentedOption(
                value: ThemeMode.dark,
                label: l10n.dark,
                icon: FLucideIcons.moon,
              ),
            ],
          ),
        ),
        SettingsRow(
          title: l10n.colorTheme,
          subtitle: l10n.colorThemeSubtitle,
          stacked: true,
          control: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 560
                  ? 2
                  : visiblePalettes.length;
              final width =
                  (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                  columns;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final palette in visiblePalettes)
                    SizedBox(
                      width: width,
                      child: _PaletteTile(
                        palette: palette,
                        omarchyTheme: omarchyTheme,
                        selected: effectiveSelectedPalette == palette,
                        onPress: themeReady
                            ? () => notifier.setPalette(palette)
                            : null,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A palette shown as a miniature of the app in its own colours.
class _PaletteTile extends StatelessWidget {
  const new({
    required this.palette,
    required this.selected,
    required this.onPress,
    this.omarchyTheme,
  });

  final AppPalette palette;
  final OmarchyThemeSnapshot? omarchyTheme;
  final bool selected;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors =
        palette == AppPalette.omarchy && omarchyTheme?.isAvailable == true
        ? buildOmarchyColors(omarchyTheme!)
        : resolveColorScheme(
            palette,
            theme.colors.brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            touch: context.platformVariant.touch,
          ).colors;
    final name = palette.getLocaleName(context.l10n);

    return FTappable(
      selected: selected,
      semanticsLabel: name,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: theme.radii.lg,
            color: states.contains(FTappableVariant.hovered)
                ? theme.colors.foreground.withValues(alpha: 0.05)
                : theme.colors.foreground.withValues(alpha: 0),
            border: Border.all(
              color: selected ? theme.colors.primary : theme.surfaces.hairline,
            ),
          ),
          child: Column(
            spacing: AppSpacing.sm,
            children: [
              _PaletteMiniature(colors: colors, palette: palette),
              Row(
                spacing: AppSpacing.xs,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.sm.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox.square(
                    dimension: 16,
                    child: selected
                        ? Icon(
                            FLucideIcons.check,
                            size: 16,
                            color: theme.colors.primary,
                          )
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteMiniature extends StatelessWidget {
  const new({required this.colors, required this.palette});

  final FColors colors;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.inherit(colors: colors, palette: palette);
    final radii = context.theme.radii;
    Widget bar(double width, Color color) => FractionallySizedBox(
      widthFactor: width,
      child: Container(
        height: 5,
        decoration: BoxDecoration(color: color, borderRadius: radii.full),
      ),
    );
    return Container(
      height: 72,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: radii.md,
        border: Border.all(color: surfaces.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 18, color: surfaces.chrome),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                spacing: 6,
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radii.sm,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [surfaces.skyTop, surfaces.skyBottom],
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: surfaces.skyAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: radii.sm,
                        border: Border.all(color: surfaces.hairline),
                      ),
                      child: Row(
                        spacing: 6,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: bar(
                                0.7,
                                colors.foreground.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                          Container(
                            width: 14,
                            height: 7,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: radii.full,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
