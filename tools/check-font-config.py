#!/usr/bin/env python3
"""Check that the bitmap font agrees with its configuration, the spec and docs/fonts.md.

    python3 tools/check-font-config.py                  (make check-fonts)
    python3 tools/check-font-config.py --write          (make fonts: record the hashes, copy the table)

The sources of truth are resources/fonts/resolutions.json (the reference resolution and the
targets), resources/fonts/fonts.xml (the size at the reference, in the .fnt filename) and
resources/fonts/charsets.json (the glyphs). garmin-font-scaler derives everything else. This
script derives what that must be and checks it, never the reverse. It also holds:

  - every size to the spec's FONT, a ninth of the screen (design/DESIGN.md section 2; Layout.mc);
  - the digits to one advance, which Layout.mc's two-digit cell relies on;
  - the typeface and every bitmap to the SHA-256 hashes make fonts records in fonts.sha256;
  - every product in manifest.xml to a family with fonts, where the SDK's device definitions are
    present: a product without one compiles with the reference's bitmaps, and nothing else says so.

Adapted from Climber Time's. Pure Python, no SDK, no font tools.
"""
import hashlib
import json
import os
import re
import sys

FONT_RE = re.compile(r'<font\s+id="(\w+)"\s+filename="([^"]+)"')
CHARSETS = {'Number': '0123456789'}
CIQ_SHAPES = {'round', 'semiround', 'rectangle', 'semioctagon'}
LICENCE = 'resources/fonts/OFL-SpaceMono.txt'
# Where the SDK manager keeps the device definitions: macOS, then Linux (CI's container).
DEVICE_DIRS = ['~/Library/Application Support/Garmin/ConnectIQ/Devices', '~/.Garmin/ConnectIQ/Devices']
HASHES = 'fonts.sha256'
PAGE = 'docs/fonts.md'
START, END = '<!-- fonts.md: start -->', '<!-- fonts.md: end -->'
WRITE = '--write' in sys.argv[1:]

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


def sha(path):
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


def whole(v):
    """Rounded as Monkey C's Math.round does: halves up."""
    return int(v + 0.5)


res = json.loads(read('resources/fonts/resolutions.json'))
ref_shape, (ref_w, ref_h) = res['reference']['shape'], res['reference']['resolution']
targets = [(t['resolution'][0], t['resolution'][1], t['shape']) for t in res['targets']]
refsize = {}
for fid, fn in FONT_RE.findall(read('resources/fonts/fonts.xml')):
    m = re.match(r'(.+)-(\d+)\.fnt$', fn)
    if not m:
        sys.exit(f"resources/fonts/fonts.xml {fid}: filename {fn!r} is not <name>-<size>.fnt")
    refsize[fid] = (m.group(1), int(m.group(2)))


def size_at(fid, w, h):
    return round(refsize[fid][1] * min(w / ref_w, h / ref_h))


print("\nCONFIGURATION")
ok(set(refsize) == set(CHARSETS), f"fonts.xml must declare exactly {sorted(CHARSETS)} (found {sorted(refsize)})")
ok((ref_w, ref_h, ref_shape) in targets, f"the reference {ref_w}x{ref_h} {ref_shape} must be one of the targets")
ok({s for _, _, s in targets} <= CIQ_SHAPES, "every shape must be one of Connect IQ's")
charsets = {c['fontId']: c['fontCharset'] for c in json.loads(read('resources/fonts/charsets.json'))}
ok(charsets == CHARSETS, f"charsets.json must hold exactly {CHARSETS}")
for stem in sorted({stem for stem, _ in refsize.values()}):
    ok(os.path.exists(f'resources/fonts/{stem}.ttf'), f"resources/fonts/{stem}.ttf must be there")
ok(os.path.exists(LICENCE), f"the typeface's licence must be beside it, {LICENCE}")
ok('reserved font name "' not in read(LICENCE).lower().split('-----')[0],
   "the licence must reserve no font name: the bitmaps carry the typeface's")

print("\nBITMAPS")
dirs = sorted(d for d in os.listdir('.') if re.match(r'resources-(round|semiround|rectangle|semioctagon)-\d+x\d+$', d))
want = sorted(f"resources-{s}-{w}x{h}" for w, h, s in targets)
ok(dirs == want, f"the resources-<family> directories must be exactly the {len(want)} targets" + ('' if dirs == want else f": found {dirs}"))
orphans, bitmaps = [], []
for w, h, shape in targets:
    d = f"resources-{shape}-{w}x{h}/fonts"
    declared = dict(FONT_RE.findall(read(f'{d}/fonts.xml'))) if os.path.exists(f'{d}/fonts.xml') else {}
    expected = {fid: f"{stem}-{size_at(fid, w, h)}.fnt" for fid, (stem, _) in refsize.items()}
    ok(declared == expected, f"{d}/fonts.xml must declare {expected}" + ('' if declared == expected else f", not {declared}"))
    for fid, name in expected.items():
        size = size_at(fid, w, h)
        ok(size == whole(w / 9), f"{w}x{h}: {fid} must be a ninth of the screen, {whole(w / 9)} (is {size})")
        if not all(os.path.exists(f'{d}/{name[:-4]}.{e}') for e in ('fnt', 'png')):
            ok(False, f"{d}/{name} and its .png must be there")
            continue
        text = read(f'{d}/{name}')
        adv = {chr(int(i)): int(a) for i, a in re.findall(r'^char id=(\d+)\s.*?xadvance=(-?\d+)', text, re.M)}
        ok(sorted(adv) == sorted(CHARSETS[fid]) and len(set(adv.values())) == 1,
           f"{d}/{name} must hold exactly its charset, every digit with one advance ({sorted(set(adv.values()))})")
for d in ['resources/fonts'] + [f'{x}/fonts' for x in dirs]:
    keep = {n for n in dict(FONT_RE.findall(read(f'{d}/fonts.xml'))).values()}
    keep |= {n[:-4] + '.png' for n in keep}
    here = [f for f in os.listdir(d) if f.endswith(('.fnt', '.png'))]
    orphans += [f'{d}/{f}' for f in here if f not in keep]
    bitmaps += [f'{d}/{f}' for f in here]
ok(not orphans, "there must be no bitmap that no fonts.xml declares" + (f" (found {orphans[:3]})" if orphans else ''))
ref_dir = f"resources-{ref_shape}-{ref_w}x{ref_h}/fonts"
for stem, size in refsize.values():
    for ext in ('fnt', 'png'):
        ok(sha(f'resources/fonts/{stem}-{size}.{ext}') == sha(f'{ref_dir}/{stem}-{size}.{ext}'),
           f"resources/fonts/{stem}-{size}.{ext} must be {ref_dir}'s, byte for byte")

print("\nPRODUCTS")
dev_dir = os.environ.get('CIQ_DEVICES') or next((p for p in map(os.path.expanduser, DEVICE_DIRS) if os.path.isdir(p)), None)
if dev_dir is None:
    print("  SKIP  every product must have a font family: no device definitions here")
else:
    families = {}
    for p in re.findall(r'<iq:product id="([^"]+)"', read('manifest.xml')):
        f = os.path.join(dev_dir, p, 'compiler.json')
        if not os.path.exists(f):
            ok(False, f"{p} must have a device definition in {dev_dir}")
            continue
        families.setdefault(json.loads(read(f))['deviceFamily'], []).append(p)
    want = {f"{s}-{w}x{h}" for w, h, s in targets}
    ok(set(families) == want, "the products' families must be exactly the targets"
       + ('' if set(families) == want else f" (differ: {sorted(set(families) ^ want)})"))

print("\nHASHES")
now = {p: sha(p) for p in sorted(bitmaps + [f'resources/fonts/{s}.ttf' for s in {s for s, _ in refsize.values()}])}
if WRITE:
    with open(HASHES, 'w', encoding='utf-8') as f:
        f.writelines(f"{h}  {p}\n" for p, h in now.items())
recorded = dict(reversed(line.split('  ', 1)) for line in read(HASHES).splitlines()) if os.path.exists(HASHES) else {}
changed = sorted(p for p in set(now) | set(recorded) if now.get(p) != recorded.get(p))
ok(not changed, f"the typeface and the {len(bitmaps)} bitmap files must match {HASHES}" + (f" (differ: {changed[:4]})" if changed else ''))

print("\nTABLE")
table = [line for line in read('fonts.md').split('# Font sizes by resolution', 1)[1].splitlines() if line.startswith('|')]
rows = {(int(m[1]), int(m[2])): int(m[3]) for m in (re.match(r'\|\s*(\d+) x (\d+)\s*\|.*\|\s*(\d+)\s*\|$', line) for line in table) if m}
ok(rows == {(w, h): size_at('Number', w, h) for w, h, _ in targets}, "fonts.md must have a row for each target, at its size")
page = read(PAGE)
if WRITE and START in page and END in page:
    page = page.split(START, 1)[0] + START + '\n' + '\n'.join(table) + '\n' + END + page.split(END, 1)[1]
    with open(PAGE, 'w', encoding='utf-8') as f:
        f.write(page)
block = page.split(START, 1)[1].split(END, 1)[0].strip().splitlines() if START in page and END in page else []
ok(block == table, f"{PAGE}'s size table must be fonts.md's (make fonts copies it)")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
