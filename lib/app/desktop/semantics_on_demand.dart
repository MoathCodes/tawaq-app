import 'dart:async';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Describes the screen to screen readers only while something asks for it.
///
/// Flutter keeps that description, the semantics tree, on Linux for as long as
/// the app runs, although a screen reader is rarely there. It took a third of
/// the time to open a page. Every desktop toolkit reads the same switch on the
/// accessibility bus instead, and so does this.
class OnDemandSemanticsBinding extends WidgetsFlutterBinding {
  /// Creates the binding. [assistiveTechnology] says whether a screen reader or
  /// another tool wants the description, now and at each change.
  new({Stream<bool>? assistiveTechnology})
    : _assistiveTechnology =
          assistiveTechnology ?? watchLinuxAssistiveTechnology();

  /// Starts the app with this binding on Linux, and the usual one elsewhere.
  static void ensureInitialized() {
    if (defaultTargetPlatform == TargetPlatform.linux) {
      if (_instance == null) OnDemandSemanticsBinding();
    } else {
      WidgetsFlutterBinding.ensureInitialized();
    }
  }

  static OnDemandSemanticsBinding? _instance;

  final Stream<bool> _assistiveTechnology;
  SemanticsHandle? _handle;
  bool _platformAsked = false;
  bool _wanted = false;

  @override
  void initInstances() {
    super.initInstances();
    _instance = this;
    _assistiveTechnology.listen((wanted) {
      _wanted = wanted;
      if (wanted) {
        _handle ??= super.ensureSemantics();
      } else {
        _handle?.dispose();
        _handle = null;
      }
    });
  }

  /// The first request is the one Flutter always makes on Linux. It is let go
  /// until something wants it. Any other request is kept.
  @override
  SemanticsHandle ensureSemantics() {
    final handle = super.ensureSemantics();
    if (!_platformAsked) {
      _platformAsked = true;
      if (_wanted) {
        _handle = handle;
      } else {
        handle.dispose();
      }
    }
    return handle;
  }
}

/// Whether a screen reader or another tool that reads the screen is running.
///
/// Says true when the accessibility bus gives no answer.
Stream<bool> watchLinuxAssistiveTechnology() async* {
  final client = DBusClient.session();
  final status = DBusRemoteObject(
    client,
    name: 'org.a11y.Bus',
    path: DBusObjectPath('/org/a11y/bus'),
  );

  // Older versions have only the first of the two.
  Future<bool?> on(String property) async {
    try {
      final value = await status.getProperty('org.a11y.Status', property);
      return value.asBoolean();
    } on Object {
      return null;
    }
  }

  Future<bool> wanted() async {
    final answers = [await on('IsEnabled'), await on('ScreenReaderEnabled')];
    return answers.contains(true) || answers.every((a) => a == null);
  }

  yield await wanted();
  try {
    await for (final _ in status.propertiesChanged) {
      yield await wanted();
    }
  } on Object {
    // Without the bus the last answer stands.
  }
}
