import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/platform.dart';

/// Whether keyboard shortcuts are enabled on this platform.
bool get supportsKeyboardShortcuts => isDesktopPlatform;

/// Whether the current desktop OS uses the Meta (⌘) modifier in UI labels.
bool get usesMetaModifier => Platform.isMacOS;

/// Returns desktop-friendly modifier+key activators (Control on Linux/Windows,
/// Meta on macOS).
List<SingleActivator> desktopModShortcut(
  LogicalKeyboardKey key, {
  bool shift = false,
  bool alt = false,
  bool includeRepeats = true,
}) {
  if (usesMetaModifier) {
    return [
      SingleActivator(
        key,
        meta: true,
        shift: shift,
        alt: alt,
        includeRepeats: includeRepeats,
      ),
    ];
  }
  return [
    SingleActivator(
      key,
      control: true,
      shift: shift,
      alt: alt,
      includeRepeats: includeRepeats,
    ),
  ];
}

/// Plain activator without modifiers.
SingleActivator plainShortcut(LogicalKeyboardKey key) => SingleActivator(key);

/// Stable string key for duplicate detection in debug/tests.
String activatorKey(SingleActivator activator) {
  final parts = <String>[
    if (activator.control) 'control',
    if (activator.meta) 'meta',
    if (activator.shift) 'shift',
    if (activator.alt) 'alt',
    activator.trigger.keyLabel,
  ];
  return parts.join('+');
}
