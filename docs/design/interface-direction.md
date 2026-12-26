# Interface direction

How Tawaq's screens are put together. Read this before adding or restyling one.

## Colour

- `theme.surfaces.chrome` is the window frame: title bar and sidebar.
- `theme.colors.background` is the page. `theme.colors.card` is paper on top of it.
- `theme.surfaces.hairline` outlines a card and separates its rows.
- `theme.surfaces.sky*` colours belong to the prayer sky and the setup rail. Use
  them nowhere else.
- One filled `primary` button per view. Everything else is outline or ghost.

`test/theme/surfaces_test.dart` checks text contrast for every palette.

## Shape and spacing

- Cards: `colors.card`, a `surfaces.hairline` border, `radii.lg`. No card inside
  a card, and no icon beside a section heading.
- Both ends of a row have the same padding. A switch goes in `FlushSwitch`, and
  a ghost button that ends a row goes in `FlushEnd`, so the visible part lines
  up with the edges above and below.
- Dialogs use `TawaqDialogShell` (24 px on both sides) or `ForuiDialogLayout`
  for a short question. Pickable lines in a dialog are `DialogOption`.

## Controls

| Need | Widget |
| --- | --- |
| Related settings | `SettingsRows` with `SettingsRow` |
| On or off | `SettingsSwitch`, or `FlushSwitch` outside settings |
| Two to six short choices | `SegmentedChoice` |
| A number | `StepperFrame` with `NumericStepButton` |
| Tabs | `FTabs`, with `theme.tabs.compact` in headers |

## Icons

- `TawaqIcons` holds the app's own set: sections, prayers and playback. The
  drawings are in `assets/icons/`. After changing one, run
  `python3 tool/build_icons.py` (needs Inkscape and fonttools).
- `FLucideIcons` covers everything else. Do not use Material `Icons`.
- Lucide chevrons and arrows mirror themselves in Arabic. Never swap left and
  right by hand; `test/architecture/directional_icons_test.dart` checks this.

## Arabic

- Interface numbers go through `localizedDigits`. Source text never does.
- Quran page arrows keep their side in both languages.

## Motion

- 150 to 250 ms for state changes, and none when `reduceMotion(context)` is true.
- The sun is the one larger moment: on the prayer sky and in setup.
