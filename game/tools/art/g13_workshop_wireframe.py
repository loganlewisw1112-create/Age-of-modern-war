"""G13 UNDERSTRIKE - VEHICLE WORKSHOP (floor 12 of the bunker section, above Storage and the Lab floor): layout v1 proposal.

Plan grid as every bunker floor (tools/art/g13_bunker_stack_fit.py): hall tile (0,0) = (0 m, 0 m), x east, y south,
4 m tiles, hall 80 x 56 m; the main lift (x 4-20, y 4-20) and main stairs (x 4-12, y 36-48) are at the same spot on
every floor; rooms behind the north (y < 0) and west (x < 0) walls sit 12 m back (out of the 4 m rock rim and the
band the 7 m walls hide from the camera), reached by corridors (the lab floor's v1.1 rule).

What the floor does (game): the Vehicle Workshop repairs parked vehicles (sim/systems/understrike11.gd: room
"workshop", "Repairs parked vehicles") and assembles the twelve tunnel borers in its bays; the MB-10 Leviathan takes
two bays (content/units.json understrike_bays); section role "repairs what the trains bring in".
Real-world models (research 2026-12-11):
  - US Army Tactical Equipment Maintenance Facility (UFC 4-214-02): column-free repair bays, every bay under a
    travelling bridge crane (32 t on heavy bays), a maintenance pit, vehicle exhaust extraction, wash rack,
    POL storage, bays opening onto vehicle access aisles;
  - commercial heavy-vehicle shops: overhead reel banks (oil, grease, air, exhaust), mobile column lifts, tyre
    inflation cage, powerpack (engine + transmission) lifted out as one unit and run on a test stand with a brake
    (dynamometer) before it goes back in.
Run:  python3 g13_workshop_wireframe.py <out_dir>   -> layout_workshop_v1.json, workshop_wireframe_v1.png, checks.
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/workshop"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
LAY = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json")))
MAG = {i["id"]: i for i in LAY["items"]}

HALL = (0, 80, 0, 56)
LIFT = (4, 20, 4, 20)
STAIRS = (4, 12, 36, 48)
SHARED_WL = (20.4, 27.6, -9.4, -0.6)      # shared weapons lift: passes this floor (deep stores -> maglev), no stop
AISLE = (0, 80, 20, 36)                   # vehicle drive aisle: lift landing -> wash bay, repair bays, paint tunnel (west wall)
CRANE = (36, 80, 4, 20)                   # 32 t bridge crane runway over all four repair bays

# (id, x0, x1, y0, y1, level, kind, note) - level: hall | behind (a room behind a wall)
ITEMS = [
    # ---- the bay row along the north wall, opening south onto the drive aisle
    ("wash bay", 24, 33, 4, 20, "hall", "wash", "drive-in wash rack: underbody jets, hose gantry, grated drain to the water plant"),
    ("repair bay 1", 36, 47, 4, 20, "hall", "bay", "inspection pit with pit jack, reel bank, exhaust extraction"),
    ("repair bay 2", 47, 58, 4, 20, "hall", "bay", "mobile column lifts, reel bank, exhaust extraction"),
    ("repair bay 3", 58, 69, 4, 20, "hall", "bay", "borer assembly jigs; with bay 4 the two-bay slot for the MB-10 Leviathan"),
    ("repair bay 4", 69, 80, 4, 20, "hall", "bay", "borer assembly jigs; cutter-head stand"),
    # ---- south side shops
    ("powerpack shop", 16, 30, 40, 54, "hall", "shop", "powerpack stands, engine + transmission split / mate, jib crane"),
    ("engine test cell", 33, 42, 40, 54, "hall", "cell", "enclosed: powerpack on a test stand with a brake, exhaust stack, control window"),
    ("parts store + tool crib", 45, 60, 40, 54, "hall", "store", "vertical lift modules, pallet racking, issue counter, AMR parts carts to the bays"),
    ("track + wheel shop", 63, 78, 38, 48, "hall", "shop", "track link press, tyre changer, tyre inflation cage, wheel balancer"),
    ("workshop office", 63, 78, 51, 55, "hall", "room", "job board, maintenance planning, parts ordering"),
    # ---- behind the north wall (12 m back), each with its corridor
    ("wash water plant", 24, 34, -24, -12, "behind", "plant", "oil-water separator, settling tanks, filters: the wash water goes round again"),
    ("wash plant corridor", 28, 32, -12, 0, "behind", "passage", "maintenance door to the water plant"),
    ("POL store", 36, 46, -28, -12, "behind", "plant", "bulk oil, grease and coolant tanks, waste-oil tank, pumps feeding the bay reel banks"),
    ("POL corridor", 40, 44, -12, 0, "behind", "passage", "drum and IBC delivery by forklift"),
    ("weld + fabrication shop", 48, 62, -28, -12, "behind", "shop", "armour plate cutting table, welding bays with fume extraction, press brake"),
    ("weld corridor", 52, 56, -12, 0, "behind", "passage", "plate delivery by forklift"),
    ("battery shop", 64, 76, -24, -12, "behind", "room", "battery chargers, ventilated for hydrogen, eyewash, acid spill kit"),
    ("battery corridor", 68, 72, -12, 0, "behind", "passage", "battery carts along the walkway behind the bays"),
    # ---- behind the west wall
    ("compressor room", -28, -12, 2, 14, "behind", "plant", "two screw compressors, dryer, receivers: shop air for tools, lifts and reels"),
    ("compressor corridor", -12, 0, 4, 12, "behind", "passage", "maintenance door"),
    ("paint + blast booth", -34, -12, 18, 34, "behind", "booth", "drive-in booth: grit blast, then paint; floor and ceiling filters"),
    ("paint tunnel", -12, 0, 24, 32, "behind", "passage", "8 m vehicle tunnel from the west end of the drive aisle into the booth"),
    ("electronics + calibration shop", -28, -12, 38, 50, "behind", "room", "sensor, radio and fire-control benches; calibration racks"),
    ("electronics corridor", -12, 0, 40, 48, "behind", "passage", "door from the hall"),
]
ROOM_CORRIDOR = {"wash water plant": "wash plant corridor", "POL store": "POL corridor", "weld + fabrication shop": "weld corridor",
                 "paint + blast booth": "paint tunnel", "compressor room": "compressor corridor", "battery shop": "battery corridor",
                 "electronics + calibration shop": "electronics corridor"}
BAYS = ["repair bay 1", "repair bay 2", "repair bay 3", "repair bay 4"]


def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6


def touch(a, b, need=1.5):   # share an edge at least `need` m long (room for a door)
    if abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6:
        return min(a[3], b[3]) - max(a[2], b[2]) >= need
    if abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6:
        return min(a[1], b[1]) - max(a[0], b[0]) >= need
    return False


R = {i[0]: (i[1], i[2], i[3], i[4]) for i in ITEMS}
checks = []
# 1 placement
bad = [i[0] for i in ITEMS if (i[5] == "hall" and not (i[1] >= 0 and i[2] <= 80 and i[3] >= 0 and i[4] <= 56))
       or (i[5] == "behind" and not (i[4] <= 0 or i[2] <= 0))]
checks.append(("hall items inside the 80 x 56 hall; rooms only behind the north or west wall", not bad, ", ".join(bad) or "all placed"))
# 2 fixed shafts
hit = [(i[0], n) for i in ITEMS for n, r in [("main lift", LIFT), ("main stairs", STAIRS), ("shared weapons lift", SHARED_WL)] if ov(R[i[0]], r)]
checks.append(("main lift, main stairs and the shared weapons lift shaft stay clear", not hit, str(hit) if hit else "clear"))
# 3 overlaps
pairs = [(a[0], b[0]) for k, a in enumerate(ITEMS) for b in ITEMS[k + 1:] if ov(R[a[0]], R[b[0]])]
checks.append(("no two items overlap", not pairs, str(pairs) if pairs else "%d items" % len(ITEMS)))
# 4 the maglev floor's rising shafts
ups = [(n, (MAG[n]["f"][0], MAG[n]["f"][1], MAG[n]["r"][0], MAG[n]["r"][1])) for n in ("terminal lift", "small launch tube", "big launch tube", "heavy lift")]
hit2 = [(i[0], n) for i in ITEMS for n, r in ups if ov(R[i[0]], r)] + [("hall", n) for n, r in ups if ov(HALL, r)]
checks.append(("clear of the maglev floor's lifts and tubes rising through this floor", not hit2, str(hit2) if hit2 else "clear: " + ", ".join(n for n, _ in ups)))
# 5 vehicle route: the drive aisle is free, touches the lift landing, the wash bay, every repair bay and the paint tunnel
in_aisle = [i[0] for i in ITEMS if i[5] == "hall" and ov(R[i[0]], AISLE)]
reach = [n for n in ["wash bay"] + BAYS if not touch(R[n], AISLE, 8.0)]
ok5 = not in_aisle and not reach and touch(LIFT, AISLE, 8.0) and touch(R["paint tunnel"], AISLE, 6.0)
checks.append(("vehicle route: lift -> 16 m drive aisle -> wash bay, all 4 repair bays (8 m+ door each) and the paint tunnel",
               ok5, "aisle clear, all reached" if ok5 else "in aisle %s; not reached %s" % (in_aisle, reach)))
# 6 two adjacent open bays under one crane for the two-bay Leviathan; the crane covers every repair bay
pair_ok = [(a, b) for a, b in zip(BAYS, BAYS[1:]) if touch(R[a], R[b], 16.0)]
crane_ok = all(R[b][0] >= CRANE[0] and R[b][1] <= CRANE[1] and R[b][2] >= CRANE[2] and R[b][3] <= CRANE[3] for b in BAYS)
checks.append(("32 t bridge crane covers all repair bays; adjacent open bays for the two-bay MB-10 Leviathan", bool(pair_ok) and crane_ok,
               "pairs: " + ", ".join("%s+%s" % p for p in pair_ok)))
# 7 back rooms 12 m behind the walls; each has a corridor that reaches the hall and touches it
rim = [i[0] for i in ITEMS if i[5] == "behind" and i[6] != "passage" and not (i[4] <= -12 or i[2] <= -12)]
cor_bad = []
for room, cor in ROOM_CORRIDOR.items():
    c = R[cor]
    reaches_hall = abs(c[3]) < 1e-6 or abs(c[1]) < 1e-6
    if not (reaches_hall and touch(R[room], c, 4.0)):
        cor_bad.append(room)
checks.append(("back rooms 12 m behind the walls; each has a corridor through the rim to the hall", not rim and not cor_bad,
               "all %d rooms joined" % len(ROOM_CORRIDOR) if not (rim or cor_bad) else str(rim + cor_bad)))
# 8 aisles between hall items (the bay row is one open run; the bays are contiguous)
allowed = {frozenset(p) for p in zip(BAYS, BAYS[1:])}
tight = []
hall_items = [i for i in ITEMS if i[5] == "hall"] + [("main lift", *LIFT, "hall"), ("main stairs", *STAIRS, "hall")]
for k, a in enumerate(hall_items):
    for b in hall_items[k + 1:]:
        if frozenset((a[0], b[0])) in allowed:
            continue
        if ov((a[1], a[2], a[3], a[4]), (b[1], b[2], b[3], b[4]), 3.0):
            tight.append((a[0], b[0]))
checks.append(("3 m aisles between hall items (contiguous bay row excepted)", not tight, str(tight) if tight else "all aisles >= 3 m"))

# ---- drawing
S = 9
OX, OY = 40 * S, 36 * S
W, H = OX + 90 * S, OY + 66 * S + 200
img = Image.new("RGB", (W, H), (24, 26, 30))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
except OSError:
    font = big = ImageFont.load_default()


def px(x, y):
    return (OX + x * S, OY + y * S)


def rect(r, fill, outline, w=2):
    d.rectangle([px(r[0], r[2]), px(r[1], r[3])], fill=fill, outline=outline, width=w)


for gx in range(-40, 81, 4):
    d.line([px(gx, -36), px(gx, 56)], fill=(34, 36, 40))
for gy in range(-36, 57, 4):
    d.line([px(-40, gy), px(80, gy)], fill=(34, 36, 40))
rect(HALL, (52, 56, 60), (200, 200, 200), 3)
rect(AISLE, (62, 60, 50), (150, 140, 90), 1)
d.text(px(50, 28), "VEHICLE DRIVE AISLE (16 M)", fill=(220, 200, 130), font=font, anchor="mm")
KC = {"passage": ((56, 60, 64), (130, 130, 130)), "room": ((70, 80, 96), (170, 190, 220)), "plant": ((80, 76, 60), (220, 200, 120)),
      "wash": ((50, 80, 110), (120, 190, 255)), "bay": ((90, 80, 60), (240, 190, 110)), "shop": ((70, 90, 70), (150, 230, 150)),
      "cell": ((100, 60, 70), (240, 120, 130)), "store": ((60, 70, 100), (140, 170, 255)), "booth": ((96, 70, 100), (230, 150, 240))}
SHORT = {"wash water plant": "WASH WATER\nPLANT", "wash plant corridor": "", "POL corridor": "", "weld corridor": "", "paint tunnel": "PAINT\nTUNNEL", "compressor corridor": "",
         "battery corridor": "", "electronics corridor": "", "repair bay 1": "BAY 1\nPIT", "repair bay 2": "BAY 2\nCOLUMN LIFTS",
         "repair bay 3": "BAY 3\nBORER JIGS", "repair bay 4": "BAY 4\nBORER JIGS", "parts store + tool crib": "PARTS STORE\n+ TOOL CRIB",
         "electronics + calibration shop": "ELECTRONICS +\nCALIBRATION", "weld + fabrication shop": "WELD +\nFABRICATION",
         "paint + blast booth": "PAINT + BLAST\nBOOTH", "track + wheel shop": "TRACK + WHEEL\nSHOP", "engine test cell": "ENGINE\nTEST CELL"}
for i in ITEMS:
    f, o = KC[i[6]]
    rect(R[i[0]], f, o)
    cx, cy = px((R[i[0]][0] + R[i[0]][1]) / 2, (R[i[0]][2] + R[i[0]][3]) / 2)
    d.multiline_text((cx, cy), SHORT.get(i[0], i[0].upper()), fill=(240, 240, 240), font=font, anchor="mm", align="center")
d.rectangle([px(CRANE[0], CRANE[2] - 0.6), px(CRANE[1], CRANE[2])], fill=(250, 200, 60))
d.rectangle([px(CRANE[0], CRANE[3]), px(CRANE[1], CRANE[3] + 0.6)], fill=(250, 200, 60))
d.text(px(58, 2.2), "32 T BRIDGE CRANE RUNWAY (BAYS 1-4)", fill=(250, 210, 90), font=font, anchor="mm")
rect(LIFT, (40, 120, 70), (140, 250, 170)); d.text(px(12, 12), "MAIN LIFT", fill=(255, 255, 255), font=font, anchor="mm")
rect(STAIRS, (40, 120, 70), (140, 250, 170)); d.text(px(8, 42), "STAIRS", fill=(255, 255, 255), font=font, anchor="mm")
rect(SHARED_WL, (120, 40, 40), (255, 60, 60)); d.text(px(24, -5), "SHARED WEAPONS\nLIFT (PASSES)", fill=(255, 200, 200), font=font, anchor="mm")
# the vehicle route (yellow): lift landing -> aisle -> wash -> a bay
route = [px(12, 21), px(12, 28), px(28.5, 28), px(28.5, 18), px(28.5, 28), px(52, 28), px(52, 18)]
d.line(route, fill=(255, 220, 80), width=3)
d.text((20, 12), "VEHICLE WORKSHOP (BUNKER FLOOR 12) - LAYOUT V1 (APPROVED) - 80 x 56 M HALL", fill=(255, 255, 255), font=big)
d.text((20, 38), "yellow: a vehicle off the main lift -> drive aisle -> wash bay -> repair bay; bays 3 + 4 together take the two-bay MB-10 Leviathan", fill=(220, 220, 180), font=font)
y = OY + 58 * S + 20
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font)
    y += 20
img.save(os.path.join(OUT, "workshop_wireframe_v1.png"))
json.dump({"_about": "Vehicle workshop layout v1, approved by the owner 2026-12-11; corridors snapped to whole-tile wall gates for drawing. Generated by tools/art/g13_workshop_wireframe.py.",
           "hall": HALL, "lift": LIFT, "stairs": STAIRS, "shared_weapons_lift": SHARED_WL, "drive_aisle": AISLE, "crane": CRANE,
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "checks": [{"check": c[0], "pass": c[1], "evidence": c[2]} for c in checks]},
          open(os.path.join(OUT, "layout_workshop_v1.json"), "w"), indent=1)
for c in checks:
    print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
