"""Cuts the Chinese font down to the characters Tawaq can show.

Noto Sans SC covers 30,000 characters and weighs 17 MB. The app uses it only
for the Chinese translations, so this keeps everything they use plus all of
GB 2312, the everyday simplified Chinese set.

    python3 -I tool/content/subset_chinese_font.py --font NotoSansSC.ttf \\
        --csv chinese_suliman.csv

Needs fonttools (`pyftsubset`). Take the full font from Google Fonts, and the
CSV file of every Chinese translation the app offers to download from QuranEnc.
"""

import argparse
import sqlite3
import subprocess
import zlib
from pathlib import Path

from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/fonts/Noto_Sans_SC/NotoSansSC.ttf'


def text(value):
    return zlib.decompress(value).decode() if isinstance(value, bytes) else value or ''


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--font', type=Path, required=True)
    parser.add_argument('--csv', type=Path, required=True, nargs='+')
    arguments = parser.parse_args()
    font = arguments.font
    pack = sqlite3.connect(ROOT / 'assets/database/quran/chinese.db')
    used = {char for path in arguments.csv for char in path.read_text(encoding='utf-8-sig')}
    for row in pack.execute('SELECT * FROM passage'):
        for value in row:
            if isinstance(value, (bytes, str)):
                used |= set(text(value))
    translations = {char for char in used if '\u3400' <= char <= '\u9fff'}
    for first in range(0xA1, 0xF8):
        for second in range(0xA1, 0xFF):
            used.add(bytes([first, second]).decode('gb2312', 'ignore'))
    used |= {chr(code) for code in range(0x20, 0x250)}
    used = {char for char in used if char.isprintable()} | {'\u3000'}
    characters = OUT.with_suffix('.txt')
    characters.write_text(''.join(sorted(used)))
    partial = OUT.with_suffix('.partial')
    try:
        subprocess.run(
            ['pyftsubset', font, f'--text-file={characters}', f'--output-file={partial}',
             '--layout-features=*', '--name-IDs=*', '--notdef-outline'],
            check=True,
        )
        missing = translations - {chr(code) for code in TTFont(partial).getBestCmap()}
        assert not missing, f'The font has no {"".join(sorted(missing))}'
        partial.replace(OUT)
    finally:
        characters.unlink()
        partial.unlink(missing_ok=True)
    print(f'{len(used)} characters, {OUT.stat().st_size / 1e6:.1f} MB')


if __name__ == '__main__':
    main()
