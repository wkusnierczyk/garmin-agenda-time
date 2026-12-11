#!/usr/bin/env python3
"""Check that the settings agree: the properties, the phone's screen, the watch's menu and the code.

    python3 tools/check-settings.py            (make check-settings, part of make check)

A setting lives in four places, and one left out of any of them fails without a word: it is offered on
one side only, or a write to it is refused at run time. So:

  - resources/properties/properties.xml declares it, with its default;
  - resources/settings/settings.xml lists it on the phone, named and with its values;
  - source/utils/MenuRows.mc has its row on the watch, with the same name and the same values in the
    same order;
  - source/utils/Settings.mc reads it, and falls back to the same default.

feedUrl is the one exception: a web address, typed on the phone alone. Pure Python, no SDK.
"""
import re
import sys
import xml.etree.ElementTree as ET

PHONE_ONLY = {'feedUrl'}
MARKER = 'settingsSchema'
fail = []


def ok(cond, msg):
    if not cond:
        print(f'  FAIL  {msg}')
        fail.append(msg)


def phone_key(setting):
    return setting.get('propertyKey').split('.')[1]


def read(path):
    return open(path, encoding='utf-8').read()


properties = {p.get('id'): (p.get('type'), (p.text or '').strip()) for p in ET.parse('resources/properties/properties.xml').getroot()}
strings = {s.get('id') for s in ET.parse('resources/strings/strings.xml').getroot()}
phone, ranges = {}, {}
for s in ET.parse('resources/settings/settings.xml').getroot():
    config = s.find('settingConfig')
    phone[s.get('propertyKey').split('.')[1]] = (
        s.get('title').split('.')[1], config.get('type'), [(int(e.get('value')), e.text.split('.')[1]) for e in config])
    if config.get('type') == 'numeric':
        ranges[phone_key(s)] = (int(config.get('min')), int(config.get('max')))
rows = read('source/utils/MenuRows.mc')
names = dict(re.findall(r'"(\w+)" => Rez\.Strings\.(Setting\w+)', rows))
labels = {k: re.findall(r'Rez\.Strings\.(\w+)', v) for k, v in re.findall(r'key\.equals\("(\w+)"\)\) \{\s*return \[(Rez[^\]]+)\]', rows)}
menu = [k for body in re.findall(r'function (?:main|colors)\(\) as Array<String> \{\s*return \[([^\]]+)\]', rows) for k in re.findall(r'"(\w+)"', body)]
code = read('source/utils/Settings.mc')
hexes = lambda name: re.findall(r'0x([0-9A-F]{6})', re.search(name + r' = ([^;]+);', code).group(1))
defaults = {'colorHours': hexes('HOURS_COLOR')[0], 'colorMinutes': hexes('UNIFORM_COLOR')[0], 'colorUniform': hexes('UNIFORM_COLOR')[0]}
for group in ('TYPE', 'IMPORTANCE'):
    keys = re.findall(r'"(\w+)"', re.search(group + r'_KEYS = ([^;]+);', code).group(1))
    defaults.update(zip(keys, hexes(group + '_COLORS')))

# Which field read() reads each color into, and which field the menu shows for it.
reads = {k: f for f, k in re.findall(r's\.(\w+) = color\("(\w+)"', code)}
fields = dict(re.findall(r'"(color\w+)" => s\.(\w+)', rows))
for group, field in (('TYPE', 'typeColors'), ('IMPORTANCE', 'importanceColors')):
    for key in re.findall(r'"(\w+)"', re.search(group + r'_KEYS = ([^;]+);', code).group(1)):
        fields[key] = field
        if re.search(rf's\.{field} = _colors\({group}_KEYS, {group}_COLORS\);', code):
            reads[key] = field
hours = [tuple(map(int, pair)) for pair in re.findall(r'\[(\d+), (\d+)\]', re.search(r'hoursOf.*?\}', rows, re.S).group(0))]
ok([ranges.get('dayStart'), ranges.get('dayEnd')] == hours, f"the hours on the phone, {ranges}, must be the watch's, {hours}")
for key, (_, most) in ranges.items():
    ok(re.search(rf'getChoice\("{key}", \d+, {most + 1}\)', code) is not None, f'{key}: the code must read up to {most}')

settings = set(properties) - {MARKER}
ok(set(phone) == settings, f'the phone must list exactly the properties (differ: {sorted(set(phone) ^ settings)})')
ok(sorted(menu) == sorted(settings - PHONE_ONLY), f"the watch's menu must have each once (differ: {sorted(set(menu) ^ (settings - PHONE_ONLY))})")
for key in sorted(settings):
    kind, default = properties[key]
    title, config, entries = phone.get(key, ('', '', []))
    ok({title} | {t for _, t in entries} <= strings, f'{key}: its name and values on the phone must be strings')
    if key in PHONE_ONLY:
        continue
    ok(names.get(key) == title, f'{key}: the watch must name it as the phone does, {title} (has {names.get(key)})')
    ok(labels.get(key, []) == [t for _, t in entries], f"{key}: the watch's values must be the phone's, in order")
    ok([v for v, _ in entries] == list(range(len(entries))), f'{key}: its values must count from 0')
    ok({'boolean': 'boolean', 'list': 'number', 'numeric': 'number', 'alphaNumeric': 'string'}.get(config) == kind,
       f'{key}: a {config} on the phone must not be a {kind} property')
    if kind == 'string':
        ok(default == '#' + defaults.get(key, ''), f"{key}: the property's default {default} must be the code's #{defaults.get(key)}")
        ok(reads.get(key) == fields.get(key), f'{key}: Settings.read must read it into {fields.get(key)} (reads it into {reads.get(key)})')
        continue
    call = re.search(r'get(?:Boolean|Choice)\("' + key + r'", ([\w.]+)(?:, (\d+))?\)', code)
    ok(call is not None, f'{key}: Settings.read must read it')
    if call is None:
        continue
    fallback = call.group(1)
    if not re.fullmatch(r'\d+|true|false', fallback):
        found = re.search(r'const ' + fallback.split('.')[-1] + r' = (\d+);', code + read('source/utils/Layout.mc') + read('source/utils/Gauge.mc'))
        fallback = found.group(1) if found else fallback
    ok(fallback == default, f"{key}: the property's default {default} must be the code's {fallback}")
    ok(not entries or int(call.group(2)) == len(entries), f'{key}: the code must read as many values as the phone lists')

print(f'{len(settings)} settings: ' + ('all consistent.' if not fail else f'{len(fail)} problem(s).'))
sys.exit(1 if fail else 0)
