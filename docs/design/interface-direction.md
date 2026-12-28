# Interface direction

How Tawaq's screens are put together. Read this before adding or restyling one.

## Colour

- `theme.surfaces.chrome` is the window frame: title bar and sidebar.
- `theme.colors.background` is the page. `theme.colors.card` is paper on top of it.
- `theme.surfaces.hairline` outlines a card and separates its rows.
- `theme.surfaces.sky*` colours belong to the prayer sky, the Fortress card for
  the current hour, and setup. Use them nowhere else.
- The sky follows the real sun: `PrayerSkyTone.of` picks its colours from the
  day's prayer times. The upper half stays dark enough for white text, and
  `test/feature/prayer/prayer_sky_tone_test.dart` checks that for a whole day.
- One filled `primary` button per view. Everything else is outline or ghost.

`test/theme/surfaces_test.dart` checks text contrast for every palette.

## Pages

- The app opens on Today: the next prayer, the five prayers, then one card each
  for reading, adhkar and the prayer log. A card there shows where the person
  is and opens the page it names. Statistics live in the prayer log.
- The search box (`Ctrl+K`) reaches every page, surah, chapter of adhkar and
  setting. Add a new page to `lib/app/jump/jump_items.dart`.
- `TodayCard` is the card for Today. Cards from other features are put together
  in `lib/app/today/`, because features do not import each other.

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
- A new page fades in and rises 10 px through `PageEntrance`. Only the page
  moves; the sidebar and title bar stay still.

## Drawing

- Draw a gradient longer than 256 px in a small space and scale the canvas up,
  as `sky_backdrop.dart` does. Flutter's OpenGL renderer cuts longer ones off
  with a hard edge.
