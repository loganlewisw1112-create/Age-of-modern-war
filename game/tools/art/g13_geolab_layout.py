"""G13 UNDERSTRIKE - GEOLOGY + MATERIALS LAB (RES-03-R), the first add-on lab: layout v1, wireframe and checks.

Same plan grid, item format and checks as the main lab floor (tools/art/g13_lab_wireframe.py, layout_lab_v1_1.json):
hall tile (0,0) = (0 m, 0 m), x east, y south, 4 m tiles. The strip east of the hall is docs/g13/FULL_FLOORS.md section 8.2:
a door in the hall's east wall at y 30-34 m, a 4 m tunnel with a bay door, a corridor and four add-on bays, two on each side.
Every bay is 40 x 20 m with its door in the same place, so any later lab type fits any bay.
Run: py -3.13 g13_geolab_layout.py <out_dir> <layout_v7.json> <layout_lab_v1_1.json>
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT, F_MAG, F_LAB = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
MAG = {i["id"]: i for i in json.load(open(F_MAG))["items"]}
LAB = json.load(open(F_LAB))
HALL, STRIP = (0, 80, 0, 56), (80, 168, 0, 56)
LIFT, STAIRS, SHARED_WL = (4, 20, 4, 20), (4, 12, 36, 48), (20.4, 27.6, -9.4, -0.6)
BAYS = [("bay 1", 84, 124, 8, 28), ("bay 2", 128, 168, 8, 28), ("bay 3", 84, 124, 36, 56), ("bay 4", 128, 168, 36, 56)]
BX, BY = 84, 8                     # bay 1 holds the first lab

def at(i, x0, x1, y0, y1, level, kind, note):
    return (i, BX + x0, BX + x1, BY + y0, BY + y1, level, kind, note)

ITEMS = [
    ("tunnel", 80, 84, 30, 34, "strip", "passage", "4 m through the rock rim; bay door, 4 x 4 m, shuts in a raid"),
    ("corridor", 84, 168, 30, 34, "strip", "passage", "serves all four bays; only as far as the last bay that was dug"),
    ("bay door", 100, 104, 28, 30, "strip", "airlock", "4 m wide sliding door through the 2 m wall between corridor and bay"),
    at("core store", 0.6, 5, 1, 11, "bay", "store", "rack 10 x 2.4 x 5 m, 9 levels of 8 places; tray stacker on a floor rail"),
    at("core logging table", 5.2, 13, 9, 11, "bay", "room", "roller table from the stacker; scan arch with line light; geologist's side to the south"),
    at("cutting and thin-section room", 8, 16, 0.8, 6, "bay", "lab", "wet room: core saw, lapping machine, polishing bench; dust and mist drawn off"),
    at("furnace room", 19, 26, 0.8, 6, "bay", "lab", "two box furnaces to 1,700 C, charging arm, cooling table, hood over both"),
    at("fume and dust plant", 29, 39.4, 0.8, 6, "bay", "plant", "bag filter with dust drum, wet scrubber, double filter housing, fan, stack into the bunker exhaust"),
    at("microscope room", 1, 11, 14, 19.4, "bay", "room", "three polarising microscopes with screens on anti-vibration benches, slide cabinet"),
    at("entrance lane", 16, 20, 9, 20, "bay", "passage", "kept clear: carts from the bay door"),
    at("press hall", 23, 29, 9, 19.4, "bay", "lab", "two 4 m load frames, power pack, blast screens, console"),
    at("sealed sample suite", 32, 39.4, 9, 19.4, "bay", "airlock", "air-locked: cart dock, three glove boxes, sample vault; own exhaust, always below room pressure"),
]
CHAINS = {
    "sample route (sealed box)": ["tunnel", "corridor", "bay door", "entrance lane"],
    "core route": ["core store", "core logging table"],
}
AISLES = [("sealed box cart: lane to suite dock", 20, 23, 9, 19.4), ("press hall to suite", 29, 32, 6, 19.4), ("main aisle", 5, 39.4, 6, 9)]
R = {i[0]: tuple(i[1:5]) for i in ITEMS}

def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6

def touch(a, b, tol=0.25):
    if abs(a[1] - b[0]) < tol or abs(b[1] - a[0]) < tol:
        if min(a[3], b[3]) - max(a[2], b[2]) >= 1.5: return True
    if abs(a[3] - b[2]) < tol or abs(b[3] - a[2]) < tol:
        if min(a[1], b[1]) - max(a[0], b[0]) >= 1.5: return True
    return False

checks = []
inside = lambda r, o: r[0] >= o[0] - 1e-6 and r[1] <= o[1] + 1e-6 and r[2] >= o[2] - 1e-6 and r[3] <= o[3] + 1e-6
bay1 = tuple(BAYS[0][1:])
bad = [i[0] for i in ITEMS if not inside(R[i[0]], STRIP if i[5] == "strip" else bay1)]
checks.append(("strip items inside the strip x 80-168, y 0-56; lab items inside bay 1", not bad, ", ".join(bad) or "all placed"))
hit = [(i[0], n) for i in ITEMS for n, r in [("main lift", LIFT), ("main stairs", STAIRS), ("shared weapons lift", SHARED_WL)] if ov(R[i[0]], r)]
checks.append(("main lift, main stairs and the shared weapons lift shaft stay clear", not hit, str(hit) if hit else "clear"))
pairs = [(a[0], b[0]) for k, a in enumerate(ITEMS) for b in ITEMS[k + 1:] if ov(R[a[0]], R[b[0]])]
checks.append(("no two items overlap", not pairs, str(pairs) if pairs else "%d items" % len(ITEMS)))
ups = [(n, (MAG[n]["f"][0], MAG[n]["f"][1], MAG[n]["r"][0], MAG[n]["r"][1])) for n in ("terminal lift", "small launch tube", "big launch tube", "heavy lift")]
room = [(b[0], tuple(b[1:])) for b in BAYS] + [("tunnel", R["tunnel"]), ("corridor", R["corridor"])]
hit2 = [(a, n) for a, r in room for n, q in ups if ov(r, q)]
checks.append(("all four bays, tunnel and corridor clear of the maglev floor's lifts and tubes", not hit2, str(hit2) if hit2 else "clear: " + ", ".join(n for n, _ in ups)))
for nm, ch in CHAINS.items():
    gaps = [(a, b) for a, b in zip(ch, ch[1:]) if not touch(R[a], R[b])]
    checks.append(("%s: each step shares a wall for a door" % nm, not gaps, " -> ".join(ch) if not gaps else str(gaps)))
door = (74, 80, 30, 34)
block = [i["id"] for i in LAB["items"] if ov((i["x"][0], i["x"][1], i["y"][0], i["y"][1]), door)]
checks.append(("the main lab hall is clear for 6 m in front of the tunnel (x 74-80, y 30-34)", not block, ", ".join(block) or "clear"))
sizes = {(b[2] - b[1], b[4] - b[3]) for b in BAYS}
rockgap = [(a[0], b[0]) for k, a in enumerate(BAYS) for b in BAYS[k + 1:] if ov(tuple(a[1:]), tuple(b[1:]), 3.9)]
checks.append(("four equal bays of 40 x 20 m with 4 m of rock between them and to the hall", sizes == {(40, 20)} and not rockgap and min(b[1] for b in BAYS) - HALL[1] >= 4, str(sizes)))
allowed = {frozenset(("core store", "core logging table"))}
labi = [i for i in ITEMS if i[5] == "bay"]
tight = [(a[0], b[0]) for k, a in enumerate(labi) for b in labi[k + 1:] if frozenset((a[0], b[0])) not in allowed and ov(R[a[0]], R[b[0]], 2.99)]
checks.append(("3 m aisles between lab items", not tight, str(tight) if tight else "all aisles >= 3 m"))

S, OX, OY = 10, 40, 80
W, H = OX + 176 * S, OY + 58 * S + 250
img = Image.new("RGB", (W, H), (24, 26, 30)); d = ImageDraw.Draw(img)
try:
    font, big = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 14), ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 20)
except OSError:
    font = big = ImageFont.load_default()
px = lambda x, y: (OX + x * S, OY + y * S)
def rect(r, fill, outline, w=2): d.rectangle([px(r[0], r[2]), px(r[1], r[3])], fill=fill, outline=outline, width=w)
for g in range(0, 173, 4): d.line([px(g, 0), px(g, 56)], fill=(34, 36, 40))
for g in range(0, 57, 4): d.line([px(0, g), px(172, g)], fill=(34, 36, 40))
rect(HALL, (44, 48, 52), (150, 150, 150), 3); d.text(px(40, 25), "MAIN LAB HALL (approved, unchanged)", fill=(220, 220, 220), font=font, anchor="mm")
KC = {"passage": ((56, 60, 64), (150, 150, 150)), "room": ((70, 80, 96), (170, 190, 220)), "airlock": ((60, 96, 110), (120, 220, 240)), "lab": ((100, 60, 70), (240, 120, 130)),
      "plant": ((80, 76, 60), (220, 200, 120)), "pass": ((96, 90, 60), (250, 220, 90)), "clean": ((60, 90, 80), (120, 240, 200)), "dock": ((90, 80, 60), (240, 190, 110)), "store": ((60, 70, 100), (140, 170, 255))}
for i in LAB["items"]:
    if i["level"] == "hall": rect((*i["x"], *i["y"]), (52, 56, 60), (96, 100, 104), 1)
for b in BAYS:
    rect(tuple(b[1:]), (40, 42, 46) if b[0] == "bay 1" else (30, 32, 36), (200, 170, 70), 2)
    if b[0] != "bay 1": d.text(px((b[1] + b[2]) / 2, (b[3] + b[4]) / 2), b[0].upper() + "\nfree, for a later lab", fill=(200, 170, 70), font=font, anchor="mm", align="center")
SHORT = {"tunnel": "", "corridor": "CORRIDOR", "bay door": "DOOR", "core logging table": "LOGGING", "cutting and thin-section room": "CUTTING +\nTHIN SECTIONS", "furnace room": "FURNACES",
         "fume and dust plant": "FUME + DUST PLANT", "microscope room": "MICROSCOPES", "entrance lane": "LANE", "press hall": "PRESSES", "sealed sample suite": "SEALED\nSAMPLES", "core store": "CORE\nSTORE"}
for i in ITEMS:
    rect(R[i[0]], *KC[i[6]])
    r = R[i[0]]; d.multiline_text(px((r[0] + r[1]) / 2, (r[2] + r[3]) / 2), SHORT[i[0]], fill=(240, 240, 240), font=font, anchor="mm", align="center")
d.text((20, 12), "GEOLOGY + MATERIALS LAB - LAYOUT V1 - 40 x 20 M BAY IN THE STRIP EAST OF THE MAIN LAB HALL", fill=(255, 255, 255), font=big)
d.text((20, 42), "Grid 4 m. The strip has four equal bays; the first lab also digs the tunnel and the corridor as far as its own door.", fill=(220, 220, 180), font=font)
y = OY + 58 * S
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font); y += 22
img.save(os.path.join(OUT, "geolab_wireframe_v1.png"))
json.dump({"_about": "Geology + materials lab (add-on lab, bay 1) layout v1. Not yet seen by the owner. Generated by tools/art/g13_geolab_layout.py.",
           "hall": HALL, "strip": STRIP, "lift": LIFT, "stairs": STAIRS, "shared_weapons_lift": SHARED_WL,
           "bays": [{"id": b[0], "x": [b[1], b[2]], "y": [b[3], b[4]]} for b in BAYS],
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "chains": CHAINS, "checks": [{"check": c[0], "pass": bool(c[1]), "evidence": c[2]} for c in checks]}, open(os.path.join(OUT, "layout_geolab_v1.json"), "w"), indent=1)
for c in checks: print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
