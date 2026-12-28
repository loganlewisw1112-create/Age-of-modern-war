"""G13 slice 9 LOG-05i-R: review sheets and clips of the power grid art, put together from the game files exactly as the game lays them.

    py -3.13 tools/art/g13_grid_review.py <line_floor.png> <out dir> [out dir 2]

The substation stands on the approved terminal film (docs/g13/maglev/art/floors/floor_maglev.webp, frame 14); the line on a bare hall floor beside a guideway
trough (written by g13_grid_sheet.gd --only=line_floor --frames=<dir>). Sheets are PNG, clips are lossless WebP at 12 frames a second. Deterministic.
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = os.path.join(GAME, "assets", "art", "g13_grid")
FILM = os.path.join(GAME, "docs", "g13", "maglev", "art", "floors", "floor_maglev.webp")
PANEL, TEXT, DIM = (30, 34, 30), (230, 230, 220), (160, 168, 150)
SMALL, FONT = ImageFont.load_default(size=11), ImageFont.load_default(size=14)
MAN = json.loads(open(os.path.join(ART, "manifest.json"), encoding="utf8").read(), parse_float=lambda v: int(float(v)))
SHEETS = {}
BOX = (70, 62, 316, 282)         # of the 380 x 330 piece of the floor round the substation
SPOT = (190, 210)
STAMP = "ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING"


def entry(g, k):
    e = MAN[g][k]
    return (MAN[g][e["reverse_of"]], True) if "reverse_of" in e else (e, False)


def layers(e):
    return [e] if "file" in e else [e[q] for q in ("still", "move", "fx") if q in e]


def count(g, k):
    return max(q.get("frames", 1) for q in layers(entry(g, k)[0]))


def lay(im, g, k, f, at):
    e, back = entry(g, k)
    if back:
        f = count(g, k) - 1 - f
    for q in layers(e):
        if q["file"] not in SHEETS:
            SHEETS[q["file"]] = Image.open(os.path.join(ART, q["file"])).convert("RGBA")
        w, h = q["size"]
        i = q["seq"][f % len(q["seq"])] if "seq" in q else 0
        c = q.get("cols", 1)
        part = SHEETS[q["file"]].crop((i % c * w, i // c * h, i % c * w + w, i // c * h + h))
        im.alpha_composite(part, (at[0] - q["at"][0], at[1] - q["at"][1]))


def film_floor():
    im = Image.open(FILM)
    im.seek(14)
    cx, cy = 1180 + int((181 - 15.25) / 4 * 32), 420 + int((181 + 15.25) / 4 * 16)
    return im.convert("RGBA").crop((cx - SPOT[0], cy - SPOT[1], cx - SPOT[0] + 380, cy - SPOT[1] + 330))


def station(k, f):
    im = FLOOR.copy()
    lay(im, "sub", k, f, SPOT)
    return im.crop(BOX).convert("RGB")


def big(im, z):
    return im.resize((im.width * z, im.height * z), Image.NEAREST)


def sheet(name, title, cells, cols, z):
    """cells: (caption, picture). Every picture at 1x in the corner strip under its 3x picture."""
    w, h = cells[0][1].size
    rows = -(-len(cells) // cols)
    out = Image.new("RGB", (cols * (w * z + 8) + 8, 30 + rows * (h * z + 24)), PANEL)
    d = ImageDraw.Draw(out)
    d.text((10, 7), title + "  -  " + STAMP, fill=TEXT, font=FONT)
    for i, (cap, im) in enumerate(cells):
        x, y = 8 + i % cols * (w * z + 8), 30 + i // cols * (h * z + 24)
        d.text((x + 2, y + 3), cap, fill=TEXT, font=FONT)
        out.paste(big(im, z), (x, y + 20))
    save(out, name)


def save(im, name):
    for o in OUT:
        im.save(os.path.join(o, name), optimize=True)
    print(name, im.size, os.path.getsize(os.path.join(OUT[0], name)) // 1024, "KB")


def clip(name, title, shots, z=2):
    """shots: (picture, caption) a frame."""
    fr = []
    for im, cap in shots:
        b = big(im, z)
        c = Image.new("RGB", (b.width, b.height + 44), PANEL)
        c.paste(b, (0, 0))
        d = ImageDraw.Draw(c)
        d.text((8, b.height + 5), title, fill=TEXT, font=FONT)
        d.text((8, b.height + 24), cap, fill=DIM, font=FONT)
        fr.append(c)
    for o in OUT:      # lossless: a shared GIF palette would grey out the small green and blue lamps
        fr[0].save(os.path.join(o, name), save_all=True, append_images=fr[1:], duration=[83, 83, 84] * (len(fr) // 3) + [83] * (len(fr) % 3), loop=0, lossless=True, quality=80, method=4)
    print(name, fr[0].size, len(fr), "frames", os.path.getsize(os.path.join(OUT[0], name)) // 1024, "KB")


def run(k, times, cap):
    n = count("sub", k)
    return [(station(k, f), cap) for _ in range(times) for f in range(n)]


def line(mods, f, floor):
    im = floor.copy()
    x, y = 20, 80
    x -= 32
    y -= 16
    for k in mods:
        lay(im, "line", k, f, (x, y))
        n = MAN["line"][k]["modules"]
        x, y = x + 32 * n, y + 16 * n
    return im


def straight(st):
    return [st] * 3 + [st + "_box"] + [st] * 5 + [st + "_box"] + [st] * 5


CUT = ["dead"] * 3 + ["dead_box"] + ["dead", "cut", "dead_box"] + ["dead"] * 5
FIX = ["dead"] * 3 + ["dead_box"] + ["dead", "repair", "dead_box"] + ["dead"] * 5
STATES = [("idle", 0, "ON - NOTHING CARRIED"), ("out", 4, "SHARING OUT - AMBER ARROWS UP, FANS RUN"), ("in", 4, "TAKING IN - BLUE ARROWS DOWN, FANS RUN"),
          ("off", 0, "SWITCHED OFF BY THE PLAYER - BLADES UP, EARTHED, DARK"), ("tripped", 3, "TRIPPED - BLADES UP, RED LAMPS, COLD VAPOUR"),
          ("cooling", 15, "COOLING DOWN - BLUE LAMPS AND LADDER"), ("idle_hurt", 4, "DAMAGED - STILL ON"), ("repair_1", 3, "UNDER REPAIR - SECOND BUSHING"),
          ("wrecked", 12, "WRECKED")]


def main():
    sheet("substation_states_3x.png", "GRID SUBSTATION ON THE TERMINAL FLOOR, 3X", [(c, station(k, f)) for k, f, c in STATES], 3, 3)
    more = [("out_hurt", 5, "DAMAGED, SHARING OUT"), ("in_hurt", 5, "DAMAGED, TAKING IN"), ("off_hurt", 5, "DAMAGED, SWITCHED OFF"), ("tripped_hurt", 5, "DAMAGED, TRIPPED"),
            ("cooling_hurt", 15, "DAMAGED, COOLING"), ("repair_0", 3, "REPAIR 1 OF 3"), ("repair_1", 3, "REPAIR 2 OF 3"), ("repair_2", 3, "REPAIR 3 OF 3"), ("repair_wreck", 3, "CLEARING THE WRECK")]
    sheet("substation_more_3x.png", "GRID SUBSTATION, DAMAGED FORMS AND REPAIR STEPS, 3X", [(c, station(k, f)) for k, f, c in more], 3, 3)
    sheet("substation_states_1x.png", "ALL SUBSTATION STATES AT GAME SIZE", [(k, station(k, f)) for k, f, c in STATES + more], 6, 1)
    sheet("substation_trip_frames_3x.png", "BREAKER TRIPS, FRAMES 2 TO 13", [("FRAME %d" % f, station("trip", f)) for f in (2, 4, 5, 6, 8, 13)], 3, 3)
    lf = Image.open(sys.argv[1]).convert("RGBA")
    cells = [("WHOLE", straight("whole"), 0), ("CARRYING POWER (LIGHTS RUN WITH THE FLOW)", straight("carry"), 4), ("COOLING DOWN", straight("cooling"), 9), ("DEAD (SWITCHED OFF OR CUT ELSEWHERE)", straight("dead"), 0),
             ("CUT", CUT, 7), ("UNDER REPAIR", FIX, 7)]
    sheet("line_states_3x.png", "POWER LINE BESIDE A LINK, 3X", [(c, line(m, f, lf).convert("RGB").crop((20, 40, 420, 300))) for c, m, f in cells], 2, 3)
    sheet("line_states_1x.png", "POWER LINE AT GAME SIZE", [(c.split(" (")[0], line(m, f, lf).convert("RGB")) for c, m, f in cells], 3, 1)
    ks = sorted(MAN["icons"])
    im = Image.new("RGB", (1010, 30 + 3 * 130), PANEL)
    d = ImageDraw.Draw(im)
    d.text((10, 7), "ICONS AND MAP MARKS, 1X AND 3X  -  " + STAMP, fill=TEXT, font=FONT)
    for i, k in enumerate(ks):
        x, y = 10 + i % 7 * 143, 34 + i // 7 * 128
        d.rectangle((x, y, x + 136, y + 100), fill=(58, 66, 62))
        d.text((x, y + 103), k, fill=TEXT, font=SMALL)
        w, h = MAN["icons"][k]["size"]
        t = Image.new("RGBA", (w, h), (58, 66, 62, 255))
        lay(t, "icons", k, 1, (w // 2, h // 2))
        im.paste(t.convert("RGB"), (x + 6, y + 40))
        im.paste(big(t, 3).convert("RGB"), (x + 46, y + 12))
    save(im, "icons.png")
    clip("clip_trip_reset.webp", "GRID SUBSTATION - TRIP, COOLING DOWN, RESET", run("out", 2, "SHARING OUT - FANS RUN")
         + run("trip", 1, "OVERLOAD - SPRINGS THROW ALL BLADES OPEN, THE ARC BREAKS, FANS RUN DOWN") + run("tripped", 2, "TRIPPED - RELIEF VALVE OPEN, COLD VAPOUR")
         + run("cooling", 2, "THE LINE COOLS DOWN AGAIN") + run("reset", 1, "MOTOR DRIVE CLOSES THE BLADES - PANELS COME BACK ONE BY ONE") + run("idle", 12, "BACK ON"))
    clip("clip_carry.webp", "GRID SUBSTATION - POWER CARRIED", run("out", 5, "SHARING OUT") + run("idle", 10, "ON - NOTHING CARRIED, FANS STAND") + run("in", 5, "TAKING IN"))
    clip("clip_switch_off_on.webp", "GRID SUBSTATION - SWITCHED OFF AND ON BY THE PLAYER", run("idle", 8, "ON") + run("isolate", 1, "BLADES UP, THEN THE EARTHING BLADES TOUCH")
         + run("off", 14, "OFF AND SAFE") + run("energize", 1, "EARTHING BLADES DOWN FIRST, THEN THE BLADES CLOSE") + run("idle", 8, "ON"))
    rep = run("off_hurt", 1, "DAMAGED, SWITCHED OFF")
    for s in range(3):
        rep += run("repair_%d_lower" % s, 1, "THE GANTRY LOWERS BUSHING %d" % (s + 1)) + run("repair_%d" % s, 1, "THE CREW BOLTS IT DOWN - PANEL WORK AT THE GATE")
    clip("clip_repair.webp", "GRID SUBSTATION - REPAIR", rep + run("off", 12, "WHOLE AGAIN"))
    clip("clip_wreck.webp", "GRID SUBSTATION - WRECKED, THEN CLEARED", run("wrecked", 2, "WRECKED") + run("repair_wreck", 2, "THE CREW CUTS THE WRECK UP"))
    shots = []
    for cap, st, n in (("WHOLE", "whole", 12), ("CARRYING POWER WEST TO EAST", "carry", 36), ("COOLING DOWN", "cooling", 24)):
        shots += [(line(straight(st), f, lf).convert("RGB"), cap) for f in range(n)]
    shots += [(line(CUT, f, lf).convert("RGB"), "CUT") for f in range(24)] + [(line(FIX, f, lf).convert("RGB"), "UNDER REPAIR - NEW JOINT") for f in range(48)]
    clip("clip_line.webp", "POWER LINE BESIDE A LINK", [(im.crop((60, 50, 420, 290)), cap) for im, cap in shots])


OUT = sys.argv[2:]
for o in OUT:
    os.makedirs(o, exist_ok=True)
FLOOR = film_floor()
save(FLOOR.crop((50, 40, 350, 300)).convert("RGB"), "substation_floor.png")      # the approved floor the test lays the pictures on; the spot is its pixel (140, 170)
main()
