import 'package:tawaq/app/jump/jump_box.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/shortcuts/app_search_focus_registry.dart';
import 'package:tawaq/core/shortcuts/app_shortcut.dart';
import 'package:tawaq/core/shortcuts/app_shortcut_invocation.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Dispatches a global [ShortcutDef] from shell shortcut scope.
void invokeGlobalShortcut(
  ShortcutDef shortcut,
  AppShortcutInvocation invocation,
) {
  switch (shortcut.id) {
    case 'toggleTheme':
      final palette = invocation.ref.read(themeProvider).value?.appPalette;
      if (palette != AppPalette.omarchy) {
        invocation.ref.read(themeProvider.notifier).toggleThemeMode();
      }
    case 'toggleLocale':
      invocation.ref.read(localeProvider.notifier).toggleLocale();
    case 'openSettings':
      if (invocation.context.mounted) {
        const SettingsRoute().go(invocation.context);
      }
    case 'jump':
      if (invocation.context.mounted) toggleJumpBox(invocation.context);
    case 'focusSearch':
      // A page without its own search still answers with one.
      if (!AppSearchFocusRegistry.instance.focus() &&
          invocation.context.mounted) {
        toggleJumpBox(invocation.context);
      }
  }
}
