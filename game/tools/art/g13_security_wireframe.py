"""G13 UNDERSTRIKE - SECURITY + COMMAND (floor 1 of the bunker section, the entrance level): layout v1 proposal.

Plan grid as every bunker floor (tools/art/g13_bunker_stack_fit.py): hall tile (0,0) = (0 m, 0 m), x east, y south,
4 m tiles, hall 80 x 56 m; the main lift (x 4-20, y 4-20) and main stairs (x 4-12, y 36-48) are the two ways in from
the surface, so on this floor they open into the ENTRANCE COURT; back rooms 12 m behind the north / west walls with
corridors (the lab floor's v1.1 rule).

What the floor does (game, sim/systems/understrike11.gd): the Security room "Opens four infantry guard positions at the
entrance"; with Security online a raid's strength drops by one, a Security Junction on the floor guards it too, sealed
blast doors slow the raid, and an officer or a standing secure order lets the stationed infantry counter-attack.
Section role (tools/art/g13_bunker_section.py): "entrance guard posts, command post".
Real-world models (research 2026-12-11):
  - Cheyenne Mountain: two 23-25 t blast doors in series between the access tunnel and the complex, closed in about
    20-45 s by hydraulics (guards can close them by hand), one kept closed during the Cold War; the tunnel geometry
    keeps a blast wave from running straight into the command centre;
  - entry control (UFC 4-022-01): approach, ID check / search area, final denial barrier, guard booths, and an
    overwatch position with at least 180-degree visibility over the response zone;
  - command post / combat operations centre: a watch floor of consoles facing a common operating picture wall, the
    senior watch officer's position, comms and security control alongside.
Flow: lift / stairs -> entrance court (kill zone, covered by four guard positions) -> search + screening -> blast lock
(two blast doors) -> inner spine -> command post, comms, security control, armory, ready room.
Run:  python3 g13_security_wireframe.py <out_dir>   -> layout_security_v1.json, security_wireframe_v1.png, checks.
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/security"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
LAY = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "layout_v7.json")))
MAG = {i["id"]: i for i in LAY["items"]}

HALL = (0, 80, 0, 56)
LIFT = (4, 20, 4, 20)
STAIRS = (4, 12, 36, 48)
SHARED_WL = (20.4, 27.6, -9.4, -0.6)
COURT = (0, 30, 20, 36)                      # entrance court: the kill zone between the lift and the stairs
SECWALL = [(44, 45, 0, 24), (44, 45, 32, 56)]   # 1 m security wall; the blast lock is its only opening
DRIVES = [("inner spine", (45, 49, 0, 56)), ("main corridor", (49, 80, 22, 26)), ("south corridor", (49, 80, 36, 40)),
          ("north service strip", (49, 80, 0, 4))]
OVERHEAD = []
MOUTHS = {"main lift": (12.0, 21.0), "main stairs": (8.0, 35.0), "court centre": (15.0, 28.0), "search entrance": (29.5, 28.0)}

ITEMS = [
    # ---- entrance side
    ("guard position 1", 23, 29, 14, 20, "hall", "gp", "sangar NE of the court: firing slits on the lift doors and the court"),
    ("guard position 2", 15, 21, 36, 42, "hall", "gp", "sangar by the stairs: firing slits on the stair doors and the court"),
    ("guard position 3", 24, 30, 36, 42, "hall", "gp", "overwatch SE of the court: 180-degree view over the whole court"),
    ("gatehouse (guard position 4)", 38, 44, 12, 18, "hall", "gp", "armoured booth by the blast lock: ID check, blast-door control, duress alarm"),
    ("search + screening", 30, 34, 24, 32, "hall", "line", "turnstiles, body scanner, bag X-ray, weapons check"),
    ("blast lock", 34, 44, 24, 32, "hall", "cell", "two blast doors in series (one always shut), hydraulic, hand-closable"),
    # ---- inner side (behind the security wall)
    ("command post", 51, 78, 4, 22, "hall", "room", "watch floor: tiered consoles facing the common operating picture wall, watch officer's dais, glass briefing room"),
    ("comms + server room", 51, 62, 26, 36, "hall", "room", "radio and line racks, crypto, servers, UPS"),
    ("security control", 66, 78, 26, 36, "hall", "room", "CCTV wall, door and blast-lock control, alarms, guard dispatch"),
    ("armory", 51, 62, 40, 54, "hall", "store", "weapon racks, ammunition lockers, issue counter, cleaning benches"),
    ("ready room (QRF)", 66, 78, 40, 54, "hall", "room", "quick reaction force: bunks, kit racks, briefing board; next to the armory"),
    # ---- behind the north wall (inner side)
    ("CBRN filter plant", 52, 66, -24, -12, "behind", "plant", "blast valves, HEPA + carbon filters, overpressure fans: keeps the floor sealed and clean"),
    ("CBRN corridor", 56, 60, -12, 0, "behind", "passage", "door from the north service strip"),
    ("cable vault", 68, 78, -24, -12, "behind", "room", "antenna and line lead-ins from the surface, patch frames"),
    ("cable corridor", 70, 74, -12, 0, "behind", "passage", "door from the north service strip"),
    # ---- behind the west wall (entrance side)
    ("guard rest + lockers", -28, -12, 6, 18, "behind", "room", "the guard force's rest room, lockers, kit"),
    ("guard corridor", -12, 0, 10, 14, "behind", "passage", "into the strip west of the lift, then the court"),
    ("entrance aid post", -28, -12, 38, 50, "behind", "room", "trauma bay for casualties at the entrance"),
    ("aid corridor", -12, 0, 42, 46, "behind", "passage", "into the strip west of the stairs"),
]
ROOM_CORRIDOR = {"CBRN filter plant": "CBRN corridor", "cable vault": "cable corridor", "guard rest + lockers": "guard corridor",
                 "entrance aid post": "aid corridor"}
GPS = ["guard position 1", "guard position 2", "guard position 3", "gatehouse (guard position 4)"]
INNER = ["command post", "comms + server room", "security control", "armory", "ready room (QRF)"]


def ov(a, b, pad=0.0):
    return a[1] > b[0] - pad + 1e-6 and b[1] > a[0] - pad + 1e-6 and a[3] > b[2] - pad + 1e-6 and b[3] > a[2] - pad + 1e-6


def touch(a, b, need=1.5):
    if abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6:
        return min(a[3], b[3]) - max(a[2], b[2]) >= need
    if abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6:
        return min(a[1], b[1]) - max(a[0], b[0]) >= need
    return False


def seg_hits_rect(p, q, r):
    # does the open segment p-q pass through the interior of rect r? (sampled finely; 4 m tiles, 0.05 m steps)
    n = int(max(abs(q[0] - p[0]), abs(q[1] - p[1])) / 0.05) + 1
    for i in range(1, n):
        t = i / n
        x = p[0] + (q[0] - p[0]) * t
        y = p[1] + (q[1] - p[1]) * t
        if r[0] + 1e-6 < x < r[1] - 1e-6 and r[2] + 1e-6 < y < r[3] - 1e-6:
            return True
    return False


R = {i[0]: (i[1], i[2], i[3], i[4]) for i in ITEMS}
checks = []
bad = [i[0] for i in ITEMS if (i[5] == "hall" and not (i[1] >= 0 and i[2] <= 80 and i[3] >= 0 and i[4] <= 56))
       or (i[5] == "behind" and not (i[4] <= 0 or i[2] <= 0))]
checks.append(("hall items inside the 80 x 56 hall; rooms only behind the north or west wall", not bad, ", ".join(bad) or "all placed"))
hit = [(i[0], n) for i in ITEMS for n, r in [("main lift", LIFT), ("main stairs", STAIRS)] if ov(R[i[0]], r)]
checks.append(("main lift and main stairs stay clear (shared weapons lift spans section floors 8-15 only, not floor 1)", not hit, str(hit) if hit else "clear"))
pairs = [(a[0], b[0]) for k, a in enumerate(ITEMS) for b in ITEMS[k + 1:] if ov(R[a[0]], R[b[0]])]
pairs += [(i[0], "security wall") for i in ITEMS for w in SECWALL if ov(R[i[0]], w)]
checks.append(("no two items overlap (security wall included)", not pairs, str(pairs) if pairs else "%d items" % len(ITEMS)))
ups = [(n, (MAG[n]["f"][0], MAG[n]["f"][1], MAG[n]["r"][0], MAG[n]["r"][1])) for n in ("terminal lift", "small launch tube", "big launch tube", "heavy lift")]
hit2 = [(i[0], n) for i in ITEMS for n, r in ups if ov(R[i[0]], r)] + [("hall", n) for n, r in ups if ov(HALL, r)]
checks.append(("clear of the maglev floor's lifts and tubes rising through the stack", not hit2, str(hit2) if hit2 else "clear: " + ", ".join(n for n, _ in ups)))
# 5 the entrance court is clear, both ways in open onto it, and the search area takes it to the blast lock
in_court = [i[0] for i in ITEMS if i[5] == "hall" and ov(R[i[0]], COURT)]
ok5 = not in_court and touch(LIFT, COURT, 8.0) and touch(STAIRS, COURT, 8.0) and touch(R["search + screening"], COURT, 8.0) \
    and touch(R["search + screening"], R["blast lock"], 8.0)
checks.append(("entrance court clear; lift and stairs open onto it; search area joins it to the blast lock",
               ok5, "court clear, all joined" if ok5 else "in court %s" % in_court))
# 6 four guard positions: every post sees the court centre and the search entrance; each way in (lift doors, stair
#   doors) is covered by at least two posts, so one post knocked out never leaves a door unwatched
SEE_THROUGH = {"search + screening"}   # turnstiles, scanners and glass: low or clear, guards see over and through it
blockers = [(n, R[n]) for n in R if [i for i in ITEMS if i[0] == n][0][5] == "hall" and n not in SEE_THROUGH] + [("main lift", LIFT), ("main stairs", STAIRS)]
SEES = {}
for g in GPS:
    r = R[g]
    for tn, t in MOUTHS.items():
        sx = min(max(t[0], r[0]), r[1])
        sy = min(max(t[1], r[2]), r[3])
        SEES[(g, tn)] = not any(bn != g and seg_hits_rect((sx, sy), t, br) for bn, br in blockers)
miss = ["%s->%s" % (g.split(" (")[0], tn) for g in GPS for tn in ("court centre", "search entrance") if not SEES[(g, tn)]]
cover = {tn: [g.split(" (")[0] for g in GPS if SEES[(g, tn)]] for tn in ("main lift", "main stairs")}
thin = [tn for tn, c in cover.items() if len(c) < 2]
checks.append(("four guard posts: all see the court and the search entrance; lift and stair doors each covered by 2+ posts",
               len(GPS) == 4 and not miss and not thin,
               "lift: %s; stairs: %s" % (", ".join(cover["main lift"]), ", ".join(cover["main stairs"])) if not (miss or thin)
               else "blind %s; thin %s" % (miss, thin)))
# 7 the blast lock is the only way from the court to the inner side: flood-fill the hall on a 1 m grid
def flood(closed):
    blocked = set()
    rects = [r for n, r in R.items() if [i for i in ITEMS if i[0] == n][0][5] == "hall" and n != "blast lock"] + [LIFT, STAIRS] + SECWALL
    if closed:
        rects.append(R["blast lock"])
    for x in range(80):
        for y in range(56):
            for r in rects:
                if r[0] <= x + 0.5 <= r[1] and r[2] <= y + 0.5 <= r[3]:
                    blocked.add((x, y))
                    break
    seen = {(15, 28)}
    todo = [(15, 28)]
    while todo:
        c = todo.pop()
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + d[0], c[1] + d[1])
            if 0 <= n[0] < 80 and 0 <= n[1] < 56 and n not in blocked and n not in seen:
                seen.add(n)
                todo.append(n)
    return (47, 28) in seen
open_ok = flood(False)
shut_ok = not flood(True)
checks.append(("blast doors shut -> the inner side is sealed from the court; open -> reachable only through the lock",
               open_ok and shut_ok, "open: inner reached %s; shut: inner sealed %s" % (open_ok, shut_ok)))
# 8 every inner room opens on an inner corridor; the gatehouse and the lock open on the spine
no_door = [n for n in INNER if not any(touch(R[n], r, 3.0) for _, r in DRIVES)]
spine = DRIVES[0][1]
ok8 = not no_door and touch(R["blast lock"], (44, 45, 24, 32), 6.0) and abs(R["gatehouse (guard position 4)"][1] - 44) < 1e-6
checks.append(("inner rooms open on the inner corridors; the lock passes the security wall; the gatehouse backs onto it",
               ok8, "all doors" if ok8 else "no door %s" % no_door))
rim = [i[0] for i in ITEMS if i[5] == "behind" and i[6] != "passage" and not (i[4] <= -12 or i[2] <= -12)]
cor_bad = [room for room, cor in ROOM_CORRIDOR.items() if not ((abs(R[cor][3]) < 1e-6 or abs(R[cor][1]) < 1e-6) and touch(R[room], R[cor], 4.0))]
checks.append(("back rooms 12 m behind the walls; each has a corridor through the rim to the hall", not rim and not cor_bad,
               "all %d rooms joined" % len(ROOM_CORRIDOR) if not (rim or cor_bad) else str(rim + cor_bad)))
tight = []
hall_items = [i for i in ITEMS if i[5] == "hall"] + [("main lift", *LIFT, "hall"), ("main stairs", *STAIRS, "hall")]
allowed = {frozenset(("search + screening", "blast lock"))}
for k, a in enumerate(hall_items):
    for b in hall_items[k + 1:]:
        if frozenset((a[0], b[0])) in allowed:
            continue
        if ov((a[1], a[2], a[3], a[4]), (b[1], b[2], b[3], b[4]), 3.0):
            tight.append((a[0], b[0]))
checks.append(("3 m aisles between hall items (search area + blast lock are one line)", not tight, str(tight) if tight else "all aisles >= 3 m"))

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
rect(COURT, (80, 54, 50), (240, 120, 100), 1)
d.text(px(18, 30), "ENTRANCE COURT (KILL ZONE)", fill=(250, 170, 150), font=font, anchor="mm")
for nm, r in DRIVES:
    rect(r, (62, 60, 50), (150, 140, 90), 1)
for w in SECWALL:
    rect(w, (200, 200, 200), (255, 255, 255), 1)
d.text(px(62, 24), "MAIN CORRIDOR", fill=(220, 200, 130), font=font, anchor="mm")
KC = {"passage": ((56, 60, 64), (130, 130, 130)), "room": ((70, 80, 96), (170, 190, 220)), "plant": ((80, 76, 60), (220, 200, 120)),
      "wash": ((50, 80, 110), (120, 190, 255)), "bay": ((90, 80, 60), (240, 190, 110)), "shop": ((70, 90, 70), (150, 230, 150)),
      "cell": ((100, 60, 70), (240, 120, 130)), "store": ((60, 70, 100), (140, 170, 255)), "booth": ((96, 70, 100), (230, 150, 240)),
      "line": ((110, 90, 50), (250, 200, 90)), "dock": ((90, 80, 60), (240, 190, 110)), "gp": ((110, 50, 50), (255, 110, 100))}
SHORT = {"CBRN corridor": "", "cable corridor": "", "guard corridor": "", "aid corridor": "",
         "guard position 1": "GP 1", "guard position 2": "GP 2", "guard position 3": "GP 3\nOVERWATCH", "gatehouse (guard position 4)": "GP 4\nGATEHOUSE",
         "search + screening": "SCAN", "blast lock": "BLAST\nLOCK", "comms + server room": "COMMS +\nSERVERS", "ready room (QRF)": "READY ROOM\n(QRF)",
         "guard rest + lockers": "GUARD REST\n+ LOCKERS", "entrance aid post": "ENTRANCE\nAID POST", "CBRN filter plant": "CBRN FILTER\nPLANT"}
for i in ITEMS:
    f, o = KC[i[6]]
    rect(R[i[0]], f, o)
    cx, cy = px((R[i[0]][0] + R[i[0]][1]) / 2, (R[i[0]][2] + R[i[0]][3]) / 2)
    d.multiline_text((cx, cy), SHORT.get(i[0], i[0].upper()), fill=(240, 240, 240), font=font, anchor="mm", align="center")
rect(LIFT, (40, 120, 70), (140, 250, 170)); d.text(px(12, 12), "MAIN LIFT", fill=(255, 255, 255), font=font, anchor="mm")
rect(STAIRS, (40, 120, 70), (140, 250, 170)); d.text(px(8, 42), "STAIRS", fill=(255, 255, 255), font=font, anchor="mm")
for (g, tn), ok in SEES.items():   # lines of fire (red) that are clear
    if ok:
        r = R[g]
        t = MOUTHS[tn]
        d.line([px(min(max(t[0], r[0]), r[1]), min(max(t[1], r[2]), r[3])), px(*t)], fill=(255, 90, 80), width=1)
d.line([px(12, 21), px(28, 28), px(39, 28), px(47, 28), px(47, 24)], fill=(120, 220, 255), width=3)
d.text((20, 12), "SECURITY + COMMAND (BUNKER FLOOR 1) - LAYOUT V1 PROPOSAL - 80 x 56 M HALL", fill=(255, 255, 255), font=big)
d.text((20, 38), "red: lines of fire from the four guard positions;  blue: lift -> court -> search -> blast lock -> inner spine", fill=(220, 220, 180), font=font)
y = OY + 58 * S + 20
for nm, ok, ev in checks:
    d.text((20, y), ("PASS  " if ok else "FAIL  ") + nm + "  -  " + ev, fill=(120, 240, 140) if ok else (255, 110, 110), font=font)
    y += 20
img.save(os.path.join(OUT, "security_wireframe_v1.png"))
json.dump({"_about": "Security + command floor layout v1 proposal (2026-12-11). Generated by tools/art/g13_security_wireframe.py.",
           "hall": HALL, "lift": LIFT, "stairs": STAIRS, "court": COURT, "security_wall": SECWALL, "corridors": DRIVES,
           "items": [{"id": i[0], "x": [i[1], i[2]], "y": [i[3], i[4]], "level": i[5], "kind": i[6], "note": i[7]} for i in ITEMS],
           "checks": [{"check": c[0], "pass": c[1], "evidence": c[2]} for c in checks]},
          open(os.path.join(OUT, "layout_security_v1.json"), "w"), indent=1)
for c in checks:
    print(("PASS " if c[1] else "FAIL ") + c[0] + " - " + c[2])
print("ALL PASS" if all(c[1] for c in checks) else "SOME FAIL")
