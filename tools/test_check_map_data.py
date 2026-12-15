#!/usr/bin/env python3
"""Tests for the map-data gate. Run: python3 tools/test_check_map_data.py

Every bad case is SYNTHETIC: a copy of today's data with one thing broken in memory. Nothing is written
to site/data, and no new run's position is used anywhere.
"""
import copy
import importlib.util
import json
import sys
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
spec = importlib.util.spec_from_file_location('gate', HERE / 'check-map-data.py')
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)
import map_lines_fixture as mlf

RUNS, _, BASE = gate.load()


ROUTES = gate.load_routes()


def run(d=None, wn=None, base=None, routes=None):
    g = gate.Gate(d if d is not None else copy.deepcopy(RUNS), wn, base if base is not None else BASE, routes=routes)
    g.run()
    return g


def has(g, text):
    return any(text in e for e in g.errors)


def piste(d, key):
    return next(p for p in d['pistes'] if p['key'] == key)


def item(**kw):
    it = {'id': 't', 'kind': 'run', 'sec': 'runs', 'ref': 'Tatra 1', 'map': 'line', 'announced': True,
          'src': {'by': 'MTA', 'url': 'https://mta.ski/en/news/x'},
          'text': {l: {'title': 'T', 'sub': 's'} for l in gate.LANGS}}
    it.update(kw)
    return it


def wn(*items, **kw):
    w = {'schema': 1, 'rev': 1, 'season': '2026-27', 'mta': {'url': 'https://mta.ski/en/resorts/gudauri-kobi/maps'},
         'items': list(items)}
    w.update(kw)
    return w


SHINO = next(l['id'] for l in RUNS['lifts'] if l['name'] == 'Shino')


class TodayData(unittest.TestCase):
    def test_repo_data_passes(self):
        g = run()
        self.assertEqual(g.errors, [])

    def test_known_misses_are_recorded_not_silent(self):
        known = {k for k, v in BASE['pistes'].items() if 'known' in v}
        self.assertEqual(known, {'Pirveli', 'Sadzele 1', 'Sadzele 3'})
        notes = ' '.join(run().notes)
        for k in known:
            self.assertIn(f'piste {k}: known rule 4 miss', notes)

    def test_baseline_covers_every_piste(self):
        self.assertEqual(set(BASE['pistes']), {p['key'] for p in RUNS['pistes']})


class Missing(unittest.TestCase):
    def d_with(self, m):
        d = copy.deepcopy(RUNS)
        d['missing'] = [m]
        return d

    def test_good_entry(self):
        g = run(self.d_with({'name': 'Q 9', 'color': 'blue', 'new': '2026-27',
                             'from': {'lift': SHINO, 'end': 'top'}, 'to': {'lift': SHINO, 'end': 'bottom'}, 'len': 3000}))
        self.assertEqual(g.errors, [])

    def test_coordinates_fail(self):
        for bad in ({'g': [[42.49, 44.49], [42.47, 44.48]]}, {'from': [42.49, 44.49], 'to': [42.47, 44.48]},
                    {'near': {'lift': SHINO, 'end': 'top', 'at': [42.49, 44.49]}}):
            m = {'name': 'Q 9', 'color': 'blue'}
            m.update(bad)
            self.assertTrue(has(run(self.d_with(m)), 'coordinates'), bad)

    def test_runs_only_with_colour(self):
        self.assertTrue(has(run(self.d_with({'name': 'T-bar', 'near': {'lift': SHINO, 'end': 'top'}})), 'runs only'))

    def test_extra_field(self):
        self.assertTrue(has(run(self.d_with({'name': 'Q 9', 'color': 'blue', 'lineStatus': 'coming'})), 'not allowed'))

    def test_unknown_lift_and_end(self):
        self.assertTrue(has(run(self.d_with({'name': 'Q 9', 'color': 'blue', 'near': {'lift': 1, 'end': 'top'}})), 'no lift 1'))
        self.assertTrue(has(run(self.d_with({'name': 'Q 9', 'color': 'blue', 'near': {'lift': SHINO, 'end': 'mid'}})), 'top or bottom'))

    def test_also_in_pistes(self):
        self.assertTrue(has(run(self.d_with({'name': 'Tatra 1', 'color': 'blue'})), 'also in pistes'))


class Pistes(unittest.TestCase):
    def test_no_source(self):
        d = copy.deepcopy(RUNS)
        p = piste(d, 'Kikilo 2')
        for s in p['segs']:
            s.pop('id')
        self.assertTrue(has(run(d), 'piste Kikilo 2: segments without a real source'))

    def test_mta_picture_is_not_a_source(self):
        d = copy.deepcopy(RUNS)
        p = piste(d, 'Kikilo 2')
        for s in p['segs']:
            s.pop('id')
        p['research'] = {'sources': ['המפה הרשמית של MTA, שימוש לזיהוי שם, צבע, התחלה, סיום בלבד']}
        self.assertTrue(has(run(d), 'without a real source'))
        p['research'] = {'sources': ['public GPS traces, 2 winter recordings']}
        self.assertFalse(has(run(d), 'without a real source'))

    def test_invented_new_piste_fails_rule4(self):
        d = copy.deepcopy(RUNS)
        shino = next(l for l in d['lifts'] if l['name'] == 'Shino')
        # a made-up line that climbs from the Shino bottom to a point far from every lift: must fail
        d['pistes'].append({'key': 'Fake', 'name': 'Fake', 'color': 'blue',
                            'segs': [{'id': 999, 'g': [shino['g'][0], [42.4850, 44.4700]]}]})
        g = run(d)
        self.assertTrue(has(g, 'piste Fake: new piste and fails rule 4'), g.errors)

    def test_real_new_piste_passes(self):
        d = copy.deepcopy(RUNS)
        p = copy.deepcopy(piste(d, 'Tatra 2'))
        p['key'] = p['name'] = 'Copy'
        d['pistes'].append(p)
        g = run(d)
        self.assertEqual(g.errors, [])
        self.assertTrue(any('piste Copy: new piste, passes rule 4' in n for n in g.notes))

    def test_changed_geometry_is_checked(self):
        d = copy.deepcopy(RUNS)
        p = piste(d, 'Pirveli')  # a known miss is only grandfathered while unchanged
        p['segs'][0]['g'][1] = [p['segs'][0]['g'][1][0] + 0.00001, p['segs'][0]['g'][1][1]]
        self.assertTrue(has(run(d), 'piste Pirveli: geometry changed and fails rule 4'))

    def test_piste_without_segments(self):
        d = copy.deepcopy(RUNS)
        piste(d, 'Kikilo 2')['segs'] = []
        self.assertTrue(has(run(d), 'belongs in missing[]'))

    def test_snow_flag(self):
        d = copy.deepcopy(RUNS)
        piste(d, 'Kikilo 2')['snow'] = 'yes'
        self.assertTrue(has(run(d), 'snow is true'))
        piste(d, 'Kikilo 2')['snow'] = True
        self.assertEqual(run(d).errors, [])


class WhatsNew(unittest.TestCase):
    def missing_d(self):
        d = copy.deepcopy(RUNS)
        d['missing'] = [{'name': 'Q 9', 'color': 'blue', 'near': {'lift': SHINO, 'end': 'top'}}]
        return d

    def test_good_file(self):
        g = run(self.missing_d(), wn(item(), item(id='u', ref='Q 9', map='pin', near={'lift': SHINO, 'end': 'top'}),
                                     item(id='v', kind='service', sec='more', ref=None, map='refs', refs=['Q 9', 'Pirveli'])))
        self.assertEqual(g.errors, [])

    def test_line_for_a_run_without_one(self):
        g = run(self.missing_d(), wn(item(ref='Q 9', map='line')))
        self.assertTrue(has(g, 'offers a map line'))

    def test_unknown_run(self):
        self.assertTrue(has(run(None, wn(item(ref='Nowhere'))), 'neither pistes[] nor missing[]'))

    def test_coordinates_in_item(self):
        self.assertTrue(has(run(self.missing_d(), wn(item(ref='Q 9', map='pin', near={'lift': SHINO, 'end': 'top'},
                                                         at=[42.49, 44.49]))), 'coordinates'))

    def test_schema_and_shape(self):
        self.assertTrue(has(run(None, wn(item(), schema=2)), 'schema must be 1'))
        self.assertTrue(has(run(None, wn(item(), item())), 'unique id'))
        self.assertTrue(has(run(None, wn(item(map='pin'))), 'needs near'))
        self.assertTrue(has(run(None, wn(item(src={'url': 'http://x'}))), 'https'))
        bad = item()
        del bad['text']['ka']
        self.assertTrue(has(run(None, wn(bad)), 'text.ka.title'))


class NewRoutes(unittest.TestCase):
    """Rule 6 (decision 110): approximate lines live only in new-routes.json, with their fields."""

    def nr(self, **kw):
        r = copy.deepcopy(ROUTES)
        t3 = next(x for x in r['routes'] if x['id'] == 'tatra-3')
        t3.update(kw)
        return r

    def test_repo_routes_and_items_pass(self):
        wn = json.loads(gate.WHATS_NEW.read_text())
        g = run(None, wn, routes=ROUTES)
        self.assertEqual(g.errors, [])
        self.assertEqual(sum(1 for it in wn['items'] if it['announced']), 6)

    def test_fields_required(self):
        self.assertTrue(has(run(routes=self.nr(approximate=False)), 'approximate must be true'))
        self.assertTrue(has(run(routes=self.nr(confidence='sure')), 'confidence'))
        self.assertTrue(has(run(routes=self.nr(mtaLenM=2.7)), 'mtaLenM'))
        self.assertTrue(has(run(routes=self.nr(source='')), 'source note'))
        r = self.nr()
        del next(x for x in r['routes'] if x['id'] == 'tatra-3')['check']
        self.assertTrue(has(run(routes=r), 'rule 4 check'))

    def test_run_route_keyed_by_missing_name(self):
        self.assertTrue(has(run(routes=self.nr(key='Tatra 9')), 'keyed by its missing[] name'))

    def test_no_computed_length(self):
        self.assertTrue(has(run(routes=self.nr(lenM=2714)), 'not allowed'))

    def test_invented_route_fails_rule4(self):
        # a line climbing back up the mountain: reversed ends make it rise
        t3 = next(x for x in ROUTES['routes'] if x['id'] == 'tatra-3')
        g = [t3['g'][0], t3['g'][-1], t3['g'][0]]
        self.assertTrue(has(run(routes=self.nr(g=g)), 'fails rule 4'))

    def test_route_named_like_a_piste_needs_replaced_by(self):
        self.assertTrue(has(run(routes=self.nr(name='Tatra 1')), 'set replacedBy'))
        self.assertEqual([e for e in run(routes=self.nr(name='Tatra 1', replacedBy='Tatra 1')).errors
                          if 'tatra-3' in e], [])
        self.assertTrue(has(run(routes=self.nr(replacedBy='Nowhere')), 'not in pistes[]'))

    def test_snow_park_tbar_is_a_tag_not_a_line(self):
        r = copy.deepcopy(ROUTES)
        sp = next(x for x in r['routes'] if x['id'] == 'tbar-snowpark')
        self.assertNotIn('g', sp)
        sp['g'] = [[42.49, 44.49], [42.5, 44.5]]
        self.assertTrue(has(run(routes=r), 'no line of its own'))

    def test_item_points_at_unknown_route(self):
        self.assertTrue(has(run(None, wn(item(ref='tatra-3', map='route', routes=['nope'])), routes=ROUTES),
                            'not in new-routes.json'))
        self.assertTrue(has(run(None, wn(item(ref='tatra-3', map='route')), routes=ROUTES), 'needs routes[]'))

    def test_only_announced_items_carry_a_line(self):
        w = json.loads(gate.WHATS_NEW.read_text())
        t3 = next(it for it in w['items'] if it['id'] == 'tatra-3')
        t3['announced'] = False
        g = run(None, w, routes=ROUTES)
        self.assertTrue(has(g, 'only an MTA-announced item may carry'))
        self.assertTrue(has(g, 'new-routes tatra-3: no MTA-announced item uses it'))

    def test_removed_items_stay_out(self):
        # Pini, 14.12.2026: Kobi 2 and New Goodaura 3 are not new; no line, no item, never marked new
        w = json.loads(gate.WHATS_NEW.read_text())
        ids = {it['id'] for it in w['items']}
        self.assertFalse(ids & {'kobi-2', 'new-goodaura-3', 'before-you-go'})
        self.assertFalse({r['id'] for r in ROUTES['routes']} & {'kobi-2', 'new-goodaura-3'})
        self.assertFalse([m for m in RUNS['missing'] if m['name'] in ('Kobi 2', 'New Goodaura 3') and 'new' in m])

    def test_announced_is_required(self):
        it = item()
        del it['announced']
        self.assertTrue(has(run(None, wn(it)), 'announced'))

    def test_new_run_line_still_forbidden_elsewhere(self):
        # a new run with a line in runs-and-lifts.json and no real source still fails rule 1
        d = copy.deepcopy(RUNS)
        t3 = next(x for x in ROUTES['routes'] if x['id'] == 'tatra-3')
        d['pistes'].append({'key': 'Tatra 3', 'name': 'Tatra 3', 'color': 'blue', 'segs': [{'id': 1, 'g': t3['g']}],
                            'research': {'sources': ["MTA's map"]}})
        self.assertTrue(has(run(d, routes=ROUTES), 'Tatra 3'))
        self.assertTrue(has(run(None, wn(item(ref='Tatra 3', map='line', at=t3['g']))), 'coordinates'))


class Lifts(unittest.TestCase):
    def test_reversed_lift(self):
        d = copy.deepcopy(RUNS)
        l = next(l for l in d['lifts'] if l['name'] == 'Shino')
        l['g'] = l['g'][::-1]
        self.assertTrue(has(run(d), 'bottom to top'))


class Fixture(unittest.TestCase):
    def test_fixture_is_current(self):
        on_disk = json.loads((HERE / 'fixtures/map-lines.json').read_text())
        self.assertEqual(on_disk, json.loads(json.dumps(mlf.build())),
                         'tools/fixtures/map-lines.json is stale: python3 tools/check-map-data.py --write-fixture')

    def test_no_line_never_drawn(self):
        for c in mlf.build()['cases']:
            ref = c['item'].get('ref')
            has_line = any(p['key'] == ref and p.get('segs') for p in mlf.DATA['pistes'])
            if c['item']['kind'] == 'run' and not has_line:
                self.assertEqual(c['expect']['drawLine'], [], c['item']['id'])
                self.assertNotEqual(c['expect']['frame'], 'line')

    def test_fixture_data_passes_missing_rules(self):
        # the synthetic missing[] entries obey the same rules as the real ones
        for m in mlf.DATA['missing']:
            self.assertFalse(gate.has_coords(m), m)
            self.assertLessEqual(set(m), gate.MISSING_KEYS)



class LitLines(unittest.TestCase):
    """Architect 15.12.2026 (docs/handoff/2026-12-15-night-litlines/BRIEF.md): a lit line is used only for light."""

    def wn(self):
        return json.loads(gate.WHATS_NEW.read_text())

    def night(self, w):
        return next(it for it in w['items'] if it['kind'] == 'night')

    def test_repo_shape(self):
        lit = {r['id']: r for r in ROUTES['litLines']}
        self.assertEqual(set(lit), {'new-goodaura-3'})
        self.assertEqual(lit['new-goodaura-3']['use'], ['light'])
        self.assertNotIn('new-goodaura-3', {r['id'] for r in ROUTES['routes']})
        n = self.night(self.wn())
        self.assertEqual(n['litLines'], ['new-goodaura-3'])
        self.assertEqual(n['place'], 'New Goodaura 3')
        self.assertEqual(n['refs'], ['New Goodaura'])  # the fallback for readers without litLines
        self.assertEqual(run(None, self.wn(), routes=ROUTES).errors, [])

    def test_lit_line_never_a_route_ref_or_refs(self):
        for f, v in (('routes', ['new-goodaura-3']), ('refs', ['new-goodaura-3']), ('ref', 'new-goodaura-3')):
            w = self.wn()
            t3 = next(it for it in w['items'] if it['id'] == 'tatra-3')
            t3[f] = v if f != 'routes' else t3['routes'] + v
            self.assertTrue(has(run(None, w, routes=ROUTES), 'may be used only for light'), f)

    def test_lit_only_line_never_in_routes(self):
        r = copy.deepcopy(ROUTES)
        t3 = next(x for x in r['routes'] if x['id'] == 'tatra-3')
        t3['use'] = ['light']
        self.assertTrue(has(run(None, self.wn(), routes=r), 'never in routes[]'))
        r = copy.deepcopy(ROUTES)
        r['litLines'][0]['id'] = 'tatra-3'
        self.assertTrue(has(run(None, self.wn(), routes=r), 'never in routes[]'))

    def test_use_is_light_only(self):
        r = copy.deepcopy(ROUTES)
        r['litLines'][0]['use'] = ['light', 'draw']
        self.assertTrue(has(run(None, self.wn(), routes=r), 'use must be exactly'))

    def test_no_computed_length(self):
        r = copy.deepcopy(ROUTES)
        r['litLines'][0]['lenM'] = 1253
        self.assertTrue(has(run(None, self.wn(), routes=r), 'fields not allowed'))

    def test_rule4_on_the_lit_line(self):
        r = copy.deepcopy(ROUTES)
        r['litLines'][0]['g'] = [[a, b + 0.03] for a, b in r['litLines'][0]['g']]  # 2.5 km east: no station near its ends
        self.assertTrue(has(run(None, self.wn(), routes=r), 'litLines new-goodaura-3: fails rule 4'))

    def test_night_item_fields(self):
        w = self.wn(); del self.night(w)['place']
        self.assertTrue(has(run(None, w, routes=ROUTES), 'needs place'))
        w = self.wn(); self.night(w)['litLines'] = ['nope']
        self.assertTrue(has(run(None, w, routes=ROUTES), "'nope' not in new-routes.json litLines"))
        w = self.wn(); del self.night(w)['litLines']
        g = run(None, w, routes=ROUTES)
        self.assertTrue(has(g, 'place goes only with litLines'))
        self.assertTrue(has(g, 'no item lights it'))
        w = self.wn(); t3 = next(it for it in w['items'] if it['id'] == 'tatra-3'); t3['litLines'] = ['new-goodaura-3']
        self.assertTrue(has(run(None, w, routes=ROUTES), 'only the night item may carry litLines'))

    def test_use_fixture_lit_cases(self):
        f = json.loads((HERE / 'fixtures' / 'approx-routes-use.json').read_text())
        allowed = {c['use'] for c in f['litCases'] if c['allowed']}
        self.assertEqual(allowed, {'light'})
        denied = {c['use'] for c in f['litCases'] if not c['allowed']}
        self.assertTrue({'draw', 'tap', 'mark', 'new_lens', 'run_facts', 'share_line', 'dayrec', 'film', 'profile'} <= denied)
        self.assertNotIn('light', {c['use'] for c in f['cases']})  # the route gate is unchanged

if __name__ == '__main__':
    unittest.main(verbosity=1)
