"""G13 UNDERSTRIKE - SECURITY + COMMAND (bunker floor 1, the entrance level): layout v2 proposal (2026-12-12).

Why v2 (owner 2026-12-12: "much more detail and realism and functionality and more cohesive layout"):
  - v1 put the lift door on the south; the game's lift landing is east of the lift (understrike_floor11.gd
    LIFT_LANDING = (5.6, 3.0) tiles = 22.4, 12 m), the stairs open east (STAIR_LANDING 14, 42 m) and raiders come off
    the lift landing (RAID_ENTRY 24.8, 16.8 m). v2 is built round those three points.
  - v1 put two back rooms behind the west wall; the air wing's central launch tube rises through that rock on its way
    to the surface iris (CTUBE in tools/art/g13_bunker_stack_fit.py: x -54..-4, y 3..53 m). v2 keeps the west rock
    clear and also checks the Basilisk ramp (x 32-44, y -40..-4) and the Seraph tube (x 82-112, y -36..-4).
  - one order from outside to inside: arrive -> kill zone under four posts -> screening -> blast tunnel with a
    dog-leg -> two-door blast lock -> airtight vestibule -> (clean) inner spine, or (contaminated) decontamination
    line -> inner spine; vehicles through their own two-gate sally port; security headquarters wrapped round the
    lock; command at the far end (layered sequence: approach, controlled access, secure operations, mission-critical).
Coordinates: metres, hall tile (0,0) = (0,0), x east, y south, 4 m tiles; back rooms 12 m behind the north wall.
Run:  python3 g13_security_wireframe_v2.py <out_dir>   -> layout_security_v2.json, security_wireframe_v2.png, checks.
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/security_v2"
os.makedirs(OUT, exist_ok=True)

HALL = (0, 80, 0, 56)
LIFT = (4, 20, 4, 20)            # understrike_floor11.gd LIFT = Rect2i(1, 1, 4, 4)
STAIRS = (4, 12, 36, 48)         # STAIRS = Rect2i(1, 9, 2, 3)
LIFT_LANDING = (22.4, 12.0)      # LIFT_LANDING (5.6, 3.0) tiles
STAIR_LANDING = (14.0, 42.0)     # STAIR_LANDING (3.5, 10.5)
RAID_ENTRY = (24.8, 16.8)        # RAID_ENTRY (6.2, 4.2): raiders come off the lift landing
LIFT_DOOR = (20.5, 12.0)
STAIR_DOOR = (12.5, 42.0)
PASSING = [("central launch tube", (-54, -4, 3, 53)), ("Basilisk ramp tube", (32, 44, -40, -4)),
           ("Seraph cradle tube", (82, 112, -36, -4))]   # tools/art/g13_bunker_stack_fit.py CTUBE, BAS_RAMP, SER_TUBE
COURT = (12, 26, 20, 48)         # the kill zone: kept clear

# kind: gp (guard post), room, cell (lock/trap), line (screening, decon), passage, bay, plant, low (floor plate / arch)
ITEMS = [
    # ---------------------------------------------------------------- outer side (arrival)
    ("lift apron", 20, 30, 0, 16, "hall", "low", "lift landing (vehicles and people); under-vehicle scanner plate and an overhead scan arch"),
    ("P1 landing post", 26, 32, 16, 22, "hall", "gp", "sangar on the lift door and the raid entry"),
    ("P2 stair post", 14, 20, 50, 56, "hall", "gp", "sangar against the south wall, on the stair door"),
    ("P3 overwatch tower", 0, 6, 24, 30, "hall", "gp", "raised, between lift and stairs: 180-degree view over landing, court and stair foot; searchlight"),
    ("P4 gatehouse", 32, 38, 16, 24, "hall", "gp", "armoured booth: runs both sally-port gates and the lock doors, ID check, duress alarm"),
    ("screening hall", 28, 38, 26, 40, "hall", "line", "in lane: queue rails, badge turnstiles, x-ray, metal-detector arch, search booth; out lane: exit turnstile; rejection back to the court"),
    # ---------------------------------------------------------------- the line (vehicles and the blast tunnel)
    ("vehicle sally port", 30, 46, 0, 16, "hall", "cell", "two gates never open together; holds a full lift load (2 vehicles); inspection team with mirrors"),
    ("blast tunnel", 38, 44, 16, 48, "hall", "passage", "walls both sides; screening doors on the west wall (y 28-32 in, 34-38 out), the lock door on the east wall (y 19-25): a dog-leg"),
    ("blast pocket", 38, 44, 48, 56, "hall", "plant", "dead end of the tunnel: a blast entering from the screening doors runs past the lock into here; blast valve louvres"),
    ("blast lock", 44, 52, 18, 26, "hall", "cell", "two sliding blast doors in series (x 44 and x 52), interlocked: one always shut"),
    # ---------------------------------------------------------------- inner side
    ("QRF vehicle bays", 46, 62, 0, 14, "hall", "bay", "two bays for the quick reaction force vehicles, chargers"),
    ("ready room (QRF)", 62, 71, 0, 14, "hall", "room", "bunks, kit racks, briefing board; beside the vehicles and the armory"),
    ("armory", 71, 80, 0, 14, "hall", "room", "arms vault (racks, ammunition lockers, alarm) + armorer's room with the issue window onto the spine"),
    ("spine A", 46, 80, 14, 18, "hall", "passage", "inner corridor, north"),
    ("holding cells", 44, 52, 26, 30, "hall", "cell", "two holding cells off the vestibule, watched from security control"),
    ("vestibule", 52, 56, 18, 30, "hall", "room", "airtight door behind the lock; clean exit north to spine A, contaminated exit east into decon"),
    ("decontamination line", 56, 70, 18, 30, "hall", "line", "outer-garment drop + disposal chute, three showers, radiation monitor, redress; exits north to spine A"),
    ("link corridor", 70, 74, 18, 40, "hall", "passage", "spine A to spine B"),
    ("guard mount room", 74, 80, 18, 30, "hall", "room", "the guard force is briefed, inspected and dispatched here"),
    ("central security control", 44, 56, 30, 40, "hall", "room", "CCTV, doors, gates, alarms, guard dispatch; windows onto the tunnel and the lock"),
    ("guard rest + lockers", 56, 70, 30, 40, "hall", "room", "lockers, rest room, latrine for the guard force"),
    ("aid post", 74, 80, 30, 40, "hall", "room", "casualties from the entrance and from decon"),
    ("spine B", 44, 80, 40, 44, "hall", "passage", "inner corridor, south"),
    ("comms + servers", 44, 54, 44, 56, "hall", "room", "radio, line and crypto racks, servers, UPS"),
    ("command post", 54, 80, 44, 56, "hall", "room", "watch floor facing the operating-picture wall, watch officer's dais, glass briefing room"),
    # ---------------------------------------------------------------- behind the north wall (inner side only)
    ("CBRN filter plant", 46, 60, -24, -12, "behind", "plant", "blast valves on the intake, particulate + carbon filters, overpressure fans for the inner side"),
    ("CBRN corridor", 50, 54, -12, 0, "behind", "passage", "door from the vehicle bays"),
    ("escape shaft + cable vault", 64, 78, -24, -12, "behind", "plant", "emergency ladder shaft to the surface; antenna and line lead-ins"),
    ("escape corridor", 66, 70, -12, 0, "behind", "passage", "door from the ready room"),
]
ROOM_CORRIDOR = {"CBRN filter plant": "CBRN corridor", "escape shaft + cable vault": "escape corridor"}
GPS = ["P1 landing post", "P2 stair post", "P3 overwatch tower", "P4 gatehouse"]
ELEVATED = {"P3 overwatch tower"}
LOW = {"lift apron", "screening hall"}           # floor plates, glass and rails: no bar to sight
# walls of the security line: (rect, name). Gaps are left where the doors and gates are.
WALLS = [
    ((38, 38.5, 16, 28), "tunnel W wall"), ((38, 38.5, 32, 34), "tunnel W wall"), ((38, 38.5, 38, 56), "tunnel W wall"),
    ((43.5, 44, 16, 19), "tunnel E wall"), ((43.5, 44, 25, 56), "tunnel E wall"),
    ((30, 46, 15.5, 16), "sally port S wall"),
    ((44, 52, 17.5, 18), "lock N wall"), ((44, 52, 26, 26.5), "lock S wall"),
]
DOORS = {"lock outer": (43.5, 44.5, 19, 25), "lock inner": (51.5, 52.5, 17.5, 26.5), "sally outer": (29.5, 30.5, 0, 15.5),
         "sally inner": (45.5, 46.5, 0, 15.5), "screen in": (38, 38.5, 28, 32), "screen out": (38, 38.5, 34, 38)}
INNER_ROOMS = ["QRF vehicle bays", "ready room (QRF)", "armory", "vestibule", "decontamination line", "guard mount room",
               "central security control", "guard rest + lockers", "aid post", "comms + servers", "command post", "holding cells"]
CORRIDORS = ["spine A", "spine B", "link corridor", "vestibule"]

R = {i[0]: (i[1], i[2], i[3], i[4]) for i in ITEMS}
LEVEL = {i[0]: i[5] for i in ITEMS}


def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6


def inside(p, r):
    return r[0] - 1e-6 <= p[0] <= r[1] + 1e-6 and r[2] - 1e-6 <= p[1] <= r[3] + 1e-6


def touch(a, b, need=1.5):
    if abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6:
        return min(a[3], b[3]) - max(a[2], b[2]) >= need
    if abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6:
        return min(a[1], b[1]) - max(a[0], b[0]) >= need
    return False


def seg_hits(p, q, r):
    n = int(max(abs(q[0] - p[0]), abs(q[1] - p[1])) / 0.05) + 1
    for i in range(1, n):
        t = i / n
        x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
        if r[0] + 1e-6 < x < r[1] - 1e-6 and r[2] + 1e-6 < y < r[3] - 1e-6:
            return True
    return False


checks = []
hall_items = [i for i in ITEMS if i[5] == "hall"]
behind = [i for i in ITEMS if i[5] == "behind"]
bad = [i[0] for i in hall_items if not (i[1] >= 0 and i[2] <= 80 and i[3] >= 0 and i[4] <= 56)]
bad += [i[0] for i in behind if not i[4] <= 0]
checks.append(("hall items inside the 80 x 56 hall; back rooms only behind the north wall", not bad, ", ".join(bad) or "%d items" % len(ITEMS)))
hit = [(i[0], n) for i in ITEMS for n, r in PASSING if ov(R[i[0]], r)]
checks.append(("clear of the central launch tube (west rock), the Basilisk ramp and the Seraph tube", not hit,
               str(hit) if hit else "clear of all three"))
hit2 = [(i[0], n) for i in hall_items for n, r in [("main lift", LIFT), ("main stairs", STAIRS)] if ov(R[i[0]], r)]
checks.append(("main lift and main stairs (game tiles) stay clear", not hit2, str(hit2) if hit2 else "clear"))
blocked = [(n, i[0]) for n, p in [("lift landing", LIFT_LANDING), ("stair landing", STAIR_LANDING), ("raid entry", RAID_ENTRY)]
           for i in hall_items if i[6] not in ("low",) and inside(p, R[i[0]])]
checks.append(("the game's lift landing, stair landing and raid entry stay open floor", not blocked,
               str(blocked) if blocked else "22.4,12 / 14,42 / 24.8,16.8 open"))
pairs = [(a[0], b[0]) for k, a in enumerate(hall_items) for b in hall_items[k + 1:] if ov(R[a[0]], R[b[0]])]
pairs += [(a[0], b[0]) for k, a in enumerate(behind) for b in behind[k + 1:] if ov(R[a[0]], R[b[0]])]
allowed_pairs = {frozenset(("lift apron", "vehicle sally port"))}
pairs = [p for p in pairs if frozenset(p) not in allowed_pairs]
checks.append(("no two items overlap", not pairs, str(pairs) if pairs else "%d items, 0 overlaps" % len(ITEMS)))
in_court = [i[0] for i in hall_items if ov(R[i[0]], COURT)]
checks.append(("the court (kill zone) is clear", not in_court, str(in_court) if in_court else "clear"))
# guard posts: lines of fire; low items do not block; the tower (elevated) sees over the lift pit and stair well too
MOUTHS = {"lift door": LIFT_DOOR, "raid entry": RAID_ENTRY, "stair door": STAIR_DOOR, "court centre": (19.0, 34.0)}
SEES = {}
for g in GPS:
    r = R[g]
    blk = [(n, R[n]) for n in R if LEVEL[n] == "hall" and n not in LOW and n != g] + ([] if g in ELEVATED else [("lift", LIFT), ("stairs", STAIRS)])
    if g in ELEVATED:
        blk = [(n, b) for n, b in blk if R.get(n) is None or [i for i in ITEMS if i[0] == n][0][6] not in ("gp",)]
    for tn, t in MOUTHS.items():
        s = (min(max(t[0], r[0]), r[1]), min(max(t[1], r[2]), r[3]))
        SEES[(g, tn)] = not any(seg_hits(s, t, b) for _, b in blk)
cover = {tn: [g.split(" ")[0] for g in GPS if SEES[(g, tn)]] for tn in MOUTHS}
thin = [tn for tn in ("lift door", "raid entry", "stair door") if len(cover[tn]) < 2]
blind = [g for g in GPS if not SEES[(g, "court centre")]]
checks.append(("four posts: all see the court; the lift door, raid entry and stair door each covered by 2+ posts",
               not thin and not blind, "; ".join("%s: %s" % (k, ",".join(v)) for k, v in cover.items()) if not (thin or blind) else "thin %s blind %s" % (thin, blind)))


def flood(closed):
    """1 m grid flood from the court; walls, rooms of the outer side, and shut doors block. Returns True if the inner spine is reached."""
    solid = [w for w, _ in WALLS] + [LIFT, STAIRS] + [R[n] for n in GPS]
    solid += [R[n] for n in ("comms + servers",)]   # nothing special: inner rooms are open space for this test
    for dn in closed:
        solid.append(DOORS[dn])
    # the sally port's own north side is the hall wall; the lock's room walls are WALLS above
    seen, todo = {(19, 34)}, [(19, 34)]
    while todo:
        c = todo.pop()
        for dxy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + dxy[0], c[1] + dxy[1])
            if not (0 <= n[0] < 80 and 0 <= n[1] < 56) or n in seen:
                continue
            p = (n[0] + 0.5, n[1] + 0.5)
            if any(inside(p, w) for w in solid):
                continue
            seen.add(n)
            todo.append(n)
    return (60, 16) in seen


shut_all = not flood(["lock outer", "lock inner", "sally outer", "sally inner"])
lock_open_only = flood(["sally outer", "sally inner"]) and not flood(["lock inner", "sally outer", "sally inner"]) and not flood(["lock outer", "sally outer", "sally inner"])
sally_ok = flood(["lock outer", "lock inner"]) and not flood(["lock outer", "lock inner", "sally inner"]) and not flood(["lock outer", "lock inner", "sally outer"])
checks.append(("all doors shut: the inner side is sealed; through only with BOTH doors of the lock, or BOTH gates of the sally port, open",
               shut_all and lock_open_only and sally_ok, "sealed %s; lock needs both %s; sally needs both %s" % (shut_all, lock_open_only, sally_ok)))
dog = not (DOORS["lock outer"][3] > DOORS["screen in"][2] and DOORS["screen in"][3] > DOORS["lock outer"][2])
checks.append(("dog-leg: the screening door into the tunnel does not face the lock door; the tunnel runs on into the blast pocket",
               dog and touch(R["blast tunnel"], R["blast pocket"], 6.0), "screening door y 28-32, lock door y 19-25; pocket at the tunnel's end"))
seq = touch(R["screening hall"], R["blast tunnel"], 4.0) and touch(R["blast tunnel"], R["blast lock"], 6.0) and touch(R["blast lock"], R["vestibule"], 6.0) \
    and touch(R["vestibule"], R["spine A"], 4.0) and touch(R["vestibule"], R["decontamination line"], 6.0) and touch(R["decontamination line"], R["spine A"], 4.0)
checks.append(("one order in: screening -> tunnel -> lock -> vestibule -> spine (clean) or decon line -> spine", seq, "each step shares a wall with the next"))
nodoor = [n for n in INNER_ROOMS if n not in CORRIDORS and not any(touch(R[n], R[c], 1.5) for c in CORRIDORS)]
nodoor = [n for n in nodoor if not (n == "QRF vehicle bays" and touch(R[n], R["vehicle sally port"], 8.0))]
checks.append(("every inner room opens on a corridor (spine A, spine B, link, vestibule); the bays on the sally port's inner gate",
               not nodoor, str(nodoor) if nodoor else "%d rooms" % len(INNER_ROOMS)))
trap = R["vehicle sally port"]
lift_area = (LIFT[1] - LIFT[0]) * (LIFT[3] - LIFT[2])
checks.append(("the vehicle sally port holds a full lift load (its floor >= the lift deck)", (trap[1] - trap[0]) * (trap[3] - trap[2]) >= lift_area,
               "%d m2 vs lift %d m2" % ((trap[1] - trap[0]) * (trap[3] - trap[2]), lift_area)))
cor_bad = [room for room, cor in ROOM_CORRIDOR.items() if not (abs(R[cor][3]) < 1e-6 and touch(R[room], R[cor], 4.0))]
rim = [i[0] for i in behind if "corridor" not in i[0] and i[4] > -12]
checks.append(("back rooms 12 m behind the wall, each with a corridor to the hall", not cor_bad and not rim, "both joined" if not (cor_bad or rim) else str(cor_bad + rim)))

# ---- drawing
S = 10
OX, OY = 10 * S, 30 * S
W, H = OX + 128 * S, OY + 60 * S + 290
img = Image.new("RGB", (W, H), (24, 26, 30))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
    big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
except OSError:
    font = big = ImageFont.load_default()


def px(x, y):
    return (OX + x * S, OY + y * S)


def rect(r, fill, outline, w=2):
    d.rectangle([px(r[0], r[2]), px(r[1], r[3])], fill=fill, outline=outline, width=w)


for gx in range(-8, 81, 4):
    d.line([px(gx, -28), px(gx, 56)], fill=(34, 36, 40))
for gy in range(-28, 57, 4):
    d.line([px(-8, gy), px(80, gy)], fill=(34, 36, 40))
for n, r in PASSING:   # what rises through the rock round this floor
    rr = (max(r[0], -8), min(r[1], 88), max(r[2], -28), min(r[3], 56))
    if rr[0] < rr[1] and rr[2] < rr[3]:
        rect(rr, (60, 34, 34), (200, 80, 80), 1)
        d.text(px((rr[0] + rr[1]) / 2, (rr[2] + rr[3]) / 2), n.upper(), fill=(230, 140, 140), font=font, anchor="mm")
rect(HALL, (52, 56, 60), (200, 200, 200), 3)
rect(COURT, (80, 54, 50), (240, 120, 100), 1)
d.text(px(19, 30), "ENTRANCE COURT\n(KILL ZONE)", fill=(250, 170, 150), font=font, anchor="mm", align="center")
KC = {"passage": ((60, 60, 52), (170, 160, 110)), "room": ((70, 80, 96), (170, 190, 220)), "plant": ((80, 76, 60), (220, 200, 120)),
      "bay": ((90, 80, 60), (240, 190, 110)), "cell": ((100, 60, 70), (240, 120, 130)), "line": ((110, 90, 50), (250, 200, 90)),
      "gp": ((110, 50, 50), (255, 110, 100)), "low": ((64, 70, 64), (150, 170, 150))}
SHORT = {"P3 overwatch tower": "P3\nOVERWATCH\nTOWER", "P4 gatehouse": "P4\nGATE-\nHOUSE", "P1 landing post": "P1\nLANDING", "P2 stair post": "P2\nSTAIR",
         "screening hall": "SCREENING\nHALL", "vehicle sally port": "VEHICLE\nSALLY PORT", "blast tunnel": "BLAST\nTUNNEL", "blast pocket": "BLAST\nPOCKET",
         "blast lock": "BLAST\nLOCK", "QRF vehicle bays": "QRF VEHICLE\nBAYS", "ready room (QRF)": "READY\nROOM", "holding cells": "HOLDING",
         "decontamination line": "DECONTAMINATION LINE", "link corridor": "LINK", "guard mount room": "GUARD\nMOUNT",
         "central security control": "CENTRAL\nSECURITY\nCONTROL", "guard rest + lockers": "GUARD REST\n+ LOCKERS", "aid post": "AID\nPOST",
         "comms + servers": "COMMS +\nSERVERS", "command post": "COMMAND POST", "CBRN filter plant": "CBRN FILTER\nPLANT",
         "escape shaft + cable vault": "ESCAPE SHAFT\n+ CABLE VAULT", "CBRN corridor": "", "escape corridor": "", "lift apron": "LIFT\nAPRON",
         "vestibule": "VEST-\nIBULE", "spine A": "SPINE A", "spine B": "SPINE B"}
for i in ITEMS:
    f, o = KC[i[6]]
    rect(R[i[0]], f, o)
for i in ITEMS:
    cx, cy = px((R[i[0]][0] + R[i[0]][1]) / 2, (R[i[0]][2] + R[i[0]][3]) / 2)
    d.multiline_text((cx, cy), SHORT.get(i[0], i[0].upper()), fill=(240, 240, 240), font=font, anchor="mm", align="center")
for w, _ in WALLS:
    rect(w, (210, 210, 210), (255, 255, 255), 1)
for dn, r in DOORS.items():
    rect(r, (240, 200, 60), (255, 230, 120), 1)
rect(LIFT, (40, 120, 70), (140, 250, 170)); d.text(px(12, 12), "MAIN LIFT\n(door east)", fill=(255, 255, 255), font=font, anchor="mm", align="center")
rect(STAIRS, (40, 120, 70), (140, 250, 170)); d.text(px(8, 42), "STAIRS", fill=(255, 255, 255), font=font, anchor="mm")
for (g, tn), ok in SEES.items():
    if ok and tn != "court centre":
        r, t = R[g], MOUTHS[tn]
        d.line([px(min(max(t[0], r[0]), r[1]), min(max(t[1], r[2]), r[3])), px(*t)], fill=(255, 90, 80), width=1)
for nm, p in [("LIFT LANDING", LIFT_LANDING), ("RAID ENTRY", RAID_ENTRY), ("STAIR LANDING", STAIR_LANDING)]:
    d.ellipse([px(p[0] - 0.6, p[1] - 0.6), px(p[0] + 0.6, p[1] + 0.6)], fill=(255, 255, 0))
d.line([px(*LIFT_LANDING), px(22, 24), px(27, 30), px(41, 30), px(41, 22), px(54, 22), px(54, 16), px(60, 16)], fill=(120, 220, 255), width=3)
d.line([px(54, 24), px(63, 24), px(68, 24), px(68, 17)], fill=(255, 170, 60), width=2)
d.line([px(23, 8), px(38, 8), px(52, 8)], fill=(200, 140, 255), width=3)
d.text((20, 10), "SECURITY + COMMAND (BUNKER FLOOR 1) - LAYOUT V2 PROPOSAL - 80 x 56 M HALL", fill=(255, 255, 255), font=big)
d.multiline_text((20, 34), "blue: people in (landing -> court -> screening -> tunnel dog-leg -> blast lock -> vestibule -> spine A);  orange: contaminated arrivals through decon;"
       "\nviolet: vehicles through the sally port;  red: lines of fire;  yellow dots: the game's lift landing, raid entry, stair landing;  dark red: shafts and tubes in the rock",
       fill=(220, 220, 180), font=font)
y = OY + 58 * S + 30
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font)
    y += 18
img.save(os.path.join(OUT, "security_wireframe_v2.png"))
json.dump({"_about": "Security + command floor layout v2 proposal (2026-12-12). Generated by tools/art/g13_security_wireframe_v2.py.",
           "hall": HALL, "lift": LIFT, "stairs": STAIRS, "court": COURT, "game_points": {"lift_landing": LIFT_LANDING,
           "stair_landing": STAIR_LANDING, "raid_entry": RAID_ENTRY}, "walls": [[list(w), n] for w, n in WALLS], "doors": DOORS,
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "checks": [{"check": c[0], "pass": c[1], "evidence": c[2]} for c in checks]},
          open(os.path.join(OUT, "layout_security_v2.json"), "w"), indent=1)
for c in checks:
    print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
