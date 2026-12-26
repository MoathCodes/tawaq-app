#!/usr/bin/env python3
"""Build the Quran edition packs Tawaq ships or hosts.

Usage: python3 -I tool/content/build_editions.py --sources DIR

DIR holds the publishers' files, unmodified:
  tafsir/_tafsircenter/quran.db     huggingface.co/datasets/tafsircenter/tafsir-mcp-data
  tafsir/muqatil/quranpedia-tafsir-book-27755.json.gz   quranpedia.net/dumps
  translations/<key>.json           CSV files from quranenc.com, as rows
  work/tanzil_<id>.txt              tanzil.net/trans
  work/tafseer_mouaser.db           the app's earlier Al-Muyassar database

Text is never edited. Tafsir Center's plain-text markers are written as the
same tags Quranpedia uses, so the app reads one kind of markup:
  {ayah}  -> <span class="book-ayah">   ¬note¥ -> a numbered footnote
"""
import argparse
import gzip
import hashlib
import html
import json
import re
import sqlite3
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUNDLED = ROOT / 'assets/database/quran'
HOSTED = ROOT / 'content/editions'
AYAT = 6236


# Tafsir Center's own notices that the author did not explain an ayah. Shown
# under his name they would read as his words, so they are never stored.
NOTICE = re.compile(r'لم يفسر(?:ها)?\s+(?:ابن كثير|المفسر|الشيخ)|المفسر لم يفسر')
VOWELS = re.compile('[\u064b-\u0652]')

# How many notices each book holds, and which of those ayat a neighbouring
# passage covers: it quotes the ayah, or it holds what the app's earlier edition
# gave for it. The app says it has no tafsir for the others.
NOTICES = {
    'ibnKathir': (43, {
        (7, 74): 73, (7, 75): 73, (7, 76): 73, (7, 174): 173, (9, 20): 19,
        (9, 21): 19, (9, 22): 19, (17, 87): 86, (23, 29): 28, (26, 138): 137,
        (26, 190): 191, (37, 13): 12, (37, 108): 107, (37, 109): 107,
        (37, 110): 107, (37, 111): 107, (37, 155): 156, (38, 75): 74,
        (38, 78): 77, (38, 81): 80, (44, 2): 3, (54, 39): 38, (74, 32): 33,
        (74, 46): 47, (84, 7): 8, (101, 2): 3, (113, 5): 4,
    }),
    'asSadi': (121, {
        (6, 89): 88, (6, 131): 130, (39, 14): 15, (55, 74): 76, (55, 75): 76,
        (56, 32): 33, (92, 17): 18,
    }),
}

# Ayat whose row in the publisher's file holds the text of another ayah. The
# app says it has nothing for them. In the grammar book, 36:69 repeats 36:70.
MISPLACED = {'irab': {(36, 69): (36, 70)}}


class Pack:
    """Mirror of EditionPackWriter in edition_pack.dart."""

    def __init__(self, path, edition, version):
        self.path, self.next_id = Path(path), 1
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.path.unlink(missing_ok=True)
        self.db = sqlite3.connect(self.path)
        self.db.executescript('''
            CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;
            CREATE TABLE passage (id INTEGER PRIMARY KEY, first INTEGER NOT NULL,
              last INTEGER NOT NULL, body NOT NULL, notes, volume INTEGER, page INTEGER);
            CREATE TABLE ayah (key INTEGER NOT NULL, ord INTEGER NOT NULL,
              passage INTEGER NOT NULL, PRIMARY KEY (key, ord)) WITHOUT ROWID;''')
        self.db.executemany('INSERT INTO meta VALUES (?, ?)',
                            [('schema', '1'), ('id', edition), ('version', version)])

    @staticmethod
    def encode(text):
        if text is None:
            return None
        raw = text.encode()
        packed = zlib.compress(raw, 9)
        return packed if len(packed) < len(raw) else text

    def add(self, sura, first, last, text, notes=None, volume=None, page=None):
        self.db.execute('INSERT INTO passage VALUES (?, ?, ?, ?, ?, ?, ?)',
                        (self.next_id, sura * 1000 + first, sura * 1000 + last,
                         self.encode(text), self.encode(notes), volume, page))
        self.next_id += 1
        return self.next_id - 1

    def link(self, sura, aya, order, passage):
        self.db.execute('INSERT INTO ayah VALUES (?, ?, ?)', (sura * 1000 + aya, order, passage))

    def finish(self):
        self.db.commit()
        covered = self.db.execute('SELECT COUNT(DISTINCT key) FROM ayah').fetchone()[0]
        # Long texts waste most of a large page, one-line texts of a small one.
        average = self.db.execute('SELECT AVG(LENGTH(CAST(body AS BLOB))) FROM passage')
        self.db.execute(f'PRAGMA page_size = {512 if average.fetchone()[0] > 400 else 4096}')
        self.db.execute('VACUUM')
        self.db.close()
        data = self.path.read_bytes()
        info = {'path': str(self.path.relative_to(ROOT)), 'ayat': covered, 'bytes': len(data),
                'sha256': hashlib.sha256(data).hexdigest()}
        print(json.dumps(info))
        return info


def tafsir_center_markup(text):
    """Write Tafsir Center's markers as tags without touching the words."""
    notes = []

    def note(match):
        notes.append(html.escape(match.group(1).strip(), quote=False))
        return f'\x00{len(notes)}\x01'

    text = re.sub(r'<+br\s*/?>', '\n', text.replace('\ufeff', '').replace('\r', ''))
    text = html.unescape(re.sub(r'</?(?:p|div)\b[^>]*>', '', text))
    text = re.sub(r'¬([^¬¥]*)¥', note, text)
    # A few notes are cut in two by a row boundary: one row opens the note and
    # the next closes it. "(¬" has no note at all, only a leftover mark.
    text = re.sub(r'^([^¬¥]*)¥', note, text.replace('(¬)', '').replace('(¬', '('))
    text = re.sub(r'¬([^¬¥\n]*)', note, text)
    text = html.escape(text, quote=False)
    text = re.sub(r'_([^_\n]+)_', r'<strong>\1</strong>', text)
    text = re.sub(r'\n\s*\n+', '\n', text).strip()
    text = re.sub('\x00(\\d+)\x01', r'<a class="foot-note">(\1)</a>', text)
    if notes:
        body = '<br>'.join(f'({i}) {value}' for i, value in enumerate(notes, 1))
        text += f'<div class="foot-notes">{body}</div>'
    text = re.sub(r'\{([^{}]*)\}', r'<span class="book-ayah">\1</span>', text)
    # A quotation that runs into the next row leaves one brace on each side.
    text = text.replace('{', '\ufd3f').replace('}', '\ufd3e')
    return text


def grouped(pack, rows):
    """Store equal text on consecutive ayat once, linked from each.

    Tafsir Center leaves an ayah blank when the next row explains both: its
    37:25 is blank and its 37:26 opens by quoting 37:25.
    """
    rows = sorted(rows)
    for i in range(len(rows) - 2, -1, -1):
        if rows[i][2] == '' and rows[i + 1][0] == rows[i][0]:
            rows[i] = (*rows[i][:2], rows[i + 1][2])
    i = 0
    while i < len(rows):
        sura, first, text = rows[i]
        j = i
        while (j + 1 < len(rows) and rows[j + 1][0] == sura
               and rows[j + 1][1] == rows[j][1] + 1 and rows[j + 1][2] == text):
            j += 1
        if text:
            passage = pack.add(sura, first, rows[j][1], text)
            for k in range(i, j + 1):
                pack.link(sura, rows[k][1], 0, passage)
        i = j + 1
    return pack.finish()


def tafsir_center(source, out, edition, table, columns, version):
    # A released app keeps asking for the file it knows, so hosted packs carry
    # their version in the name and are never overwritten.
    name = edition if out == BUNDLED else f'{edition}-{version}'
    db = sqlite3.connect(f'file:{source}/tafsir/_tafsircenter/quran.db?mode=ro', uri=True)
    rows = [(int(s), int(a), tafsir_center_markup(t or ''))
            for s, a, t in db.execute(f'SELECT {columns} FROM {table}')]
    assert len({r[:2] for r in rows}) == AYAT, (edition, len(rows))
    count, links = NOTICES.get(edition, (0, {}))
    texts = {r[:2]: r[2] for r in rows}
    notices = {k for k, t in texts.items() if NOTICE.search(VOWELS.sub('', t))}
    assert len(notices) == count and links.keys() <= notices, (edition, len(notices))
    rows = [(s, a, t if (s, a) not in notices else texts.get((s, links.get((s, a)))))
            for s, a, t in rows]
    misplaced = MISPLACED.get(edition, {})
    assert all(texts[k] == texts[other] for k, other in misplaced.items()), edition
    # None, unlike a blank row, is never filled from the next one.
    rows = [(s, a, None if (s, a) in misplaced else t) for s, a, t in rows]
    return grouped(Pack(out / f'{name}.db', edition, version), rows)


def muyassar(source):
    db = sqlite3.connect(f'file:{source}/work/tafseer_mouaser.db?mode=ro', uri=True)
    rows = [tuple(r) for r in db.execute('SELECT sura_no, aya_no, aya_tafseer FROM tafseer')]
    assert len(rows) == AYAT
    return grouped(Pack(BUNDLED / 'tafseerMouaser.db', 'tafseerMouaser', '1'), rows)


def quranpedia(source, edition, relative, starts):
    """Same rules as convertQuranpediaDump in quranpedia_dump.dart."""
    data = json.load(gzip.open(source / relative))
    pack = Pack(BUNDLED / f'{edition}.db', edition, data['license']['version'])
    seen = {}
    for row in sorted(data['ayahs'], key=lambda r: (r['surah'], r['ayah'])):
        sura, aya, order, linked = row['surah'], row['ayah'], 0, set()
        for content in row['content']:
            text = (content.get('text') or '').strip()
            if not text:
                continue
            numbers = [int(n) for n in re.findall(r'\d+', str(content.get('ayahs') or ''))]
            key = (sura, tuple(numbers), text)
            if key not in seen:
                first, last = ayah_range(numbers, sura, aya, starts)
                seen[key] = pack.add(sura, first, last, text, None,
                                     positive(content.get('part')), positive(content.get('page')))
            if seen[key] not in linked:
                linked.add(seen[key])
                pack.link(sura, aya, order, seen[key])
                order += 1
    return pack.finish()


def positive(value):
    try:
        return int(value) if int(value) > 0 else None
    except (TypeError, ValueError):
        return None


def ayah_range(numbers, sura, aya, starts):
    """Numbers usually count from the start of the Quran, sometimes the surah."""
    if not numbers:
        return aya, aya
    start, end = starts[sura], starts[sura + 1]
    if start + aya in numbers and all(start < n <= end for n in numbers):
        numbers = [n - start for n in numbers]
    elif aya not in numbers or max(numbers) > end - start:
        return aya, aya
    return min(numbers), max(numbers)


def quranenc(source, edition, key):
    data = json.load(open(source / f'translations/{key}.json', encoding='utf-8'))
    assert len(data['ayat']) == AYAT
    pack = Pack(BUNDLED / f'{edition}.db', edition, data['version'])
    for row in data['ayat']:
        sura, aya = int(row['sura']), int(row['aya'])
        notes = (row.get('footnotes') or '').strip() or None
        pack.link(sura, aya, 0, pack.add(sura, aya, aya, row['translation'].strip(), notes))
    return pack.finish()


def tanzil(source, edition, key):
    text = open(source / f'work/tanzil_{key}.txt', encoding='utf-8').read()
    version = re.search(r'#\s+Last Update:\s*(.+)', text).group(1).strip()
    rows = re.findall(r'^(\d+)\|(\d+)\|(.*)$', text, re.M)
    assert len(rows) == AYAT
    pack = Pack(BUNDLED / f'{edition}.db', edition, version)
    for sura, aya, line in rows:
        sura, aya = int(sura), int(aya)
        pack.link(sura, aya, 0, pack.add(sura, aya, aya, line.strip()))
    return pack.finish()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--sources', type=Path, required=True)
    source = parser.parse_args().sources

    db = sqlite3.connect(f'file:{source}/tafsir/_tafsircenter/quran.db?mode=ro', uri=True)
    counts = {}
    for sura, _ in db.execute('SELECT sura, aya FROM tafsir_saadi'):
        counts[int(sura)] = counts.get(int(sura), 0) + 1
    starts, total = {}, 0
    for sura in range(1, 116):
        starts[sura] = total
        total += counts.get(sura, 0)
    assert total == AYAT

    revision = '2026-12-26'
    center = 'sura, aya, tafsir'
    muyassar(source)
    tafsir_center(source, BUNDLED, 'baghawi', 'tafsir_baghawy', center, revision)
    tafsir_center(source, BUNDLED, 'ibnKathir', 'tafsir_katheer', center, revision)
    tafsir_center(source, BUNDLED, 'asSadi', 'tafsir_saadi', center, revision)
    tafsir_center(source, BUNDLED, 'mukhtasar', 'QuranTafseer',
                  'surahNo, ayahNo, Mukhtasarar', revision)
    quranpedia(source, 'muqatil', 'tafsir/muqatil/quranpedia-tafsir-book-27755.json.gz', starts)
    for edition, key in {'saheehInternational': 'english_saheeh', 'spanish': 'spanish_garcia',
                         'indonesian': 'indonesian_affairs', 'chinese': 'chinese_makin'}.items():
        quranenc(source, edition, key)
    for edition, key in {'bengali': 'bn.bengali', 'french': 'fr.hamidullah',
                         'russian': 'ru.kuliev', 'swedish': 'sv.bernstrom',
                         'turkish': 'tr.diyanet', 'urdu': 'ur.maududi'}.items():
        tanzil(source, edition, key)
    tafsir_center(source, HOSTED, 'jamiAlBayan', 'tafsir_tabary', center, revision)
    tafsir_center(source, HOSTED, 'irab', 'ayah_content_irab', 'surahNo, ayahNo, irabAyah1',
                  f'{revision}.2')


if __name__ == '__main__':
    main()
