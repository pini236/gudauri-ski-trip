#!/usr/bin/env python3
"""Tests for tools/build-services.py: the kind mapping from OSM tags, the merge rule, and the file on disk."""
import importlib.util, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("bs", ROOT / "tools" / "build-services.py")
bs = importlib.util.module_from_spec(spec); spec.loader.exec_module(bs)
fails = []


def eq(a, b, what):
    if a != b: fails.append(f"{what}: {a!r} != {b!r}")


eq(bs.kind_of({"amenity": "toilets"}), "wc", "toilets")
eq(bs.kind_of({"amenity": "atm"}), "atm", "atm")
eq(bs.kind_of({"amenity": "bank", "atm": "yes"}), "atm", "bank with atm")
eq(bs.kind_of({"amenity": "bank"}), None, "bank without atm")
eq(bs.kind_of({"amenity": "parking"}), "parking", "parking")
eq(bs.kind_of({"amenity": "fuel"}), "fuel", "fuel")
eq(bs.kind_of({"shop": "ski"}), "rental", "ski shop")
eq(bs.kind_of({"amenity": "ski_rental"}), "rental", "ski rental")
eq(bs.kind_of({"shop": "ticket"}), "tickets", "tickets")
eq(bs.kind_of({"leisure": "playground"}), "kids", "playground")
eq(bs.kind_of({"tourism": "viewpoint"}), "view", "view")
eq(bs.kind_of({"tourism": "viewpoint", "noexit": "yes"}), None, "view vertex")
eq(bs.kind_of({"amenity": "rescue_station"}), "rescue", "rescue")
eq(bs.kind_of({"emergency": "mountain_rescue"}), "rescue", "mountain rescue")
eq(bs.kind_of({"amenity": "pharmacy"}), "pharmacy", "pharmacy")
eq(bs.kind_of({"amenity": "police"}), "police", "police")
eq(bs.kind_of({"amenity": "restaurant"}), None, "food stays in places.json")

a = {"kind": "wc", "name": None, "ll": [42.47, 44.49], "osm": "n1"}
b = {"kind": "wc", "name": "WC", "ll": [42.47005, 44.49], "osm": "n2"}   # about 6 m
c = {"kind": "atm", "name": None, "ll": [42.47005, 44.49], "osm": "n3"}  # another kind: never merged
d = {"kind": "view", "name": None, "ll": [42.471, 44.49], "osm": "n4"}
e = {"kind": "view", "name": None, "ll": [42.4718, 44.49], "osm": "n5"}  # about 89 m: one viewpoint
m = bs.merge([a, b, c, d, e])
eq(len(m), 3, "merged count")
wc = next(i for i in m if i["kind"] == "wc")
eq((wc["osm"], wc["also"], wc["name"]), ("n1", ["n2"], "WC"), "wc merge keeps the first id and a name")
eq(next(i for i in m if i["kind"] == "view")["also"], ["n5"], "views within 120 m")

out = json.loads((ROOT / "site" / "data" / "services.json").read_text())
eq(out["schema"], 1, "schema")
eq(len(out["cams"]), 4, "four cameras")
eq(all(set(c) >= {"id", "name"} and ("lift" in c or "placeId" in c) for c in out["cams"]), True, "every camera is tied to a place of ours")
eq(any("ll" in c for c in out["cams"]), False, "no camera coordinates are stored (architect)")
import re
eq(all(re.fullmatch(r"https://www\.youtube\.com/watch\?v=[A-Za-z0-9_-]{11}", c["url"]) and c.get("source") for c in out["cams"] if "url" in c), True,
   "a camera url is a YouTube watch link with a source")
eq(sorted(c["id"] for c in out["cams"] if "url" in c), ["kudebi", "soliko"], "Soliko and Kudebi have a live stream")
eq(out["camsUrl"].startswith("https://mta.ski/"), True, "the others keep MTA's page")
taken = {p["id"] for p in json.loads((ROOT / "site" / "data" / "places.json").read_text())["places"]}
eq([i["id"] for i in out["items"] if ({i["id"]} | set(i.get("also", []))) & taken], [], "no place in both services.json and places.json (architect)")
eq(all(i["kind"] in out["kinds"] for i in out["items"]), True, "kinds")
eq(all(bs.BBOX[1] <= i["ll"][0] <= bs.BBOX[3] and bs.BBOX[0] <= i["ll"][1] <= bs.BBOX[2] for i in out["items"]), True, "inside the bbox")
eq("OpenStreetMap" in out["attribution"], True, "ODbL attribution")
eq(sum(1 for i in out["items"] if i["kind"] in out["help"]) >= 1, True, "help places")

if fails:
    print("\n".join(fails)); sys.exit(1)
print("build-services: all checks pass")
