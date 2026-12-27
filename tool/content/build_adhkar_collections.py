#!/usr/bin/env python3
"""Build the adhkar collections Tawaq shows beside Hisn al-Muslim.

Usage: python3 -I tool/content/build_adhkar_collections.py --sources DIR \
    --spelled-quran MUSHAF_READER/assets/jsons/quran_hafs.json

DIR holds the collected data and the publishers' own files:
  quran_duas.json, sunnah_duas.json          al-Qahtani, enc.islamhouse.com book 1170
  morning_evening_ibn_uthaymeen.json         enc.islamhouse.com book 12290
  ruqyah.json                                github.com/muslimpack/Ruqayyah
  raw/islamhouse/b1170_1.json                the publisher's paragraphs of book 1170

The result has the same two tables as hisn_elmoslem.db, so the app reads both
through one path. Arabic text, references and gradings are copied as published.
Quran text is never stored: `QuranText` and `QuranWords` markers point into the
bundled Quran, and `search` only holds an undiacritised key for finding items.
"""
import argparse
import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PACKAGE = ROOT / 'packages/hisn_elmoslem/assets/database'
OUTPUT = PACKAGE / 'collections.db'

# Item ids are the chapter id times 1000 plus the number in the source, so an
# item keeps its id when the file is built again. Hisn's own ids stay below.
CHAPTERS = [
    # id, order, collection, name, frequency
    (1201, 1001, 'ibnUthaymeen', 'الأذكار التي تقال صباحًا ومساءً', 'd'),
    (1001, 1002, 'quranDuas', 'أدعية من القرآن الكريم', None),
    (1101, 1003, 'sunnahDuas', 'أدعية من السنة النبوية', None),
    (1303, 1004, 'ruqyah', 'الرقية الشرعية الموجزة', None),
    (1302, 1005, 'ruqyah', 'الرقية الشرعية المتوسطة', None),
    (1301, 1006, 'ruqyah', 'الرقية الشرعية المطولة', None),
]
# The Quran chapter of the book ends with duas its author worded after an ayah.
# They are his words, so they are never shown or marked as Quran.
ADAPTED = range(49, 54)
# Left out because the source itself grades them weak. The app says so on the
# chapter, and docs/content-sources.md names them.
WEAK_RUQYAH = {171, 174}
COUNTS = {'ثلاث': 3, 'أربع': 4, 'سبع': 7, 'مائة': 100}
MARKS = re.compile(r'[\u064b-\u065f\u0670\u06d6-\u06ed\u0640]')
FOLD = str.maketrans('أإآٱىة', 'اااايه')


def plain(text):
    """The words of `text` without marks or punctuation, for searching."""
    return ' '.join(re.sub(r'[^\w\s]', ' ', MARKS.sub('', text)).split())


def letters(text):
    """What two spellings of one passage have in common, for checking."""
    return re.sub(r'[^\w]|[اويءئؤىٰ\d_]', '', MARKS.sub('', text).translate(FOLD))


def repeats(text):
    """The number of times a published item says to repeat it."""
    found = {COUNTS[word] for word in re.findall(
        r'\((ثلاث|أربع|سبع|مائة) مر(?:ات|ة)\)|السورة كاملة (ثلاث) مرات',
        MARKS.sub('', text)) for word in word if word}
    assert len(found) <= 1, text
    return found.pop() if found else 1


class Quran:
    def __init__(self, spelled):
        uthmani = sqlite3.connect(
            f'file:{PACKAGE / "quran.ar.uthmani.v2.db"}?mode=ro&immutable=1',
            uri=True)
        self.words = {(s, a): t.split(' ') for s, a, t in
                      uthmani.execute('SELECT sura, ayah, text FROM arabic_text')}
        self.spelled = {(row['sura_no'], row['aya_no']): row['aya_text_emlaey']
                        for row in json.loads(spelled.read_text())}

    def search(self, ranges):
        return plain(' '.join(self.spelled[s, a]
                              for s, first, last in ranges
                              for a in range(first, last + 1)))

    def excerpt(self, surah, start, start_word, end, end_word):
        parts = []
        for ayah in range(start, end + 1):
            words = self.words[surah, ayah]
            first = start_word - 1 if ayah == start else 0
            last = end_word if ayah == end else len(words)
            assert 0 <= first < last <= len(words)
            parts += words[first:last]
        return ' '.join(parts)


def ayat(*ranges):
    return 'QuranText[' + ','.join(f'({s}:{a}:{b})' for s, a, b in ranges) + ']'


def numbered(data, numbers, key='number'):
    """Every item of the book in its order, with those the research set aside."""
    items = sorted(data['items'] + data['leftOut'], key=lambda item: item[key])
    assert [item[key] for item in items] == list(numbers), 'items are missing'
    return items


def quran_duas(quran, items, paragraphs):
    for item in items:
        if item['number'] in ADAPTED:
            text, source = re.fullmatch(
                r'\d+-\s*\(\((.+)\)\)\[\d+\]\.\s*\[\d+\]\s*(مقتبس من .+)',
                paragraphs[item['sourceParagraph']]).groups()
            yield 1001, item['number'], text, 1, source, None, plain(text)
            continue
        surah = item['surah']
        start, end = item['ayahStart'], item['ayahEnd']
        printed = paragraphs[item['sourceParagraph']]
        source = re.search(r'سورة [^،]+،\s*الآي\D*\d+(?:\s*-\s*\d+)?\.?',
                           printed)
        words = item['wordRange']
        if item['number'] == 16:
            # The research could not place this one. The book quotes from
            # "anta waliyyuna" in 7:155 to "wa fil-akhirah" in 7:156.
            first, last = quran.words[7, 155], quran.words[7, 156]
            words = dict(
                startAyah=155,
                startWord=first.index('أَنتَ') + 1,
                endAyah=156,
                endWord=next(i for i, w in enumerate(last)
                             if letters(w) == letters('الآخرة')) + 1)
        if words:
            marker = (f'QuranWords[{surah}:{words["startAyah"]}:{words["startWord"]}'
                      f'-{words["endAyah"]}:{words["endWord"]}]')
            shown = quran.excerpt(surah, words['startAyah'], words['startWord'],
                                  words['endAyah'], words['endWord'])
        else:
            marker = ayat((surah, start, end))
            shown = ' '.join(' '.join(quran.words[surah, a])
                             for a in range(start, end + 1))
        quoted = re.sub(r'^\s*\d+\s*-', '', printed[:source.start()])
        if item['number'] in (16, 20):  # Opens with the author's "O Allah".
            quoted = quoted[quoted.rindex('((') :]
        assert letters(quoted) == letters(shown), (item['number'], quoted, shown)
        yield (1001, item['number'], marker, 1, source[0].strip(), 'قرآن',
               plain(quoted))


def sunnah_duas(items, paragraphs):
    for item in items:
        text, source = item['arabic'], item['sourceNoteAr']
        if item['number'] == 64:
            # Printed as two quotations with a footnote each. The research
            # left the second one inside the reference.
            printed = re.sub(r'^\s*\d+\s*-\s*', '', paragraphs[item['sourceParagraph']])
            first, second = re.match(
                r'\(\((.+?)\)\)\[26\]\s*،\s*\(\((.+?)\)\)\[27\]', printed).groups()
            text = f'{first}، {second}'
            source = source[source.index('يدل عليه'):]
        # Punctuation that closed the dua in the book, before its footnote.
        source = source.lstrip(' .،')
        yield 1101, item['number'], text, repeats(text), source, None, plain(text)


def ibn_uthaymeen(quran, items):
    number = 0
    for item in items:
        text = item['arabic']
        if not plain(text).replace('ثلاث مرات', '').strip():
            # A repetition the publisher prints without its dhikr. Nothing
            # says which dhikr it belongs to, so it is not guessed.
            print('left out, no dhikr:', item['sourceParagraph'], text)
            continue
        number += 1
        source, search = None, plain(text)
        quotation = re.fullmatch(r'\((.+)\)\. (.+)', text, re.S)
        ranges = {1: [(2, 255, 255)], 2: [(2, 285, 286)],
                  3: [(112, 1, 4), (113, 1, 5), (114, 1, 6)]}.get(number)
        count = repeats(text)
        if ranges and number < 3:
            quoted, source = quotation.groups()
            surah, first, last = ranges[0]
            shown = ' '.join(' '.join(quran.words[surah, a])
                             for a in range(first, last + 1))
            assert letters(quoted) == letters(shown), number
            text = ayat(*ranges)
        elif ranges:
            # The author names each surah by its first ayah.
            for (surah, _, _), opening in zip(
                    ranges, re.findall(r'\(([^()]+)\)', quotation[0])):
                assert letters(opening) == letters(' '.join(quran.words[surah, 1]))
            text = f'{ayat(*ranges)}\n{quotation[2]}'
        if ranges:
            search = quran.search(ranges)
        yield 1201, number, text, count, source, None, search


def ruqyah(quran, items):
    for item in items:
        if item['id'] in WEAK_RUQYAH:
            assert item['grading'] == 'ضعيف'
            assert not item['medium'] and not item['short']
            continue
        assert item['grading'] in ('قرآن', 'صحيح', 'حسن'), item['grading']
        ranges = [(r['surah'], r['ayahStart'], r['ayahEnd'])
                  for r in item.get('quran', [])]
        text = ayat(*ranges) if ranges else item['arabic'].strip()
        assert not (ranges and item.get('arabic'))
        yield (1301, item['id'], text, item['count'], item['source'],
               item['grading'],
               quran.search(ranges) if ranges else plain(text))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--sources', type=Path, required=True)
    parser.add_argument('--spelled-quran', type=Path, required=True,
                        help='assets/jsons/quran_hafs.json in a clone of mushaf_reader')
    options = parser.parse_args()
    sources = options.sources

    def load(name):
        return json.loads((sources / name).read_text())

    quran = Quran(options.spelled_quran)
    paragraphs = {row['id']: row['original_text'].strip()
                  for row in load('raw/islamhouse/b1170_1.json')['data']}
    ruqyah_items = numbered(load('ruqyah.json'), range(1, 193), key='id')
    rows = [
        *ibn_uthaymeen(quran, load('morning_evening_ibn_uthaymeen.json')['items']),
        *quran_duas(quran, numbered(load('quran_duas.json'), range(1, 54)), paragraphs),
        *sunnah_duas(numbered(load('sunnah_duas.json'), range(54, 150)), paragraphs),
        *ruqyah(quran, ruqyah_items),
    ]

    OUTPUT.unlink(missing_ok=True)
    db = sqlite3.connect(OUTPUT)
    db.executescript('''
        CREATE TABLE titles (id INTEGER PRIMARY KEY, "order" INTEGER NOT NULL,
          collection TEXT NOT NULL, name TEXT NOT NULL, freq TEXT, search TEXT NOT NULL);
        CREATE TABLE contents (id INTEGER PRIMARY KEY, "order" INTEGER NOT NULL,
          titleId INTEGER NOT NULL, content TEXT NOT NULL, count INTEGER NOT NULL,
          source TEXT, hokm TEXT, search TEXT NOT NULL);
        -- Chapters that repeat items of another chapter.
        CREATE TABLE excerpts (titleId INTEGER NOT NULL, contentId INTEGER NOT NULL,
          PRIMARY KEY (titleId, contentId)) WITHOUT ROWID;
        -- Words of the Quran passages in hisn_elmoslem.db, which has none.
        CREATE TABLE hisn_search (contentId INTEGER PRIMARY KEY, search TEXT NOT NULL);''')
    db.executemany('INSERT INTO titles VALUES (?, ?, ?, ?, ?, ?)',
                   [(i, o, c, n, f, plain(n)) for i, o, c, n, f in CHAPTERS])
    db.executemany(
        'INSERT INTO contents VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [(title * 1000 + number, number, title, text, count, source, grading, search)
         for title, number, text, count, source, grading, search in rows])
    db.executemany(
        'INSERT INTO excerpts VALUES (?, ?)',
        [(chapter, 1301 * 1000 + item['id']) for chapter, key in
         ((1302, 'medium'), (1303, 'short')) for item in ruqyah_items if item[key]])

    hisn = sqlite3.connect(
        f'file:{PACKAGE / "hisn_elmoslem.db"}?mode=ro&immutable=1', uri=True)
    for content_id, content in hisn.execute(
            "SELECT id, content FROM contents WHERE content LIKE '%QuranText%'"):
        db.execute('INSERT INTO hisn_search VALUES (?, ?)', (content_id, quran.search(
            [tuple(map(int, m)) for m in re.findall(r'\((\d+):(\d+):(\d+)\)', content)])))
    db.commit()
    db.execute('VACUUM')
    db.close()
    print(OUTPUT.relative_to(ROOT), OUTPUT.stat().st_size, 'bytes,', len(rows), 'items')


main()
