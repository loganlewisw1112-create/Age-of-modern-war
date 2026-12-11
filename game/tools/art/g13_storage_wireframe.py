"""G13 UNDERSTRIKE - STORAGE (floor 13 of the bunker section, between the vehicle workshop and the lab floor): layout v1
proposal.

Plan grid as every bunker floor (tools/art/g13_bunker_stack_fit.py): hall tile (0,0) = (0 m, 0 m), x east, y south,
4 m tiles, hall 80 x 56 m; main lift (x 4-20, y 4-20) and stairs (x 4-12, y 36-48) fixed; back rooms 12 m behind the
north / west walls with corridors (the lab floor's v1.1 rule).

What the floor does (game): the Storage room "Salvages usable material from new excavation" (sim/systems/
understrike11.gd ROOMS) - every excavation credits salvage while Storage is online - and an enemy squad holding the floor
loots salvage (understrike_raid_loot); section role "salvage, stock for shipments".
Real-world models (research 2026-12-11):
  - tunnel rock recycling: TBM muck is scalped first, then a jaw crusher and a secondary crusher with screens make
    graded aggregate (Gotthard / Ceneri practice; TunnelTalk on crushing and screening tunnel material);
  - materials recovery facility: overband magnet for ferrous metal, eddy-current separator for non-ferrous, a
    hand-picking line, balers, a shipping dock (HSE MRF guidance; Wikipedia MRF);
  - high-bay pallet store served by stacker cranes on floor and top rails (ASRS practice).
Flow: muck skips off the main lift -> tipping hopper -> crushing + screening -> metal recovery + picking -> overhead
conveyors to the aggregate bunkers and the baler -> high-bay store -> staging -> the main lift (surface / maglev).
Run:  python3 g13_storage_wireframe.py <out_dir>   -> layout_storage_v1.json, storage_wireframe_v1.png, checks.
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/storage"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
LAY = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json")))
MAG = {i["id"]: i for i in LAY["items"]}

HALL = (0, 80, 0, 56)
LIFT = (4, 20, 4, 20)
STAIRS = (4, 12, 36, 48)
SHARED_WL = (20.4, 27.6, -9.4, -0.6)
DRIVES = [("main drive aisle", (4, 80, 20, 28)), ("line service lane", (23, 80, 14, 20)), ("south lane", (56, 59, 28, 56))]
OVERHEAD = [("conveyor to the bunkers", (72, 76, 14, 28)), ("conveyor to the baler", (62, 64, 14, 28))]   # bridges over the aisle at 5 m

ITEMS = [
    # ---- recovery line along the north wall
    ("skip tipping hopper", 23, 33, 4, 14, "hall", "line", "muck skips off the main lift tip into a grizzly hopper; apron feeder to the line"),
    ("crushing + screening", 36, 53, 4, 14, "hall", "line", "scalping screen, jaw crusher, secondary cone crusher, sizing screens; dust hoods"),
    ("metal recovery + picking", 56, 80, 4, 14, "hall", "line", "overband magnet (steel), eddy-current separator (non-ferrous), hand-picking cabin for valuable salvage"),
    # ---- south band off the main drive aisle
    ("high-bay store", 15, 40, 28, 54, "hall", "store", "pallet racking 12 m high, two aisles, stacker cranes on floor + top rails; in/out conveyor at the aisle"),
    ("shipment staging", 43, 56, 28, 40, "hall", "dock", "staging lanes, stretch wrapper, labelling; pallets out to the main lift"),
    ("weigh + pack", 43, 56, 43, 54, "hall", "room", "pallet scale, packing benches, manifest office"),
    ("baler + salvage bins", 59, 68, 28, 40, "hall", "shop", "channel baler for recovered metal, sorted salvage bins"),
    ("secure salvage cage", 59, 68, 43, 54, "hall", "cell", "vault door, mesh cage: the valuable recovered metal (the raid target)"),
    ("aggregate bunkers", 71, 80, 28, 54, "hall", "plant", "push-wall bays for three aggregate sizes; loader face at the aisle"),
    # ---- behind the north wall (12 m back)
    ("dust filter plant", 36, 50, -24, -12, "behind", "plant", "bag filters and fans for the crusher and screen hoods"),
    ("dust plant corridor", 40, 44, -12, 0, "behind", "passage", "maintenance door"),
    ("assay lab", 56, 66, -24, -12, "behind", "room", "samples from the line: XRF, sieves, drying ovens; grades each batch"),
    ("assay corridor", 56, 60, -12, 0, "behind", "passage", "sample hatch from the picking cabin side"),
    # ---- behind the west wall
    ("belt + spares store", -28, -12, 4, 16, "behind", "store", "conveyor belt rolls, crusher liners, screen decks, idlers"),
    ("spares corridor", -12, 0, 8, 12, "behind", "passage", "forklift door"),
    ("line control + welfare", -28, -12, 30, 42, "behind", "room", "line control desk, CCTV, mess room, lockers"),
    ("control corridor", -12, 0, 32, 36, "behind", "passage", "door from the hall"),
]
ROOM_CORRIDOR = {"dust filter plant": "dust plant corridor", "assay lab": "assay corridor", "belt + spares store": "spares corridor",
                 "line control + welfare": "control corridor"}
CHAIN = ["skip tipping hopper", "crushing + screening", "metal recovery + picking"]


def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6


def touch(a, b, need=1.5):
    if abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6:
        return min(a[3], b[3]) - max(a[2], b[2]) >= need
    if abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6:
        return min(a[1], b[1]) - max(a[0], b[0]) >= need
    return False


R = {i[0]: (i[1], i[2], i[3], i[4]) for i in ITEMS}
checks = []
bad = [i[0] for i in ITEMS if (i[5] == "hall" and not (i[1] >= 0 and i[2] <= 80 and i[3] >= 0 and i[4] <= 56))
       or (i[5] == "behind" and not (i[4] <= 0 or i[2] <= 0))]
checks.append(("hall items inside the 80 x 56 hall; rooms only behind the north or west wall", not bad, ", ".join(bad) or "all placed"))
hit = [(i[0], n) for i in ITEMS for n, r in [("main lift", LIFT), ("main stairs", STAIRS), ("shared weapons lift", SHARED_WL)] if ov(R[i[0]], r)]
checks.append(("main lift, main stairs and the shared weapons lift shaft stay clear", not hit, str(hit) if hit else "clear"))
pairs = [(a[0], b[0]) for k, a in enumerate(ITEMS) for b in ITEMS[k + 1:] if ov(R[a[0]], R[b[0]])]
checks.append(("no two items overlap", not pairs, str(pairs) if pairs else "%d items" % len(ITEMS)))
ups = [(n, (MAG[n]["f"][0], MAG[n]["f"][1], MAG[n]["r"][0], MAG[n]["r"][1])) for n in ("terminal lift", "small launch tube", "big launch tube", "heavy lift")]
hit2 = [(i[0], n) for i in ITEMS for n, r in ups if ov(R[i[0]], r)] + [("hall", n) for n, r in ups if ov(HALL, r)]
checks.append(("clear of the maglev floor's lifts and tubes rising through this floor", not hit2, str(hit2) if hit2 else "clear: " + ", ".join(n for n, _ in ups)))
# 5 the recovery line runs in order west -> east with conveyor gaps of at most 3 m
gaps = [(a, b, R[b][0] - R[a][1]) for a, b in zip(CHAIN, CHAIN[1:])]
ok5 = all(0 <= g <= 3.0 for _, _, g in gaps) and all(abs(R[n][2] - R[CHAIN[0]][2]) < 1e-6 for n in CHAIN)
checks.append(("recovery line in order: hopper -> crushing + screening -> metal recovery, conveyor gaps <= 3 m", ok5,
               ", ".join("%s>%s %.0f m" % (a.split()[0], b.split()[0], g) for a, b, g in gaps)))
# 6 drive lanes clear; the lift opens onto the main aisle; every hall item has a 3 m+ door onto a lane
in_lane = [(i[0], n) for i in ITEMS for n, r in DRIVES if i[5] == "hall" and ov(R[i[0]], r)]
no_door = [i[0] for i in ITEMS if i[5] == "hall" and not any(touch(R[i[0]], r, 3.0) for _, r in DRIVES)]
lift_ok = touch(LIFT, DRIVES[0][1], 8.0)
checks.append(("drive lanes clear; main lift opens on the 8 m aisle; every hall item has a 3 m+ door onto a lane",
               not in_lane and not no_door and lift_ok, "all reached" if not (in_lane or no_door) and lift_ok else "in lane %s; no door %s; lift %s" % (in_lane, no_door, lift_ok)))
# 7 overhead conveyors land on their source and target
oc = []
for nm, r in OVERHEAD:
    src_ok = r[2] <= R["metal recovery + picking"][3] and r[0] >= R["metal recovery + picking"][0]
    dst = "aggregate bunkers" if "bunkers" in nm else "baler + salvage bins"
    dst_ok = abs(r[3] - R[dst][2]) < 1e-6 and r[0] >= R[dst][0] and r[1] <= R[dst][1]
    if not (src_ok and dst_ok):
        oc.append(nm)
checks.append(("overhead conveyors (5 m up) run from metal recovery over the aisle to the bunkers and the baler", not oc, "both land" if not oc else str(oc)))
rim = [i[0] for i in ITEMS if i[5] == "behind" and i[6] != "passage" and not (i[4] <= -12 or i[2] <= -12)]
cor_bad = [room for room, cor in ROOM_CORRIDOR.items() if not ((abs(R[cor][3]) < 1e-6 or abs(R[cor][1]) < 1e-6) and touch(R[room], R[cor], 4.0))]
checks.append(("back rooms 12 m behind the walls; each has a corridor through the rim to the hall", not rim and not cor_bad,
               "all %d rooms joined" % len(ROOM_CORRIDOR) if not (rim or cor_bad) else str(rim + cor_bad)))
allowed = set()
tight = []
hall_items = [i for i in ITEMS if i[5] == "hall"] + [("main lift", *LIFT, "hall"), ("main stairs", *STAIRS, "hall")]
for k, a in enumerate(hall_items):
    for b in hall_items[k + 1:]:
        if ov((a[1], a[2], a[3], a[4]), (b[1], b[2], b[3], b[4]), 3.0):
            tight.append((a[0], b[0]))
checks.append(("3 m aisles between hall items", not tight, str(tight) if tight else "all aisles >= 3 m"))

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
for nm, r in DRIVES:
    rect(r, (62, 60, 50), (150, 140, 90), 1)
d.text(px(40, 24), "MAIN DRIVE AISLE (8 M)", fill=(220, 200, 130), font=font, anchor="mm")
d.text(px(50, 17), "LINE SERVICE LANE", fill=(200, 180, 120), font=font, anchor="mm")
KC = {"passage": ((56, 60, 64), (130, 130, 130)), "room": ((70, 80, 96), (170, 190, 220)), "plant": ((80, 76, 60), (220, 200, 120)),
      "wash": ((50, 80, 110), (120, 190, 255)), "bay": ((90, 80, 60), (240, 190, 110)), "shop": ((70, 90, 70), (150, 230, 150)),
      "cell": ((100, 60, 70), (240, 120, 130)), "store": ((60, 70, 100), (140, 170, 255)), "booth": ((96, 70, 100), (230, 150, 240)),
      "line": ((110, 90, 50), (250, 200, 90)), "dock": ((90, 80, 60), (240, 190, 110))}
SHORT = {"dust plant corridor": "", "assay corridor": "", "spares corridor": "", "control corridor": "",
         "skip tipping hopper": "SKIP TIPPING\nHOPPER", "crushing + screening": "CRUSHING +\nSCREENING", "metal recovery + picking": "METAL RECOVERY\n+ PICKING CABIN",
         "secure salvage cage": "SECURE\nSALVAGE CAGE", "aggregate bunkers": "AGGREGATE\nBUNKERS", "baler + salvage bins": "BALER +\nSALVAGE BINS",
         "line control + welfare": "LINE CONTROL\n+ WELFARE", "belt + spares store": "BELT +\nSPARES", "shipment staging": "SHIPMENT\nSTAGING"}
for i in ITEMS:
    f, o = KC[i[6]]
    rect(R[i[0]], f, o)
    cx, cy = px((R[i[0]][0] + R[i[0]][1]) / 2, (R[i[0]][2] + R[i[0]][3]) / 2)
    d.multiline_text((cx, cy), SHORT.get(i[0], i[0].upper()), fill=(240, 240, 240), font=font, anchor="mm", align="center")
for nm, r in OVERHEAD:
    d.rectangle([px(r[0], r[2]), px(r[1], r[3])], outline=(250, 200, 60), width=2)
d.text(px(74, 24), "OVERHEAD\nCONVEYORS", fill=(250, 210, 90), font=font, anchor="mm")
rect(LIFT, (40, 120, 70), (140, 250, 170)); d.text(px(12, 12), "MAIN LIFT", fill=(255, 255, 255), font=font, anchor="mm")
rect(STAIRS, (40, 120, 70), (140, 250, 170)); d.text(px(8, 42), "STAIRS", fill=(255, 255, 255), font=font, anchor="mm")
rect(SHARED_WL, (120, 40, 40), (255, 60, 60)); d.text(px(24, -5), "SHARED WEAPONS\nLIFT (PASSES)", fill=(255, 200, 200), font=font, anchor="mm")
route = [px(28, 9), px(44.5, 9), px(68, 9), px(74, 21), px(74, 30)]
d.line(route, fill=(255, 220, 80), width=3)
d.line([px(68, 9), px(63, 21), px(63, 30)], fill=(255, 220, 80), width=3)
d.line([px(27, 41), px(49, 34), px(49, 24), px(12, 24), px(12, 21)], fill=(120, 220, 255), width=3)
d.text((20, 12), "STORAGE (BUNKER FLOOR 13) - LAYOUT V1 (APPROVED) - 80 x 56 M HALL", fill=(255, 255, 255), font=big)
d.text((20, 38), "yellow: muck -> hopper -> crushing -> metal recovery -> bunkers / baler;  blue: stock -> high-bay store -> staging -> main lift", fill=(220, 220, 180), font=font)
y = OY + 58 * S + 20
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font)
    y += 20
img.save(os.path.join(OUT, "storage_wireframe_v1.png"))
json.dump({"_about": "Storage floor layout v1, approved by the owner 2026-12-11; corridors snapped to whole-tile wall gates for drawing. Generated by tools/art/g13_storage_wireframe.py.",
           "hall": HALL, "lift": LIFT, "stairs": STAIRS, "shared_weapons_lift": SHARED_WL, "drives": DRIVES, "overhead_conveyors": OVERHEAD,
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "checks": [{"check": c[0], "pass": c[1], "evidence": c[2]} for c in checks]},
          open(os.path.join(OUT, "layout_storage_v1.json"), "w"), indent=1)
for c in checks:
    print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
