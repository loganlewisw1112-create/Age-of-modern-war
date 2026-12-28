"""Blight handoff previews: set GIFs, turn, showcase, kill GIFs and the contact sheet.
Victims are the game's own sprites, composited in the previews only (the sheets stay victim-free):
  rifleman  assets/generated/units/rifleman.png        (current repo)
  mbt       assets/generated/units/mbt.png + wrecks/mbt_wreck.png (current repo)
  apc       assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)
  bunker    assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)
Victim spec per set: {"kind", "at": (x, y) metres in the unit frame, "seq": per-frame entries, "layer": "front"|"behind",
"blood": bool}. A seq entry is None (not drawn), a frame name, or (name, dx, dy, dz) with offsets in metres
(dz = height). Legacy rifleman specs ("hit", "down") still work."""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

CUR = "/tmp/aomw/game/assets/generated"
OLD = "/tmp/bk/refassets"
GROUND = (92, 104, 70)
HEAD_TWIST = 0.36


def row_yaw(r):
    return r * math.pi / 4 + (HEAD_TWIST if r in (1, 5) else 0.0)


def font(sz):
    f = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"
    return ImageFont.truetype(f, sz) if os.path.exists(f) else ImageFont.load_default()


def screen(x, y, z=0.0, scale=2):
    """Game projection (pix.proj): metres -> px."""
    return 8 * (x - y) * scale, (4 * (x + y) - 9.8 * z) * scale


class Sheet8:
    """An 8-facing game sprite sheet (rows = facings, columns = named frames), plus an optional wreck sheet."""

    def __init__(self, file, fw, fh, pivot, frames, wreck=None, src="", shadow=None):
        self.img = Image.open(file).convert("RGBA")
        self.fw, self.fh, self.piv, self.frames = fw, fh, pivot, frames
        self.wreck = Image.open(wreck).convert("RGBA") if wreck else None
        self.src = src
        # air units: the game draws a separate ground shadow under the craft (file, pivot)
        self.shadow = (Image.open(shadow[0]).convert("RGBA"), shadow[1]) if shadow else None

    def shadow_img(self, scale=2):
        im, pv = self.shadow
        return im.resize((im.width * scale, im.height * scale), Image.NEAREST), (pv[0] * scale, pv[1] * scale)

    def get(self, name, row, scale=2):
        if name == "wreck":
            im = self.wreck.crop((0, row * self.fh, self.fw, (row + 1) * self.fh))
        else:
            c = self.frames.index(name)
            im = self.img.crop((c * self.fw, row * self.fh, (c + 1) * self.fw, (row + 1) * self.fh))
        return im.resize((self.fw * scale, self.fh * scale), Image.NEAREST), (self.piv[0] * scale, self.piv[1] * scale)


class Building:
    """A game building sprite (no facings): 'built', ('sink', px) sinking into the ground, 'rubble'."""

    def __init__(self, file, pivot, rubble, rpivot, src=""):
        self.img = Image.open(file).convert("RGBA")
        self.piv = pivot
        self.rub = Image.open(rubble).convert("RGBA")
        self.rpiv = rpivot
        self.src = src

    def get(self, name, row, scale=2):
        if name == "rubble":
            im, pv = self.rub, self.rpiv
        else:
            im, pv = self.img, self.piv
            if name.startswith("sink"):
                k = int(name[4:])
                c = Image.new("RGBA", im.size)
                c.paste(im.crop((0, 0, im.width, im.height - k)), (0, k))
                cut = min(im.height, pv[1] + 6)
                c = c.crop((0, 0, im.width, cut))
                im = c
        return im.resize((im.width * scale, im.height * scale), Image.NEAREST), (pv[0] * scale, pv[1] * scale)


_CACHE = {}


def asset(kind):
    if kind in _CACHE:
        return _CACHE[kind]
    m = json.load(open(f"{CUR}/manifest.json"))
    if kind == "rifleman":
        d = m["infantry"]["rifleman"]
        a = Sheet8(f"{CUR}/units/rifleman.png", d["fw"], d["fh"], d["pivot"], d["frames"], src="assets/generated/units/rifleman.png")
    elif kind == "mbt":
        d = m["vehicles"]["mbt"]
        a = Sheet8(f"{CUR}/units/mbt.png", d["fw"], d["fh"], d["pivot"], d["frames"], f"{CUR}/wrecks/mbt_wreck.png",
                   src="assets/generated/units/mbt.png + wrecks/mbt_wreck.png")
    elif kind == "apc":
        d = m["vehicles"]["a_apc"]
        a = Sheet8(f"{OLD}/units/a_apc.png", d["fw"], d["fh"], d["pivot"], d["frames"], f"{OLD}/wrecks/a_apc_wreck.png",
                   src="assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)")
    elif kind == "uav":
        d = m["vehicles"]["a_uav"]
        a = Sheet8(f"{OLD}/units/a_uav.png", d["fw"], d["fh"], d["pivot"], d["frames"],
                   src="assets/generated/units/a_uav.png (game source, g71 branch)",
                   shadow=(f"{OLD}/units/a_uav_shadow.png", d["shadow"]["pivot"]))
    elif kind == "bunker":
        a = Building(f"{OLD}/buildings/b_bunker_built.png", m["buildings"]["b_bunker"]["pivot"], f"{OLD}/wrecks/rubble_2.png",
                     m["rubble"]["2"]["pivot"], src="assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)")
    _CACHE[kind] = a
    return a


def lethal(spec):
    """True when the target is killed (a die_* frame, a wreck, rubble) or taken (eaten, cocooned: it vanishes after being on
    screen); False for hits that only wound, pin, suppress or damage. Decides `<set>_kill.gif` vs `<set>_hit.gif`."""
    names = []
    for e in spec.get("seq", []):
        names.append(None if e is None else (e if isinstance(e, str) else e[0]))
    if not names:
        return bool(spec.get("hit") is not None or spec.get("down"))
    if any(n and (n.startswith("die") or n in ("wreck", "rubble")) for n in names):
        return True
    return names[-1] is None and any(n is not None for n in names)


def entry(spec, i):
    """Victim frame entry for frame i -> (name, dx, dy, dz) or None."""
    if "seq" in spec:
        e = spec["seq"][min(i, len(spec["seq"]) - 1)]
    else:
        if spec.get("down"):
            e = "die_2"
        else:
            h = spec["hit"]
            e = ("fire" if i % 2 == 0 else "idle") if i < h else ("die_0", "die_1", "die_2", "die_2")[min(i - h, 3)]
    if e is None:
        return None
    if isinstance(e, str):
        return (e, 0.0, 0.0, 0.0, None)
    e = tuple(e)
    if len(e) == 5:
        return e
    return e + (0.0,) * (4 - len(e)) + (None,)


def hit_frame(spec):
    if "hit" in spec:
        return spec["hit"]
    for i, e in enumerate(spec.get("seq", [])):
        nm = e if isinstance(e, str) else (e[0] if e else None)
        if nm and (nm.startswith("die") or nm in ("knock", "kdown", "unc", "damaged", "wreck", "rubble", "wounded") or nm.startswith("sink")):
            return i
    return 10 ** 6


def layers(unit, st, i, r, S, man, root, show_victim=True, blood=False):
    """Layers of one @2x frame: list of (depth, image, (x, y) relative to the unit pivot), plus pool ellipses."""
    sh = next(s for s in man["sheets"] if s["set"] == st)
    cw, ch = sh["cell"]
    px, py = sh["pivot"]
    im = Image.open(f"{root}/{sh['hd']}")
    cell = im.crop((i * cw * 2, r * ch * 2, (i + 1) * cw * 2, (r + 1) * ch * 2))
    out = [(0.0, cell, (-px * 2, -py * 2))]
    if sh.get("fog_hd"):   # the see-through fog layer goes over everything (the body hides inside it)
        fg = Image.open(f"{root}/{sh['fog_hd']}").crop((i * cw * 2, r * ch * 2, (i + 1) * cw * 2, (r + 1) * ch * 2))
        out.append((1000.0, fg, (-px * 2, -py * 2)))
    pools = []
    vic = S.get("victim", {}).get(st) if show_victim else None
    if vic:
        e = entry(vic, i)
        a = row_yaw(r)
        vx, vy = vic["at"]
        kind = vic.get("kind", "rifleman")
        if e:
            name, ddx, ddy, ddz, lay = e
            x, y = vx + ddx, vy + ddy
            wx, wy = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
            sx, sy = screen(wx, wy, ddz)
            vrow = (r + 4) % 8
            A = asset(kind)
            sp, (pvx, pvy) = A.get(name, vrow)
            depth = -10.0 if (lay or vic.get("layer")) == "behind" else wx + wy + 0.15
            out.append((depth, sp, (int(sx - pvx), int(sy - pvy))))
            if getattr(A, "shadow", None) and ddz > 0.05:   # an aircraft's shadow lies on the ground under it
                shd, (spx, spy) = A.shadow_img()
                gx, gy = screen(wx, wy, 0.0)
                out.append((-20.0, shd, (int(gx - spx), int(gy - spy))))
        h = hit_frame(vic)
        if blood and vic.get("blood", kind == "rifleman") and i >= h:
            k = min(i - h + 1, 4) if not vic.get("down") else 4
            wx, wy = vx * math.cos(a) - vy * math.sin(a), vx * math.sin(a) + vy * math.cos(a)
            sx, sy = screen(wx, wy)
            pools.append((sx - 7 * k, sy - 3 * k, sx + 7 * k, sy + 3 * k))
    return out, pools


def compose(items, pad=24):
    """items: list of (layers, pools). Returns images on one shared canvas (union of every item's extent)."""
    x0 = y0 = 10 ** 9
    x1 = y1 = -10 ** 9
    for ls, pools in items:
        for _, im, (x, y) in ls:
            x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x + im.width), max(y1, y + im.height)
    W, H = x1 - x0 + pad * 2, y1 - y0 + pad * 2
    out = []
    for ls, pools in items:
        bg = Image.new("RGBA", (W, H), GROUND + (255,))
        if pools:
            pl = Image.new("RGBA", bg.size)
            d = ImageDraw.Draw(pl)
            for (a, b, c, e) in pools:
                d.ellipse((a - x0 + pad, b - y0 + pad, c - x0 + pad, e - y0 + pad), fill=(96, 8, 10, 235))
            bg.alpha_composite(pl)
        for _, im, (x, y) in sorted(ls, key=lambda t: t[0]):
            bg.alpha_composite(im, (x - x0 + pad, y - y0 + pad))
        out.append(bg)
    return out


def gif(path, frames, durs):
    frames = [f.convert("RGB") for f in frames]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durs, loop=0, disposal=2, optimize=False)


def label(im, text, top=24, sz=13):
    fr = Image.new("RGBA", (im.width, im.height + top), GROUND + (255,))
    fr.alpha_composite(im, (0, top))
    ImageDraw.Draw(fr).text((8, 4), text, font=font(sz), fill=(235, 235, 225))
    return fr


def side(*ims):
    W = sum(i.width for i in ims)
    H = max(i.height for i in ims)
    fr = Image.new("RGBA", (W, H), GROUND + (255,))
    x = 0
    for i in ims:
        fr.alpha_composite(i, (x, 0))
        x += i.width
    return fr


def previews(unit, S, root):
    pv = f"{root}/preview"
    os.makedirs(pv, exist_ok=True)
    man = json.load(open(f"{root}/{unit}_manifest.json"))
    sol, (_, sfy) = asset("rifleman").get("idle", 1)
    for s in man["sheets"]:
        st, nf, fps = s["set"], len(s["frames"]), s["fps"]
        A = compose([layers(unit, st, i, 1, S, man, root) for i in range(nf)])
        B = compose([layers(unit, st, i, 5, S, man, root) for i in range(nf)])
        out = []
        for i in range(nf):
            a = label(A[i], f"{st} {i} facing 1")
            b = label(B[i], f"{st} {i} facing 5")
            fr = side(a, b, Image.new("RGBA", (90, a.height), GROUND + (255,)))
            fr.alpha_composite(sol, (fr.width - 60, fr.height - 40 - sfy))
            out.append(fr)
        gif(f"{pv}/{st}.gif", out, [int(1000 / fps)] * nf)
    idle = man["sheets"][0]
    T = compose([layers(unit, idle["set"], 0, r, S, man, root, show_victim=False) for r in range(8)])
    gif(f"{pv}/turn_8_facings.gif", [label(t, f"facing {r}") for r, t in enumerate(T)], [350] * 8)
    order = sorted(man["sheets"], key=lambda s: ["idle", "move", "attack", "defense", "signature", "death"].index(s["kind"]))
    seq = []
    for s in order:
        reps = 2 if s["loop"] else 1
        for _ in range(reps):
            for i in range(len(s["frames"])):
                seq.append((s["set"], i, int(1000 / s["fps"])))
        seq.append((s["set"], len(s["frames"]) - 1, 350))
    P = compose([layers(unit, st, i, 1, S, man, root) for st, i, _ in seq])
    gif(f"{pv}/showcase.gif", [label(p, f"{S['name']}  /  {st}") for p, (st, _, _) in zip(P, seq)], [t for _, _, t in seq])
    for st, vic in S.get("victim", {}).items():
        sh = next(x for x in man["sheets"] if x["set"] == st)
        nf = len(sh["frames"])
        R7 = compose([layers(unit, st, i, 7, S, man, root, blood=True) for i in range(nf)], pad=18)
        R3 = compose([layers(unit, st, i, 3, S, man, root, blood=True) for i in range(nf)], pad=18)
        what = asset(vic.get("kind", "rifleman")).src.split(" + ")[0].replace("assets/generated/", "")
        out = []
        for i in range(nf):
            fr = side(R7[i].resize((R7[i].width * 2, R7[i].height * 2), Image.NEAREST),
                      R3[i].resize((R3[i].width * 2, R3[i].height * 2), Image.NEAREST))
            out.append(label(fr, f"{S['name']}  /  {st}  /  frame {i}  /  target: the game's own {what}", top=30, sz=16))
        durs = [int(1000 / sh["fps"])] * nf
        durs[-1] = 900
        kill = lethal(vic)
        name = f"{st}_kill.gif" if kill else f"{st}_hit.gif"
        stale = f"{pv}/{st}_hit.gif" if kill else f"{pv}/{st}_kill.gif"
        if os.path.exists(stale):
            os.remove(stale)
        gif(f"{pv}/{name}", out, durs)
        man["previews"] = [p for p in man["previews"] if p["file"] not in (f"preview/{st}_kill.gif", f"preview/{st}_hit.gif")]
        man["previews"].append({"file": f"preview/{name}", "sets": [st], "rows": [7, 3], "zoom": 4,
                                "victim": asset(vic.get("kind", "rifleman")).src, "lethal": kill})
    json.dump(man, open(f"{root}/{unit}_manifest.json", "w"), indent=2)
    contact(unit, S, man, root)


def contact(unit, S, man, root):
    """One @2x frame of every set at facings 1 and 3, beside the game's own rifleman and MBT at the same scale."""
    cells = []
    for s in man["sheets"]:
        nf = len(s["frames"])
        i = min(nf - 1, nf // 2)
        for r in (1, 3):
            cw, ch = s["cell"]
            box = (i * cw * 2, r * ch * 2, (i + 1) * cw * 2, (r + 1) * ch * 2)
            im = Image.open(f"{root}/{s['hd']}").convert("RGBA").crop(box)
            if s.get("fog_hd"):   # the see-through fog layer is part of how the unit looks in game: draw it on top
                im.alpha_composite(Image.open(f"{root}/{s['fog_hd']}").convert("RGBA").crop(box))
            cells.append((f"{s['set']} f{r}", im, s["pivot"][1] * 2))
    mbt, mp = asset("mbt").get("idle", 1)
    sol, sp = asset("rifleman").get("idle", 1)
    f = font(14)
    pad = 16
    items = [("game rifleman", sol, sp[1]), ("game MBT", mbt, mp[1])] + cells   # (label, image, ground y in the image)
    above = max(gy for _, _, gy in items)
    below = max(im.height - gy for _, im, gy in items)
    top = 30
    H = top + above + below + 34
    tmp = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    W = pad + sum(max(im.width, int(tmp.textlength(lab, font=f))) + pad for lab, im, _ in items)
    title = (f"{S['name']}: every set at facings 1 and 3, @2x, beside the game's own Human A rifleman and MBT at the same scale, "
             f"all standing on one ground line")
    W = max(W, int(tmp.textlength(title, font=f)) + 2 * pad)
    out = Image.new("RGBA", (W, H), GROUND + (255,))
    dr = ImageDraw.Draw(out)
    x = pad
    for lab, im, gy in items:
        out.alpha_composite(im, (x, top + above - gy))
        dr.text((x, H - 24), lab, font=f, fill=(235, 235, 225))
        x += max(im.width, int(dr.textlength(lab, font=f))) + pad
    dr.text((pad, 6), title, font=f, fill=(235, 235, 225))
    out.save(f"{root}/{unit}_contact.png")
