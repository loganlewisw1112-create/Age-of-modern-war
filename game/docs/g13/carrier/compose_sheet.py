"""Joins the cells written by tools/art/g13_carrier_sheet.gd into docs/g13/carrier/carrier_sheet.png and the loop GIF.

  python docs/g13/carrier/compose_sheet.py <cells dir> <out dir>

Sections: 8 facings, big views, loading sequences, line-up and cross-sections (drawn from the size table), damage, night.
The cross-section drawing is a dimensioned diagram built from the same numbers as RESEARCH.md, not game art.
"""
import glob
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

CELLS, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
GROUND = (92, 104, 70, 255)
PANEL = (30, 34, 30, 255)
TEXT = (230, 230, 220, 255)
DIM = (160, 168, 150, 255)
FONT = "C:/Windows/Fonts/consola.ttf"


def font(n):
    try:
        return ImageFont.truetype(FONT, n)
    except OSError:
        return ImageFont.load_default()


FACTS = json.load(open(os.path.join(CELLS, "facts.json")))   # every number below comes from here (the model's constants)
AXLES, PAIR_R = FACTS["axles"], FACTS["pair_r"]
meta = {}
for f in glob.glob(os.path.join(CELLS, "cells_*.json")):
    meta.update(json.load(open(f)))


def load(name):
    return Image.open(os.path.join(CELLS, name + ".png")).convert("RGBA")


def union(names, pad=6):
    x0 = y0 = 10 ** 9
    x1 = y1 = -1
    for n in names:
        b = load(n).getbbox()
        if b:
            x0, y0, x1, y1 = min(x0, b[0]), min(y0, b[1]), max(x1, b[2]), max(y1, b[3])
    return (x0 - pad, y0 - pad, x1 + pad, y1 + pad)


def cell(name, box, zoom, night=False):
    im = load(name)
    bg = Image.new("RGBA", im.size, GROUND if not night else (16, 20, 26, 255))
    if night:
        px = im.load()
        dark = Image.new("RGBA", im.size, (0, 0, 0, 0))
        d = dark.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a:
                    d[x, y] = (int(r * 0.6), int(g * 0.64), int(b * 0.75), a)
        bg.alpha_composite(dark)
        _glow(bg, name)
    else:
        bg.alpha_composite(im)
    c = bg.crop(box)
    return c.resize((c.width * zoom, c.height * zoom), Image.NEAREST)


def _glow(img, name):
    """Lamp pools: soft glow at every lamp point, a white light cone on the floor ahead of the leading end."""
    m = meta[name]
    lamps = m["lamps"]
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    piv = m["pivot"]
    lead = [l for l in lamps if l[2] > 0.9 and l[3] > 0.9 and l[4] > 0.7]
    if lead:
        cx = sum(l[0] for l in lead) / len(lead)
        cy = sum(l[1] for l in lead) / len(lead)
        vx, vy = cx - piv[0], cy - piv[1]
        n = math.hypot(vx, vy) or 1.0
        ux, uy = vx / n, vy / n
        for k, (len_, alpha) in enumerate([(70, 50), (55, 50), (40, 60)]):
            wv = 26 - 5 * k
            pts = [(cx, cy + 6), (cx + ux * len_ - uy * wv * 0.5, cy + 6 + uy * len_ * 0.5 + ux * wv * 0.4),
                   (cx + ux * len_ + uy * wv * 0.5, cy + 6 + uy * len_ * 0.5 - ux * wv * 0.4)]
            gd.polygon(pts, fill=(255, 238, 190, alpha))
    for l in lamps:
        col = (int(l[2] * 255), int(l[3] * 255), int(l[4] * 255))
        r = int(l[5])
        for k in (3, 2, 1):
            gd.ellipse((l[0] - r * k * 0.7, l[1] - r * k * 0.7, l[0] + r * k * 0.7, l[1] + r * k * 0.7), fill=col + (30,))
        gd.rectangle((l[0] - 1, l[1] - 1, l[0] + 1, l[1] + 1), fill=col + (255,))
    base = img.convert("RGB")
    add = Image.new("RGB", img.size, (0, 0, 0))
    from PIL import ImageChops, ImageFilter
    g = glow.filter(ImageFilter.GaussianBlur(5))
    gl = Image.new("RGB", img.size, (0, 0, 0))
    gl.paste(g.convert("RGB"), mask=g.split()[3].point(lambda v: min(255, v * 3)))
    out = ImageChops.add(base, gl)
    img.paste(out.convert("RGBA"))


def label(draw, xy, text, size=18, col=TEXT):
    draw.text(xy, text, font=font(size), fill=col)


W = 1900
sections = []   # (height, draw function)
pages = []


def strip(title, names, zoom, cols, subs=None, night=False, box_override=None, centre=False, marks=None, capr=66, lines=3, guides=None):
    """A grid of cells. centre: every cell is cropped round its own bounding box, so the vehicle sits in the middle of its frame.
    marks: {cell name: [mark key or (key, dx, dy)]} drawn as numbered discs from meta[name]["marks"]; with dx, dy the disc sits
    that far (page px) from its part and a leader line joins them. guides: {cell name: meta key} a dashed line [x0, y0, x1, y1]."""
    box = box_override or union(names)
    bw, bh = box[2] - box[0], box[3] - box[1]
    if centre:
        bw = bh = 0
        for n in names:
            b = load(n).getbbox()
            bw, bh = max(bw, b[2] - b[0] + 12), max(bh, b[3] - b[1] + 12)
    cw, ch = bw * zoom, bh * zoom
    rows = math.ceil(len(names) / cols)
    gap = 10
    colw = (W - gap) // cols
    img = Image.new("RGBA", (W, 40 + rows * (ch + capr)), PANEL)
    d = ImageDraw.Draw(img)
    label(d, (10, 8), title, 22)
    for i, n in enumerate(names):
        x = gap + (i % cols) * colw + (colw - gap - cw) // 2
        y = 40 + (i // cols) * (ch + capr)
        bx = box
        if centre:
            b = load(n).getbbox()
            cx, cy = (b[0] + b[2]) // 2, (b[1] + b[3]) // 2
            bx = (cx - bw // 2, cy - bh // 2, cx - bw // 2 + bw, cy - bh // 2 + bh)
        img.alpha_composite(cell(n, bx, zoom, night), (x, y))
        if guides and n in guides:
            gx0, gy0, gx1, gy1 = meta[n][guides[n]]
            a0 = (x + (gx0 - bx[0]) * zoom, y + (gy0 - bx[1]) * zoom)
            a1 = (x + (gx1 - bx[0]) * zoom, y + (gy1 - bx[1]) * zoom)
            steps = int(math.hypot(a1[0] - a0[0], a1[1] - a0[1]) // 6)
            for st in range(0, steps, 2):
                t0, t1 = st / steps, (st + 1) / steps
                d.line((a0[0] + (a1[0] - a0[0]) * t0, a0[1] + (a1[1] - a0[1]) * t0, a0[0] + (a1[0] - a0[0]) * t1, a0[1] + (a1[1] - a0[1]) * t1),
                       fill=(255, 240, 160), width=2)
        if marks and n in marks:
            for k, spec in enumerate(marks[n]):
                key, ddx, ddy = (spec, 0, 0) if isinstance(spec, str) else spec
                mx, my = meta[n]["marks"][key]
                ax, ay = x + (mx - bx[0]) * zoom, y + (my - bx[1]) * zoom
                px, py = ax + ddx, ay + ddy
                if ddx or ddy:
                    d.line((ax, ay, px, py), fill=(255, 214, 90), width=2)
                    d.ellipse((ax - 3, ay - 3, ax + 3, ay + 3), fill=(255, 214, 90), outline=(20, 20, 20))
                d.ellipse((px - 11, py - 11, px + 11, py + 11), fill=(255, 214, 90), outline=(20, 20, 20))
                label(d, (px - 5, py - 10), str(k + 1), 16, (20, 20, 20))
        if subs:
            maxc = max(10, int(min(colw - 16, W - x - 12) / 9.6))
            words, lns, cur = subs[i].split(), [], ""
            for wd in words:
                if len(cur) + len(wd) + 1 > maxc:
                    lns.append(cur)
                    cur = wd
                else:
                    cur = (cur + " " + wd).strip()
            lns.append(cur)
            for k, ln in enumerate(lns[:lines]):
                label(d, (x, y + ch + 4 + k * 17), ln, 16, TEXT)
    return img


def facings():
    names = ["facing_empty_r%d" % r for r in range(8)]
    subs = ["row %d, yaw %d deg%s" % (r, r * 45, "  (end A to lower right)" if r == 0 else "") for r in range(8)]
    return strip("8 FACINGS at game scale 1x, drawn x2 (one yaw step = 45 deg). Empty, travel height 0.90 m, towers up", names, 2, 4, subs)


def large():
    F = FACTS
    names = ["large_empty", "large_goods", "large_apc", "large_apc_b"]
    subs = ["EMPTY: %d tyres on %d SPMT axle lines, 3 recessed chain conveyors, 2 winch bays, bifold ramps stowed as gates" % (F["tyres"], F["axle_lines"]),
            "GOODS: %d pallets, 3 across x 6, stakes and rail up, strap over the load" % F["pallets"],
            "CARRYING THE GAME APC (a_apc, 8 wheels): centred, whips standing, 4 arms chained to the wheel hubs, 4 wheel chocks",
            "SAME LOAD FROM THE OTHER SIDE, end B leading"]
    return strip("LARGE VIEWS (x6)", names, 6, 2, subs, centre=True)


def seq():
    F = FACTS
    names = ["seq%d" % i for i in range(7)]
    subs = ["1 arrives at travel height (%.2f m), towers up, arms folded along the curb" % F["zd_travel"],
            "2 kneels to %.2f m, towers sink flush, ramp A lowers (%.1f deg), APC waits on the floor" % (F["zd_low"], F["ramp_deg"]),
            "3 the APC climbs the ramp nose first: front wheels on the slope, the floor behind, the deck ahead",
            "4 the APC centred, %.2f m clear of each gate; arms open (folded along the curb), chocks apart" % F["apc_gap_front"],
            "5 ramp folds up, towers rise, arms half closed, chocks sliding in",
            "6 chains hooked to the wheel hubs, chocks shut, rises to %.2f m; end B leads" % F["zd_travel"],
            "7 far bay: ramp B is down on the floor ahead of the APC, which drives off nose first"]
    return strip("LOADING A VEHICLE, step by step (x2)", names, 2, 4, subs, centre=True, lines=4, capr=86)


def steer():
    names = ["steer0", "steer1", "steer3"]
    subs = ["STRAIGHT: either end can lead, bogies square", "CRAB: every bogie turned the same way, the carrier slides sideways to centre on a bay",
            "SPIN: bogies square to the circle round the middle (inside a bay only)"]
    top = strip("STEERING (game art x3: each bogie, a pair of tyres on a turntable, swivels as a whole), then the plan view of the same angles", names, 3, 3, subs)
    ph = 300
    img = Image.new("RGBA", (W, top.height + ph), PANEL)
    img.alpha_composite(top, (0, 0))
    d = ImageDraw.Draw(img)
    sc = 24.0
    F = FACTS
    modes = [("1 straight along the lane", 0, 0.0), ("2 crab 40 deg: sideways to a bay", 1, 0.7), ("3 spin: turn on the spot", 2, 1.0), ("4 crab other way", 1, -0.7)]
    axl = AXLES
    for k, (txt, mode, st) in enumerate(modes):
        ox = 40 + k * 470
        oy = top.height + 150
        d.rectangle((ox, oy - 1.9 * sc, ox + 11.0 * sc, oy + 1.9 * sc), outline=(150, 156, 140), fill=(54, 62, 54))
        d.rectangle((ox - 6, oy - 1.65 * sc, ox, oy + 1.65 * sc), fill=(214, 168, 58))
        d.rectangle((ox + 11.0 * sc, oy - 1.65 * sc, ox + 11.0 * sc + 6, oy + 1.65 * sc), fill=(214, 168, 58))
        for f in axl:
            for sg in (-1, 1):
                r = sg * PAIR_R
                yaw = 0.0 if mode == 0 else (st if mode == 1 else math.atan2(f, -r))
                cx, cy = ox + (f + 5.5) * sc, oy + r * sc
                for kk in (-1, 1):     # the pair of tyres, one bogie turns as a whole
                    hl, hw_ = F["tyre_dia"] / 2 * sc, F["tyre_w"] / 2 * sc
                    pts = []
                    for px, py in ((-hl, -hw_), (hl, -hw_), (hl, hw_), (-hl, hw_)):
                        py += kk * (0.02 + F["tyre_w"] / 2) * sc
                        pts.append((cx + px * math.cos(yaw) - py * math.sin(yaw), cy + px * math.sin(yaw) + py * math.cos(yaw)))
                    d.polygon(pts, fill=(20, 20, 18), outline=(200, 200, 190))
                d.ellipse((cx - 0.175 * sc, cy - 0.175 * sc, cx + 0.175 * sc, cy + 0.175 * sc), outline=(255, 220, 120))
        lane = oy + 1.9 * sc + 22      # the motion arrows run in a clear lane below the outline, never over the bogies
        if mode == 1:
            ax, ay = ox + 5.5 * sc - math.cos(st) * 1.2 * sc, lane - math.sin(st) * 0.5 * sc
            bx_, by_ = ax + math.cos(st) * 2.4 * sc, ay + math.sin(st) * 1.0 * sc
            d.line((ax, ay, bx_, by_), fill=(255, 220, 120), width=3)
            d.ellipse((bx_ - 5, by_ - 5, bx_ + 5, by_ + 5), fill=(255, 220, 120))
        elif mode == 2:
            cx_, cy_ = ox + 11.0 * sc + 34, oy
            d.arc((cx_ - 22, cy_ - 22, cx_ + 22, cy_ + 22), 20, 330, fill=(255, 220, 120), width=3)
            d.ellipse((cx_ + 22 * math.cos(math.radians(330)) - 5, cy_ + 22 * math.sin(math.radians(330)) - 5,
                       cx_ + 22 * math.cos(math.radians(330)) + 5, cy_ + 22 * math.sin(math.radians(330)) + 5), fill=(255, 220, 120))
        else:
            d.line((ox + 3 * sc, lane, ox + 8 * sc, lane), fill=(255, 220, 120), width=3)
            d.ellipse((ox + 8 * sc - 5, lane - 5, ox + 8 * sc + 5, lane + 5), fill=(255, 220, 120))
        label(d, (ox, oy + 1.9 * sc + 44), txt, 16)
    return img


def goods():
    names = ["goods%d" % i for i in range(6)]
    subs = ["1 kneels, ramp A lowers; the stakes and rail already stand along both sides (they fold flat only for a vehicle)", "2 pallets go on at end A; the chain conveyors carry them to end B",
            "3 two thirds full, row by row", "4 full: %d pallets, the last row stops against the end B gate" % FACTS["pallets"], "5 ramp up, cargo strap over the top; stakes and rail still up, the arms stay folded (the stakes and rail hold the pallets)",
            "6 rises, lamps on, end B leads"]
    return strip("LOADING PALLETISED GOODS, step by step (x3)", names, 3, 3, subs, centre=True)


# ------------------------------------------------------------------ line-up and cross-sections
PPM = 30.0  # px per metre in the diagrams


def diagram():
    w, h = W, 560
    img = Image.new("RGBA", (w, h), PANEL)
    d = ImageDraw.Draw(img)
    label(d, (10, 8), "SIZE LINE-UP: soldier 1.8 m, game APC, the carrier (game art, x3) and the two tunnel cross-sections (dimensioned from the size table)", 20)
    # --- game art line-up
    box = union(["line"])
    c = cell("line", box, 3)
    m = meta["line"]
    sx, sy = m["soldier"]
    fig = load_soldier()
    c_img = c.copy()
    fp = meta["soldier_pivot"]
    fx = int((sx - box[0]) * 3 - fp[0] * 3)
    fy = int((sy - box[1]) * 3 - fp[1] * 3)
    fig3 = fig.resize((fig.width * 3, fig.height * 3), Image.NEAREST)
    c_img.alpha_composite(fig3, (fx, fy))
    cw = min(c_img.width, 940)
    img.alpha_composite(c_img.crop((0, 0, cw, min(c_img.height, 500))), (6, 40))
    return img, d


def load_soldier():
    return Image.open(os.path.join(CELLS, "soldier.png")).convert("RGBA")


def section_diagram():
    """Link gallery cross-section and portal door elevation with the loaded carrier (metres x scale). Every number from FACTS."""
    F = FACTS
    s = 44.0
    w, h = 1000, 640
    img = Image.new("RGBA", (w, h), (24, 28, 24, 255))
    d = ImageDraw.Draw(img)
    label(d, (8, 6), "A  LINK GALLERY, lined bore r 4.5 m, road 2 m below the bore centre", 16)
    cx, floor_y = 300, 560
    zc = 2.0
    R = 4.5

    def P(x, z):
        return (cx + x * s, floor_y - z * s)

    def bore(x):
        return zc + math.sqrt(R * R - x * x)

    d.rectangle((0, 30, 610, floor_y + 20), fill=(58, 54, 48))
    d.ellipse((cx - (R + 0.3) * s, floor_y - (zc + R + 0.3) * s, cx + (R + 0.3) * s, floor_y - (zc - R - 0.3) * s), fill=(122, 120, 110))
    d.ellipse((cx - R * s, floor_y - (zc + R) * s, cx + R * s, floor_y - (zc - R) * s), fill=(40, 44, 42))
    d.rectangle((0, floor_y, 610, floor_y + 20), fill=(84, 86, 80))
    d.rectangle((0, floor_y + 20, 610, h), fill=(40, 38, 34))      # earth under the road: the bore stops at the panel's road slab
    half = math.sqrt(R * R - zc * zc)
    d.rectangle((cx - half * s - 6, floor_y, cx + half * s + 6, floor_y + 20), fill=(84, 86, 80))
    tl = -half
    tr = tl + 3.8
    d.rectangle((*P(tl, 1.1), *P(tr, 0.0)), fill=(132, 132, 122))
    d.rectangle((*P(tl + 0.35, 1.1), *P(tr - 0.35, 0.3)), fill=(40, 44, 42))
    label(d, (P(tl, 3.3)[0] + 4, P(tl, 3.3)[1]), "maglev trough 3.8 m", 13, DIM)
    lane0, lane1 = tr, half
    
    mid = (lane0 + lane1) / 2.0
    zd = F["zd_travel"]

    def box(x0, x1, z0, z1, col):
        d.rectangle((*P(x0, z1), *P(x1, z0)), fill=col)

    # running gear: a pair of tyres each side (0.70 m), the spine, the deck plate, the side members
    for sx in (-1, 1):
        box(mid + sx * F["pair_r"] - F["pair_w"] / 2, mid + sx * F["pair_r"] + F["pair_w"] / 2, 0.0, F["tyre_dia"], (36, 38, 36))
        box(mid + sx * F["pair_r"] - 0.175, mid + sx * F["pair_r"] + 0.175, F["tyre_dia"], zd - 0.16, (132, 138, 138))      # turntable column
    box(mid - 0.92, mid + 0.92, zd - 0.42, zd - 0.16, (62, 70, 62))
    box(mid - 1.5, mid + 1.5, zd - 0.16, zd, (98, 108, 92))
    for sx in (-1, 1):
        box(mid + sx * 1.5 if sx > 0 else mid - 1.9, mid + 1.9 if sx > 0 else mid - 1.5, zd - 0.10, zd + 0.1, (98, 108, 92))
    # the game APC as drawn (profile numbers from facts.json): wheels, lower hull, upper hull, stowage, mirrors, weapon station, standing whips
    z0 = zd + 0.025
    pr = F["apc_profile"]
    for sx in (-1, 1):
        a0, a1 = sorted((sx * F["apc_wheel_y0"], sx * F["apc_wheel_y1"]))
        box(mid + a0, mid + a1, z0, z0 + 2 * F["apc_wheel_r"], (46, 46, 42))
    box(mid - pr["lower_y"], mid + pr["lower_y"], z0 + pr["lower_z"][0], z0 + pr["lower_z"][1], (70, 76, 66))
    box(mid - pr["upper_y"], mid + pr["upper_y"], z0 + pr["upper_z"][0], z0 + pr["upper_z"][1], (112, 120, 104))
    for sx in (-1, 1):
        a0, a1 = sorted((sx * pr["upper_y"], sx * pr["stow_y"]))
        box(mid + a0, mid + a1, z0 + pr["stow_z"][0], z0 + pr["stow_z"][1], (86, 92, 74))
        a0, a1 = sorted((sx * pr["mirror_y"][0], sx * pr["mirror_y"][1]))
        box(mid + a0, mid + a1, z0 + pr["mirror_z"][0], z0 + pr["mirror_z"][1], (40, 42, 40))
        box(mid + sx * pr["whip_y"] - 0.03, mid + sx * pr["whip_y"] + 0.03, z0 + pr["whip_z"][0], z0 + pr["whip_z"][1], (20, 20, 20))
    box(mid + pr["rws_y"][0], mid + pr["rws_y"][1], z0 + pr["rws_z"][0], z0 + pr["rws_z"][1], (86, 92, 80))
    # corner towers, with dome and beacon
    for sx in (-F["tower_r"], F["tower_r"]):
        box(mid + sx - 0.14, mid + sx + 0.14, zd + 0.1, zd + 2.1, (98, 108, 92))
        box(mid + sx - 0.19, mid + sx + 0.19, zd + 2.1, F["tower_head_top"], (34, 36, 36))
        box(mid + sx - 0.14, mid + sx + 0.14, F["tower_head_top"], F["tower_dome_top"], (26, 52, 62))
        box(mid + sx - 0.07, mid + sx + 0.07, F["tower_dome_top"], F["tower_top"], (255, 176, 48))
    # closed tie-down arms on the curb, inside the deck width
    for sx in (-1, 1):
        box(mid + sx * F["arm_r"] - 0.07, mid + sx * F["arm_r"] + 0.07, zd + 0.19, F["arm_tip_z"], (214, 168, 58))
    sxx = tl + 1.9
    d.rectangle((*P(sxx - 0.2, 0.3 + 1.8), *P(sxx + 0.2, 0.3)), fill=(104, 112, 84))
    label(d, (P(sxx - 0.6, 2.4)[0], P(sxx - 0.6, 2.4)[1]), "soldier 1.8 m", 12, TEXT)

    def dim(x0, x1, z, text, col=(255, 220, 120)):
        a, b = P(x0, z), P(x1, z)
        d.line((a, b), fill=col, width=1)
        d.line((a[0], a[1] - 4, a[0], a[1] + 4), fill=col)
        d.line((b[0], b[1] - 4, b[0], b[1] + 4), fill=col)
        label(d, (max(4, (a[0] + b[0]) / 2 - len(text) * 3.6), a[1] + 5), text, 13, col)

    dim(mid - F["width"] / 2, mid + F["width"] / 2, -0.75, "carrier %.2f m, arm hinges reach %.2f m" % (F["width"], F["width_arms"]))
    dim(lane0, lane1, -1.45, "lane %.2f m" % (lane1 - lane0))
    # tightest clearance over the outer tower: beacon, dome and head corner, each against the bore height at its own offset
    cands = [("beacon", mid + F["tower_r"] + 0.07, F["tower_top"]), ("dome", mid + F["tower_r"] + 0.14, F["tower_dome_top"]),
             ("head", mid + F["tower_r"] + 0.19, F["tower_head_top"])]
    name, xt, zt = min(cands, key=lambda c: bore(c[1]) - c[2])
    zb = bore(xt)
    d.line((*P(xt, zt), *P(xt, zb)), fill=(255, 120, 120), width=2)
    F["tower_clear"] = zb - zt
    label(d, (8, 88), "red lines: %.2f m clear over the outer tower %s; the three APC lines to the bore" % (zb - zt, name), 13, (255, 150, 150))
    # APC: weapon station, mirrors and standing whip tips, each against the bore height at its own offset (worst first)
    z0b = z0
    ac = [("weapon station", mid + pr["rws_y"][1], z0b + pr["rws_z"][1]),
          ("mirror", mid + pr["mirror_y"][1], z0b + pr["mirror_z"][1]),
          ("whip tip", mid + pr["whip_y"] + 0.12, z0b + pr["whip_z"][1])]
    for nm, xa, za in ac:
        F["clear_" + nm.replace(" ", "_")] = bore(xa) - za
        d.line((*P(xa, za), *P(xa, bore(xa))), fill=(255, 120, 120), width=2)
    nm, xa, za = min(ac, key=lambda c: bore(c[1]) - c[2])
    F["apc_clear"] = bore(xa) - za
    F["apc_clear_at"] = nm
    label(d, (8, 32), "APC (whips standing): weapon station top %.2f m, whip tip %.2f m" % (F["apc_top"], F["apc_whip_top"]), 13, TEXT)
    label(d, (8, 50), "least clearance %.2f m at the %s; bore %.2f m there" % (F["apc_clear"], nm, bore(xa)), 13, TEXT)
    # --- portal door elevation
    ox = 560
    label(d, (ox + 170, 6), "B  PORTAL DOOR 12 x 9.6 m", 16)
    s2 = 20.0
    bx0, by1 = ox + 170, floor_y
    d.rectangle((bx0, by1 - 9.6 * s2, bx0 + 12 * s2, by1), fill=(40, 44, 42), outline=(214, 168, 58), width=2)
    d.rectangle((bx0 - 20, by1 - 10.6 * s2, bx0 + 12 * s2 + 20, by1 - 9.6 * s2), fill=(122, 120, 110))
    d.line((bx0, by1 - 9.6 * s2, bx0 + 12 * s2, by1 - 9.6 * s2), fill=(255, 120, 120), width=1)
    label(d, (bx0, by1 - 10.6 * s2 - 18), "over-height detector 9.6 m", 12, (255, 150, 150))
    for ln, (a0, a1) in enumerate([(0.0, 6.0), (6.0, 12.0)]):
        cxm = bx0 + (a0 + a1) / 2 * s2
        for sx in (-1, 1):
            d.rectangle((cxm + (sx * F["pair_r"] - F["pair_w"] / 2) * s2, by1 - F["tyre_dia"] * s2, cxm + (sx * F["pair_r"] + F["pair_w"] / 2) * s2, by1), fill=(30, 30, 28))
        d.rectangle((cxm - 1.9 * s2, by1 - (zd + 0.1) * s2, cxm + 1.9 * s2, by1 - (zd - 0.1) * s2), fill=(98, 108, 92))
        if ln == 1:
            d.rectangle((cxm - pr["upper_y"] * s2, by1 - (z0 + pr["upper_z"][1]) * s2, cxm + pr["upper_y"] * s2, by1 - (z0 + pr["lower_z"][0]) * s2), fill=(112, 120, 104))
            d.rectangle((cxm + pr["rws_y"][0] * s2, by1 - F["apc_top"] * s2, cxm + pr["rws_y"][1] * s2, by1 - (z0 + pr["rws_z"][0]) * s2), fill=(86, 92, 80))
    d.line((bx0 + 6 * s2, by1 - 9.6 * s2, bx0 + 6 * s2, by1), fill=(214, 204, 168), width=1)
    label(d, (bx0 - 20, by1 + 6), "two 6 m lanes, one carrier each", 13, DIM)
    d.rectangle((bx0 + 3 * s2 - 0.2 * s2, by1 - 1.8 * s2, bx0 + 3 * s2 + 0.2 * s2, by1), fill=(104, 112, 84))
    label(d, (bx0 + 3 * s2 + 10, by1 - 1.8 * s2 - 14), "soldier 1.8 m", 12, TEXT)
    json.dump({k: v for k, v in F.items()}, open(os.path.join(OUT, "sheet_numbers.json"), "w"), indent=1, sort_keys=True)
    return img


def native():
    """The art at true 1x, as the game shows it: empty, goods, APC, ramp down, light and heavy damage."""
    names = ["large_empty", "dmg1", "dmg2", "large_goods", "large_apc", "seq2"]
    caps = ["clean, empty", "LIGHT damage, same view", "HEAVY damage", "18 pallets", "APC aboard", "ramp A down"]
    box = union(names, 4)
    cw, ch = box[2] - box[0], box[3] - box[1]
    img = Image.new("RGBA", (cw * len(names), ch + 14), GROUND)
    d = ImageDraw.Draw(img)
    for i, n in enumerate(names):
        c = load(n)
        bg = Image.new("RGBA", c.size, GROUND)
        bg.alpha_composite(c)
        img.alpha_composite(bg.crop(box), (i * cw, 0))
        d.text((i * cw + 4, ch + 1), caps[i], font=font(10), fill=TEXT)
    img.convert("RGB").save(os.path.join(OUT, "native_1x_check.png"))
    print("native_1x_check", img.size)


def bogie_page():
    names = ["bogie_full", "bogie_cut0", "bogie_cut1", "winch"]
    subs = ["WHOLE BOGIE (10x game scale), straight. 1 outer tyre  2 gap between the pair of tyres (0.04 m)  3 inner tyre  4 turntable ring  5 swing arm  6 chrome height cylinder",
            "CUT-AWAY: outer tyre removed; side member, curb and deck plate shown cut (yellow faces) but attached. 1 inner tyre  2 turntable ring  3 deck plate  4 side member. (The short column between ring and deck is hidden by the ring at this angle.)",
            "THE CUT-AWAY CELL (top right) steered 34 deg (crab): tyres, beam, arm and cylinder turn together on the ring. Numbers 1-4 as in that cell",
            "WINCH BAY at end A (6x game scale), near frame plate and the deck over the drum cut away: the grey drum (0.5 m) with a yellow flange at each end and wound cable, seen past the dark end beam; a white cable runs out from under the end beam to the yellow hook block on the floor; the dark block behind is the spine and power pack"]
    mk = {"bogie_full": ["outer", ("gap", -40, 70), ("inner", -90, 20), ("turntable", -30, -40), ("arm", 60, -20), ("cyl", 20, -60)],
          "bogie_cut0": [("inner_cut", -70, 60), ("turntable", 20, -50), "plate", "member"],
          "bogie_cut1": [("inner_cut", -70, 60), ("turntable", 20, -50), "plate", "member"]}
    return strip("RUNNING GEAR AND WINCH, cut-away detail: one bogie at 10x, the winch bay at 6x the game scale (the game shows a bogie 7 px tall)", names, 2, 2, subs, marks=mk, capr=84, lines=4)


def damage():
    return strip("DAMAGE (x4): the clean carrier, light damage, heavy damage from both sides. Compare the first two cells: same view, same load", ["large_empty", "dmg1", "dmg2", "dmg2b"], 4, 2,
                 ["CLEAN, empty (reference)",
                  "LIGHT: five scorch blotches on deck and curb, soot on the skirts, one flat tyre (rear axle line), deck dipped 0.09 m on that side, one tower lamp dead",
                  "HEAVY: deck listing 7 deg toward three flat tyres (dashed line: where the near deck edge sits when level); a battery pod burning, flames out of its side; the end A tower snapped at half height, its head (dark cap, teal dome, amber beacon) lying on its side on the floor below; ramp A kinked, a light crease at the fold; deck fire; black smoke from both fires; pallets shed on the floor",
                  "HEAVY, other side: the same damage from the far side; the smoke rises over the deck; ramp A kinked"], centre=True, capr=126, lines=6,
                 guides={"dmg2": "level"})


def night():
    return strip("LAMPS ON IN THE DARK (x3): white at the leading end, red tail lamps at the trailing end, amber beacons, green battery lights", ["night_empty", "night_apc", "night_goods"], 3, 3,
                 ["end A leading, empty", "end B leading, carrying the APC", "end A leading, 18 pallets"], night=True)


def title():
    img = Image.new("RGBA", (W, 74), PANEL)
    d = ImageDraw.Draw(img)
    label(d, (12, 6), "G13 TUNNEL FREIGHT CARRIER (DRAY) - CONTACT SHEET (LOG-01D-R)", 30, (214, 168, 58, 255))
    label(d, (12, 44), "PROPOSAL FOR REVIEW - uncrewed double-ended carrier for the link galleries - scale: game pixels, 10 px per metre, 4 m per tile - soldier = 18 px", 17, TEXT)
    return img


def build():
    native()
    parts = [title(), facings(), large(), seq(), goods(), steer(), bogie_page(), section_diagram_page(), damage(), night()]
    h = sum(p.height for p in parts) + 40
    out = Image.new("RGBA", (W, h), PANEL)
    y = 0
    for p in parts:
        out.alpha_composite(p, (0, y))
        y += p.height + 6
    out = out.crop((0, 0, W, y))
    path = os.path.join(OUT, "carrier_sheet.png")
    out.convert("RGB").save(path)
    print("carrier_sheet", out.size, path)
    # also the parts, for review at full size
    names = ["title", "facings", "large", "sequence", "goods", "steer", "bogie", "lineup", "damage", "night"]
    for n, p in zip(names, parts):
        if n == "title":
            continue
        p.convert("RGB").save(os.path.join(OUT, "carrier_%s.png" % n))


def section_diagram_page():
    img = Image.new("RGBA", (W, 690), PANEL)
    d = ImageDraw.Draw(img)
    label(d, (10, 8), "SIZE LINE-UP (the game APC beside the carrier, game art x4, soldier 1.8 m = 18 px) and the tunnel cross-sections (dimensioned diagrams)", 20)
    box = union(["line"])
    z = 4
    c = cell("line", box, z)
    m = meta["line"]
    sx, sy = m["soldier"]
    fig = load_soldier()
    fp = meta["soldier_pivot"]
    figz = fig.resize((fig.width * z, fig.height * z), Image.NEAREST)
    c.alpha_composite(figz, (int((sx - box[0]) * z - fp[0] * z), int((sy - box[1]) * z - fp[1] * z)))
    img.alpha_composite(c.crop((0, 0, min(c.width, 880), min(c.height, 520))), (6, 40))
    img.alpha_composite(section_diagram(), (W - 1010, 40))
    F = FACTS
    y0 = 40 + min(c.height, 520) + 12
    for k, ln in enumerate(["SIZE TABLE (m): deck %.1f x %.1f, %.2f over the gates; deck height %.2f travel / %.2f kneeling / %.2f high" % (F["deck_len"], F["width"], F["len_gates"], F["zd_travel"], F["zd_low"], F["zd_high"]),
                            "%d tyres on %d axle lines (pitch %.2f); ramp %.1f m at %.1f deg; length with one ramp down %.2f, two %.2f" % (F["tyres"], F["axle_lines"], F["axle_pitch"], F["ramp_len"], F["ramp_deg"], F["len_one_ramp"], F["len_two_ramps"]),
                            "APC %.2f m long, %.2f m wide: %.2f m clear ahead, %.2f behind, %.2f each side" % (F["apc_hull_len"], F["apc_width"], F["apc_gap_front"], F["apc_gap_rear"], F["apc_gap_side"])]):
        label(d, (10, y0 + k * 22), ln, 14, TEXT)
    return img


def gif():
    names = sorted(glob.glob(os.path.join(CELLS, "gif_*.png")))
    if not names:
        return
    box = (40, 95, 450, 300)     # a fixed window round the pivot: the carrier drives along the painted lane inside it
    frames = []
    for n in names:
        im = Image.open(n).convert("RGBA")
        bg = Image.new("RGBA", im.size, (70, 78, 70, 255))
        bg.alpha_composite(im)
        c = bg.crop(box)
        frames.append(c.resize((c.width * 3, c.height * 3), Image.NEAREST).convert("RGB"))
    strip_ = Image.new("RGB", (frames[0].width, frames[0].height * len(frames[::4])))
    for i, f in enumerate(frames[::4]):
        strip_.paste(f, (0, i * f.height))
    pal = strip_.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    dst = os.path.join(OUT, "carrier_loading_loop.gif")
    q[0].save(dst, save_all=True, append_images=q[1:], duration=110, loop=0, optimize=True, disposal=1)
    print("gif", dst, len(q), os.path.getsize(dst) // 1024, "KB")


if __name__ == "__main__":
    build()
    gif()
