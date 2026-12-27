# Content sources

This inventory records the sources used by the implementation. It does not
extend Tawaq's MIT license to religious text, recordings, fonts or translations.
Bundled source text has not been changed by the launch-readiness work.

| Content | Repository authority / upstream |
| --- | --- |
| Prayer calculation | `packages/adhan_dart`, pinned Git submodule; calculation settings remain user-selected |
| Hadith search, grading and references | [Dorar](https://dorar.net), through the pinned `dorar_hadith` package |
| Reciter catalog, recordings and ayah timing | [MP3Quran](https://www.mp3quran.net), runtime API metadata and exact reciter/moshaf IDs |
| Hisn al-Muslim | `packages/hisn_elmoslem`; [HisnElmoslem_App](https://github.com/muslimpack/HisnElmoslem_App), commit 2883fbe of 2026-11-17. Six corrected texts and the full commentary came with it |
| Other adhkar collections | See [Adhkar collections](#adhkar-collections) |
| Mushaf data and glyph preparation | The pinned [`mushaf_reader`](https://github.com/MoathCodes/mushaf_reader) package and its data generator; the package README records its sources |
| QCF4 fonts | [King Fahd Quran Printing Complex](https://qurancomplex.gov.sa); separate source terms, as recorded in `FONTS.md` of `mushaf_reader` |
| Adhan recordings | [Athan-MP3](https://github.com/abodehq/Athan-MP3), as recorded in README.en.md |
| Interface fonts | IBM Plex Sans Arabic and Noto families; bundled SIL Open Font License files |

## Adhkar collections

The Fortress shows four collections beside Hisn al-Muslim. They are all in
`packages/hisn_elmoslem/assets/database/collections.db`, which
`tool/content/build_adhkar_collections.py` builds.
[content-assets.json](content-assets.json) records its SHA-256.

| Collection | Book and author | Source and version | Terms |
| --- | --- | --- | --- |
| Quranic duas (53) and Sunnah duas (96) | الدعاء من الكتاب والسنة, Sa'id ibn 'Ali ibn Wahf al-Qahtani | [IslamHouse book 1170](https://enc.islamhouse.com/en/books/1170/1), collected 2026-12-26 | Free for developers, with the source credited |
| Morning and evening adhkar (17) | الأذكار التي تقال صباحًا ومساءً, Muhammad ibn Salih al-Uthaymeen, dated 20-1-1418 AH | [IslamHouse book 12290](https://enc.islamhouse.com/en/books/12290/1), collected 2026-12-26 | Free for developers, with the source credited |
| Ruqyah: long (190), medium (72) and short (33) | Khalid al-Juraisi | [muslimpack/Ruqayyah](https://github.com/muslimpack/Ruqayyah), commit 86a4b10 of 2026-11-20 | GPL-3.0 |

Hisn al-Muslim's files and its commentary also come from a GPL-3.0 repository.

Permission to include these texts:

- **IslamHouse (both books):** allowed. The team behind IslamHouse, QuranEnc and
  HadeethEnc wrote to Tawaq's owner that developers may use their content at no
  cost if the source is credited. The About page credits IslamHouse, and each
  collection names its author. Recorded 2026-12-26.
- **Hisn al-Muslim:** allowed. The author of HisnElmoslem_App answered on
  2026-03-28 that Tawaq may use the app's databases
  ([discussion 57](https://github.com/muslimpack/HisnElmoslem_App/discussions/57)).
- **Ruqyah:** allowed by its GPL-3.0 license, which asks that the license text and
  a note of our changes travel with the data. Both are in
  `packages/hisn_elmoslem/LICENSE`, which Flutter puts in every build.

How the texts are handled:

- Quran passages are stored as places in the Quran. The app shows its own
  bundled Quran text.
- Arabic text, references and gradings are copied as published. An item without
  a reference says so. In Ibn Uthaymeen's list that is 15 of 17 items.
- Quranic duas 49 to 53 are the author's own wording after an ayah. They are
  shown as his words, with his note that names the ayah.
- The long ruqyah leaves out items 171 (al-Tirmidhi 2084) and 174 (Ibn Majah
  1446), because the source grades them weak. The chapter says so in the app.
  The build fails if any other item of these books is missing.
- In Ibn Uthaymeen's list, one "(ثلاث مرات)،" stands between two adhkar. It is
  left out because the book does not say which one it belongs to.
- No English translation of these collections is included. Its terms are unclear.
- Built-in tasbih phrases are Hisn al-Muslim items, shown with their source.
- Adhkar the user writes stay on their computer and are marked as their own.

## Tafsirs and translations

Every edition is one SQLite "pack". `tool/content/build_editions.py` builds the
packs from the publishers' own files. [content-assets.json](content-assets.json)
records the publisher, source version, terms and SHA-256 of each pack in the
repository. The catalogues in `lib/feature/quran/domain/editions/` list every
edition the app offers.

| Source | What comes from it | Terms |
| --- | --- | --- |
| [Tafsir Center](https://tafsir.net) | Al-Mukhtasar, As-Sa'di, Al-Baghawi, Ibn Kathir (bundled); al-Tabari and the grammar of the Quran (downloads hosted in `content/editions/`) | CC BY 4.0. Layout marks are converted for display; wording is unchanged |
| [Quranpedia](https://quranpedia.net/dumps/manifest.json) | Muqatil ibn Sulayman (bundled); the other classical tafsirs (downloaded from Quranpedia) | Free in apps, with a credit link. Books Quranpedia withdraws are no longer offered |
| [QuranEnc](https://quranenc.com) | English, Spanish, Chinese and Indonesian (bundled); 74 more translations (downloaded) | Republishing allowed unmodified, with the publisher, QuranEnc.com and version shown |
| [Tanzil](https://tanzil.net/trans/) | Bengali, French, Russian, Swedish, Turkish and Urdu (bundled) | Non-commercial use, with a link back |
| [King Fahd Complex](https://qurancomplex.gov.sa) | Al-Muyassar (bundled) | The complex's own terms |

Tafsir Center marks 43 ayat of Ibn Kathir and 121 of As-Sa'di with its own note
that the author did not explain them. Those notes are not stored, so nobody
reads them as the author's words. Where a neighbouring passage covers the ayah
(27 in Ibn Kathir, 7 in As-Sa'di), the app opens that passage; `NOTICES` in the
build script lists each one. For the others the app says it has no tafsir.

The grammar book has nothing for 36:69. The publisher's file repeats the text of
36:70 there, so the build leaves it out (`MISPLACED` in the build script).

QuranEnc allows republishing only with the publisher, QuranEnc.com and the
version named. The library and the study panel show all three, in QuranEnc's own
words.

Quranpedia does not state which printed edition its text of Muqatil follows.

Two labels were wrong before December 2026. The Urdu text was labelled
Jalandhari; it is Abul A'la Maududi's. The Indonesian text did not match its
label; it is now the Ministry of Religious Affairs translation from QuranEnc.

### Rules for adding an edition

- Use only a source whose terms allow it, and record them here.
- Never correct, shorten or merge the text. Convert markup only.
- Check that every ayah has text, or that the app says when one has none.

### Chinese font

`NotoSansSC.ttf` holds only the characters both Chinese translations use plus
GB 2312, which takes it from 17.7 MB to 4.1 MB.
`tool/content/subset_chinese_font.py` makes it. Run it again after
changing a Chinese text or offering another one.
