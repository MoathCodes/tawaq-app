# Flutter and dependency upgrade

Tawaq uses Flutter 3.50.4 with its bundled Dart 3.14.4, Forui 0.28.1,
and the latest mutually compatible hosted dependencies as of December 27, 2026.

## Compatibility

- App, test, and preview imports use `material_ui` alongside Forui. The shared
  localization delegate list uses standalone Material and Cupertino translations.
- `MaterialUiCompatibilityBridge` preserves themes and localization for
  `free_map`, `fl_chart`, and `mushaf_reader`, which still use legacy Material.
- Settings owns a standalone Material tab controller and releases it on disposal.
- The vendored desktop_tray plugin is 2026.6.25. Its Linux menu/title changes and
  Dart listener cleanup remain intact; macOS receives the upstream SPM layout.
- Regenerated Dorar models follow its existing generator configuration. Religious
  content, database schemas, and settings decoding were not edited.

## Updates held back

- `window_manager` 0.5.2, `screen_retriever` 0.2.2 and `launch_at_startup` 0.5.1:
  newer versions replace their native code with `package:nativeapi`. It registers
  an app at login only from macOS 13, while Tawaq supports macOS 12. It also needs
  a trial on Windows and macOS, and a new way to test that a closed window gets
  no more calls.
- `geolocator` 14.0.2 and `package_info_plus` 9.0.1: newer versions need `win32` 6,
  which other packages do not accept yet.

No dependency overrides are used. `pub-outdated.txt` lists the rest.

## Audio player 0.4.8 to 0.9.6

- The player can now bring back a stream by itself after the network drops.
  Tawaq turns this off: it already reports the failure and offers a retry.
- Server certificates are now checked.

## Generation

Package and app build_runner generation and Flutter localization generation were
run. FlutterGen 5.15.0 changes to a manifest-based output pipeline. When upgrading
an existing checkout with an older generator cache, clear it once before building:

```sh
fvm dart run build_runner clean
fvm exec bash tool/codegen.sh
```

## Validation

App analysis passes with no errors or warnings; nonfatal lint information remains.
All app tests and the adhan_dart, dorar_hadith, dorar_hadith_flutter,
hisn_elmoslem, and mushaf_reader suites pass. Local package analysis passes;
desktop_tray has no analyzer diagnostics. Linux debug app compilation passes.

New widget tests cover settings-tab rebuild and animated disposal in Arabic and
English, and dark themes and Arabic labels in legacy text fields. One Fortress
golden changed by 22 pixels in its source icon and was visually reviewed before
updating. The attached Quran captures came from the native Linux preview harness.

Android, iOS, macOS, Windows, and release builds were not run on this Linux host.

## Sources

- [Flutter releases](https://docs.flutter.dev/install/archive)
- [Forui 0.28.1](https://pub.dev/packages/forui/versions/0.28.1)
- [Standalone Material migration](https://pub.dev/packages/material_ui)
- [desktop_tray](https://pub.dev/packages/desktop_tray/changelog)
