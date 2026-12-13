"""Reference rules for what the map may draw for a what-is-new item, and the writer of tools/fixtures/map-lines.json.

Both apps test against the fixture (architect 13.12.2026): a run without `segs` is never drawn and never framed
as a line; a no-line item is framed only by points of our own lift stations; items that share a station or an
area share one counted flag; the shelf accepts a run without geometry. The inputs here are SYNTHETIC (made-up
lifts and runs named a, b, ...), so the fixture holds no new run and no content; it proves the rules only.
Written by `python3 tools/check-map-data.py --write-fixture`; never edit the JSON by hand.
"""
import json

COLOR_ORDER = ['green', 'blue', 'red', 'black']


def station(lifts, ref):
    """{lift, end} -> [lat, lon]: top is the last point of the lift's g, bottom the first."""
    g = lifts[ref['lift']]['g']
    return list(g[-1] if ref['end'] == 'top' else g[0])


def resolve(data, item, drawn=()):
    """What the map does for one item. `drawn` = run keys whose draw-in already played on this phone."""
    lifts = {l['id']: l for l in data['lifts']}
    lines = {p['key'] for p in data['pistes'] if p.get('segs')}
    missing = {m['name']: m for m in data['missing']}
    ref, mp = item.get('ref'), item.get('map', 'none')
    out = {'drawLine': [], 'frame': 'none', 'points': [], 'marks': [], 'beacon': None, 'face': item.get('face'),
           'drawIn': False, 'mapJump': False}
    if item.get('kind') == 'run' and ref in lines:
        # the real line exists (it may have arrived after the item was written): a normal run
        out.update(drawLine=[ref], frame='line', mapJump=True, drawIn=ref not in drawn)
        return out
    if mp == 'line':
        # the item offers a line but the run has none: never draw, never frame; the card opens without a jump
        return out
    if mp == 'ends':
        top, bottom = station(lifts, item['from']), station(lifts, item['to'])
        out.update(frame='points', points=[top, bottom], mapJump=True, beacon=top,
                   marks=[{'at': top, 'kind': 'dot'}, {'at': bottom, 'kind': 'ring'}])
    elif mp == 'pin':
        p = station(lifts, item['near'])
        out.update(frame='points', points=[p], mapJump=True, marks=[{'at': p, 'kind': 'pin'}])
    elif mp == 'area':
        p = station(lifts, item['near'])
        out.update(frame='points', points=[p], mapJump=True, marks=[{'at': p, 'kind': 'area'}])
    elif mp == 'refs':
        real = [r for r in item.get('refs', []) if r in lines]
        out.update(drawLine=real, frame='lines' if real else 'none', mapJump=bool(real))
        for r in item.get('refs', []):
            m = missing.get(r)
            if m and 'near' in m:
                out['marks'].append({'at': station(lifts, m['near']), 'kind': 'pin', 'ref': r})
            elif m and 'from' in m:
                out['marks'].append({'at': station(lifts, m['from']), 'kind': 'dot', 'ref': r})
    return out


def flags(data, items):
    """Counted flags at rest: items with the same area, or else the same near station, share one flag."""
    lifts = {l['id']: l for l in data['lifts']}
    groups, order = {}, []
    for it in items:
        if it.get('map') == 'area':
            k = ('area', it['area'])
        elif it.get('map') == 'pin':
            k = ('pin', it['near']['lift'], it['near']['end'])
        elif it.get('map') == 'ends':
            k = ('ends', it['id'])
        else:
            continue
        if k not in groups:
            at = station(lifts, it['from'] if it.get('map') == 'ends' else it['near'])
            groups[k] = {'at': at, 'count': 0, 'ids': [], 'area': it.get('area')}
            order.append(k)
        groups[k]['count'] += it.get('count', 1)
        groups[k]['ids'].append(it['id'])
    return [groups[k] for k in order]


def shelf(runs, sort):
    """The shelf with runs that may have no geometry (`geo: false`): such a run has no profile, steepness or drop.
    length: longest first by `len` (MTA's for a no-geometry run); a run with no len goes last.
    colour: green, blue, red, black; inside a colour the runs with geometry first (by length), then the rest.
    sun, snow: only runs with geometry are ranked; no-geometry runs follow in their given order."""
    geo = [r for r in runs if r.get('geo', True)]
    nogeo = [r for r in runs if not r.get('geo', True)]
    if sort == 'length':
        withlen = sorted([r for r in runs if r.get('len')], key=lambda r: -r['len'])
        return [r['key'] for r in withlen] + [r['key'] for r in runs if not r.get('len')]
    if sort == 'colour':
        out = []
        for c in COLOR_ORDER:
            out += [r['key'] for r in sorted([r for r in geo if r['color'] == c], key=lambda r: -r['len'])]
            out += [r['key'] for r in nogeo if r['color'] == c]
        return out
    if sort in ('sun', 'snow'):
        f = 'sunMin' if sort == 'sun' else 'cm'
        return [r['key'] for r in sorted(geo, key=lambda r: -r[f])] + [r['key'] for r in nogeo]
    raise ValueError(sort)


# synthetic inputs: two lifts, three runs with lines, three without
DATA = {
    'lifts': [
        {'id': 1, 'name': 'L1', 'g': [[42.470, 44.480], [42.480, 44.485], [42.490, 44.490]]},
        {'id': 2, 'name': 'L2', 'g': [[42.510, 44.492], [42.530, 44.493]]},
    ],
    'pistes': [
        {'key': 'a', 'color': 'blue', 'segs': [{'id': 11}]},
        {'key': 'b', 'color': 'red', 'segs': [{'id': 12}]},
        {'key': 'c', 'color': 'blue', 'segs': [{'id': 13}]},
    ],
    'missing': [
        {'name': 'x', 'color': 'blue', 'new': '2026-27', 'from': {'lift': 1, 'end': 'top'}, 'to': {'lift': 1, 'end': 'bottom'}, 'len': 3000},
        {'name': 'y', 'color': 'blue', 'new': '2026-27', 'near': {'lift': 2, 'end': 'top'}, 'len': 2000},
        {'name': 'z', 'color': 'blue', 'near': {'lift': 2, 'end': 'top'}},
    ],
}
ITEMS = [
    {'id': 'i-ends', 'kind': 'run', 'ref': 'x', 'map': 'ends', 'from': {'lift': 1, 'end': 'top'}, 'to': {'lift': 1, 'end': 'bottom'}},
    {'id': 'i-pin', 'kind': 'run', 'ref': 'y', 'map': 'pin', 'near': {'lift': 2, 'end': 'top'}, 'face': 'kobi'},
    {'id': 'i-pin2', 'kind': 'run', 'ref': 'z', 'map': 'pin', 'near': {'lift': 2, 'end': 'top'}, 'face': 'kobi'},
    {'id': 'i-area1', 'kind': 'lift', 'ref': None, 'map': 'area', 'area': 'park', 'count': 2, 'near': {'lift': 1, 'end': 'bottom'}},
    {'id': 'i-area2', 'kind': 'lift', 'ref': None, 'map': 'area', 'area': 'park', 'count': 1, 'near': {'lift': 1, 'end': 'bottom'}},
    {'id': 'i-refs', 'kind': 'service', 'ref': None, 'map': 'refs', 'refs': ['a', 'y', 'c']},
    {'id': 'i-real', 'kind': 'run', 'ref': 'a', 'map': 'line'},
    {'id': 'i-bad-line', 'kind': 'run', 'ref': 'z', 'map': 'line', 'note': 'wrong data: offers a line for a run with none; the gate rejects it, and an app that meets it anyway draws nothing'},
    {'id': 'i-stale', 'kind': 'run', 'ref': 'a', 'map': 'ends', 'from': {'lift': 1, 'end': 'top'}, 'to': {'lift': 1, 'end': 'bottom'},
     'note': 'the line arrived (a is in pistes[]) before the item was updated: the real line wins'},
]
SHELF = [
    {'key': 'a', 'color': 'blue', 'len': 1000, 'sunMin': 30, 'cm': 2},
    {'key': 'b', 'color': 'red', 'len': 2500, 'sunMin': 90, 'cm': 14},
    {'key': 'c', 'color': 'blue', 'len': 1800, 'sunMin': 60, 'cm': 0},
    {'key': 'x', 'color': 'blue', 'len': 3000, 'geo': False},
    {'key': 'z', 'color': 'blue', 'geo': False},
    {'key': 'g', 'color': 'green', 'len': 500, 'geo': False},
]


def build():
    cases = []
    for it in ITEMS:
        cases.append({'item': it, 'expect': resolve(DATA, it)})
    arrival = [
        {'drawn': [], 'item': ITEMS[6], 'expect': resolve(DATA, ITEMS[6], drawn=())},
        {'drawn': ['a'], 'item': ITEMS[6], 'expect': resolve(DATA, ITEMS[6], drawn=('a',))},
    ]
    return {
        'schema': 1,
        'note': __doc__.strip().split('\n\n')[0] + ' Rules in words: tools/fixtures/README.md, "What is new". '
                'Points are [lat, lon]. drawLine lists run keys whose real line may be drawn; frame is line, lines, '
                'points or none; mapJump false means the card opens without moving the camera; drawIn is the one-time '
                'line draw-in (only when the run key is not in drawn).',
        'data': DATA,
        'stations': [{'ref': r, 'expect': station({l['id']: l for l in DATA['lifts']}, r)}
                     for r in ({'lift': 1, 'end': 'top'}, {'lift': 1, 'end': 'bottom'}, {'lift': 2, 'end': 'top'})],
        'cases': cases,
        'arrival': arrival,
        'flags': {'items': [i['id'] for i in ITEMS[:5]], 'expect': flags(DATA, ITEMS[:5])},
        'shelf': {'runs': SHELF, 'expect': {s: shelf(SHELF, s) for s in ('length', 'colour', 'sun', 'snow')}},
    }


def write(path):
    path.write_text(json.dumps(build(), ensure_ascii=False, indent=1) + '\n')
