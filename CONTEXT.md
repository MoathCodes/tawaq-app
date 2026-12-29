# Tawaq

Tawaq is a desktop Islamic companion. This glossary names the product concepts that shape how people use, obtain, and install the app.

## Quran recitation

**Recitation session**:
The active or restorable Quran playback selection, including its reciter, moshaf, Surah or ayah range, position, repetition state, timing, sleep state, and any prayer-alert interruption. It survives closing the playback controls and moving through the app; stopping retains enough state to replay.
_Avoid_: player state, audio session

**Recitation initialization**:
The period in which Tawaq restores the saved reciter, riwayah, Surah, and recitation range and resolves the Quran reference data needed to present them. It ends before audio preparation begins and never starts playback by itself.
_Avoid_: playback loading, audio loading

**Audio preparation**:
The period after a playable recitation selection is ready while Tawaq obtains and opens its audio and timing data.
_Avoid_: recitation initialization

**Quran reference data**:
The canonical Surah and ayah information used to resolve localized Surah names, ayah counts, and valid recitation-range bounds.
_Avoid_: playback metadata, audio metadata

**Download selection**:
The temporary set of saved recitation files a person has explicitly selected for one management action. It is not persisted, and closing the manager, rescanning its files, or refreshing reciter data clears it. Successful deletion removes only the affected files from it while failed files remain selected for retry.
_Avoid_: playback selection, recitation selection
**Restored recitation selection**:
A saved reciter, riwayah, Surah, and range loaded during recitation initialization. Tawaq may restore it silently before the person has played or changed it, but playback always requires a separate action.
_Avoid_: automatic playback, default recitation

**Unset recitation selection**:
No saved reciter or range awaiting a person's explicit choice. Playback and saving stay unavailable until one is chosen.
_Avoid_: default recitation, fallback selection

**Range suggestion**:
A pre-filled reciter or range drawn from the current reading context. It is shown, never stored, until the person confirms it.
_Avoid_: default range, silent preset

## Prayer alerts

**Adhan sound**:
A bundled selectable Adhan recording.
_Avoid_: voice, muezzin voice

**Iqamah sound**:
A bundled selectable Iqamah recording.
_Avoid_: voice

**Preview playback**:
Hearing a candidate Adhan or Iqamah sound without scheduling an alert or changing the saved choice.
_Avoid_: test alert, sample

**Alert playback**:
The scheduled Adhan or Iqamah sound played at prayer time.
_Avoid_: preview

## Content sharing

**Share card**:
A PNG image of selected religious content, always four by five (1620 by 2025 pixels). The text is set as large as it fits. The source is on every card and cannot be left out: surah and ayah numbers, or book, ruling, scholar and narrator, or the reference of a dhikr. A hadith's ruling has a coloured box of its own on every card, in the words of the source, large enough to read in a chat.
_Avoid_: social post, visual template

**Share set**:
An ordered group of share cards, created only when the selected content cannot remain readable on one card. It splits where an ayah or a sentence ends, or between two surahs in one dhikr, and never cuts text off. Every card of the set carries the source. Each card of a range of ayat can be read alone: it holds whole ayat with their own translation under them, and names only those. A range may run on into later surahs, each under its own name. Only an ayah too long for one card continues on the next.
_Avoid_: document, carousel

**Share look**:
The colours of a share card: paper, night, dawn, day or dusk. Paper and night follow the app's palette. A look never changes what a card says, so it is not a share option.
_Avoid_: template, theme

**Chapter booklet**:
A complete chapter of sourced adhkar, in canonical order: a cover, then pages for comfortable reading at a text size the person picks. It can be exported as an ordered PNG share set or one visual PDF. References are always included, on every page that shows a part of the dhikr. Repetition counts, supplied virtue, and app attribution are included by default; commentary, benefits, and related hadith are individual optional inclusions. The PDF contains rendered image pages; complete text can be copied separately.
_Avoid_: summary, generated religious guide

**Share bundle**:
The draggable desktop representation of one share card or of a share set that was saved. It lets a person transfer the generated PNG files together to another application.
_Avoid_: WhatsApp share, share button

**Share window**:
The one desktop window every share starts in. A person chooses what is shared, a look and the available details, checks the cards, then copies, saves or drags them. Each feature supplies its content and its share options; the window owns everything else.
_Avoid_: card designer, native share sheet

**Share option**:
An available content detail that a person may include in or omit from a share card. The source and a hadith's ruling are never share options. Appearance controls are not share options.
_Avoid_: customization setting, display preference

## Distribution

**One-line installer**:
A Tawaq command that installs the appropriate release for the current operating system.
_Avoid_: curl command, bootstrap script

**Packaged installer**:
An installer included with a Tawaq release archive for people who prefer a downloaded file.
_Avoid_: manual installer

**User-local installation**:
A Tawaq application copy owned by the current user, without administrator access.
_Avoid_: system installation

**Portable Linux installation**:
A user-local Tawaq installation from the Linux x64 archive, independent of the distribution's native package format.
_Avoid_: Linux package

**Flatpak distribution**:
The planned official Linux distribution route. The portable Linux installation remains a fallback.
_Avoid_: native package
