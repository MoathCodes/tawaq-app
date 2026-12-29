# Interface direction

How Tawaq's screens are put together. Read this before adding or restyling one.

## Colour

- `theme.surfaces.chrome` is the window frame: title bar and sidebar.
- `theme.colors.background` is the page. `theme.colors.card` is paper on top of it.
- `theme.surfaces.hairline` outlines a card and separates its rows.
- The sky means worship or the hour: the prayer card, the calendar's year, a
  chapter's header, reading adhkar, the tasbih, the listening view and setup.
  Everything the person browses is paper.
- Colours of a sky are a `SkyTone`. Today's sky follows the real sun
  (`prayerSkyToneOf`), and a chapter has the sky of its own hour
  (`fortressChapterSky`).
- `SkyScene` is a landscape whose nearest dune is the page below it. `SkyStage`
  is a page that is all sky. Put `buildSkyTheme` over the controls on either.
- The sky stays dark enough for its text at every hour and in every palette.
  `prayer_sky_tone_test.dart` and `test/theme/sky_theme_test.dart` check that.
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

- Settings is one list of sections beside the open section. About is the last
  of them. Under 760 px the list becomes a row on top.
- The sidebar stays dim, so the page leads. Tooltips show there only when it is
  collapsed and the names are hidden.

- `useWholePage` folds the sidebar away while a page is for one thing, as when
  reading adhkar or counting.

## The Fortress and the tasbih

- The home has one next step: the chapter of this hour, with a button that
  starts it or goes on where it stopped. Every other chapter is on one shelf
  below, by situation (`FortressTopic`). Search covers all of them.
- Reading shows one dhikr at a time. The light climbs with the chapter, and the
  end is a tick, not a celebration.
- `adhkarDayProvider` keeps how far each chapter is today. `ProgressMark` shows
  it, here and on Today.
- `BeadRing` is the tasbih. Each count carries a bead over the gap.

## Reading the Quran

- The Mushaf is an open book: two pages where there is room, one where there is
  not. The bar above holds the contents, the open place and what can be done
  with the page.
- One panel at a time beside the book: the contents or the study panel. In a
  narrow window the contents become a dialog and the study panel hangs from its
  button. Everything in either panel must fit in 304 px.
- A surah opens with `SurahHeaderPanel`, in the colours of the theme. It is the
  one ornament on the page. Nothing on it has a colour of its own.
- `MushafPageTurn` turns a leaf over whenever the open pages change. Turning
  fast shows the pages and no leaf. Never slide the pages sideways: a spread
  has a fold.
- A recitation turns the pages until the reader goes to another one. Then the
  page stays, and a button under the book goes back to the recitation.
- The actions for an ayah float beside it (`BesideAyah`), move with it when the
  page scrolls, and never resize the book. While the study panel is open they sit under the page instead.
- Focus mode (`F`) hides everything but the book. It ends with `F`, `Escape`,
  its button, or by leaving the page.
- The listening view follows a recitation as large text on the sky of the hour.
  It is not a page: it lies over the shell and closes when another page opens.
- `Escape` steps back one level at a time: focus mode, then a narrow study
  panel, then the chosen ayah.

## Shape and spacing

- Cards: `colors.card`, a `surfaces.hairline` border, `radii.lg`. No card inside
  a card, and no icon beside a section heading.
- Both ends of a row have the same padding. A switch goes in `FlushSwitch`, and
  a ghost button that ends a row goes in `FlushEnd`, so the visible part lines
  up with the edges above and below.
- On a card with a text, the text comes first and is the largest thing on it.
  Its source and ruling follow in one small line, as on a hadith result.
- A button label that can grow goes in `Flexible`, so it wraps in a narrow panel
  or at a large text size.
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
- The sun is the one larger moment: on the prayer sky, in setup, and while a
  chapter of adhkar is read.
- A prayer lights up when the person logs it, then settles. Opening a page that
  already has logged prayers plays nothing.
- A new page fades in and rises 10 px through `PageEntrance`. Only the page
  moves; the sidebar and title bar stay still.

## Drawing

- Draw a gradient longer than 256 px in a small space and scale the canvas up,
  as `sky_backdrop.dart` does. Flutter's OpenGL renderer cuts longer ones off
  with a hard edge.
