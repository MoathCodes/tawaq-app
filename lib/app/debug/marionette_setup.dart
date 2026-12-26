import 'package:forui/forui.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_logger/marionette_logger.dart';
import 'package:marionette_material/marionette_material.dart';
import 'package:material_ui/material_ui.dart';

/// Lets an agent see and drive a debug build through Marionette.
///
/// Call this only behind `kDebugMode`, before anything else creates a widgets
/// binding. Release builds then drop Marionette entirely. The returned
/// collector is also a logger output, so the agent can read the app's log.
LoggerLogCollector ensureMarionetteInitialized() {
  final logCollector = LoggerLogCollector();
  MarionetteBinding.ensureInitialized(
    MarionetteConfiguration(
      isInteractiveElement: _isForuiControl,
      logCollector: logCollector,
    ).withMaterialUi(),
  );
  return logCollector;
}

/// Forui draws its own controls, which Marionette does not know about.
///
/// Buttons, tiles, tabs and select items all build on [FTappable].
bool _isForuiControl(Element element) => switch (element.widget) {
  FTappable(:final onPress) => onPress != null,
  FSwitch(:final enabled) => enabled,
  FTextField() || FSlider() => true,
  _ => false,
};
