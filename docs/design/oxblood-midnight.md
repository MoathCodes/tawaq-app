# Oxblood and Midnight palettes

Two palettes that began as colours for the app icon. Each has a light and a dark
mode. The default is still Manuscript.

## Oxblood

A leather binding, its ivory pages and its brass. The Arabic name is العنابي, the
everyday word for this colour, from the jujube fruit (العنّاب). The other common
words for it come from wine.

- **Red means error.** Light mode's accent is a dark wine (`#6D2126`) and its error
  a bright red (`#C61C15`). In dark mode the accent is brass, so no control is red
  unless it deletes something or reports a failure.
- **It must stay calm.** Dark surfaces have the icon's hue at about half its
  strength. The full colour is kept for the sky.

## Midnight

A clear night. The Arabic name is الكحلي, the everyday word for navy, from kohl.
`منتصف الليل` is already the name of a time on the prayer page.

- **Gold is only in the sky**, where it is the light on the countdown and the path.
  Controls have the pale blue of moonlight (`#BAC7E6`). Gold buttons on navy look
  like a bank.
- Light mode is white paper on a pale blue page, with navy ink.

## Roles

| Role | Oxblood light | Oxblood dark | Midnight light | Midnight dark |
| --- | --- | --- | --- | --- |
| Page | `#F9F3EC` | `#221111` | `#EFF2F7` | `#141B2B` |
| Card | `#FFFCF9` | `#2F1A19` | `#FCFCFE` | `#1D2537` |
| Text | `#351D1B` | `#F1E9DC` | `#192239` | `#ECE7DA` |
| Supporting text | `#6C524D` | `#C4AEA0` | `#515A6E` | `#AAB3C5` |
| Accent | `#6D2126` | `#DFB67D` | `#2A3A6A` | `#BAC7E6` |
| Error | `#C61C15` | `#FF8276` | `#B12725` | `#F98C80` |

`lib/theme/custom_themes.dart` holds every role and `lib/theme/surfaces.dart` the
skies.

## The sky

Gold light turns a navy sky grey and a red sky brown. `AppSurfaces.skyGlow` is the
light at the horizon and round the sun or moon. It is the accent of the sky in
every other palette, and a colour of its own in these two.

`skyDaylight` says how much of the real sky's colour shows. Midnight lets through
55%, so its days are blue. Oxblood lets through 14%, because more turns it mauve
at noon.

## Checks

`test/theme/` measures text on every surface, on chosen rows, over the sky at
each hour, on share cards, and on a delete button at rest and under the pointer.
A test also fails if Oxblood's accent comes close to its error colour.
