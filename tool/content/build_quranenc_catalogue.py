#!/usr/bin/env python3
"""Write the list of QuranEnc translations the app offers for download.

Usage: python3 -I tool/content/build_quranenc_catalogue.py ENGLISH_JSON ARABIC_JSON

The two files are QuranEnc's own list in each interface language:
  https://quranenc.com/api/v1/translations/list?localization=en
  https://quranenc.com/api/v1/translations/list?localization=ar
"""
import json
import re
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / \
    'lib/feature/quran/domain/editions/quran_enc_catalogue.dart'
# Shipped in the app, so listed in translation_catalogue.dart.
BUNDLED = {'english_saheeh', 'spanish_garcia', 'indonesian_affairs', 'chinese_makin'}


def load(path):
    data = json.load(open(path, encoding='utf-8'))
    return data.get('translations') or data['api_list']


def split(title, word):
    """'French Translation - Rachid Maach' -> ('French', 'Rachid Maach')."""
    head, _, name = re.sub(r'\s+', ' ', title).partition(' - ')
    language = re.sub(r'\s+', ' ', re.sub(word, '', head, flags=re.I)).strip()
    return language, name.strip()


def quote(text):
    return "'" + text.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


def credit(row):
    """The publisher's own words. Republishing requires naming it."""
    return quote(re.sub(r'\s+', ' ', row['description']).strip())


def main():
    english, arabic = load(sys.argv[1]), {r['key']: r for r in load(sys.argv[2])}
    out = ["import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';", '',
           '// Written by tool/content/build_quranenc_catalogue.py. Do not edit.', '',
           "/// QuranEnc's translations that are not already shipped in the app.",
           'const quranEncCatalogue = <QuranEdition>[']
    rows = [r for r in english if r['key'] not in BUNDLED]
    for row in sorted(rows, key=lambda r: split(r['title'], 'translation')):
        key = row['key']
        language, name = split(row['title'], 'translation')
        ar_language, ar_name = split(arabic[key]['title'], '^الترجمة')
        out += ['  QuranEdition(', f'    id: {quote(key)},', '    kind: .translation,',
                '    publisher: .quranEnc,', f'    sourceKey: {quote(key)},',
                f'    arabicName: {quote(ar_name or ar_language)},',
                f'    englishName: {quote(name or language)},',
                f'    arabicLanguage: {quote(ar_language)},',
                f'    englishLanguage: {quote(language)},',
                f"    arabicCredit: {credit(arabic[key])},",
                f"    englishCredit: {credit(row)},",
                f"    languageCode: {quote(row['language_iso_code'])},",
                f"    isRtl: {'true' if row['direction'] == 'rtl' else 'false'},",
                f"    bytes: {row['csv_size']},", '  ),']
    OUT.write_text('\n'.join(out + ['];', '']), encoding='utf-8')
    print(len(rows), 'translations')


if __name__ == '__main__':
    main()
