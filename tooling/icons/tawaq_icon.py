#!/usr/bin/env python3
"""Draws every Tawaq icon from mark.json (shapes) and themes.json (colours).

  python3 tawaq_icon.py --install                 every icon file of this repository
  python3 tawaq_icon.py --out DIR                 all themes and the tray files
  python3 tawaq_icon.py --out DIR --theme sage-light --theme oxblood
  python3 tawaq_icon.py --out DIR --colours name '#tile' '#letter' '#dots'

Needs numpy, Pillow and rsvg-convert. About 25 seconds for everything.

Carved look: each stroke is its own block. Every point takes the slope of its
nearest edge, so two walls meet on one sharp ridge. Light comes from the upper
left. From 48 px up icons are carved; below that they are flat, because the
ridges can no longer be seen. Same outline in both.
"""
import argparse, io, json, math, re, shutil, subprocess, tempfile
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter, PngImagePlugin

HERE = Path(__file__).resolve().parent
SHAPES = json.loads((HERE / 'mark.json').read_text())
CONFIG = json.loads((HERE / 'themes.json').read_text())
THEMES = CONFIG['themes']
N = 2048                      # working size
K = .71                       # mark size inside a 100-unit icon
OX, OY = 50 - 48.2 * K, 50 - 43.2 * K
SIZES = (16, 18, 20, 22, 24, 32, 40, 48, 64, 128, 256, 512, 1024)
CARVED_FROM = 48
ICO = (16, 20, 24, 32, 40, 48, 64, 128, 256)
SVG = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" width="{w}" height="{w}">{body}</svg>'


def tile_path():
    f = lambda t: math.copysign(abs(t) ** .4, t)
    return 'M' + 'L'.join(f'{50 + 46.5 * f(math.cos(a)):.2f} {50 + 46.5 * f(math.sin(a)):.2f}'
                          for a in (math.radians(i) for i in range(360))) + 'Z'


def png(svg, size):
    r = subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size)], input=svg.encode(), capture_output=True, check=True)
    return Image.open(io.BytesIO(r.stdout)).convert('RGBA')


def flat(theme, small=False, title=True, box='0 0 100 100'):
    s = SHAPES['small' if small else 'mark']
    body = ('<title>Tawaq</title>' if title else '') + f'<path fill="{theme["tile"]}" d="{tile_path()}"/>'
    body += f'<g transform="translate({OX:.3f} {OY:.3f}) scale({K})"><path fill="{theme["letter"]}" d="{s["bowl"]}{s["blade"]}{s["leaf"]}"/>'
    body += f'<path fill="{theme["dots"]}" d="{s["dot1"]}{s["dot2"]}"/></g>'
    return SVG.format(box=box, w=1024, body=body)


# ---------------------------------------------------------------- carving
def sample(path, step=.06):
    """One closed outline made of M L C A Z, as a dense list of points."""
    pts = []
    for c, a in re.findall(r'([MLCAZ])([^MLCAZ]*)', path):
        n = [float(z) for z in re.findall(r'-?\d*\.?\d+(?:e-?\d+)?', a)]
        if c == 'M':
            pts = [(n[0], n[1])]
        elif c in 'LZ':
            s, e = pts[-1], (pts[0] if c == 'Z' else (n[0], n[1]))
            m = max(1, int(math.dist(s, e) / step))
            pts += [(s[0] + (e[0] - s[0]) * i / m, s[1] + (e[1] - s[1]) * i / m) for i in range(1, m + 1)]
        elif c == 'C':
            p = [pts[-1], *zip(n[::2], n[1::2])]
            m = max(8, int(sum(math.dist(p[i], p[i + 1]) for i in range(3)) / step))
            for i in range(1, m + 1):
                t = i / m
                w = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
                pts.append(tuple(sum(w[j] * p[j][k] for j in range(4)) for k in (0, 1)))
        elif c == 'A':
            r, _, _, large, sweep, ex, ey = n
            s = pts[-1]; d = math.dist(s, (ex, ey)); r = max(r, d / 2)
            h = math.sqrt(max(0, r * r - d * d / 4)); k = 1 if large != sweep else -1
            o = ((s[0] + ex) / 2 - k * h * (ey - s[1]) / d, (s[1] + ey) / 2 + k * h * (ex - s[0]) / d)
            a0, a1 = math.atan2(s[1] - o[1], s[0] - o[0]), math.atan2(ey - o[1], ex - o[0])
            if sweep and a1 < a0: a1 += 2 * math.pi
            if not sweep and a1 > a0: a1 -= 2 * math.pi
            m = max(2, int(abs(a1 - a0) * r / step))
            pts += [(o[0] + r * math.cos(a0 + (a1 - a0) * i / m), o[1] + r * math.sin(a0 + (a1 - a0) * i / m)) for i in range(1, m + 1)]
    return np.array(pts[:-1])


def slopes(path):
    """Direction from the nearest edge for each pixel of one stroke (jump flooding)."""
    l = (sample(path) * K + [OX, OY]) * N / 100
    l = l[np.linalg.norm(l - np.roll(l, 1, 0), axis=1) > 1e-6]
    f, b = np.roll(l, -1, 0) - l, l - np.roll(l, 1, 0)
    f /= np.linalg.norm(f, axis=1, keepdims=True); b /= np.linalg.norm(b, axis=1, keepdims=True)
    ok = (f * b).sum(1) > .985                       # a corner belongs to neither edge
    t = f + b; t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    P, tan = l[ok].astype(np.float32), t[ok].astype(np.float32)
    x0, y0 = np.floor(l.min(0)).astype(int) - 2
    x1, y1 = np.ceil(l.max(0)).astype(int) + 2
    W, H = x1 - x0, y1 - y0
    qx, qy = P[:, 0] - x0, P[:, 1] - y0
    seed = np.full((H, W), -1, np.int32); seed[qy.astype(int), qx.astype(int)] = np.arange(len(P))
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx += .5; yy += .5
    far = np.float32(1e12)
    best = np.where(seed >= 0, (qx[seed] - xx) ** 2 + (qy[seed] - yy) ** 2, far)
    k = 2 ** int(math.log2(max(W, H) / 2)); steps = []
    while k >= 1: steps.append(k); k //= 2
    for k in steps + [2, 1]:
        for dy in (-k, 0, k):
            for dx in (-k, 0, k):
                if (not dx and not dy) or abs(dx) >= W or abs(dy) >= H: continue
                a = (slice(max(0, dy), H + min(0, dy)), slice(max(0, dx), W + min(0, dx)))
                c = seed[slice(max(0, -dy), H + min(0, -dy)), slice(max(0, -dx), W + min(0, -dx))]
                d = np.where(c >= 0, (qx[c] - xx[a]) ** 2 + (qy[c] - yy[a]) ** 2, far)
                m = d < best[a]; best[a] = np.where(m, d, best[a]); seed[a] = np.where(m, c, seed[a])
    nx, ny = -tan[seed][..., 1], tan[seed][..., 0]
    s = np.sign(nx * (xx - qx[seed]) + ny * (yy - qy[seed])); s[s == 0] = 1
    return x0, y0, nx * s, ny * s


class Carver:
    def __init__(self):
        s = SHAPES['mark']; paths = [s[k] for k in ('bowl', 'blade', 'leaf', 'dot1', 'dot2')]
        with ProcessPoolExecutor(5) as pool: parts = list(pool.map(slopes, paths))
        nx = np.zeros((N, N), np.float32); ny = nx.copy(); masks = []
        for p, (x0, y0, a, b) in zip(paths, parts):
            g = f'<g transform="translate({OX} {OY}) scale({K})"><path d="{p}"/></g>'
            m = np.asarray(png(SVG.format(box='0 0 100 100', w=100, body=g), N))[:, :, 3].astype(np.float32) / 255
            box = (slice(y0, y0 + a.shape[0]), slice(x0, x0 + a.shape[1])); inside = m[box] > 0
            nx[box] = np.where(inside, a, nx[box]); ny[box] = np.where(inside, b, ny[box]); masks.append(m)
        self.light = (nx * .60 + ny * .80)[..., None]
        self.body, self.dots = sum(masks[:3])[..., None], sum(masks[3:])[..., None]
        every = np.clip(self.body + self.dots, 0, 1)[..., 0]
        soft = Image.fromarray((every * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(N * .0045))
        soft = np.roll(np.asarray(soft).astype(np.float32) / 255, (int(N * .0045), int(N * .0025)), (0, 1))
        self.shadow = soft[..., None]
        self.tile = np.asarray(png(SVG.format(box='0 0 100 100', w=100, body=f'<path d="{tile_path()}"/>'), N))[:, :, 3]

    def shade(self, c, depth=.27):
        l = self.light
        up, down = (depth * 1.02, depth * 1.5) if c.mean() < 90 else (depth * .40, depth * 1.25)
        return np.where(l > 0, c + (255 - c) * l * up, c * (1 + l * down * np.array([.82, 1, 1.22], np.float32)))

    def draw(self, theme):
        rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
        im = rgb(theme['tile']) * (1 - .34 * self.shadow)
        im = im * (1 - self.body) + self.shade(rgb(theme['letter'])) * self.body
        im = im * (1 - self.dots) + self.shade(rgb(theme['dots'])) * self.dots
        return Image.fromarray(np.dstack([np.clip(im, 0, 255).astype(np.uint8), self.tile]), 'RGBA')


def write_theme(out, name, theme, carver):
    d = out / 'themes' / name; d.mkdir(parents=True, exist_ok=True)
    (d / 'flat.svg').write_text(flat(theme)); big = carver.draw(theme); img = {}
    for z in SIZES:
        img[z] = big.resize((z, z), Image.LANCZOS) if z >= CARVED_FROM else png(flat(theme, small=z <= 24), z)
        img[z].save(d / f'{z}.png')
    img[256].save(d / 'icon.ico', format='ICO', sizes=[(z, z) for z in ICO], append_images=[img[z] for z in ICO if z != 256])


# ---------------------------------------------------------------- tray
def tray(out):
    """One-colour shapes for panels, with the same names and roles as the app's current tray files."""
    d = out / 'tray'; d.mkdir(parents=True, exist_ok=True); s = SHAPES['small']; p = ''.join(s.values())
    r = 21; x, y, w = -8, -9, 112                    # alert: a filled plate with the mark cut out
    plate = (f'M{x+r} {y}H{x+w-r}A{r} {r} 0 0 1 {x+w} {y+r}V{y+w-r}A{r} {r} 0 0 1 {x+w-r} {y+w}H{x+r}A{r} {r} 0 0 1 {x} {y+w-r}V{y+r}A{r} {r} 0 0 1 {x+r} {y}Z')
    style = '<style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#a67a32}</style>'
    shape = {'': ('0 -5 96 96', p), '_alert': (f'{x-2} {y-2} {w+4} {w+4}', plate + p)}
    for suffix, (box, path) in shape.items():
        one = f'<path class="ColorScheme-Text" fill="currentColor" fill-rule="evenodd" d="{path}"/>'
        (d / f'tawaq_tray{suffix}-symbolic.svg').write_text(SVG.format(box=box, w=64, body=style + one) + '\n')
        black = SVG.format(box=box, w=64, body=f'<path fill-rule="evenodd" d="{path}"/>')
        for z in (18, 36, 54): png(black, z).save(d / f'tray_template{suffix}{"" if z == 18 else f"@{z // 18}x"}.png')


# ---------------------------------------------------------------- the app
APP_SIZES = (16, 32, 48, 64, 128, 256, 512)       # also every size of the Linux launcher icon
WINDOW_ICO = (16, 20, 24, 32, 40, 48, 64, 96)     # title bar and taskbar, up to 300% scaling
TRAY_ICO = (16, 20, 24, 32, 40, 48)
MAC_SIZES = (16, 32, 64, 128, 256, 512, 1024)
MAC_TILE = 824 / 1024                             # Apple's icon grid leaves this much for the tile


def write_ico(path, images):
    big = images[max(images)]
    big.save(path, format='ICO', sizes=[(z, z) for z in images], append_images=[i for i in images.values() if i is not big])


def app_images(theme, carver, sizes):
    big = carver.draw(theme)
    return {z: big.resize((z, z), Image.LANCZOS) if z >= CARVED_FROM else png(flat(theme, small=z <= 24), z) for z in sizes}


def alert_colours(theme):
    """The tray while a prayer alert sounds: the accent fills the tile and the mark is cut out of it."""
    return {'tile': theme['dots'], 'letter': theme['tile'], 'dots': theme['tile']}


def mac_images(theme, carver):
    """The Dock expects empty space around the tile, which the other systems do not."""
    side = 93 / MAC_TILE; edge = (side - 100) / 2
    big = carver.draw(theme); pad = round(N * edge / 100)
    wide = Image.new('RGBA', (N + 2 * pad,) * 2); wide.paste(big, (pad, pad))
    box = f'{-edge} {-edge} {side} {side}'
    return {z: wide.resize((z, z), Image.LANCZOS) if z >= CARVED_FROM else png(flat(theme, small=z <= 24, box=box), z) for z in MAC_SIZES}


def dart_path(path):
    out = []
    for c, a in re.findall(r'([MLCAZ])([^MLCAZ]*)', path):
        n = [f'{float(z):.3f}'.rstrip('0').rstrip('.') for z in re.findall(r'-?\d*\.?\d+(?:e-?\d+)?', a)]
        if c in 'ML': out.append(f"{'moveTo' if c == 'M' else 'lineTo'}({n[0]}, {n[1]})")
        elif c == 'C': out.append(f"cubicTo({', '.join(n)})")
        elif c == 'A':
            large = ', largeArc: true' if n[3] == '1' else ''; back = '' if n[4] == '1' else ', clockwise: false'
            out.append(f'arcToPoint(const Offset({n[5]}, {n[6]}), radius: const Radius.circular({n[0]}){large}{back})')
        else: out.append('close()')
    return ''.join(f'\n  ..{line}' for line in out)


def dart_name(theme): return re.sub(r'-(.)', lambda m: m[1].upper(), theme)


def dart_source():
    """The colours and outlines the app draws itself, so that they cannot differ from the pictures."""
    colour = lambda h: f'Color(0xFF{h[1:].upper()})'
    values = ',\n\n'.join(
        f"  /// The `{t}` icon.\n  {dart_name(t)}('{t}', tile: {colour(THEMES[t]['tile'])}, letter: {colour(THEMES[t]['letter'])}, dots: {colour(THEMES[t]['dots'])},)"
        for t in CONFIG['app'])
    paths = ''.join(
        f'\n/// {about}\nfinal {name} = Path(){dart_path("".join(SHAPES[shape][k] for k in keys))};\n'
        for name, about, shape, keys in (
            ('tawaqLetter', 'The three strokes of the mark.', 'mark', ('bowl', 'blade', 'leaf')),
            ('tawaqDots', 'The two dots of the mark.', 'mark', ('dot1', 'dot2')),
            ('tawaqSmallMark', 'The whole mark, with thicker strokes and larger dots for small sizes.', 'small', tuple(SHAPES['small']))))
    return f"""// Generated by tooling/icons/tawaq_icon.py from mark.json and themes.json. Do not edit.
import 'package:flutter/painting.dart';

/// The app icons that Tawaq carries, one for each look a person can pick.
enum AppIcon {{
{values};

  const new(this.id, {{required this.tile, required this.letter, required this.dots}});

  /// The icon of the installed app, before a person picks a look.
  static const standard = {dart_name(CONFIG['default'])};

  /// The start of its file names in `assets/app_icons/`.
  final String id;

  /// The ground.
  final Color tile;

  /// The three strokes.
  final Color letter;

  /// The two dots.
  final Color dots;
}}

/// Places the outlines below in a square icon of 100 units.
const double tawaqMarkScale = {K};

/// Where the outlines start in a square icon of 100 units.
const tawaqMarkOffset = Offset({OX:.3f}, {OY:.3f});
{paths}"""


def install(repo):
    # The app replaces a launcher icon only when it finds this inside.
    signed = PngImagePlugin.PngInfo(); signed.add_text('Software', 'Tawaq')
    carver = Carver(); put = lambda path: (path.parent.mkdir(parents=True, exist_ok=True), path)[1]
    assets = repo / 'assets/app_icons'; shutil.rmtree(assets, ignore_errors=True)
    for name in CONFIG['app']:
        theme = THEMES[name]; images = app_images(theme, carver, sorted({*APP_SIZES, *WINDOW_ICO}))
        for z in APP_SIZES: images[z].save(put(assets / f'{name}-{z}.png'), pnginfo=signed)
        write_ico(assets / f'{name}.ico', {z: images[z] for z in WINDOW_ICO})
        for suffix, colours in (('tray', theme), ('tray-alert', alert_colours(theme))):
            write_ico(assets / f'{name}-{suffix}.ico', {z: png(flat(colours, small=True), z) for z in TRAY_ICO})
    default = THEMES[CONFIG['default']]
    for z in APP_SIZES: shutil.copyfile(assets / f"{CONFIG['default']}-{z}.png", put(repo / f'linux/icons/hicolor/{z}x{z}/apps/tawaq.png'))
    write_ico(put(repo / 'windows/runner/resources/app_icon.ico'), app_images(default, carver, ICO))
    for z, image in mac_images(default, carver).items():
        image.save(put(repo / f'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{z}.png'))
    with tempfile.TemporaryDirectory() as tmp:
        tray(Path(tmp)); drawn = Path(tmp) / 'tray'
        for suffix in ('', '_alert'):
            shutil.copyfile(drawn / f'tawaq_tray{suffix}-symbolic.svg', put(repo / f'assets/images/tawaq_tray{suffix}-symbolic.svg'))
            shutil.copyfile(drawn / f'tray_template{suffix}@2x.png', repo / f'assets/images/tray_template{suffix}.png')
    source = put(repo / 'lib/theme/tawaq_icon_art.dart'); source.write_text(dart_source())
    if shutil.which('fvm'): subprocess.run(['fvm', 'dart', 'format', str(source)], cwd=HERE, check=True, capture_output=True)


def main():
    a = argparse.ArgumentParser(); goal = a.add_mutually_exclusive_group(required=True)
    goal.add_argument('--out', type=Path); goal.add_argument('--install', action='store_true')
    a.add_argument('--theme', action='append'); a.add_argument('--colours', nargs=4, metavar=('NAME', 'TILE', 'LETTER', 'DOTS'))
    a = a.parse_args()
    if a.install: return install(HERE.parents[1])
    todo = THEMES if not a.theme else {k: THEMES[k] for k in a.theme}
    if a.colours: todo = {a.colours[0]: dict(zip(('tile', 'letter', 'dots'), a.colours[1:]))}
    carver = Carver()
    with ThreadPoolExecutor(3) as pool: list(pool.map(lambda kv: write_theme(a.out, *kv, carver), todo.items()))
    if not a.theme and not a.colours: tray(a.out)


if __name__ == '__main__':
    main()
