# Tawaq icon

The mark is the letter ق drawn as three pen strokes, with its two dots as
diamonds. `tawaq_icon.py` draws every icon file of the app from `mark.json`
(shapes) and `themes.json` (colours). It is the only source: do not edit the
files it writes.

```bash
python3 tooling/icons/tawaq_icon.py --install            # every icon in the repository, about 25 seconds
python3 tooling/icons/tawaq_icon.py --out /some/folder   # all themes at all sizes, to look at
python3 -m unittest discover -s tooling/icons -p 'test_*.py'
```

It needs `numpy`, `Pillow` and `rsvg-convert`.

## What `--install` writes

| Files | Used for |
| --- | --- |
| `assets/app_icons/<theme>-<size>.png` | The app's own pages, the media controls, the Dock and the Linux launcher |
| `assets/app_icons/<theme>.ico` | The window on Windows, and its taskbar button unless it is pinned |
| `assets/app_icons/<theme>-tray.ico`, `<theme>-tray-alert.ico` | The tray on Windows. The accent fills the tile while an alert sounds |
| `assets/images/tawaq_tray*.svg`, `tray_template*.png` | The tray on Linux and macOS, one colour, coloured by the system |
| `linux/icons`, `macos/Runner/Assets.xcassets`, `windows/runner/resources` | The installed icon: `default` in `themes.json` |
| `lib/theme/tawaq_icon_art.dart` | The `AppIcon` list, its colours, and the outlines that the app draws itself |

## Add an icon for a new palette

1. Add its colours to `themes` and its name to `app` in `themes.json`.
2. Run `--install`.
3. Add the palette to `appIconFor` in `lib/theme/app_icon.dart`. The app does not
   compile until every palette has an icon there.

## Rules

- 48 px and up is carved. Below 48 px is flat, because the ridges cannot be seen.
- 24 px and below, every tray and the signature on share cards use the `small`
  outline: thicker strokes, wider gaps, bigger dots.
- The macOS files leave empty space around the tile, as Apple's icon grid asks.
- The app pictures carry `Software: Tawaq` inside. On Linux the app replaces only
  launcher icons that have it, so an icon that the person chose stays.
- Do not redraw, round, outline, add gradients to, or add effects to the mark.
- `status` in `themes.json` says whether Moath approved the colours. The
  `proposal` ones have not been seen.
