"""G13 bunker stack fit: does every designed floor stack into one UNDERSTRIKE bunker with the maglev terminal floor?

Every floor shares one plan grid: hall tile (0,0) = (0 m, 0 m), x east, y south, 4 m tiles, rooms only behind the
north (y < 0) and west (x < 0) walls. The main lift (tiles 1,1 4x4) and the main stairs (1,9 2x3) are on every floor
at the same spot (sim/systems/understrike_floor11.gd:26-27). What can collide between floors is anything that runs
vertically: launch tubes, ramps and lift shafts pass through the floors between their ends.

Positions below are read from the approved floor scripts (file:line in SRC). Run:
    python3 g13_bunker_stack_fit.py <out_dir>
Writes stack_fit.json and bunker_stack_fit.png.
"""
import itertools, json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/stack"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
LAY = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json")))

def T(x0, x1, y0, y1):          # tiles -> metres
    return (x0 * 4, x1 * 4, y0 * 4, y1 * 4)

HALL = (0, 80, 0, 56)
CTUBE = T(-13.5, -1.0, 0.75, 13.25)        # central launch tube, 50 x 50 m
SHARED_WL = T(5.1, 6.9, -2.35, -0.15)      # shared weapons lift spot (Gryphon, Furies, Basilisk, deep stores)
WYV_WL = T(-2.5, 0.1, -8.0, -5.4)          # Wyvern weapons shaft, down to deep stores
BAS_RAMP = (32, 44, -40, -4)               # Basilisk 60 deg ramp tube, 52 m rise -> ~30 m north run (Inferred)
SER_TUBE = (82, 112, -36, -4)              # Seraph private cradle tube: owner 2026-12-10 moved it east of the hall (was T(11.5,19,-9,-1), g13_floor_seraph.gd:33), reached by a short tunnel
SRC = {
    "hall/lift/stairs": "sim/systems/understrike_floor11.gd:24-27",
    "central tube": "g13_floor_wyvern.gd:58, g13_floor_gryphon.gd:81, g13_floor_furies.gd:95",
    "shared weapons lift": "g13_floor_gryphon.gd:318, g13_floor_furies_lift.gd:30, g13_floor_basilisk.gd:81, g13_floor_stores.gd:59",
    "Wyvern weapons shaft": "g13_floor_wyvern_lift.gd:9, g13_floor_stores_lift.gd:35",
    "Basilisk ramp": "g13_floor_basilisk.gd:78-79; AIR_WING_DESIGNS.md (surface hatch 52 m above the floor)",
    "Seraph tube": "g13_floor_seraph.gd:33",
    "rooms": "g13_floor_wyvern_hangar.gd:6, g13_floor_wyvern_full.gd:63, g13_floor_gryphon_hangar.gd:23-27, g13_floor_gryphon_lift.gd:22-24, "
             "g13_floor_furies_lift.gd:4, g13_floor_furies_store.gd:18, g13_floor_basilisk.gd:78-81, g13_floor_seraph.gd:90-91, "
             "g13_floor_seraph_module.gd:24, g13_floor_hospital_rooms.gd:33-35, g13_floor_stores.gd:59-62",
}

# rooms at each floor's own level (rock it occupies behind its walls)
M = LAY
mag_items = {i["id"]: i for i in M["items"]}
def mrect(name):
    i = mag_items[name]; return (i["f"][0], i["f"][1], i["r"][0], i["r"][1])
FLOORS = {
    "Wyvern": {"rooms": [("hangar 39x38", T(8.0, 17.8, -9.4, 0)), ("weapons lift room", T(-3.0, 11.5, -13.0, 0.8))],
               "tube": True, "wl": "shared"},   # owner 2026-12-10: Wyvern weapons lift room gets a stop on the shared shaft (keeps its own Wyvern shaft too)
    "Gryphon": {"rooms": [("6-bay garage", T(-0.2, 13.0, -14.6, -4.75)), ("taxi tunnel", T(9.8, 13.0, -4.75, 0)),
                          ("weapons lift room", T(2.8, 9.4, -4.5, 0))], "tube": True, "wl": "shared"},
    "Furies": {"rooms": [("weapons lift room", T(2.0, 7.8, -4.8, 0)), ("canister store", T(9.5, 19.5, -7.5, -1.0))],
               "tube": True, "wl": "shared"},
    "Basilisk": {"rooms": [("hangar for 24", T(2.9, 20.0, -13.0, 0)), ("weapons lift room", T(2.9, 7.9, -3.0, 0))],
                 "up": [("ramp tube", BAS_RAMP)], "wl": None},   # owner 2026-12-10: Basilisk gets its own magazine
    "Seraph": {"rooms": [("roll-door room", T(7.0, 10.0, -3.0, 0)), ("service lift room", T(4.0, 6.0, -2.5, 0)),
                         ("build module 54x34", T(-3.5, 10.0, -13.5, -5.0))], "up": [("cradle tube", SER_TUBE)]},
    "Hospital": {"rooms": [("services landing + gas plant", T(1.0, 15.0, -12.0, -1.0))]},
    "Deep stores": {"rooms": [("weapons lift loading station", T(4.5, 7.0, -2.5, 0)), ("vent shaft", T(1.0, 4.0, -4.0, -1.0)),
                              ("Wyvern shaft landing", WYV_WL)], "wl": "bottom"},
    "Maglev terminal": {"rooms": [("west link throat", (-60, 0, 20, 116)), ("east link throat", (192, 252, 20, 116)),
                                  ("storage module", mrect("storage module")), ("weapons lift room", mrect("weapons lift room")),
                                  ("air transfer hangar", mrect("air transfer hangar")),
                                  ("floor beyond the 80x56 hall", (0, 192, 0, 152))],
                        "up": [("terminal lift", mrect("terminal lift")), ("small launch tube", mrect("small launch tube")),
                               ("big launch tube (heavy)", mrect("big launch tube")), ("heavy lift", mrect("heavy lift"))],
                        "wl": "shared-ext"},
}
NAMES = list(FLOORS)

def ov(a, b):
    return a[1] > b[0] + 1e-6 and b[1] > a[0] + 1e-6 and a[3] > b[2] + 1e-6 and b[3] > a[2] + 1e-6

def blockers(name):
    """Everything at this floor's level that a passing tube or shaft must not cut: its rooms, plus its hall
    for anything that is not the shared lift/stairs (every hall is 0-80 x 0-56)."""
    return FLOORS[name]["rooms"] + [("hall", HALL)]

def conflicts(order):
    """order[0] = shallowest. Returns a list of (what, passes through floor, which part)."""
    out = []
    idx = {n: i for i, n in enumerate(order)}
    # 1. things that rise to the surface pass every floor above
    for n in order:
        rising = list(FLOORS[n].get("up", []))
        for nm, rc in rising:
            for m in order[:idx[n]]:
                for rn, rr in blockers(m):
                    if ov(rc, rr):
                        out.append((n + " " + nm, m, rn))
    # 2. the central tube runs from the deepest tube floor up through every floor above it
    tube_floors = [n for n in order if FLOORS[n].get("tube")]
    deepest = max(idx[n] for n in tube_floors)
    for m in order[:deepest]:
        if FLOORS[m].get("tube"):
            continue
        for rn, rr in blockers(m):
            if ov(CTUBE, rr):
                out.append(("central launch tube", m, rn))
    # 3. shared weapons lift: from its shallowest member down to deep stores (or the maglev floor if extended)
    members = [n for n in order if FLOORS[n].get("wl") in ("shared", "bottom", "shared-ext")]
    lo, hi = min(idx[n] for n in members), max(idx[n] for n in members)
    for m in order[lo:hi + 1]:
        if m in members:
            continue
        for rn, rr in FLOORS[m]["rooms"]:
            if ov(SHARED_WL, rr):
                out.append(("shared weapons lift shaft", m, rn))
    # 4. Wyvern weapons shaft: Wyvern <-> deep stores
    a, b = sorted((idx["Wyvern"], idx["Deep stores"]))
    for m in order[a + 1:b]:
        for rn, rr in FLOORS[m]["rooms"]:
            if ov(WYV_WL, rr):
                out.append(("Wyvern weapons shaft", m, rn))
    # 5. Seraph's service lift goes 16 m down to the hospital (Inferred: the next floor down)
    if idx["Hospital"] != idx["Seraph"] + 1:
        out.append(("Seraph service lift (16 m) must land on the hospital", "Hospital", "not directly below Seraph"))
    return out

best = []
for perm in itertools.permutations(NAMES):
    c = conflicts(perm)
    best.append((len(c), perm, c))
best.sort(key=lambda t: (t[0], t[1].index("Basilisk")))
# air floors alone (maglev left out): do they already collide with each other?
air_only = min(len([x for x in c if "Maglev" not in x[0] and x[1] != "Maglev terminal"]) for _, _, c in best)
# design intent as hard rules: hospital right under Seraph (16 m service lift), deep stores under every
# shared-lift air floor (it is the deep magazine), maglev floor deepest. Best order under those rules:
def intent(p):
    i = {n: k for k, n in enumerate(p)}
    return (i["Hospital"] == i["Seraph"] + 1 and all(i["Deep stores"] > i[n] for n in NAMES if FLOORS[n].get("wl") == "shared")
            and p[-1] == "Maglev terminal")
ruled = [t for t in best if intent(t[1])]
min_n = best[0][0]
winners = [b for b in best if b[0] == min_n]
maglev_deepest = all(p[-1] == "Maglev terminal" for _, p, _ in winners)

# where can the maglev floor go at all? minimum conflicts with it at each depth
by_pos = {}
for n, p, c in best:
    k = p.index("Maglev terminal")
    mc = [x for x in c if "Maglev" in x[0] or x[1] == "Maglev terminal"]
    by_pos[k] = min(by_pos.get(k, 99), len(mc))

order = ruled[0][1]
rule_conf = ruled[0][2]
res = {
    "about": "Generated by tools/art/g13_bunker_stack_fit.py from the approved floor scripts and layout_v7.json.",
    "sources": SRC,
    "orders_tested": len(best),
    "fewest_conflicts": min_n,
    "orders_with_fewest": len(winners),
    "maglev_deepest_in_every_best_order": maglev_deepest,
    "maglev_own_conflicts_by_position_0_is_shallowest": by_pos,
    "air_floors_alone_fewest_conflicts": air_only,
    "proposed_order_shallow_to_deep": list(order),
    "proposed_order_rules": "hospital right under Seraph; deep stores under Gryphon, Furies, Basilisk; maglev deepest",
    "remaining_conflicts": [list(x) for x in rule_conf],
    "any_remaining_conflict_involves_maglev": any("Maglev" in x[0] or x[1] == "Maglev terminal" for x in rule_conf),
}
json.dump(res, open(os.path.join(OUT, "stack_fit.json"), "w"), indent=1)

# ---- picture ------------------------------------------------------------------
FD = "/usr/share/fonts/truetype/dejavu/"
fnt = lambda n, b=False: ImageFont.truetype(FD + ("DejaVuSans-Bold.ttf" if b else "DejaVuSans.ttf"), n)
f10, f12, f14, f18, f24 = fnt(11), fnt(12), fnt(14, True), fnt(18, True), fnt(24, True)
S = 4.2
X0, X1, Y0, Y1 = -70, 260, -66, 160
PW = int((X1 - X0) * S); PH = int((Y1 - Y0) * S)
W = PW + 80 + 700; H = PH + 140
img = Image.new("RGB", (W, H), (18, 22, 28)); d = ImageDraw.Draw(img, "RGBA")
OX, OY = 40 - X0 * S, 110 - Y0 * S
def P(x, y): return (OX + x * S, OY + y * S)
def rect(r, fill=None, line=(220, 220, 220, 255), w=2):
    d.rectangle([P(r[0], r[2]), P(r[1], r[3])], fill=fill, outline=line, width=w)
def lab(x, y, t, f=f10, c=(235, 235, 235)):
    d.multiline_text(P(x, y), t, font=f, fill=c, anchor="mm", align="center")
for gx in range(-68, 261, 20):
    d.line([P(gx, Y0), P(gx, Y1)], fill=(255, 255, 255, 14))
for gy in range(-60, 161, 20):
    d.line([P(X0, gy), P(X1, gy)], fill=(255, 255, 255, 14))
# maglev floor (v7.1) outline and its parts
rect((0, 192, 0, 116), fill=(60, 70, 82, 120), line=(170, 190, 210, 255), w=2)
rect((0, 192, 116, 152), fill=(50, 40, 70, 120), line=(190, 150, 255, 200), w=1)
for nm in ("A1", "A2", "BY"):
    r = M["tracks_r"][nm]; d.line([P(-60, r), P(252, r)], fill=(230, 235, 245, 160), width=2)
for nm, r in [("west link throat", (-60, 0, 20, 116)), ("east link throat", (192, 252, 20, 116))]:
    rect(r, line=(170, 180, 190, 160), w=1); lab((r[0] + r[1]) / 2, 108, nm, f10, (190, 198, 210))
lab(150, 100, "MAGLEV TERMINAL FLOOR v7.1\n192 x 116 m + heavy strip", f12, (200, 215, 235))
# every other floor: same 80 x 56 hall
rect(HALL, fill=(255, 255, 255, 18), line=(255, 255, 255, 255), w=3)
lab(40, 30, "THE HALL OF EVERY FLOOR\n80 x 56 m (20 x 14 tiles)\nfixed full-screen view", f12, (255, 255, 255))
rect((4, 20, 4, 20), fill=(60, 160, 90, 200), line=(140, 250, 170)); lab(12, 12, "main\nlift", f10)
rect((4, 12, 36, 48), fill=(60, 160, 90, 200), line=(140, 250, 170)); lab(8, 42, "main\nstairs", f10)
# other floors' rooms (thin outlines, one colour per floor)
FC = {"Wyvern": (90, 200, 255), "Gryphon": (255, 170, 80), "Furies": (255, 110, 160), "Basilisk": (150, 230, 110),
      "Seraph": (255, 240, 120), "Hospital": (120, 255, 220), "Deep stores": (200, 160, 255)}
for n, col in FC.items():
    for rn, rr in FLOORS[n]["rooms"]:
        rect(rr, line=col + (170,), w=1)
# vertical elements
VERT = [("central launch tube 50x50 (Wyvern, Gryphon, Furies)", CTUBE, (255, 90, 90)),
        ("shared weapons lift", SHARED_WL, (255, 60, 60)), ("Wyvern weapons shaft", WYV_WL, (255, 60, 60)),
        ("Basilisk ramp (Inferred run)", BAS_RAMP, (150, 230, 110)), ("Seraph cradle tube", SER_TUBE, (255, 240, 120))]
for nm, r, col in VERT:
    rect(r, fill=col + (60,), line=col + (255,), w=3)
lab((CTUBE[0] + CTUBE[1]) / 2, (CTUBE[2] + CTUBE[3]) / 2, "CENTRAL\nLAUNCH TUBE\n50 x 50 m", f12, (255, 170, 170))
lab(24, -12.5, "shared\nweapons lift", f10, (255, 150, 150))
lab(-5, -36, "Wyvern\nshaft", f10, (255, 150, 150))
lab(38, -45, "Basilisk\nramp", f10, (170, 240, 140))
lab(97, -20, "Seraph\ntube\n(moved)", f10, (255, 240, 140))
for nm in ("terminal lift", "small launch tube", "big launch tube", "heavy lift", "weapons lift room", "storage module", "air transfer hangar"):
    r = mrect(nm); rect(r, fill=(80, 200, 120, 60) if "lift" in nm or "tube" in nm else None, line=(140, 250, 170, 255), w=2)
    lab((r[0] + r[1]) / 2, (r[2] + r[3]) / 2, nm.replace(" ", "\n", 1), f10, (180, 255, 200))
d.text((40, 20), "UNDERSTRIKE BUNKER - DOES THE MAGLEV FLOOR STACK WITH EVERY FLOOR? (plan: all floors on one grid)", font=f24, fill=(255, 255, 255))
d.text((40, 58), "White = the 80 x 56 m hall every floor shares. Thin coloured outlines = rooms of the 7 air floors. Filled = things that run between floors. Green = maglev parts that rise to the surface.", font=f14, fill=(200, 210, 220))
# stack column
sx = PW + 70; sy = 110
d.text((sx, sy), "PROPOSED STACK (computed)", font=f18, fill=(255, 255, 255)); sy += 30
d.text((sx, sy), "tested every order of the 8 special floors (%d)" % len(best), font=f12, fill=(200, 205, 210)); sy += 18
d.text((sx, sy), "fewest conflicts in any order: %d; air floors alone: %d" % (min_n, air_only), font=f12, fill=(200, 205, 210)); sy += 18
d.text((sx, sy), "rules: hospital under Seraph, deep stores under the", font=f12, fill=(200, 205, 210)); sy += 16
d.text((sx, sy), "shared-lift floors, maglev deepest -> %d conflicts" % len(rule_conf), font=f12, fill=(200, 205, 210)); sy += 26
rows = ["Entrance / command (G11)", "G11 / G13 floors: barracks, housing,", "  life support, labs (spare slots)"]
for t in rows:
    d.rectangle([sx, sy, sx + 600, sy + 22], fill=(40, 48, 58)); d.text((sx + 8, sy + 3), t, font=f12, fill=(220, 225, 230)); sy += 24
for k, n in enumerate(order):
    col = FC.get(n, (140, 250, 170))
    d.rectangle([sx, sy, sx + 600, sy + 30], fill=tuple(int(c * 0.35) for c in col), outline=col)
    d.text((sx + 8, sy + 7), n.upper(), font=f14, fill=col); sy += 33
sy += 4
d.text((sx, sy), "15-floor cap: 8 special floors + entrance = 9; 6 left", font=f12, fill=(200, 205, 210)); sy += 20
d.text((sx, sy), "conflicts that involve the maglev floor: %d" % len([x for x in rule_conf if "Maglev" in x[0] or x[1] == "Maglev terminal"]), font=f12, fill=(140, 250, 170)); sy += 20
d.text((sx, sy), "maglev's own conflicts by depth (0 = shallowest):", font=f12, fill=(200, 205, 210)); sy += 18
d.text((sx, sy), "  " + "  ".join("%d:%d" % (k, by_pos[k]) for k in sorted(by_pos)), font=f12, fill=(220, 220, 220)); sy += 30
d.text((sx, sy), "REMAINING CONFLICTS IN THE BEST ORDER", font=f14, fill=(255, 210, 120)); sy += 22
for what, where, part in rule_conf:
    for line in [what, "   cuts %s: %s" % (where, part)]:
        d.text((sx, sy), line[:84], font=f12, fill=(255, 225, 170)); sy += 17
if not rule_conf:
    d.text((sx, sy), "none", font=f12, fill=(140, 250, 170)); sy += 17
img.save(os.path.join(OUT, "bunker_stack_fit.png"))
print(json.dumps({k: res[k] for k in ("orders_tested", "fewest_conflicts", "orders_with_fewest", "maglev_deepest_in_every_best_order",
                                      "maglev_own_conflicts_by_position_0_is_shallowest", "proposed_order_shallow_to_deep")}, indent=0))
print("air_only", air_only, "ruled", len(ruled), "involves maglev", res["any_remaining_conflict_involves_maglev"])
for x in res["remaining_conflicts"]:
    print("CONFLICT:", x)
