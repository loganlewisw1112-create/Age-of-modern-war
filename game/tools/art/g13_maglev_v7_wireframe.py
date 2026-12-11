"""G13 LOG-05 maglev terminal floor - WIREFRAME v7 (layout only, no art).

One source of truth: the LAYOUT below. This script
  1. writes docs/g13/maglev/layout_v7.json (the detailed art reads it later),
  2. checks that nothing on the same level overlaps and that every route has room,
  3. draws a top-down plan + a cross-section to PNG.

Coordinates in metres. f = along the tracks (0 = west wall, grows east).
r = across (0 = north wall, grows south). Modules behind the north wall have r < 0.
Tiles are 4 m. Run:  python3 g13_maglev_v7_wireframe.py <out_dir>
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/v7"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
JSON_PATH = os.path.normpath(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json"))

FL, FW = 192.0, 116.0          # floor 48 x 29 tiles
HEAVY_R = (116.0, 152.0)       # unlockable south heavy strip (Serpent Line)
PITCH = 18.6                   # car pitch, Verified: g13_maglev_v6.gd line 40
B0 = 30.0
TROUGH = 3.8

# ---- strips across the floor (r ranges), north -> south --------------------
STRIPS = [
    ("N apron", 0, 4.5, "walk", "module doors, crane leg runway"),
    ("N module lane", 4.5, 11.5, "road", "two-way 7 m: lifts, storage, weapons, hangar"),
    ("N ramp line", 11.5, 19, "ramp", "underpass ramps (7.5 m) between the two lanes"),
    ("N bay lane", 19, 26, "road", "two-way 7 m: A1 outer bays"),
    ("A1 outer zone", 26, 31.2, "zone", "trays / dock edge"),
    ("A1", 31.2, 35, "track", "platform track"),
    ("A1 inner zone", 35, 40.2, "zone", "trays / dock edge"),
    ("N island walk", 40.2, 46, "walk", "troops, fuel racks; main stairs land at its west head"),
    ("island lane N", 46, 53, "road", "two-way 7 m: A1 inner bays"),
    ("island ramp line", 53, 60.5, "ramp", "underpass ramps"),
    ("island lane S", 60.5, 67.5, "road", "two-way 7 m: A2 inner bays"),
    ("S island walk", 67.5, 71.8, "walk", "troops, fuel racks"),
    ("A2 inner zone", 71.8, 77, "zone", "trays / dock edge"),
    ("A2", 77, 80.8, "track", "platform track"),
    ("A2 outer zone", 80.8, 86, "zone", "trays / dock edge"),
    ("S bay lane", 86, 93, "road", "two-way 7 m: A2 outer bays"),
    ("S ramp line", 93, 100.5, "ramp", "underpass ramps"),
    ("S far lane", 100.5, 107.5, "road", "two-way 7 m: south side, heavy strip access"),
    ("barrier", 107.5, 108.5, "wall", ""),
    ("BY", 108.5, 112.3, "track", "bypass: through trains never stop"),
    ("barrier", 112.3, 113.3, "wall", ""),
    ("S apron", 113.3, 116, "walk", "walkway; heavy strip wall when unlocked"),
]
TRACK_R = {"A1": 33.1, "A2": 78.9, "BY": 110.4, "H1": 22.5, "H2": 89.5}

BAYS_A1 = ["B0 vehicles 2\nswap (new)", "B1 vehicles\ndouble-sided swap", "B2 supply\ncross-dock", "B3 fuel + bulk",
           "B4 troops", "B5 aircraft\ngantry crane"]
BAYS_A2 = ["B0 vehicles 2\nswap (new)", "B1 vehicles\ndouble-sided swap", "B2 supply\ncross-dock", "B3 fuel + bulk",
           "B4 troops", "B5 vehicles 2\n(swap)"]

def bay(i):
    return (B0 + i * PITCH, B0 + (i + 1) * PITCH)

# ---- solid items: (id, f0, f1, r0, r1, level, kind, note) -------------------
# level: surface (on the floor), below (under the floor), behind (module rooms),
# heavy (unlockable strip), link (outside the walls)
ITEMS = [
    ("main lift", 4, 20, 4, 20, "surface", "lift", "game lift design, fixed tiles 1-4"),
    ("main stairs", 4, 12, 36, 48, "surface", "lift", "every floor; replaces the personnel lift"),
    ("terminal lift", 170, 186, 45, 69, "surface", "lift", "16 x 24 m, same design as main lift"),
    ("W underpass", 20, 34, 6, 107.5, "below", "tunnel", "14 m wide, 6.5 m below floor, two-way"),
    ("E underpass", 126, 140, 6, 107.5, "below", "tunnel", "14 m wide, 6.5 m below floor, two-way"),
    ("W ramp N", 34, 74, 11.5, 19, "surface", "ramp", "1:6, descends west"),
    ("W ramp island", 34, 74, 53, 60.5, "surface", "ramp", "1:6, descends west"),
    ("W ramp S", 34, 74, 93, 100.5, "surface", "ramp", "1:6, descends west"),
    ("E ramp N", 86, 126, 11.5, 19, "surface", "ramp", "1:6, descends east"),
    ("E ramp island", 86, 126, 53, 60.5, "surface", "ramp", "1:6, descends east"),
    ("E ramp S", 86, 126, 93, 100.5, "surface", "ramp", "1:6, descends east"),
    ("T1 transfer table", 152, 170.6, 20.5, 37, "surface", "table", "moves 1 car A1 <-> H1"),
    ("T2 transfer table", 152, 170.6, 76.5, 93, "surface", "table", "moves 1 car A2 <-> H2"),
    ("H1 holding siding", 152, 190, 20.6, 24.4, "surface", "track", "2 cars"),
    ("H2 holding siding", 152, 190, 87.6, 91.4, "surface", "track", "2 cars"),
    ("gantry N leg runway", 105, 124, 0.5, 4.5, "surface", "crane", "B5 crane north legs"),
    ("gantry S leg runway", 105, 124, 35.5, 39.5, "surface", "crane", "B5 crane south legs"),
    ("hangar vestibule", 122, 150, -25, 0, "behind", "room", "door bay of the air transfer hangar: 28 x 25 m, turntable in the middle, inner door (f 130-142) north to the re-wing bay"),
    ("aircraft turntable", 126, 146, -22, -2, "behind", "pad", "20 m turntable in the hangar vestibule: turns a stowed Wyvern (17.1 m diagonal) clear of every road and track"),
    ("aircraft crossing", 126, 146, 0, 26, "crossing", "crossing", "gated: the cart crabs straight north from the bay lane to the hangar door; barriers stop lane traffic"),
    ("pallet conveyor bridge", 64, 67, 1, 85, "overhead", "bridge", "+7.6 m deck, supports at r 1, 44.8, 69.5, 85: pallets between all four B2 docks and the high-bay port; traffic and trains pass under"),
    ("bridge support N", 64.9, 66.1, 0.4, 1.6, "surface", "post", ""),
    ("bridge support island N", 64.9, 66.1, 44.2, 45.4, "surface", "post", ""),
    ("bridge support island S", 64.9, 66.1, 68.9, 70.1, "surface", "post", ""),
    ("bridge support S", 64.9, 66.1, 84.4, 85.6, "surface", "post", ""),
    ("station control booth", 4, 16, 54, 60, "surface", "booth", "glazed control booth at the island's west head: signals, swap bays, crossing"),
    ("inspection arch module lane", 75, 77, 4.0, 12.0, "overhead", "arch", "scanner arch: every vehicle out of the stacker"),
    ("inspection arch S bay lane", 76, 78, 85.4, 93.6, "overhead", "arch", "scanner arch: every vehicle off A2's swap bays"),
    ("storage module", 44, 86, -36, 0, "behind", "module", "unlockable: vehicle stacker (W) + pallet high-bay (E), shared shuttle aisle"),
    ("weapons lift room", 16, 38, -18, 0, "behind", "module", "compact 22 x 18 m; its shaft is the air wing's shared weapons lift (x 20.4-27.6, y -9.4 to -0.6), extended down one floor"),
    ("air transfer hangar", 90, 152, -64, 0, "behind", "module", "unlockable: stalls, re-wing station, small launch tube, parts store (made 16 m deeper, owner 2026-12-11)"),
    ("hangar parts store", 90, 152, -64, -48, "behind-in", "room", "two rack rows (wing panels, engines, pods) with an aisle for the mobile stacker robot; its charging dock is in the north wall"),
    ("stacker returns lift", 44, 48, -34, -25, "behind-in", "lift", "vehicles come back up into the stacker from the underpass (spur below); the stacker crane puts them away"),
    ("stacker returns spur", 24, 48, -36, 6, "below", "road", "6.5 m down: from the W underpass's north end to the returns lift"),
    ("vehicle service point", 142, 165, 53.5, 60, "surface", "detail", "two working bays in the island ramp line east of the E crossover: lift bay (scissor lift, wheel-service robot on a floor rail, underbody lights) and charge + diagnostics bay (overhead charge gantry with a roof connector, scan bar); tool wall, tyre rack, consoles"),
    ("power substation", 172, 190, 12, 18.5, "surface", "detail", "fenced: transformers and switchgear for the coils and lifts"),
    ("small launch tube", 96, 114, -44, -26, "behind-in", "tube", "jets + helicopters; auto or player-selected launches; moved west 2026-12-11 so the vestibule's inner door opens onto the re-wing bay"),
    ("re-wing bay", 122, 152, -48, -26, "behind-in", "room", "the cart arrives through the vestibule's inner door; the re-wing gantry puts the wings back on"),
    ("hangar stalls", 90, 120, -24, 0, "behind-in", "room", "two stalls for ready airframes, wings on; they taxi north-west to the small launch tube"),
    ("heavy troughs", -8, 200, 119, 131, "heavy", "track", "Serpent Line twin trough (Anvil gauge)"),
    ("heavy gantry", 70, 100, 117, 146, "heavy", "crane", "28 m span RTG over troughs + lane (legs r 117.5 and 145.5: an Anvil on the SPMT clears the south legs)"),
    ("SPMT lane", 28, 156, 133, 143, "heavy", "road", "self-propelled modular transporter lane"),
    ("heavy lift", 4, 28, 132, 152, "heavy", "lift", "24 x 20 m, Juggernaut-class"),
    ("big launch tube", 156, 188, 134, 152, "heavy", "tube", "Anvil (21.3 x 12.2 m) and smaller"),
]
DOORS = [  # (id, f0, f1, wall r) on the north wall
    ("blast door", 20, 28), ("stacker door", 50, 58), ("pallet door", 70, 78), ("hangar door", 126, 146)]
BRIDGES = []
CROSSOVERS = [("W crossover (over tunnel)", 20, 34), ("mid crossover", 74, 86), ("E crossover (over tunnel)", 126, 140)]

# ---- checks ------------------------------------------------------------------
def ov(a, b):
    return a[1] > b[0] + 1e-6 and b[1] > a[0] + 1e-6 and a[3] > b[2] + 1e-6 and b[3] > a[2] + 1e-6

checks = []
surf = [i for i in ITEMS if i[5] == "surface"]
allowed = {frozenset(("T1 transfer table", "H1 holding siding")), frozenset(("T2 transfer table", "H2 holding siding"))}
bad = []
for i, a in enumerate(surf):
    for b in surf[i + 1:]:
        if ov(a[1:5], b[1:5]) and frozenset((a[0], b[0])) not in allowed:
            bad.append((a[0], b[0]))
checks.append(("no two surface items overlap", not bad, bad or "0 overlaps among %d surface items" % len(surf)))

bays = [bay(i) for i in range(-1, 5)]
ramp_f = [(34, 74), (86, 126)]
# bays sit in zones/bay lanes; ramps sit only in ramp lines -> a bay face never touches a ramp
ramp_r = [(11.5, 19), (53, 60.5), (93, 100.5)]
bay_face_r = [(19, 31.2), (35, 53), (60.5, 77), (80.8, 93)]
hit = [(fr, rr) for fr in ramp_r for rr in bay_face_r if fr[1] > rr[0] and rr[1] > fr[0]]
checks.append(("every bay opens straight onto a road (no ramp in between)", not hit, hit or "ramps only in the 3 ramp lines"))

door_bad = [d[0] for d in DOORS for c in ITEMS if c[0].startswith("gantry N") and d[2] > c[1] and c[2] > d[1]]
checks.append(("module doors clear of crane legs", not door_bad, door_bad or "doors at f 20-28, 50-58, 70-78, 126-146; legs f 105-124"))

wyv_diag = (16.3 ** 2 + 5.2 ** 2) ** 0.5   # Verified stowed Wyvern bbox 16.3 x 5.2
pad = [i for i in ITEMS if i[0] == "aircraft turntable"][0]
_vb = [i for i in ITEMS if i[0] == "hangar vestibule"][0]
_rw = [i for i in ITEMS if i[0] == "re-wing bay"][0]
_tb = [i for i in ITEMS if i[0] == "small launch tube"][0]
checks.append(("vestibule, re-wing bay, stalls and small tube do not overlap",
               not ov(_vb[1:5], _tb[1:5]) and not ov(_rw[1:5], _tb[1:5]) and not ov(_vb[1:5], _rw[1:5]),
               "vestibule r %g..%g, re-wing bay r %g..%g, tube f %g-%g" % (_vb[3], _vb[4], _rw[3], _rw[4], _tb[1], _tb[2])))
checks.append(("cart path north (f 136 +- 2.6) through the inner door misses the tube", not ov((133.4, 138.6, -48, -25), _tb[1:5]) and 130 <= 133.4 and 138.6 <= 142,
               "inner door f 130-142, cart 133.4-138.6"))
checks.append(("turntable fits a stowed Wyvern turning in place", pad[2] - pad[1] >= wyv_diag + 1.5,
               "turntable %.1f m vs Wyvern diagonal %.1f m + 1.5 m margin" % (pad[2] - pad[1], wyv_diag)))
hang = [i for i in ITEMS if i[0] == "air transfer hangar"][0]
tube = [i for i in ITEMS if i[0] == "small launch tube"][0]
checks.append(("turntable is inside the hangar, off every road and track, clear of the small tube",
               hang[1] <= pad[1] and pad[2] <= hang[2] and pad[4] <= 0 and not ov(pad[1:5], tube[1:5]),
               "turntable f %g-%g r %g-%g inside the hangar (behind the north wall)" % pad[1:5]))
cross = [i for i in ITEMS if i[0] == "aircraft crossing"][0]
wy_half = 16.3 / 2
ramps_hit = [i[0] for i in ITEMS if i[6] == "ramp" and ov((cross[1] + 10 - wy_half, cross[1] + 10 + wy_half, cross[3], cross[4]), i[1:5])]
checks.append(("the cart's crossing (Wyvern 16.3 m along the lanes) misses every ramp trench", not ramps_hit, ramps_hit or "crossing f 126-146; E ramps end at f 126"))
lane_min = min(s[2] - s[1] for s in STRIPS if s[3] == "road")
checks.append(("every road fits two Stryker-width vehicles side by side", lane_min >= 2 * 2.72 + 1.0,
               "narrowest lane %.1f m; Stryker width 2.72 m (Unverified, not in my search results)" % lane_min))
checks.append(("6 cars fit the platform (B0-B5)", bay(-1)[0] >= 4.0 and bay(4)[1] <= 126, "B0-B5 span f %.1f-%.1f" % (bay(-1)[0], bay(4)[1])))
st_ = [i for i in ITEMS if i[0] == "main stairs"][0]
checks.append(("B0 tray rails clear of the main stairs", (bay(-1)[0] + bay(-1)[1]) / 2 - 4.45 - 2.6 - 0.12 >= st_[2], "rails from f %.2f, stairs end f %g" % ((bay(-1)[0] + bay(-1)[1]) / 2 - 4.45 - 2.6 - 0.12, st_[2])))
for name, f0, f1 in CROSSOVERS:
    checks.append(("crossover %s wide enough for one turning APC" % name, f1 - f0 >= 12, "%.0f m" % (f1 - f0)))
for nm, a, b in [("A1", 31.2, 35), ("A2", 77, 80.8), ("BY", 108.5, 112.3)]:
    checks.append(("%s trough = 3.8 m" % nm, abs((b - a) - TROUGH) < 1e-6, "%.1f m" % (b - a)))
st = [i for i in ITEMS if i[0] == "main stairs"][0]
checks.append(("main stairs land clear of the A1 trough (>= 1 m)", st[3] - 35 >= 1.0, "stairs from r %.1f, A1 trough edge r 35.0" % st[3]))
checks.append(("main lift at the bunker's lift tiles (1,1 4x4)", [i for i in ITEMS if i[0] == "main lift"][0][1:5] == (4, 20, 4, 20), "f 4-20, r 4-20 = understrike_floor11.gd LIFT Rect2i(1,1,4,4)"))
wr = [i for i in ITEMS if i[0] == "weapons lift room"][0]
checks.append(("weapons lift room holds the air wing's shared shaft spot", wr[1] <= 20.4 and wr[2] >= 27.6 and wr[3] <= -9.4, "room f %g-%g r %g-0; shaft x 20.4-27.6 y -9.4..-0.6" % (wr[1], wr[2], wr[3])))
ok = all(c[1] for c in checks)

# ---- json --------------------------------------------------------------------
layout = {
    "_about": "G13 LOG-05 maglev terminal floor WIREFRAME v7.1 (owner round 4 + bunker-stack fit, 2026-12-10). Generated by tools/art/g13_maglev_v7_wireframe.py - edit there, not here. Metres; f along the tracks from the west wall, r across from the north wall; r<0 = modules behind the north wall; heavy strip = unlockable.",
    "floor": {"f": [0, FL], "r": [0, FW], "tiles": [FL / 4, FW / 4], "with_heavy_r": [0, HEAVY_R[1]]},
    "car_pitch": PITCH, "trough_w": TROUGH, "tracks_r": TRACK_R,
    "strips": [{"id": s[0], "r": [s[1], s[2]], "kind": s[3], "note": s[4]} for s in STRIPS],
    "bays": {"f": [list(bay(i)) for i in range(-1, 5)], "ids": ["B0", "B1", "B2", "B3", "B4", "B5"], "A1": BAYS_A1, "A2": BAYS_A2},
    "items": [{"id": i[0], "f": [i[1], i[2]], "r": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
    "doors_north_wall": [{"id": d[0], "f": [d[1], d[2]]} for d in DOORS],
    "bridges": [{"id": b[0], "f": [b[1], b[2]], "r": [b[3], b[4]], "note": b[5]} for b in BRIDGES],
    "crossovers": [{"id": c[0], "f": [c[1], c[2]]} for c in CROSSOVERS],
    "links": {"west": "single link track (r 72) fans to A1/A2/BY in a 200 m throat cavern west of the hall (f -200..0): bending-beam switch S1 (BY) at f -195..-145, S2 (A1 / A2) at f -140..-90; 60 m was too short for maglev curves (pass 3, 2026-12-11)", "east": "the same at the east end, mirrored", "heavy": "Serpent Line troughs run straight through both walls"},
    "view": {"decision": "B (owner, 2026-12-10)", "scale": "full game scale, the same as every other floor (64 x 32 iso tile = 4 m, 18 px soldier)",
             "pan": "this floor only pans; every other floor keeps the fixed full-screen view",
             "owner_condition": "lose no depth, detail or seamless animation when scrolling",
             "means": ["same art detail, wall height and depth cues as the other floors",
                       "every loop runs on the floor's own clock whether on screen or not, so scrolling never restarts or freezes a loop",
                       "the whole floor is drawn ahead of the view edge so nothing pops in"],
             "navigation": {"decision": "C (owner, 2026-12-10): both", "owner_words": "seamless movement to see the whole floor as player needs",
                            "overview": "live map of the whole floor in the bottom card; click or drag on it to move the view",
                            "jumps": ["West bays", "Aircraft crane", "Yard", "Terminal lift", "Heavy strip (once unlocked)"],
                            "alerts": "an alert on this floor moves the view to it",
                            "motion": "every move glides smoothly (eased), never a hard cut; edge-scroll, drag and arrow keys also work"}},
    "rules": ["air cars always stop on A1 (B5 has the gantry); the yard sets car order so the air car lands at B5 from either direction",
              "trains that do not stop take BY", "vehicles cross tracks only through the two underpasses; aircraft never use them"],
    "checks": [{"check": c[0], "pass": bool(c[1]), "evidence": str(c[2])} for c in checks],
}
os.makedirs(os.path.dirname(JSON_PATH), exist_ok=True)
with open(JSON_PATH, "w") as fh:
    json.dump(layout, fh, indent=1)

# ---- drawing -----------------------------------------------------------------
S = 6.0                       # px per metre
F0, F1, R0, R1 = -66, 258, -56, 160
LEG_W = 560
W = int((F1 - F0) * S) + 80 + LEG_W
H = int((R1 - R0) * S) + 150
OX, OY = 60 - F0 * S, 110 - R0 * S
img = Image.new("RGB", (W, H), (18, 22, 28))
d = ImageDraw.Draw(img, "RGBA")
FD = "/usr/share/fonts/truetype/dejavu/"
fnt = lambda n, b=False: ImageFont.truetype(FD + ("DejaVuSans-Bold.ttf" if b else "DejaVuSans.ttf"), n)
f10, f12, f14, f18, f26 = fnt(11), fnt(12), fnt(14, True), fnt(18, True), fnt(26, True)

def P(f, r):
    return (OX + f * S, OY + r * S)
def box(f0, f1, r0, r1, fill=None, line=(200, 210, 220, 255), w=2, dash=False):
    x0, y0 = P(f0, r0); x1, y1 = P(f1, r1)
    if fill: d.rectangle([x0, y0, x1, y1], fill=fill)
    if dash:
        for (a, b) in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
            n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) / 10) or 1
            for k in range(0, n, 2):
                t0, t1 = k / n, min((k + 1) / n, 1)
                d.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill=line, width=w)
    else:
        d.rectangle([x0, y0, x1, y1], outline=line, width=w)
def label(f, r, text, font=f12, col=(235, 238, 242), anchor="mm"):
    x, y = P(f, r)
    d.multiline_text((x, y), text, font=font, fill=col, anchor=anchor, align="center", spacing=1)
def arrow(pts, col, w=4):
    q = [P(*p) for p in pts]
    d.line(q, fill=col, width=w, joint="curve")
    (x0, y0), (x1, y1) = q[-2], q[-1]
    import math
    a = math.atan2(y1 - y0, x1 - x0)
    for s in (2.6, -2.6):
        d.line([(x1, y1), (x1 - 14 * math.cos(a + s / 6), y1 - 14 * math.sin(a + s / 6))], fill=col, width=w)

# grid
for f in range(-64, 260, 4):
    x = P(f, 0)[0]; d.line([(x, P(0, R0)[1]), (x, P(0, R1)[1])], fill=(255, 255, 255, 10 if f % 20 else 26), width=1)
for r in range(-56, 161, 4):
    y = P(0, r)[1]; d.line([(P(F0, 0)[0], y), (P(F1, 0)[0], y)], fill=(255, 255, 255, 10 if r % 20 else 26), width=1)

COL = {"road": (70, 78, 88, 255), "walk": (48, 56, 64, 255), "zone": (96, 84, 46, 255), "track": (28, 30, 36, 255),
       "ramp": (60, 92, 120, 255), "wall": (120, 120, 120, 255)}
# floor strips
for s in STRIPS:
    if s[0] in ("A1", "A2", "BY"): continue
    box(0, FL, s[1], s[2], fill=COL[s[3]], line=(0, 0, 0, 0), w=0)
# ramps: only where ramps are; elsewhere the ramp line is plain road deck
for s in STRIPS:
    if s[3] == "ramp":
        for f0, f1 in [(0, 34), (74, 86), (126, FL)]:
            box(f0, f1, s[1], s[2], fill=COL["road"], line=(0, 0, 0, 0), w=0)
# heavy strip (unlockable)
box(-8, FL + 8, HEAVY_R[0], HEAVY_R[1], fill=(40, 34, 52, 255), line=(190, 150, 255, 255), w=2, dash=True)
# throats outside the walls
for side in (-1, 1):
    fw = 0 if side < 0 else FL
    fe = fw + side * 60
    box(min(fw, fe), max(fw, fe), 20, 116, fill=(26, 30, 38, 255), line=(140, 150, 160, 200), w=1, dash=True)
    for nm in ("A1", "A2", "BY"):
        rr = TRACK_R[nm]
        d.line([P(fe, 72), P(fw + side * 22, rr), P(fw, rr)], fill=(220, 225, 235, 255), width=3)
    d.line([P(fe, 72), P(fe + side * 6, 72)], fill=(220, 225, 235, 255), width=5)
    label((fw + fe) / 2, 26, ("WEST" if side < 0 else "EAST") + " LINK THROAT\n(in the link tunnel)\nsingle link -> A1 / A2 / BY", f10, (190, 198, 210))
# tracks
for nm in ("A1", "A2", "BY"):
    rr = TRACK_R[nm]
    box(-4, FL + 4, rr - 1.9, rr + 1.9, fill=COL["track"], line=(225, 230, 240, 255), w=2)
    for f in range(-2, int(FL) + 4, 12):
        arrow([(f, rr), (f + 5, rr)], (225, 230, 240, 160), 2)
    label(-1.5, rr, nm, f12, (255, 255, 255), "rm")
# floor outline
box(0, FL, 0, FW, line=(240, 244, 250, 255), w=4)

# bays
for i in range(-1, 5):
    a, b = bay(i)
    for z0, z1, txt in [(26, 31.2, None), (35, 40.2, BAYS_A1[i + 1]), (71.8, 77, BAYS_A2[i + 1]), (80.8, 86, None)]:
        box(a + 0.2, b - 0.2, z0, z1, fill=(150, 120, 40, 120), line=(255, 205, 80, 255), w=2)
    label((a + b) / 2, 28.6, "A1-B%d" % (i + 1), f10, (255, 225, 140))
    label((a + b) / 2, 83.4, "A2-B%d" % (i + 1), f10, (255, 225, 140))
    label((a + b) / 2, 48.6, BAYS_A1[i + 1], f10, (255, 225, 140))
    label((a + b) / 2, 65.6, BAYS_A2[i + 1], f10, (255, 225, 140))
label(66, 24.0, "platform: 6 car slots x 18.6 m = 111.6 m (f 11.4-123)", f10, (255, 225, 140))

KC = {"detail": ((120, 100, 60, 200), (240, 200, 120, 255)), "post": ((90, 90, 90, 255), (200, 200, 200, 255)), "booth": ((60, 110, 140, 220), (140, 210, 255, 255)), "arch": ((0, 0, 0, 0), (255, 200, 90, 255)), "bridge": ((200, 120, 60, 90), (255, 170, 90, 255)), "room": ((44, 52, 62, 255), (160, 170, 180, 255)), "crossing": ((0, 0, 0, 0), (90, 230, 250, 255)), "lift": ((60, 140, 90, 200), (120, 240, 160, 255)), "tunnel": ((90, 90, 90, 40), (200, 200, 200, 255)),
      "ramp": ((60, 120, 170, 230), (130, 200, 255, 255)), "table": ((120, 70, 130, 200), (230, 150, 255, 255)),
      "track": ((28, 30, 36, 255), (225, 230, 240, 255)), "crane": ((200, 80, 60, 90), (255, 130, 100, 255)),
      "pad": ((40, 160, 180, 70), (90, 230, 250, 255)), "module": ((44, 52, 62, 255), (210, 220, 230, 255)),
      "tube": ((30, 30, 34, 255), (255, 120, 120, 255)), "road": ((70, 78, 88, 255), (150, 160, 170, 255))}
for it in ITEMS:
    nm, f0, f1, r0, r1, lvl, kind, note = it
    fill, line = KC[kind]
    if kind == "tunnel":
        box(f0, f1, r0, r1, fill=fill, line=line, w=2, dash=True)
        label((f0 + f1) / 2, 104, nm + "\n(below)", f10, (220, 220, 220))
        continue
    if kind == "pad":
        x0, y0 = P(f0, r0); x1, y1 = P(f1, r1)
        d.ellipse([x0, y0, x1, y1], fill=fill, outline=line, width=2)
        label((f0 + f1) / 2, (r0 + r1) / 2, "turntable\n20 m", f10, (180, 245, 255))
        continue
    if kind == "crossing":
        box(f0, f1, r0, r1, line=(90, 230, 250, 255), w=2, dash=True)
        label((f0 + f1) / 2, 13.0, "aircraft\ncrossing\n(gated)", f10, (180, 245, 255))
        continue
    box(f0, f1, r0, r1, fill=fill, line=line, w=2, dash=(lvl == "behind" and kind == "module" and nm != "weapons lift room"))
    if kind == "ramp":
        down = -1 if nm.startswith("W") else 1
        mid = (r0 + r1) / 2
        for k in range(3):
            fa = f0 + 6 + k * 12
            arrow([(fa + (0 if down > 0 else 8), mid), (fa + (8 if down > 0 else 0), mid)], (200, 235, 255, 255), 2)
        continue
    if kind == "crane":
        continue
    if nm == "air transfer hangar":
        label(104, -30, "AIR TRANSFER HANGAR\nunlockable: stalls,\nre-wing station,\nsmall launch tube", f12); continue
    if nm == "heavy troughs":
        label(30, 125, "SERPENT LINE twin trough (Anvil gauge)", f12); continue
    if nm == "SPMT lane":
        label(128, 138, "SPMT lane", f10); continue
    txt = nm if kind not in ("module", "tube", "lift") else nm.upper() + "\n" + note.split(";")[0].replace(", ", ",\n", 2)
    fs = f12 if kind in ("module", "lift", "tube") else f10
    label((f0 + f1) / 2, (r0 + r1) / 2, txt, fs)
# gantry outline over B5
box(105, 124, 0.5, 39.5, line=(255, 130, 100, 255), w=3, dash=True)
label(114.5, 8.5, "B5 GANTRY\n34 m span", f10, (255, 170, 150))
box(70, 100, 117, 144, line=(255, 130, 100, 255), w=3, dash=True)
label(85, 138.5, "HEAVY GANTRY 26 m", f10, (255, 170, 150))
# doors
for nm, f0, f1 in DOORS:
    x0, y0 = P(f0, -1.2); x1, y1 = P(f1, 1.2)
    d.rectangle([x0, y0, x1, y1], fill=(255, 210, 60, 255))
# bridge
for nm, f0, f1, r0, r1, note in BRIDGES:
    box(f0, f1, r0, r1, fill=(220, 70, 70, 70), line=(255, 110, 110, 255), w=2)
    label((f0 + f1) / 2, 23.6, "conveyor\nbridge", f10, (255, 180, 180))
# crossovers
for nm, f0, f1 in CROSSOVERS:
    for (r0, r1) in [(11.5, 19), (53, 60.5), (93, 100.5)]:
        box(f0, f1, r0, r1, line=(250, 250, 250, 120), w=1, dash=True)
label(80, 57, "X", f14, (250, 250, 250))
label(80, 15.2, "X", f14, (250, 250, 250))
label(80, 97, "X", f14, (250, 250, 250))

# routes
ORANGE, CYAN, RED, GREEN, PURPLE = (255, 150, 40, 255), (60, 220, 255, 255), (255, 80, 80, 255), (90, 230, 110, 255), (200, 150, 255, 255)
arrow([(20, 8), (24, 8), (24, 22.5), (40, 22.5)], ORANGE, 4)                       # main lift -> A1 outer B1
arrow([(62, 8), (78, 8), (78, 15.2), (72, 15.2)], ORANGE, 4)                        # module lane -> W ramp top -> tunnel
arrow([(27, 40), (27, 54.5), (36, 54.5)], ORANGE, 3)                                  # tunnel -> island ramp up
arrow([(170, 51.8), (150, 51.8), (50, 51.8)], ORANGE, 4)                                    # terminal lift -> island lane N
arrow([(170, 62), (60, 62)], ORANGE, 4)
arrow([(114, 22.5), (136, 22.5), (136, 2)], CYAN, 5)               # B5 crane -> pad -> hangar
arrow([(136, -2), (136, -12), (136, -26)], CYAN, 4)                      # into hangar -> small tube
arrow([(26, -2), (26, 21), (55, 21), (55, 27)], RED, 4)                                                   # weapons -> B2 over bridge
arrow([(36, -9), (48, -9)], RED, 3)                                                   # weapons <-> storage
arrow([(95, 43.5), (40, 43.5), (13, 43.5)], GREEN, 3)                             # troops -> personnel lift
arrow([(95, 69.5), (16, 69.5), (16, 49), (12, 47)], GREEN, 3)
arrow([(161, 34.6), (161, 24)], PURPLE, 4)
arrow([(161, 78.9), (161, 89.5)], PURPLE, 4)
arrow([(85, 131), (85, 138), (150, 138), (158, 140)], CYAN, 4)                       # heavy: crane -> SPMT -> big tube

# north-wall label, rulers
label(FL / 2, -52, "NORTH WALL ROOMS (camera looks from the SE, so rooms attach only N/W)", f12, (180, 190, 200))
for f in range(0, int(FL) + 1, 20):
    x = P(f, 0)[0]; d.line([(x, OY + R0 * S - 18), (x, OY + R0 * S - 8)], fill=(220, 220, 220), width=2)
    d.text((x, OY + R0 * S - 22), "%dm/t%d" % (f, f // 4), font=f10, fill=(200, 205, 210), anchor="mb")
for r in range(0, 161, 20):
    y = P(0, r)[1]; d.line([(OX - 8, y), (OX - 2, y)], fill=(220, 220, 220), width=2)
    d.text((OX - 10, y), "%d" % r, font=f10, fill=(200, 205, 210), anchor="rm")
label(FL / 2, HEAVY_R[0] + 1.6, "UNLOCKABLE HEAVY STRIP (Serpent Line, late Stage 10) - r 116-152, floor becomes 192 x 152 m", f12, (215, 190, 255))
d.text((60, 22), "G13 LOG-05  MAGLEV TERMINAL FLOOR  -  WIREFRAME v7.1  (layout only, no art; stack-fit fixes)", font=f26, fill=(255, 255, 255))
d.text((60, 62), "Floor 192 x 116 m (48 x 29 tiles, was 120 x 80). Through station, 2 platform tracks + bypass, yard at the east end. North is up; camera views from the SE.", font=f14, fill=(200, 210, 220))

# legend + checks panel
lx = W - LEG_W + 10; ly = 110
d.text((lx, ly), "LEGEND", font=f18, fill=(255, 255, 255)); ly += 30
leg = [((70, 78, 88), "road (two-way, 7 m lanes)"), ((60, 120, 170), "underpass ramp (1:6, 40 m)"), ((96, 84, 46), "tray / dock zone (5.2 m)"),
       ((48, 56, 64), "walkway / apron"), ((60, 140, 90), "lift"), ((120, 70, 130), "transfer table"), ((150, 120, 40), "bay face (one car slot)"),
       ((40, 34, 52), "unlockable heavy strip")]
for c, t in leg:
    d.rectangle([lx, ly, lx + 26, ly + 16], fill=c, outline=(220, 220, 220)); d.text((lx + 36, ly), t, font=f12, fill=(230, 230, 230)); ly += 24
for c, t in [(ORANGE, "vehicles"), (CYAN, "aircraft on carts (A1 only)"), (RED, "munitions"), (GREEN, "troops"), (PURPLE, "car moves on transfer table")]:
    d.line([(lx, ly + 8), (lx + 26, ly + 8)], fill=c, width=5); d.text((lx + 36, ly), t, font=f12, fill=(230, 230, 230)); ly += 24
d.text((lx, ly), "dashed = below the floor / unlockable / outside", font=f12, fill=(200, 200, 200)); ly += 20
d.text((lx, ly), "yellow ticks on the N wall = doors", font=f12, fill=(200, 200, 200)); ly += 34
d.text((lx, ly), "CHECKS (computed from the layout)", font=f18, fill=(255, 255, 255)); ly += 30
for c in checks:
    col = (120, 240, 140) if c[1] else (255, 110, 110)
    d.text((lx, ly), ("PASS  " if c[1] else "FAIL  ") + c[0], font=f12, fill=col); ly += 17
    ev = str(c[2])
    while ev:
        d.text((lx + 50, ly), ev[:62], font=f10, fill=(185, 190, 196)); ly += 14; ev = ev[62:]
    ly += 4
ly += 16
d.text((lx, ly), "OPEN (needs owner call)", font=f18, fill=(255, 220, 120)); ly += 28
for t in ["floor grew to 192 x 116 m to give every bay", "  a road face and keep ramps off the bays",
          "B5 gantry span 34 m > biggest RTG found", "  (32.4 m) -> rail-mounted gantry",
          "aircraft unload on A1 only", "A2-B5 becomes a 2nd vehicle swap bay",
          "SCREEN (owner, 10 Dec): B - full game scale,", "  this one floor pans; nothing simplified"]:
    d.text((lx, ly), t, font=f12, fill=(255, 230, 170)); ly += 18

img.save(os.path.join(OUT, "maglev_v7_wireframe_plan.png"))

# ---- cross-section at f = 60 (through the west ramps) -----------------------
SS = 9.0
CW = int(FW * SS) + 160 + 0; CH = 430
sec = Image.new("RGB", (int((HEAVY_R[1] + 4) * SS) + 120, CH), (18, 22, 28))
e = ImageDraw.Draw(sec, "RGBA")
X = lambda r: 60 + r * SS
Y = lambda z: 230 - z * SS
e.text((20, 12), "SECTION at f = 60 m (looking east). Floor level = 0. Ramps here are 2.4 m deep (full 6.5 m at f 34).", font=f14, fill=(255, 255, 255))
for s in STRIPS:
    c = COL[s[3]]
    if s[3] == "track":
        e.rectangle([X(s[1]), Y(0), X(s[2]), Y(-5.2)], fill=(10, 10, 12), outline=(225, 230, 240))
        e.text(((X(s[1]) + X(s[2])) / 2, Y(-6.4)), s[0], font=f12, fill=(255, 255, 255), anchor="mt")
    elif s[3] == "ramp":
        e.rectangle([X(s[1]), Y(0), X(s[2]), Y(-2.4)], fill=(60, 120, 170), outline=(130, 200, 255))
    else:
        e.rectangle([X(s[1]), Y(0.15), X(s[2]), Y(0)], fill=c, outline=(0, 0, 0))
    e.line([(X(s[1]), Y(0) + 6), (X(s[1]), Y(-9))], fill=(255, 255, 255, 40))
    e.text(((X(s[1]) + X(s[2])) / 2, Y(-9.5) + (0 if STRIPS.index(s) % 2 else 34)), "%s\n%.1f m" % (s[0], s[2] - s[1]),
           font=f10, fill=(210, 215, 220), anchor="ma", align="center")
e.rectangle([X(HEAVY_R[0]), Y(0.15), X(HEAVY_R[1]), Y(0)], fill=(70, 60, 90))
e.text(((X(HEAVY_R[0]) + X(HEAVY_R[1])) / 2, Y(2.5)), "heavy strip (unlockable)", font=f12, fill=(215, 190, 255), anchor="mm")
# vehicle silhouettes to scale
def blob(r0, w, h, col, txt):
    e.rectangle([X(r0), Y(h), X(r0 + w), Y(0)], fill=col)
    e.text(((X(r0) + X(r0 + w)) / 2, Y(h) - 4), txt, font=f10, fill=(255, 255, 255), anchor="mb")
blob(5.5, 2.72, 2.6, (255, 150, 40), "APC")
blob(8.5, 2.72, 2.6, (255, 150, 40), "APC")
blob(19.9, 5.2, 4.4, (60, 220, 255), "Wyvern on cart")
blob(47.0, 2.72, 2.6, (255, 150, 40), "APC")
blob(63.5, 2.72, 2.6, (255, 150, 40), "APC")
e.line([(X(0.5), Y(12)), (X(39.5), Y(12))], fill=(255, 130, 100), width=3)
e.line([(X(0.5), Y(12)), (X(0.5), Y(0))], fill=(255, 130, 100), width=3)
e.line([(X(39.5), Y(12)), (X(39.5), Y(0))], fill=(255, 130, 100), width=3)
e.text((X(21), Y(12.4)), "B5 gantry (34 m between leg centres, hall 12 m)", font=f10, fill=(255, 170, 150), anchor="mb")
sec.save(os.path.join(OUT, "maglev_v7_wireframe_section.png"))

print("json:", JSON_PATH)
for c in checks:
    print(("PASS" if c[1] else "FAIL"), "|", c[0], "|", c[2])
print("ALL PASS" if ok else "SOME FAIL")
