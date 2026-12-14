#!/usr/bin/env python3
"""Builds site/data/services.json: useful places (toilets, ATMs, parking, rental, help...) and MTA's four live cameras.

Design: canvas page `svc` (SC00 to SC13), `design/handoff/2026-12-13-services-layer-2/README.md` ("Round 3" wins) and the
data proposal in `design/handoff/2026-12-13-services-layer/README.md`.

Inputs (in the repo, so the build is repeatable and offline):
  tools/services-osm-cache.json  the OSM objects (kind, name, position, tags, version, edit date), (c) OpenStreetMap, ODbL
  site/data/places.json          the stations (lift ends): where a place is, "by the top station of X"
Output: site/data/services.json

Commands:
  python3 tools/build-services.py            build the output
  python3 tools/build-services.py --check    fail if the output on disk differs from a fresh build
  python3 tools/build-services.py --refresh  re-download the area from the OSM API map call into the cache
                                             (api.openstreetmap.org), then build; prints added, removed and moved;
                                             a removed rescue post fails until a person confirms (--confirm-removed)

Rules (accuracy rules 1 and 2): positions only from OSM, never from MTA's map, never added by hand. The cameras claim
no position: each is tied to a real place of ours (a lift end or a cafe) and only ever said to be "near" it.
"""
import json, math, re, sys, urllib.request, xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "tools" / "services-osm-cache.json"
PLACES = ROOT / "site" / "data" / "places.json"
LIFTS = ROOT / "site" / "data" / "runs-and-lifts.json"
OUT = ROOT / "site" / "data" / "services.json"
BBOX = [44.44, 42.455, 44.53, 42.56]  # lon0, lat0, lon1, lat1
ATTRIBUTION = "(c) OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright"
KINDS = ["wc", "atm", "parking", "fuel", "rental", "tickets", "kids", "view", "rescue", "pharmacy", "police"]
HELP = {"rescue", "pharmacy", "police"}
MERGE_M = 15        # one kind within this merges (the extra ids in "also")
MERGE_VIEW_M = 120  # viewpoints: the Friendship Monument balcony is tagged vertex by vertex
NEAR_M = 600        # a station further than this is not "near"
MOVED_M = 25

# MTA's four cameras (https://mta.ski/en/resorts/gudauri-kobi#webcams, read 13.12.2026). MTA gives no position: each is
# tied to a real place of ours (design SC10 to SC13), a placement choice to check against the first live picture.
CAMS = [
    {"id": "soliko", "name": "Soliko", "lift": "Soliko", "end": "bottom",
     "url": "https://www.youtube.com/watch?v=vBVWcSjPAZM", "source": "Vitamin Cafe"},
    {"id": "goodaura", "name": "Goodaura", "lift": "Goodaura", "end": "top"},
    {"id": "vitamin", "name": "Vitamin Gudauri", "place": "n4685037390"},
    {"id": "kudebi", "name": "MTA Kudebi", "lift": "Kudebi", "end": "top",
     "url": "https://www.youtube.com/watch?v=7uoyrER_QB4", "source": "Vitamin Cafe"},
]
# Pini (14.12.2026): Soliko and Kudebi open a public YouTube live stream of the channel @Cafe_Vitamin_Gudauri (MTA's page
# shows no video). Optional "url" and "source"; the apps open the url outside the app and never ask YouTube anything.
CAMS_URL = "https://mta.ski/en/resorts/gudauri-kobi#webcams"


def kind_of(tags):
    """The kind of an OSM object from its tags (round 1 data proposal), or None."""
    a = tags.get("amenity"); s = tags.get("shop")
    if a == "rescue_station" or tags.get("emergency") == "mountain_rescue": return "rescue"
    if a == "pharmacy": return "pharmacy"
    if a == "police": return "police"
    if a == "toilets": return "wc"
    if a == "atm" or (a == "bank" and tags.get("atm") == "yes"): return "atm"
    if a == "fuel": return "fuel"
    if a == "parking": return "parking"
    if a == "ski_rental" or s in ("ski", "sports", "rental"): return "rental"
    if s == "ticket": return "tickets"
    if tags.get("leisure") == "playground": return "kids"
    if tags.get("tourism") == "viewpoint" and tags.get("noexit") != "yes": return "view"
    return None


def dist(a, b):
    """metres between two [lat, lon]"""
    k = math.pi / 180
    x = (b[1] - a[1]) * k * math.cos((a[0] + b[0]) / 2 * k); y = (b[0] - a[0]) * k
    return 6371000 * math.hypot(x, y)


def merge(items):
    """One kind within MERGE_M (views MERGE_VIEW_M): the first by id keeps its place, the others go to "also"."""
    out = []
    for it in sorted(items, key=lambda i: (i["kind"], i["osm"])):
        lim = MERGE_VIEW_M if it["kind"] == "view" else MERGE_M
        host = next((o for o in out if o["kind"] == it["kind"] and dist(o["ll"], it["ll"]) <= lim), None)
        if host is None: out.append(dict(it, also=list(it.get("also", []))))
        else:
            host["also"] = sorted(set(host["also"]) | {it["osm"]} | set(it.get("also", [])))
            host["name"] = host["name"] or it["name"]
    return out


def stations(places):
    """[(station id, [lat, lon], lift name, end)] from places.json; the first named lift end names the station."""
    out = []
    for s in places["stations"]:
        e = next((e for e in s.get("ends", []) if e.get("lift")), None)
        out.append((s["id"], s["ll"], e["lift"] if e else None, e["end"] if e else None))
    return out


def build(cache, places):
    sts = stations(places)
    # architect (14.12.2026): no place sits in both files; the station sheet's wc and aid stay in places.json, and the app
    # shows them on the places screen from there
    taken = {p["id"] for p in places["places"]}
    items = []
    for it in merge(cache["items"]):
        if ({it["osm"]} | set(it.get("also", []))) & taken: continue
        tags = it.get("tags", {})
        o = {"id": it["osm"], "kind": it["kind"], "name": it.get("name"), "ll": [round(it["ll"][0], 6), round(it["ll"][1], 6)]}
        best = min(sts, key=lambda s: dist(s[1], it["ll"]))
        d = dist(best[1], it["ll"])
        if d <= NEAR_M and best[2]:
            o["lift"] = best[2]; o["end"] = best[3]; o["nearM"] = int(round(d / 10.0)) * 10
        if tags.get("opening_hours"): o["hours"] = tags["opening_hours"]
        if tags.get("fee") in ("yes", "no"): o["fee"] = tags["fee"] == "yes"
        if tags.get("operator"): o["operator"] = tags["operator"]
        if it.get("ts"): o["date"] = it["ts"]
        if it.get("also"): o["also"] = it["also"]
        items.append(o)
    items.sort(key=lambda o: (KINDS.index(o["kind"]), o["id"]))
    # architect (14.12.2026): no camera coordinates are stored; each camera names an anchor of ours (a lift end of
    # runs-and-lifts.json or a place id of places.json) and the app places it "about here"
    lifts = {l.get("name") for l in json.loads(LIFTS.read_text())["lifts"]}
    pl = {p["id"]: p for p in places["places"]}
    cams = []
    for c in CAMS:
        if "lift" in c:
            assert c["lift"] in lifts, c
            cam = {"id": c["id"], "name": c["name"], "lift": c["lift"], "end": c["end"]}
        else:
            p = pl[c["place"]]
            cam = {"id": c["id"], "name": c["name"], "placeId": p["id"], "place": p["name"]}
        if c.get("url"):
            assert re.fullmatch(r"https://www\.youtube\.com/watch\?v=[A-Za-z0-9_-]{11}", c["url"]), c
            cam["url"] = c["url"]; cam["source"] = c["source"]
        cams.append(cam)
    return {"schema": 1, "fetched": cache["fetched"], "attribution": ATTRIBUTION, "bbox": BBOX, "kinds": KINDS, "help": sorted(HELP),
            "items": items, "cams": cams, "camsUrl": CAMS_URL}


def dump(o):
    return json.dumps(o, ensure_ascii=False, separators=(",", ":")) + "\n"


def refresh(confirm_removed=False):
    """The OSM API map call over the bbox: every node or way with a kind, its centroid for a way."""
    url = "https://api.openstreetmap.org/api/0.6/map?bbox=" + ",".join(str(v) for v in BBOX)
    req = urllib.request.Request(url, headers={"User-Agent": "gudauri-ski-trip build-services"})
    root = ET.fromstring(urllib.request.urlopen(req, timeout=120).read())
    nodes = {n.get("id"): (float(n.get("lat")), float(n.get("lon"))) for n in root.iter("node")}
    found = []
    for el in list(root.iter("node")) + list(root.iter("way")):
        tags = {t.get("k"): t.get("v") for t in el.iter("tag")}
        k = kind_of(tags)
        if not k: continue
        if el.tag == "node": ll = [float(el.get("lat")), float(el.get("lon"))]
        else:
            pts = [nodes[n.get("ref")] for n in el.iter("nd") if n.get("ref") in nodes]
            if not pts: continue
            ll = [sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)]
        keep = {t: tags[t] for t in ("amenity", "shop", "name", "opening_hours", "fee", "operator", "emergency") if t in tags}
        found.append({"kind": k, "name": tags.get("name"), "ll": ll, "osm": el.tag[0] + el.get("id"), "v": int(el.get("version", 0)),
                      "ts": (el.get("timestamp") or "")[:10], "tags": keep})
    old = json.loads(CACHE.read_text())
    new = merge(found)
    was = {i["osm"]: i for i in old["items"]}; now = {i["osm"]: i for i in new}
    gone = [i for k2, i in was.items() if k2 not in now]
    for k2 in now:
        if k2 not in was: print("added", k2, now[k2]["kind"], now[k2]["name"])
        elif dist(was[k2]["ll"], now[k2]["ll"]) > MOVED_M: print("moved", k2, round(dist(was[k2]["ll"], now[k2]["ll"])), "m")
    for i in gone: print("removed", i["osm"], i["kind"], i["name"])
    if any(i["kind"] == "rescue" for i in gone) and not confirm_removed:
        sys.exit("a rescue post left OSM: check it, then run again with --confirm-removed")
    import datetime
    old.update(items=new, fetched=datetime.date.today().isoformat())
    CACHE.write_text(json.dumps(old, ensure_ascii=False, indent=1) + "\n")


def main():
    if "--refresh" in sys.argv: refresh("--confirm-removed" in sys.argv)
    out = dump(build(json.loads(CACHE.read_text()), json.loads(PLACES.read_text())))
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != out: sys.exit("site/data/services.json is not the build of tools/build-services.py: run it")
        print("services.json ok"); return
    OUT.write_text(out)
    d = json.loads(out); print(f"services.json: {len(d['items'])} places, {len(d['cams'])} cameras")


if __name__ == "__main__":
    main()
