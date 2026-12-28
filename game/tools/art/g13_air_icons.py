"""G13 slice 5: the 32 x 32 icons of the air wing for the command card and the floor list (assets/art/g13_air_icons).
ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING

Aircraft, portals and the pad are cut from the approved game art (assets/art/g13_air), only made smaller. Floors stand on a small slab, as the bunker's
present module icons stand on theirs. Orders are plain signs: light grey is the thing, amber is what the order does.

  py -3.13 tools/art/g13_air_icons.py [--sheet=<file.png>]     writes the icons, the manifest and, on demand, a contact sheet
"""
import importlib.util, json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
AIR = os.path.join(GAME, "assets", "art", "g13_air")
OUT = os.path.join(GAME, "assets", "art", "g13_air_icons")
spec = importlib.util.spec_from_file_location("g13_air_import", os.path.join(HERE, "g13_air_import.py"))
IMP = importlib.util.module_from_spec(spec)
spec.loader.exec_module(IMP)

S = 16
GREY, AMB, DARK, RED, GREEN, BLUE = (206, 212, 208, 255), (240, 178, 62, 255), (24, 29, 27, 255), (222, 84, 66, 255), (112, 196, 122, 255), (120, 176, 226, 255)
ICONS = {}


def tile():
    im = Image.new("RGBA", (32, 32), (27, 32, 29, 255))
    p = im.load()
    for y in range(32):
        for x in range(32):
            k = 5 * (31 - y) // 31
            p[x, y] = (24 + k, 29 + k, 26 + k, 255)
    for i in range(32):
        p[i, 0] = p[0, i] = (74, 82, 76, 255)
        p[i, 31] = p[31, i] = (12, 15, 13, 255)
    return im


def frame(name, sheet, group, row, density="2", n=0):
    """One trimmed frame of an air pack."""
    m = json.load(open(os.path.join(AIR, name, "manifest.json"), encoding="utf8"))
    pack = m["packs"][density]
    at, size = pack["index"][sheet][group][row]
    with open(os.path.join(AIR, name, pack["file"]), "rb") as f:
        f.seek(at)
        tab, col, _s, _t = IMP.unpack(f.read(size))
    x, y, w, h = tab[n][:4]
    a = np.asarray(Image.fromarray(col).crop((x, y, x + w, y + h))).copy()
    a[a[..., 3] < 200] = 0   # without smoke and blur
    return Image.fromarray(a)


def small(im, w, h, light=1.0):
    im = im.crop(im.getbbox())
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255.0
    f = min(w / im.width, h / im.height)
    size = (max(1, round(im.width * f)), max(1, round(im.height * f)))
    out = np.dstack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize(size, Image.BOX)) for c in range(4)])
    al = np.maximum(out[..., 3:], 1.0)
    out[..., :3] = np.clip(out[..., :3] * 255.0 / al * light, 0, 255)
    out[..., 3] = np.clip(out[..., 3] * 1.25, 0, 255)
    return Image.fromarray(out.round().astype(np.uint8))


def put(base, im, cx, cy, shadow=True):
    x, y = round(cx - im.width / 2), round(cy - im.height / 2)
    if shadow:
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        sh.putalpha(im.getchannel("A").point(lambda v: v * 2 // 5))
        base.alpha_composite(sh, (max(0, x + 2), max(0, min(y + 3, 32 - im.height))))
    base.alpha_composite(im, (max(0, x), max(0, y)))


def slab(top=(92, 98, 96), edge=True):
    """The floor slab, as under the present module icons, without a frame."""
    im = Image.new("RGBA", (32 * S, 32 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    q = lambda pts: [(x * S, y * S) for x, y in pts]
    d.polygon(q([(16, 9), (31, 17), (16, 25), (1, 17)]), fill=top + (255,))
    d.polygon(q([(1, 17), (16, 25), (16, 29), (1, 21)]), fill=(58, 63, 61, 255))
    d.polygon(q([(31, 17), (16, 25), (16, 29), (31, 21)]), fill=(42, 46, 45, 255))
    if edge:
        d.line(q([(1, 17), (16, 25), (31, 17)]), fill=AMB, width=S)
    return im.resize((32, 32), Image.LANCZOS)


def sign(draw):
    """An order's sign: drawn large, made small, on the tile."""
    im = Image.new("RGBA", (32 * S, 32 * S), (0, 0, 0, 0))
    draw(Pen(ImageDraw.Draw(im)))
    im = im.resize((32, 32), Image.LANCZOS)
    t = tile()
    put(t, im, 16, 16, False)
    return t


class Pen:
    def __init__(self, d):
        self.d = d

    def poly(self, pts, c=GREY):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=c)

    def line(self, pts, c=GREY, w=2.2):
        q = [(x * S, y * S) for x, y in pts]
        self.d.line(q, fill=c, width=int(w * S), joint="curve")
        for x, y in (q[0], q[-1]):
            r = w * S / 2
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=c)

    def ring(self, x, y, r, c=GREY, w=2.0, a=0, b=360):
        self.d.arc(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), a, b, fill=c, width=int(w * S))

    def dot(self, x, y, r, c=GREY):
        self.d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=c)

    def box(self, x, y, x2, y2, c=GREY):
        self.d.rectangle((x * S, y * S, x2 * S - 1, y2 * S - 1), fill=c)

    def arrow(self, x, y, x2, y2, c=AMB, w=2.4, head=4.6):
        a = math.atan2(y2 - y, x2 - x)
        bx, by = x2 - head * math.cos(a), y2 - head * math.sin(a)
        self.line([(x, y), (bx, by)], c, w)
        self.poly([(x2, y2), (bx - head * 0.75 * math.sin(a), by + head * 0.75 * math.cos(a)), (bx + head * 0.75 * math.sin(a), by - head * 0.75 * math.cos(a))], c)

    def plane(self, x, y, size=1.0, a=-90, c=GREY):
        r = math.radians(a)
        pts = [(9, 0), (3, 1.6), (-1, 8.4), (-4, 8.4), (-2.6, 1.8), (-6, 1.6), (-8.4, 4), (-9, 4), (-8, 0), (-9, -4), (-8.4, -4), (-6, -1.6), (-2.6, -1.8), (-4, -8.4), (-1, -8.4), (3, -1.6)]
        self.poly([(x + size * (px * math.cos(r) - py * math.sin(r)), y + size * (px * math.sin(r) + py * math.cos(r))) for px, py in pts], c)

    def man(self, x, y, c=GREY, k=1.0):
        self.dot(x, y - 5 * k, 2.1 * k, c)
        self.poly([(x - 3 * k, y - 2.4 * k), (x + 3 * k, y - 2.4 * k), (x + 2.2 * k, y + 2 * k), (x + 1.8 * k, y + 6 * k), (x - 1.8 * k, y + 6 * k), (x - 2.2 * k, y + 2 * k)], c)

    def cross(self, x, y, r, c=GREEN):
        self.box(x - r / 3, y - r, x + r / 3, y + r, c)
        self.box(x - r, y - r / 3, x + r, y + r / 3, c)

    def turn(self, x, y, r, c=AMB):
        self.ring(x, y, r, c, 2.2, 20, 160)
        self.ring(x, y, r, c, 2.2, 200, 340)
        for a in (160, 340):
            q = math.radians(a)
            px, py = x + (r - 1.1) * math.cos(q), y + (r - 1.1) * math.sin(q)
            t = q + math.pi / 2
            self.poly([(px + 4 * math.cos(t), py + 4 * math.sin(t)), (px + 3 * math.cos(q), py + 3 * math.sin(q)), (px - 3 * math.cos(q), py - 3 * math.sin(q))], c)


def orders():
    def aim(p, x, y, r, c=AMB):
        p.ring(x, y, r, c, 1.8)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p.line([(x + dx * (r - 1.6), y + dy * (r - 1.6)), (x + dx * (r + 2), y + dy * (r + 2))], c, 1.6)

    def move(p): p.plane(11, 20, 0.85, -45); p.arrow(17, 14, 27, 5)
    def stop(p): p.poly([(11, 5), (21, 5), (27, 11), (27, 21), (21, 27), (11, 27), (5, 21), (5, 11)], RED); p.box(10, 14.5, 22, 17.5)
    def home(p): p.box(4, 25, 28, 27.5); p.poly([(8, 25), (8, 20), (12, 16), (20, 16), (24, 20), (24, 25)]); p.box(13, 20, 19, 25, DARK); p.arrow(16, 3, 16, 15)
    def pad(p): p.ring(16, 16, 11.5, GREY, 2.2); p.box(11, 10, 13.6, 22, AMB); p.box(18.4, 10, 21, 22, AMB); p.box(12, 14.8, 20, 17.2, AMB)
    def strike(p): p.plane(11, 11, 0.8, 45); aim(p, 22, 22, 5, RED)
    def strafe(p):
        p.plane(9.5, 9.5, 0.75, 45)
        for i in range(4): p.line([(16 + i * 3.2, 16 + i * 3.2), (17.2 + i * 3.2, 17.2 + i * 3.2)], AMB, 2)
        for i in range(3): p.line([(20 + i * 3.2, 15 + i * 3.2), (21 + i * 3.2, 16 + i * 3.2)], AMB, 1.6)
    def patrol(p): p.turn(16, 16, 12); p.plane(16, 16.5, 0.7, -90)
    def guard(p): p.poly([(16, 3), (27, 7), (26, 17), (16, 29), (6, 17), (5, 7)]); p.poly([(16, 6), (24.4, 9), (23.6, 16.4), (16, 25.6), (8.4, 16.4), (7.6, 9)], DARK); p.plane(16, 14.5, 0.62, -90, AMB)
    def air(p): aim(p, 16, 16, 11.5, RED); p.plane(16, 16.5, 0.72, -90)
    def drop(p): p.d.pieslice((7 * S, 3 * S, 25 * S, 21 * S), 180, 360, fill=GREY); p.line([(8, 12), (16, 20)], GREY, 1); p.line([(24, 12), (16, 20)], GREY, 1); p.man(16, 23, AMB, 0.85)
    def extract(p): p.man(10, 20); p.man(18, 20); p.arrow(26, 26, 26, 6)
    def medevac(p): p.plane(11, 11.5, 0.85, -45); p.cross(22, 22, 6)
    def land(p): p.box(4, 26, 28, 28.4); p.plane(16, 8.5, 0.72, -90); p.arrow(16, 14, 16, 25.4)
    def load(p): p.poly([(17, 6), (28, 6), (28, 26), (17, 26)]); p.box(19.6, 9, 28, 23, DARK); p.man(6.5, 17, GREY, 0.95); p.arrow(11, 16, 25, 16)
    def cabin(p): p.ring(16, 16, 12, GREY, 2.2); p.man(11.5, 16, GREY, 0.8); p.box(16.5, 14, 24, 19, AMB); p.dot(18.4, 20, 1.6, AMB); p.dot(22.4, 20, 1.6, AMB); p.box(18, 11.6, 22, 14, AMB)
    def stow(p): p.poly([(3, 12), (16, 4), (29, 12), (29, 27), (3, 27)]); p.box(7, 14, 25, 27, DARK); p.plane(16, 21, 0.62, -90, AMB)
    def ready(p): p.box(4, 24, 28, 26.6, AMB); p.plane(16, 14, 0.95, -90)
    def alert(p):
        p.box(4, 25.4, 28, 28, GREY); p.plane(16, 12, 0.85, -90)
        for x in (12.6, 16, 19.4): p.line([(x, 20.6), (x, 23)], AMB, 1.8)
    def auto(p): p.turn(16, 16, 11.5); p.poly([(11, 21.5), (14.6, 10.5), (17.4, 10.5), (21, 21.5), (18.2, 21.5), (17.5, 19), (14.5, 19), (13.8, 21.5)]); p.poly([(15.1, 16.8), (16.9, 16.8), (16, 13.6)], DARK)
    def wrench(p, c=GREY):
        p.line([(9, 23), (19, 13)], c, 4); p.ring(21.6, 10.4, 5.6, c, 3.4, 0, 360); p.poly([(21.6, 10.4), (24, 2), (30, 8)], DARK)
    def repair(p): wrench(p); p.cross(24.4, 24, 4.4, AMB)
    def service(p): p.box(5, 8, 15, 27); p.box(7, 10.4, 13, 15, DARK); p.line([(15, 13), (19, 13), (19, 23), (22.6, 23), (22.6, 12), (19.6, 8.6)], AMB, 1.8); p.box(24.6, 14, 28.4, 26); p.poly([(24.6, 14), (26.5, 8.4), (28.4, 14)])
    def lens(p, n):
        p.ring(16, 16, 12.5, GREY, 2.4)
        for i in range(8):
            a = math.radians(i * 45 + 10); b = math.radians(i * 45 + 55)
            p.poly([(16 + 10.4 * math.cos(a), 16 + 10.4 * math.sin(a)), (16 + 10.4 * math.cos(b), 16 + 10.4 * math.sin(b)), (16 + n * math.cos(b + 0.5), 16 + n * math.sin(b + 0.5))], (126, 134, 130, 255) if i % 2 else (158, 166, 161, 255))
    def open_(p): lens(p, 7); p.arrow(16, 25, 16, 5)
    def shut(p): lens(p, 0.4); p.line([(8.5, 23.5), (23.5, 8.5)], RED, 3)
    def guns(p): p.box(8, 21, 24, 27); p.dot(16, 19, 6); p.line([(17, 17), (28, 7)], GREY, 2.6); p.line([(14.6, 15), (25, 4.6)], GREY, 2.6); p.box(11, 23, 21, 25, AMB)
    def site(p): p.poly([(16, 13), (29, 20), (16, 27), (3, 20)], (126, 134, 130, 255)); p.dot(16, 9, 5, AMB); p.poly([(11.6, 11), (20.4, 11), (16, 20)], AMB); p.dot(16, 9, 2, DARK)
    def times(p): p.ring(16, 16, 12, GREY, 2.6); p.line([(16, 16), (16, 8.4)], AMB, 2.4); p.line([(16, 16), (21.6, 19.4)], AMB, 2.4)
    def scramble(p):
        for x, y in ((8, 21), (16, 14), (24, 21)): p.plane(x, y, 0.58, -90)
        p.line([(5, 28), (27, 28)], AMB, 2)
        for x in (9, 16, 23): p.poly([(x - 2.4, 6.6), (x + 2.4, 6.6), (x, 3)], AMB)
    def rule(p):
        for i, y in enumerate((8, 16, 24)): p.dot(7, y, 2.4, AMB if i == 0 else GREY); p.box(12, y - 1.4, 28 - i * 4, y + 1.4, AMB if i == 0 else GREY)
    def wing(p): p.poly([(3, 13), (13, 7), (23, 13), (23, 26), (3, 26)]); p.box(6.4, 15.6, 19.6, 26, DARK); p.cross(24, 9, 5.4, AMB)
    def module(p): p.box(3, 6, 29, 27); p.box(6, 9, 26, 27, DARK); [p.box(6, 9 + i * 3.4, 26, 10.6 + i * 3.4, (126, 134, 130, 255)) for i in range(4)]; p.box(12.4, 18, 19.6, 25, AMB); p.ring(16, 17.6, 3.6, AMB, 1.8, 180, 360)
    def salvo(p):
        for x, y in ((8, 13), (16, 9), (24, 13)): p.poly([(x - 1.8, y + 6), (x - 1.8, y - 2), (x, y - 6), (x + 1.8, y - 2), (x + 1.8, y + 6)]); p.line([(x, y + 9), (x, y + 14)], AMB, 2)
    def nose(p): p.poly([(5, 21), (5, 11), (17, 11), (17, 21)]); p.poly([(18.4, 11), (22, 11.6), (28, 16), (22, 20.4), (18.4, 21)], AMB); p.poly([(5, 11), (3, 6), (9, 11)]); p.poly([(5, 21), (3, 26), (9, 21)])
    def beds(p): p.box(3, 14, 5.6, 27); p.box(3, 19, 29, 22.6); p.box(26.4, 19, 29, 27); p.dot(9, 16, 2.4); p.box(12, 15.6, 26, 19); p.cross(24, 8, 5, AMB)
    def lift(p): p.box(5, 4, 7.4, 28); p.box(24.6, 4, 27, 28); p.box(7.4, 20, 24.6, 23); p.arrow(12.4, 18, 12.4, 6); p.arrow(19.6, 6, 19.6, 18)
    def less(p): p.ring(16, 16, 12, GREY, 2.2); p.box(9.6, 14.6, 22.4, 17.4, AMB)
    def more(p): p.ring(16, 16, 12, GREY, 2.2); p.cross(16, 16, 6.6, AMB)
    for f in (move, stop, home, pad, strike, strafe, patrol, guard, air, drop, extract, medevac, land, load, cabin, stow, ready, alert, auto, repair, service, open_, shut, guns, site, times, scramble, rule, wing,
              module, salvo, nose, beds, lift, less, more):
        ICONS["air_o_" + f.__name__.strip("_")] = sign(f)


def craft():
    pics = {}
    for id, name, sheet, group, row in (("wyvern", "wyvern", "hover", "idle_0", 0), ("gryphon", "gryphon", "hover", "idle_0", 0), ("basilisk", "basilisk", "hover", "idle_0", 0), ("seraph", "seraph", "hover", "idle_0", 0),
                                        ("strix", "furies", "strix_w", "move_0", 0), ("harpy", "furies", "harpy_g", "idle_0", 0), ("halo", "furies", "halo_h", "hover_0", 1)):
        pics[id] = frame(name, sheet, group, row)
    for id, unit in (("wyvern", "a_ua01_wyvern"), ("gryphon", "a_ua02_gryphon"), ("basilisk", "a_ua03_basilisk"), ("seraph", "a_ua04_seraph"), ("strix", "a_ua05a_strix"), ("harpy", "a_ua05b_harpy"), ("halo", "a_ua05c_halo")):
        t = tile()
        put(t, small(pics[id], 28, 26, 1.25), 16, 16)
        ICONS[unit] = t
        if id in ("strix", "harpy", "halo"):
            ICONS["a_ua05_" + id] = t
            j = t.copy()   # the jammer kind: a blue bar, as other special kinds have a bar in their corner
            ImageDraw.Draw(j).rectangle((3, 3, 9, 4), fill=BLUE)
            ICONS[unit + "_j"] = j
        else:
            s = slab()
            put(s, small(pics[id], 27, 21, 1.25), 16, 12)
            ICONS["us_air_" + id] = s
    s = slab()
    for id, x, y in (("strix", 9, 12), ("halo", 23, 12), ("harpy", 16, 18)):
        put(s, small(pics[id], 14, 13, 1.35), x, y)
    ICONS["us_air_furies"] = s
    h = slab((196, 204, 202))
    im = Image.new("RGBA", (32 * S, 32 * S), (0, 0, 0, 0))
    p = Pen(ImageDraw.Draw(im))
    p.poly([(4, 15), (4, 12.4), (17, 5.6), (20, 7.2), (20, 9.6), (7, 16.6)], (232, 238, 236, 255))      # a bed
    p.poly([(4, 15), (7, 16.6), (7, 21), (4, 19.4)], (150, 160, 158, 255)); p.poly([(7, 16.6), (20, 9.6), (20, 14), (7, 21)], (112, 160, 176, 255))
    p.cross(22.6, 13.4, 6.4, (38, 122, 74, 255)); p.cross(22.6, 13.4, 5, GREEN)
    h.alpha_composite(im.resize((32, 32), Image.LANCZOS))
    ICONS["us_air_hospital"] = h
    r = slab()
    im = Image.new("RGBA", (32 * S, 32 * S), (0, 0, 0, 0))
    p = Pen(ImageDraw.Draw(im))
    for y in (5, 10.6, 16.2):                                                                          # missiles on a rack
        p.poly([(5, y + 6.4), (5, y + 3.6), (21, y - 0.6), (27.4, y - 0.4), (21, y + 2.4)], (214, 220, 216, 255)); p.poly([(21, y - 0.6), (27.4, y - 0.4), (21, y + 2.4)], RED)
        p.line([(4, y + 7.4), (27, y + 1.4)], (150, 108, 48, 255), 1.2)
    for x, y in ((7, 8), (22, 3.4)): p.line([(x, y), (x, y + 16.6)], AMB, 1.6)
    r.alpha_composite(im.resize((32, 32), Image.LANCZOS))
    ICONS["us_air_stores"] = r


def laid():
    read = lambda n: Image.open(os.path.join(AIR, *n.split("/"))).convert("RGBA")
    for id, kind, shut in (("a_g13_air_portal", "big", False), ("a_g13_air_ramp", "big", True), ("a_g13_air_cradle", "cradle", False)):
        parts = json.load(open(os.path.join(AIR, "portal", kind + ".json"), encoding="utf8"))["parts"]
        im = Image.new("RGBA", (1200, 800), (0, 0, 0, 0))
        for part in ["collar_back"] + (["blade_%d" % i for i in range(8)] if shut else []) + ["collar_front"]:
            q = parts["%s_%s" % (kind, part)]
            pic = read(q["file"])
            im.alpha_composite(pic.crop((0, 0, q["w"], q["h"])), (600 - round(q["pivot"][0]), 400 - round(q["pivot"][1])))
            if part == "collar_back" and not shut:   # the dark tube between the two halves of its rim
                ImageDraw.Draw(im).ellipse((600 - q["w"] * 0.42, 400 - q["w"] * 0.21, 600 + q["w"] * 0.42, 400 + q["w"] * 0.21), fill=(10, 12, 12, 255))
        t = tile()
        pic = small(im, 28 if kind == "big" else 22, 24, 1.5)
        put(t, pic, 16, 16)
        if id != "a_g13_air_portal":
            ImageDraw.Draw(t).rectangle((3, 3, 9, 4), fill=AMB if id == "a_g13_air_ramp" else GREEN)
        ICONS[id] = t
    t = tile()
    put(t, small(read("pad/deck.png"), 30, 26, 1.3), 16, 16)
    ICONS["a_g13_air_pad"] = t

    def tube(p):
        p.ring(16, 8, 9, GREY, 2.4); p.d.ellipse((9.4 * S, 5 * S, 22.6 * S, 11 * S), fill=DARK)
        p.box(7, 8, 9.6, 28); p.box(22.4, 8, 25, 28); [p.box(9.6, y, 22.4, y + 1.2, (110, 118, 114, 255)) for y in (15, 21, 27)]
        p.arrow(16, 27, 16, 11)
    ICONS["air_tube"] = sign(tube)


def sheet(path):
    ids = sorted(ICONS, key=lambda k: (0 if k.startswith("us_") else 1 if k.startswith("a_") else 2, k))
    W, cw, ch = 11, 140, 150
    s = Image.new("RGB", (W * cw, math.ceil(len(ids) / W) * ch + 30), (38, 44, 46))
    d = ImageDraw.Draw(s)
    f = ImageFont.load_default(12)
    d.text((8, 8), "G13 air wing icons, 32 x 32 shown at 3x and at the size of the game (1x, 20 px, 10 px).  ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING", fill=(230, 230, 220), font=f)
    for i, k in enumerate(ids):
        x, y = i % W * cw + 6, i // W * ch + 32
        im = ICONS[k]
        big = im.resize((96, 96), Image.NEAREST)
        s.paste(big, (x, y), big)
        for size, yy in ((32, 0), (20, 40), (10, 66)):
            q = im.resize((size, size), Image.BOX) if size < 32 else im
            s.paste(q, (x + 100, y + yy), q)
        d.text((x, y + 100), k, fill=(210, 214, 208), font=f)
    s.save(path)
    print("sheet", s.size, len(ids))


if __name__ == "__main__":
    craft(); laid(); orders()
    os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
    for k, im in ICONS.items():
        im.save(os.path.join(OUT, "icons", k + ".png"), optimize=True)
    man = {"buildings": {}, "group": "g13_air_icons", "icons": {k: "icons/%s.png" % k for k in sorted(ICONS)}, "infantry": {}, "tile": [64, 32], "vehicles": {}}
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf8", newline="\n") as f:
        json.dump(man, f, indent=1)
    print(len(ICONS), "icons")
    for a in sys.argv[1:]:
        if a.startswith("--sheet="):
            sheet(a[8:])
