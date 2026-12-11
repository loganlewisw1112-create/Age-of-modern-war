"""G13 UNDERSTRIKE - LAB FLOOR (floor 14 of the bunker section, directly above the maglev terminal): layout v1 wireframe.

Plan grid as every bunker floor (tools/art/g13_bunker_stack_fit.py): hall tile (0,0) = (0 m, 0 m), x east, y south,
4 m tiles, hall 80 x 56 m, rooms only behind the north (y < 0) and west (x < 0) walls; v1.1 (2026-12-11, for drawing): the back rooms sit 12 m behind
the walls (out of the 4 m rock rim and the strip the 7 m walls hide from the camera), reached by corridors; the main lift (x 4-20, y 4-20)
and main stairs (x 4-12, y 36-48) at the same spot on every floor.

What the floor does (game: the PACKAGE LAB card - counter-nanite packages, lab tiers, airlock bays that wash and
decontaminate returning teams, the lab specialisation path; presentation/ui7/building_card8c.gd:109-121):
  research and make counter-nanite packages next to the magazine (deep stores above) and the trains (maglev below).
Real-world models for the containment and clean parts (research 2026-12-11):
  - maximum-containment suit lab: airlock with airtight doors, positive-pressure suits on breathing air hoses, exit in
    order chemical shower -> inner (dirty) change -> personal shower -> outer (clean) change, double-HEPA exhaust,
    double-door autoclave, liquid effluent decontamination (CDC BSL-4 inspection checklist; NIH/JoVE suit lab SOP);
  - clean production: gowning room with lockers, shoe cleaner, sticky mat, air shower, then the clean room under
    ceiling fan filter units, interlocked doors and pass-throughs (cleanroom gowning practice).
Run:  python3 g13_lab_wireframe.py <out_dir>   -> layout_lab_v1_1.json, lab_wireframe_v1_1.png, checks printed.
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/lab"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
LAY = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json")))
MAG = {i["id"]: i for i in LAY["items"]}

HALL = (0, 80, 0, 56)
LIFT = (4, 20, 4, 20)
STAIRS = (4, 12, 36, 48)
SHARED_WL = (20.4, 27.6, -9.4, -0.6)      # shared weapons lift: passes this floor (deep stores -> maglev), no stop

# (id, x0, x1, y0, y1, level, kind, note) - level: hall (on the hall floor), behind (a room behind a wall)
ITEMS = [
    # personnel entry from the main lift: lockers -> gowning -> air shower -> hall (clean side)
    ("entry lobby", 20, 28, 4, 20, "hall", "room", "lift landing side: badge gates, BAS pressure monitor, lockers"),
    ("gowning room", 28, 34, 4, 14, "hall", "room", "bench, shoe cleaner, sticky mat, coverall racks"),
    ("air shower", 28, 34, 14, 20, "hall", "airlock", "HEPA air jets, interlocked doors both ends"),
    # containment suite behind the north wall (x 32-64): entry/exit chain, suit lab, autoclave to the hall
    ("outer change", 32, 38, -20, -12, "behind", "room", "clean side: scrubs, suit check bench"),
    ("personal shower", 38, 42, -20, -12, "behind", "airlock", "water shower on the way out"),
    ("inner change", 42, 48, -20, -12, "behind", "room", "suit room: positive-pressure suits on racks, hose test panel"),
    ("chemical shower", 48, 52, -20, -12, "behind", "airlock", "suit decon spray on the way out; airtight doors"),
    ("hot lab", 32, 64, -40, -20, "behind", "lab", "suit lab: class III glovebox lines, sample analysers, breathing air hose drops, nanite culture racks"),
    ("double-door autoclave", 52, 58, -20, -12, "behind", "pass", "loads out of the hot lab sterilised into the clean corridor"),
    ("autoclave clean corridor", 52, 64, -12, 0, "behind", "passage", "from the autoclave's clean door through the rim to the hall; door to the breathing-air plant"),
    ("breathing-air plant", 58, 64, -20, -12, "behind", "plant", "duty + standby compressors, twin purifier towers, air receiver, backup cylinder bank, CO monitor; feeds the hot lab hose rail"),
    ("change corridor", 32, 38, -12, 0, "behind", "passage", "hall door to the outer change"),
    ("effluent decon plant", 64, 76, -28, -12, "behind", "plant", "heat-treatment tanks for all liquid waste from the hot lab"),
    ("HEPA exhaust plant", 64, 76, -40, -28, "behind", "plant", "double HEPA banks, redundant fans; keeps the hot lab negative"),
    # exposure test cell behind the west wall
    ("exposure test cell", -32, -12, 24, 44, "behind", "lab", "sealed chamber: sample turntable, robot arm, nanite exposure on test armour and suit fabric"),
    ("cell corridor", -12, 0, 29.6, 38.4, "behind", "passage", "hall door through the rim to the cell airlock"),
    ("test control room", -20, -12, 44, 52, "behind", "room", "viewing window into the cell, consoles"),
    # hall: package synthesis clean room, cold store, compute, dispatch
    ("package clean room", 40, 76, 8, 30, "hall", "clean", "ISO 7 module, fan filter units on the roof: reactor skids, fill-and-seal line, QC"),
    ("clean room gowning", 34, 40, 23, 30, "hall", "airlock", "second gowning airlock from the hall into the clean room"),
    ("material pass box", 38, 40, 10, 14, "hall", "pass", "interlocked pass-through for raw stock into the clean room"),
    ("reagent + utility bay", 4, 12, 24.8, 32.8, "hall", "store", "bunded IBC/drum store, dosing pumps, process-water skid, nitrogen generator, chiller; overhead pipe rack to the reactors"),
    ("package dispatch", 60, 76, 34, 42, "hall", "dock", "finished packages to cart racks; to the main lift for the surface or the maglev"),
    ("sample cold store", 20, 36, 36, 52, "hall", "store", "-80 C freezers, LN2 dewars, sample inventory robot"),
    ("compute room", 40, 56, 36, 52, "hall", "room", "modelling racks with in-row cooling, glass wall"),
    ("research office", 60, 76, 46, 52, "hall", "room", "lead scientists' desks, review wall"),
]
CHAINS = {
    "suit lab exit (CDC order)": ["hot lab", "chemical shower", "inner change", "personal shower", "outer change"],
    "personnel entry": ["entry lobby", "gowning room", "air shower"],
}

def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6

def touch(a, b):   # share an edge of at least 1.5 m (room for a door)
    if abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6:
        return min(a[3], b[3]) - max(a[2], b[2]) >= 1.5
    if abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6:
        return min(a[1], b[1]) - max(a[0], b[0]) >= 1.5
    return False

R = {i[0]: (i[1], i[2], i[3], i[4]) for i in ITEMS}
checks = []
# 1 hall items inside the hall, behind-wall rooms only behind the north (y < 0) or west (x < 0) wall
bad = [i[0] for i in ITEMS if (i[5] == "hall" and not (i[1] >= 0 and i[2] <= 80 and i[3] >= 0 and i[4] <= 56))
       or (i[5] == "behind" and not (i[4] <= 0 or i[2] <= 0))]
checks.append(("hall items inside the 80 x 56 hall; rooms only behind the north or west wall", not bad, ", ".join(bad) or "all placed"))
# 2 the main lift, stairs and the shared weapons lift shaft stay free
hit = [(i[0], n) for i in ITEMS for n, r in [("main lift", LIFT), ("main stairs", STAIRS), ("shared weapons lift", SHARED_WL)] if ov(R[i[0]], r)]
checks.append(("main lift, main stairs and the shared weapons lift shaft stay clear", not hit, str(hit) if hit else "clear"))
# 3 nothing overlaps
pairs = [(a[0], b[0]) for k, a in enumerate(ITEMS) for b in ITEMS[k + 1:] if ov(R[a[0]], R[b[0]])]
checks.append(("no two items overlap", not pairs, str(pairs) if pairs else "%d items" % len(ITEMS)))
# 4 the maglev floor's rising shafts pass this floor: terminal lift, small launch tube, big launch tube, heavy lift
ups = [(n, (MAG[n]["f"][0], MAG[n]["f"][1], MAG[n]["r"][0], MAG[n]["r"][1])) for n in ("terminal lift", "small launch tube", "big launch tube", "heavy lift")]
hit2 = [(i[0], n) for i in ITEMS for n, r in ups if ov(R[i[0]], r)] + [("hall", n) for n, r in ups if ov(HALL, r)]
checks.append(("clear of the maglev floor's lifts and tubes rising through this floor", not hit2, str(hit2) if hit2 else "clear: " + ", ".join(n for n, _ in ups)))
# 5 the entry and exit chains are walkable (each step shares a wall long enough for a door)
for nm, ch in CHAINS.items():
    gaps = [(a, b) for a, b in zip(ch, ch[1:]) if not touch(R[a], R[b])]
    checks.append(("%s: each step shares a wall for a door" % nm, not gaps, " -> ".join(ch) if not gaps else str(gaps)))
# 6 the air shower and the outer change open onto the hall side; the autoclave spans hot lab and hall
rim = [i[0] for i in ITEMS if i[5] == "behind" and i[6] != "passage" and not (i[4] <= -12 or i[2] <= -12)]
ok6 = not rim and touch(R["double-door autoclave"], R["hot lab"]) and touch(R["double-door autoclave"], R["autoclave clean corridor"]) \
    and touch(R["change corridor"], R["outer change"]) and R["change corridor"][3] == 0 and R["autoclave clean corridor"][3] == 0 \
    and touch(R["breathing-air plant"], R["autoclave clean corridor"]) and touch(R["breathing-air plant"], R["hot lab"])
checks.append(("rooms 12 m behind the walls (out of the rim and the band the 7 m walls hide); corridors reach the hall; autoclave between hot lab and clean corridor; breathing-air plant on the corridor and the hot lab",
               ok6, ", ".join(rim) if rim else "rooms clear, corridors join"))
# 7 aisles: at least 3 m between hall items (except chained airlocks and the clean room's own gowning / pass box)
allowed = {frozenset(p) for p in [("entry lobby", "main lift"), ("entry lobby", "gowning room"), ("gowning room", "air shower"), ("entry lobby", "air shower"),
                                  ("package clean room", "clean room gowning"), ("package clean room", "material pass box")]}
tight = []
hall_items = [i for i in ITEMS if i[5] == "hall"] + [("main lift", *LIFT, "hall"), ("main stairs", *STAIRS, "hall")]
for k, a in enumerate(hall_items):
    for b in hall_items[k + 1:]:
        if frozenset((a[0], b[0])) in allowed:
            continue
        ra, rb = (a[1], a[2], a[3], a[4]), (b[1], b[2], b[3], b[4])
        if ov(ra, rb, 3.0) and not (a[0] in ("main lift",) and b[0] == "entry lobby"):
            tight.append((a[0], b[0]))
checks.append(("3 m aisles between hall items", not tight, str(tight) if tight else "all aisles >= 3 m"))

# ---- drawing
S = 9          # px per metre
OX, OY = 40 * S, 36 * S
W, H = OX + 90 * S, OY + 66 * S + 190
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
KC = {"passage": ((56, 60, 64), (130, 130, 130)), "room": ((70, 80, 96), (170, 190, 220)), "airlock": ((60, 96, 110), (120, 220, 240)), "lab": ((100, 60, 70), (240, 120, 130)),
      "plant": ((80, 76, 60), (220, 200, 120)), "pass": ((96, 90, 60), (250, 220, 90)), "clean": ((60, 90, 80), (120, 240, 200)),
      "dock": ((90, 80, 60), (240, 190, 110)), "store": ((60, 70, 100), (140, 170, 255))}
SHORT = {"outer change": "1", "personal shower": "2", "inner change": "3", "chemical shower": "4", "double-door autoclave": "5",
         "material pass box": "6", "change corridor": "", "autoclave clean corridor": "", "cell corridor": "", "air shower": "AIR\nSHOWER", "entry lobby": "ENTRY\nLOBBY", "gowning room": "GOWNING",
         "clean room gowning": "CLEAN ROOM\nGOWNING", "test control room": "TEST\nCONTROL", "effluent decon plant": "EFFLUENT\nDECON PLANT",
         "HEPA exhaust plant": "HEPA\nEXHAUST PLANT", "breathing-air plant": "AIR\nPLANT", "reagent + utility bay": "REAGENT +\nUTILITY BAY"}
for i in ITEMS:
    f, o = KC[i[6]]
    rect(R[i[0]], f, o)
    cx, cy = px((R[i[0]][0] + R[i[0]][1]) / 2, (R[i[0]][2] + R[i[0]][3]) / 2)
    d.multiline_text((cx, cy), SHORT.get(i[0], i[0].upper()), fill=(240, 240, 240), font=font, anchor="mm", align="center")
leg = "1 OUTER CHANGE   2 PERSONAL SHOWER   3 INNER CHANGE (SUITS)   4 CHEMICAL SHOWER   5 DOUBLE-DOOR AUTOCLAVE   6 MATERIAL PASS BOX"
rect(LIFT, (40, 120, 70), (140, 250, 170)); d.text(px(12, 12), "MAIN LIFT", fill=(255, 255, 255), font=font, anchor="mm")
rect(STAIRS, (40, 120, 70), (140, 250, 170)); d.text(px(8, 42), "STAIRS", fill=(255, 255, 255), font=font, anchor="mm")
rect(SHARED_WL, (120, 40, 40), (255, 60, 60)); d.text(px(24, -5), "SHARED WEAPONS\nLIFT (PASSES)", fill=(255, 200, 200), font=font, anchor="mm")
for nm, ch in CHAINS.items():
    pts = [px((R[n][0] + R[n][1]) / 2, (R[n][2] + R[n][3]) / 2) for n in ch]
    d.line(pts, fill=(255, 220, 80), width=3)
d.text((20, 12), "LAB FLOOR (BUNKER FLOOR 14) - LAYOUT V1.1 - 80 x 56 M HALL + ROOMS BEHIND THE NORTH AND WEST WALLS", fill=(255, 255, 255), font=big)
d.text((20, 38), "yellow lines: personnel entry (lift > lobby > gowning > air shower > hall) and suit-lab exit (hot lab > chemical shower > inner change > personal shower > outer change)", fill=(220, 220, 180), font=font)
d.text((20, OY + 58 * S), leg, fill=(250, 220, 90), font=font)
y = OY + 58 * S + 26
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font)
    y += 20
img.save(os.path.join(OUT, "lab_wireframe_v1_1.png"))
json.dump({"_about": "Lab floor layout v1.1: v1 approved by the owner 2026-12-11; rooms moved out of the 4 m rock rim for drawing. Generated by tools/art/g13_lab_wireframe.py.",
           "hall": HALL, "lift": LIFT, "stairs": STAIRS, "shared_weapons_lift": SHARED_WL,
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "chains": CHAINS, "checks": [{"check": c[0], "pass": c[1], "evidence": c[2]} for c in checks]},
          open(os.path.join(OUT, "layout_lab_v1_1.json"), "w"), indent=1)
for c in checks:
    print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
