#!/usr/bin/env python3
"""Make the face's bitmap fonts at each screen's exact sizes, or check the ones committed.

    python3 tools/make-fonts.py            (make fonts; needs ttf2bmp)
    python3 tools/make-fonts.py --check    (make check-fonts; pure Python, no SDK, no font tools)

The design sizes its text to fit boxes: the time to its box or to the room left of the timeline
(design/DESIGN.md sections 4.2 and 8.3), the info box's rows to the box's height (6.2). Those sizes
are not one reference size times the screen's: the rectangular screens have proportions of their own,
and the vertical time fits a width the bezel decides. So this script repeats the design's sizing for
every screen, which garmin-font-scaler's single factor cannot, and calls ttf2bmp itself. The face
draws at the sizes it finds in the fonts; source/utils/Layout.mc only places them.

What it writes, for each family of SCREENS: resources-<family>/fonts/, with fonts.xml and a .fnt and
.png per font; then fonts.sha256 and the size table in docs/fonts.md. There is no unqualified copy:
a product of another family fails to compile, rather than draw at another screen's sizes.

After ttf2bmp, each .fnt has its advances set to the typeface's own, rounded to the nearest pixel
(ttf2bmp rounds every one up, half a pixel a glyph), and its face name set to the name the Ubuntu
Font Licence asks of a modified version: "Ubuntu derivative Agenda Time" (docs/fonts.md).
"""
import hashlib
import json
import math
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile

SCREENS = [('rectangle', 320, 360), ('rectangle', 448, 486), ('round', 360, 360), ('round', 390, 390),
           ('round', 416, 416), ('round', 454, 454), ('round', 466, 466)]

DIGITS = '0123456789'
MERIDIEM = 'AMP'


def span(a, b):
    return ''.join(chr(c) for c in range(a, b + 1))


# What an event's title and description may hold: Latin for every European language, Greek,
# Cyrillic, and the punctuation calendars use. source/utils/Glyphs.mc holds the same ranges, and
# drops or replaces what is outside them; --check compares the two.
TEXT_RANGES = [(0x20, 0x7E), (0xA1, 0xAC), (0xAE, 0x17F), (0x218, 0x21B), (0x386, 0x386), (0x388, 0x38A),
               (0x38C, 0x38C), (0x38E, 0x3A1), (0x3A3, 0x3CE), (0x400, 0x45F), (0x490, 0x491),
               (0x2013, 0x2014), (0x2018, 0x201A), (0x201C, 0x201E), (0x2022, 0x2022), (0x2026, 0x2026),
               (0x20AC, 0x20AC), (0x2116, 0x2116)]
TEXT = ''.join(span(a, b) for a, b in TEXT_RANGES)

# The always-on time is an outline this many pixels wide, at every size (section 9.4).
OUTLINE = 1.2

TYPEFACES = {
    'Bold': ('Ubuntu-Bold.ttf', 'Ubuntu derivative Agenda Time Bold'),
    'Medium': ('Ubuntu-Medium.ttf', 'Ubuntu derivative Agenda Time Medium'),
    'Regular': ('Ubuntu-Regular.ttf', 'Ubuntu derivative Agenda Time'),
    'Light': ('Ubuntu-Light.ttf', 'Ubuntu derivative Agenda Time Light'),
    'Mono': ('UbuntuMono-Regular.ttf', 'Ubuntu Mono derivative Agenda Time'),
}

# id: typeface, characters, outline width or 0, what it draws. H is the horizontal layout and V the
# vertical, G the gauge; 12 is the vertical time in 12-hour mode, smaller to leave room for AM or PM.
FONTS = {
    'HourH': ('Bold', DIGITS, 0, 'Hours, horizontal'),
    'HourV': ('Bold', DIGITS, 0, 'Hours, vertical'),
    'HourG': ('Bold', DIGITS, 0, 'Hours, gauge'),
    'HourV12': ('Bold', DIGITS, 0, 'Hours, vertical, 12-hour'),
    'MinuteH': ('Regular', DIGITS, 0, 'Minutes, horizontal'),
    'MinuteV': ('Regular', DIGITS, 0, 'Minutes, vertical'),
    'MinuteG': ('Regular', DIGITS, 0, 'Minutes, gauge'),
    'MinuteV12': ('Regular', DIGITS, 0, 'Minutes, vertical, 12-hour'),
    'MeridiemH': ('Regular', MERIDIEM, 0, 'AM and PM, horizontal'),
    'MeridiemV': ('Regular', MERIDIEM, 0, 'AM and PM, vertical'),
    'MeridiemG': ('Regular', MERIDIEM, 0, 'AM and PM, gauge'),
    'TitleH': ('Medium', TEXT, 0, 'Event title, horizontal'),
    'TitleV': ('Medium', TEXT, 0, 'Event title, vertical'),
    'TitleG': ('Medium', TEXT, 0, 'Event title, gauge'),
    'RowH': ('Regular', TEXT, 0, 'Event description and times, horizontal'),
    'RowV': ('Regular', TEXT, 0, 'Event description and times, vertical'),
    'RowG': ('Regular', TEXT, 0, 'Event description and times, gauge'),
    'HourLabel': ('Mono', DIGITS, 0, 'Hour labels'),
    'HourLabelG': ('Mono', DIGITS, 0, 'Hour labels, gauge'),
    'AlwaysOnH': ('Light', DIGITS, OUTLINE, 'Always-on time, horizontal'),
    'AlwaysOnV': ('Light', DIGITS, OUTLINE, 'Always-on time, vertical'),
    'AlwaysOnG': ('Light', DIGITS, OUTLINE, 'Always-on time, gauge'),
    'AlwaysOnV12': ('Light', DIGITS, OUTLINE, 'Always-on time, vertical, 12-hour'),
    'AlwaysOnMeridiemH': ('Light', MERIDIEM, OUTLINE, 'Always-on AM and PM, horizontal'),
    'AlwaysOnMeridiemV': ('Light', MERIDIEM, OUTLINE, 'Always-on AM and PM, vertical'),
    'AlwaysOnMeridiemG': ('Light', MERIDIEM, OUTLINE, 'Always-on AM and PM, gauge'),
}

HASHES = 'fonts.sha256'
PAGE = 'docs/fonts.md'
START, END = '<!-- sizes: start -->', '<!-- sizes: end -->'
GLYPHS = 'source/utils/Glyphs.mc'
# ttf2bmp draws the ink left of a glyph's origin into the gap before its cell, and the watch draws a
# column past a cell: a gap this wide keeps one from showing in the other.
PADDING = 6
DEVICE_DIRS = ['~/Library/Application Support/Garmin/ConnectIQ/Devices', '~/.Garmin/ConnectIQ/Devices']


class Typeface:
    """A TTF's advances, in thousandths of an em, read without any font library."""

    def __init__(self, path):
        data = open(path, 'rb').read()
        tables = {data[12 + 16 * i:16 + 16 * i].decode(): struct.unpack('>II', data[20 + 16 * i:28 + 16 * i])
                  for i in range(struct.unpack('>H', data[4:6])[0])}
        at = lambda name: tables[name][0]
        self.em = struct.unpack('>H', data[at('head') + 18:at('head') + 20])[0]
        metrics = struct.unpack('>H', data[at('hhea') + 34:at('hhea') + 36])[0]
        widths = [struct.unpack('>H', data[at('hmtx') + 4 * i:at('hmtx') + 4 * i + 2])[0] for i in range(metrics)]
        self.advance_of = {}
        cmap = at('cmap')
        for i in range(struct.unpack('>H', data[cmap + 2:cmap + 4])[0]):
            _, _, offset = struct.unpack('>HHI', data[cmap + 4 + 8 * i:cmap + 12 + 8 * i])
            sub = cmap + offset
            if struct.unpack('>H', data[sub:sub + 2])[0] != 4:
                continue
            n = struct.unpack('>H', data[sub + 6:sub + 8])[0] // 2
            read = lambda k, kind: struct.unpack(f'>{n}{kind}', data[sub + k:sub + k + 2 * n])
            ends, starts = read(14, 'H'), read(16 + 2 * n, 'H')
            deltas, offsets = read(16 + 4 * n, 'h'), read(16 + 6 * n, 'H')
            for k in range(n):
                for c in range(starts[k], min(ends[k], 0xFFFE) + 1):
                    if offsets[k] == 0:
                        glyph = (c + deltas[k]) & 0xFFFF
                    else:
                        place = sub + 16 + 6 * n + 2 * k + offsets[k] + 2 * (c - starts[k])
                        glyph = struct.unpack('>H', data[place:place + 2])[0]
                        glyph = (glyph + deltas[k]) & 0xFFFF if glyph else 0
                    if glyph:
                        self.advance_of.setdefault(chr(c), widths[min(glyph, metrics - 1)])

    def advance(self, c, size):
        return whole(self.advance_of[c] * size / self.em)


def whole(v):
    return math.floor(v + 0.5)


FACES = {name: Typeface(f'fonts/{file}') for name, (file, _) in TYPEFACES.items()}


def time_width(size, twelve):
    """The widest time, "88" and "88" in digit cells, with "AM" in 12-hour mode (section 4.1)."""
    width = 2 * FACES['Bold'].advance('8', size) + 2 * FACES['Regular'].advance('8', size)
    if twelve:
        small = whole(0.34 * size)
        width += whole(0.06 * size) + FACES['Regular'].advance('A', small) + FACES['Regular'].advance('M', small)
    return width


def sizes(shape, w, h):
    """Every font's size on a screen, by the design's rules (sections 3.2, 4.2, 5.3, 6.2, 8, 15)."""
    s, cx, cy, r = min(w, h) / 454, w / 2, h / 2, min(w, h) / 2
    round_ = shape == 'round'
    chord = lambda d: math.sqrt(max(0, r * r - d * d))
    half = lambda y0, y1: chord(max(abs(y0 - cy), abs(y1 - cy))) if round_ else w / 2 - 10 * s

    def info(top, height, nominal):
        limit = chord(nominal * w / 2 + 8 * s) if round_ else h / 2
        y0 = max(top * h, cy - limit)
        return y0, min((top + height) * h, cy + limit)

    def rows(box):
        title = (box[1] - box[0] - 24 * s) / (1.3 * (1 + 0.78 + 0.78))
        return whole(title), whole(0.78 * title)

    def fitted(room, cap, twelve):
        size = math.floor(cap)
        while time_width(size, twelve) > room:
            size -= 1
        return size

    box_h, box_v = info(0.63, 0.25, 0.61), info(0.63, 0.21, 0.53)
    edge_h = cx - (min(half(0.18 * h, 0.33 * h), half(*box_h)) - 10 * s) + 12 * s
    edge_v = cx - (half(*box_v) - 10 * s) + 12 * s
    middle = 0.255 * h
    room_h = cx + 0.75 * (chord(middle - cy) if round_ else w * 0.4 / 0.75) - edge_h
    cap_h = 0.95 * 0.15 * h
    time_h = fitted(room_h, cap_h + 0.5, True)
    # The horizontal time is as tall as its box in both hour formats, on every screen: one font.
    assert time_h == fitted(room_h, cap_h + 0.5, False), (shape, w, h)
    room_v = 0.555 * w - 0.075 * w - edge_v
    time_v = fitted(room_v + 0.5, 0.42 * h, False)
    time_12 = fitted(room_v + 0.5, 0.42 * h, True)
    # The gauge's centre (15.4): fractions of its circle, inside the content circle.
    inside = r - 8 * s - 32 * s - 0.02 * 454 * s - 27 * s
    reach = lambda d: math.sqrt(max(0, inside * inside - d * d))
    limit = reach(0.45 * r + 8 * s)
    top, bottom = max(-0.06 * r, -limit), min(0.36 * r, limit)
    edge_g = cx - (reach(max(abs(top), abs(bottom))) - 10 * s) + 12 * s
    room_g = cx + 0.75 * reach(0.32 * r) - edge_g
    cap_g = 0.95 * 0.28 * r
    time_g = fitted(room_g, cap_g + 0.5, True)
    assert time_g == fitted(room_g, cap_g + 0.5, False), (shape, w, h)
    title_h, row_h = rows(box_h)
    title_g, row_g = rows((top, bottom))
    title_v, row_v = rows(box_v)
    small = lambda size: whole(0.34 * size)
    return {
        'HourH': time_h, 'MinuteH': time_h, 'AlwaysOnH': time_h,
        'HourV': time_v, 'MinuteV': time_v, 'AlwaysOnV': time_v,
        'HourV12': time_12, 'MinuteV12': time_12, 'AlwaysOnV12': time_12,
        'HourG': time_g, 'MinuteG': time_g, 'AlwaysOnG': time_g,
        'MeridiemG': small(time_g), 'AlwaysOnMeridiemG': small(time_g), 'TitleG': title_g, 'RowG': row_g,
        'MeridiemH': small(time_h), 'AlwaysOnMeridiemH': small(time_h),
        'MeridiemV': small(time_12), 'AlwaysOnMeridiemV': small(time_12),
        'TitleH': title_h, 'RowH': row_h, 'TitleV': title_v, 'RowV': row_v,
        'HourLabel': whole(12 * s), 'HourLabelG': whole(20 * s),
    }


def family(screen):
    return f'{screen[0]}-{screen[1]}x{screen[2]}'


def fonts_xml(size):
    lines = '\n'.join(f'        <font id="{i}" filename="{i}-{size[i]}.fnt" antialias="true"/>' for i in FONTS)
    return f"""<resources>

    <!-- Written by tools/make-fonts.py (make fonts). -->
    <fonts>
{lines}
    </fonts>

</resources>
"""


def table():
    per = [sizes(*screen) for screen in SCREENS]
    head = '| Text | Typeface | ' + ' | '.join(f'{w} x {h}' for _, w, h in SCREENS) + ' |'
    rule = '|:--|:--|' + '--:|' * len(SCREENS)
    rows = []
    for i, (face, _, outline, what) in FONTS.items():
        name = TYPEFACES[face][0][:-4].replace('-', ' ') + (', outlined' if outline else '')
        rows.append(f'| {what} | {name} | ' + ' | '.join(str(p[i]) for p in per) + ' |')
    return '\n'.join([head, rule] + rows)


def sha(path):
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


def generated():
    return sorted([f'fonts/{f}' for f in os.listdir('fonts') if f.endswith('.ttf')]
                  + [f'{d}/{f}' for d in (f'resources-{family(x)}/fonts' for x in SCREENS) if os.path.isdir(d)
                     for f in os.listdir(d)])


def make():
    for screen in SCREENS:
        size, out = sizes(*screen), f'resources-{family(screen)}/fonts'
        shutil.rmtree(out, ignore_errors=True)
        os.makedirs(out)
        for i, (face, chars, outline, _) in FONTS.items():
            with tempfile.TemporaryDirectory() as work:
                os.symlink(os.path.abspath(f'fonts/{TYPEFACES[face][0]}'), f'{work}/{i}.ttf')
                subprocess.run(['ttf2bmp', '-f', f'{work}/*.ttf', '-s', str(size[i]), '-c', chars, '-o', f'{work}/out',
                                '-hinting', 'none', '-p', str(PADDING)] + (['-stroke', str(outline)] if outline else []),
                               check=True, stdout=subprocess.DEVNULL)
                made = sorted(os.listdir(f'{work}/out'))
                fnt = next(f for f in made if f.endswith('.fnt'))
                text = open(f'{work}/out/{fnt}', encoding='utf-8').read()
                text = re.sub(r'face="[^"]*"', f'face="{TYPEFACES[face][1]}"', text)
                text = re.sub(r'file="[^"]*"', f'file="{i}-{size[i]}.png"', text)
                text = re.sub(r'^(char id=(\d+) .*?xadvance=)\d+',
                              lambda m: m.group(1) + str(FACES[face].advance(chr(int(m.group(2))), size[i])), text, flags=re.M)
                with open(f'{out}/{i}-{size[i]}.fnt', 'w', encoding='utf-8') as f:
                    f.write(text)
                shutil.copyfile(f'{work}/out/{fnt[:-4]}.png', f'{out}/{i}-{size[i]}.png')
        with open(f'{out}/fonts.xml', 'w', encoding='utf-8') as f:
            f.write(fonts_xml(size))
        print(f'  {out}')
    with open(HASHES, 'w', encoding='utf-8') as f:
        f.writelines(f'{sha(p)}  {p}\n' for p in generated())
    page = open(PAGE, encoding='utf-8').read()
    page = page.split(START)[0] + START + '\n' + table() + '\n' + END + page.split(END)[1]
    with open(PAGE, 'w', encoding='utf-8') as f:
        f.write(page)


fail = []


def ok(cond, msg):
    if not cond:
        print(f'  FAIL  {msg}')
        fail.append(msg)


def check():
    for screen in SCREENS:
        size, out = sizes(*screen), f'resources-{family(screen)}/fonts'
        want = {'fonts.xml'} | {f'{i}-{size[i]}.{e}' for i in FONTS for e in ('fnt', 'png')}
        here = set(os.listdir(out)) if os.path.isdir(out) else set()
        ok(here == want, f'{out} must hold exactly the fonts of the design\'s sizes (differ: {sorted(here ^ want)[:4]})')
        if here != want:
            continue
        ok(open(f'{out}/fonts.xml', encoding='utf-8').read() == fonts_xml(size), f'{out}/fonts.xml must be what make fonts writes')
        for i, (face, chars, _, _) in FONTS.items():
            text = open(f'{out}/{i}-{size[i]}.fnt', encoding='utf-8').read()
            got = {chr(int(c)): int(a) for c, a in re.findall(r'^char id=(\d+) .*?xadvance=(\d+)', text, re.M)}
            ok(set(got) == set(chars), f'{out}/{i}-{size[i]}.fnt must hold exactly its characters')
            ok(all(FACES[face].advance(c, size[i]) == a for c, a in got.items()),
               f'{out}/{i}-{size[i]}.fnt must have the typeface\'s own advances')
            ok(f'face="{TYPEFACES[face][1]}"' in text, f'{out}/{i}-{size[i]}.fnt must carry the licence\'s derivative name')
    recorded = dict(reversed(line.split('  ', 1)) for line in open(HASHES, encoding='utf-8').read().splitlines())
    now = {p: sha(p) for p in generated()}
    differ = sorted(p for p in set(now) | set(recorded) if now.get(p) != recorded.get(p))
    ok(not differ, f'the fonts must match {HASHES} (differ: {differ[:4]}); on a clone without Git LFS they do not')
    ok(START + '\n' + table() + '\n' + END in open(PAGE, encoding='utf-8').read(), f'{PAGE}\'s size table must be this script\'s')
    pairs = re.findall(r'\[0x([0-9A-F]+), 0x([0-9A-F]+)\]', open(GLYPHS, encoding='utf-8').read())
    ok([(int(a, 16), int(b, 16)) for a, b in pairs] == TEXT_RANGES, f'{GLYPHS}\'s ranges must be TEXT_RANGES')
    devices = os.environ.get('CIQ_DEVICES') or next((p for p in map(os.path.expanduser, DEVICE_DIRS) if os.path.isdir(p)), None)
    if devices is None:
        print('  SKIP  every product must have a family of fonts: no device definitions here')
    else:
        products = re.findall(r'<iq:product id="([^"]+)"', open('manifest.xml', encoding='utf-8').read())
        have = {json.load(open(f'{devices}/{p}/compiler.json', encoding='utf-8'))['deviceFamily'] for p in products}
        ok(have == set(map(family, SCREENS)), f'SCREENS must be exactly the products\' families (differ: {sorted(have ^ set(map(family, SCREENS)))})')
    print(f"{len(FONTS)} fonts on {len(SCREENS)} screens: " + ('all consistent.' if not fail else f'{len(fail)} problem(s).'))
    sys.exit(1 if fail else 0)


if __name__ == '__main__':
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    if '--check' in sys.argv[1:]:
        check()
    elif '--sizes' in sys.argv[1:]:
        print(table())
    else:
        make()
