"""G13 slice 5: looping previews of the UA-02 Gryphon animated sheets (owner 2026-12-08: "looping previews + sheet").

    python tools/art/g13_gryphon_preview.py [docs/g13/anim/gryphon]

Reads gryphon_manifest.json and the @2x sheets beside it and writes preview/<name>.gif: each sequence at its game
speed on two facings (front three-quarter row 3, rear row 10) over grass, with the craft's ground shadow, the ground
wash ring when it is low (fading out by 10 m) and, for the weapons, the impact effect where the shots land.
Reversed plays (recovery, take-off, cruise-to-hover, dash back) are shown as their own previews. Deterministic.
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw

K = 2                      # previews use the hi-def sheets
Image.MAX_IMAGE_PIXELS = None   # our own @2x sheets reach about 91 million pixels
GROUND = (92, 104, 70, 255)
GRID = (84, 95, 63, 255)
LABEL = (236, 236, 228, 255)
ROWS_SHOWN = (3, 10)
MARGIN = 70                # 1x px around the cell in each panel


def load(d):
    man = json.load(open(os.path.join(d, "gryphon_manifest.json"), encoding="utf-8"))
    cache = {}

    def sheet(name):
        if name not in cache:
            cache[name] = Image.open(os.path.join(d, name)).convert("RGBA")
        return cache[name]
    return man, sheet


def fwd_px(row, metres):
    """Screen offset (1x px) of a ground point `metres` ahead of the craft on facing row."""
    a = row * math.pi / 8.0
    return (math.cos(a) * 8.0 - math.sin(a) * 8.0) * metres, (math.cos(a) * 4.0 + math.sin(a) * 4.0) * metres


def ground(w, h, piv):
    im = Image.new("RGBA", (w, h), GROUND)
    dr = ImageDraw.Draw(im)
    tw, th = 64 * K, 32 * K
    px, py = piv
    for i in range(-30, 31):   # iso tile grid through the pivot
        x0 = px + i * tw / 2
        dr.line([(x0 - h * 2, py - h), (x0 + h * 2, py + h)], fill=GRID, width=1)
        dr.line([(x0 + h * 2, py - h), (x0 - h * 2, py + h)], fill=GRID, width=1)
    return im


def cell(sheet, info, frame, row, shadow=False):
    c = info["frames"].index(frame)
    fw, fh = info["fw"] * K, info["fh"] * K
    src = sheet(info["shadow_hd"] if shadow else info["hd"]["file"])
    return src.crop((c * fw, row * fh, (c + 1) * fw, (row + 1) * fh))


def fx_cell(sheet, man, kind, i, row=0):
    f = man["fx"][kind]
    fw, fh = f["fw"] * K, f["fh"] * K
    return sheet(f["hd"]).crop((i * fw, row * fh, (i + 1) * fw, (row + 1) * fh)), (f["pivot"][0] * K, f["pivot"][1] * K)


def frames_of(man, seq):
    s = man["sequences"][seq]
    info = man["sheets"][s["sheet"]]
    i0 = info["frames"].index(s["first"])
    return s["sheet"], info["frames"][i0:i0 + s["n"]], s["fps"], s["loop"]


def render(man, sheet, plays, title, extra=None, wash=True, margin=MARGIN):
    """plays: list of (sheet name, frame name). extra(i, row) -> list of (image, (x, y) top-left in panel px) drawn
    above the ground. One panel per facing in ROWS_SHOWN, side by side."""
    infos = man["sheets"]
    fw = max(infos[s]["fw"] for s, _ in plays)
    fh = max(infos[s]["fh"] for s, _ in plays)
    pw, ph = (fw + 2 * margin) * K, (fh + 2 * margin) * K + 16
    out = []
    for i, (sn, fr) in enumerate(plays):
        info = infos[sn]
        canvas = Image.new("RGBA", (pw * len(ROWS_SHOWN), ph), GROUND)
        for pi, row in enumerate(ROWS_SHOWN):
            piv = (margin * K + info["pivot"][0] * K, 16 + margin * K + info["pivot"][1] * K)
            panel = ground(pw, ph, piv)
            alt = info["alt_m"][fr]
            if wash and alt < 10.0 and alt > -0.1 and (sn, fr) not in NO_WASH:
                w, wp = fx_cell(sheet, man, "wash", i % 8, 0)
                a = max(0.0, 1.0 - max(alt, 0.0) / 10.0)
                w = w.copy()
                w.putalpha(w.getchannel("A").point(lambda v: int(v * a)))
                panel.alpha_composite(w, (int(piv[0] - wp[0]), int(piv[1] - wp[1])))
            org = (piv[0] - info["pivot"][0] * K, piv[1] - info["pivot"][1] * K)
            panel.alpha_composite(cell(sheet, info, fr, row, True), org)
            if extra:
                for im, (x, y) in extra(i, row, piv):
                    panel.alpha_composite(im, (int(x), int(y)))
            panel.alpha_composite(cell(sheet, info, fr, row), org)
            ImageDraw.Draw(panel).text((6, 3), "%s  facing %d" % (title, row), fill=LABEL)
            canvas.alpha_composite(panel, (pi * pw, 0))
        out.append(canvas)
    return out


NO_WASH = {("tube", "deck")}   # pods idle on the deck: no air, no wash


def save(frames, fps, path, hold_last=0):
    if hold_last:
        frames = frames + [frames[-1]] * hold_last
    pal = [f.convert("RGB").quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in frames]
    pal[0].save(path, save_all=True, append_images=pal[1:], duration=int(1000 / fps), loop=0, optimize=False, disposal=1)


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "docs/g13/anim/gryphon"
    man, sheet = load(d)
    pd = os.path.join(d, "preview")
    os.makedirs(pd, exist_ok=True)
    made = []

    def seq(name, reverse=False, loops=1, hold=0, extra=None, title=None, wash=True):
        sn, frs, fps, loop = frames_of(man, name)
        frs = list(reversed(frs)) if reverse else frs
        plays = [(sn, f) for f in frs] * loops
        return render(man, sheet, plays, title or name, extra, wash), fps

    def write(name, frames, fps, hold=0):
        save(frames, fps, os.path.join(pd, name + ".gif"), hold)
        made.append(name)

    f, fps = seq("idle", loops=3); write("idle", f, fps)
    a, fps = seq("slide_l", loops=4); b, _ = seq("slide_r", loops=4); write("slide", a + b, fps)
    a, fps = seq("move", loops=3); b, _ = seq("bank_l"); c, _ = seq("bank_r"); write("cruise_and_banks", a + b * 6 + a + c * 6, fps)
    a, fps = seq("to_cruise"); b, _ = seq("to_cruise", reverse=True, title="to_hover"); write("hover_to_cruise_and_back", a + a[-1:] * 6 + b + b[-1:] * 6, fps)
    a, fps = seq("dash"); b, _ = seq("dash", reverse=True, title="dash back"); write("dash_sweep_and_back", a + a[-1:] * 8 + b + b[-1:] * 6, fps)
    f, fps = seq("launch"); write("launch_from_tube", f, fps, 10)
    f, fps = seq("launch", reverse=True, title="recovery"); write("recovery_into_tube", f, fps, 10)

    def impact_at(m, start, kind="impact", n=10, loop=False):
        def ex(i, row, piv):
            j = i - start
            if j < 0 or (not loop and j >= n):
                return []
            im, fp = fx_cell(sheet, man, kind, j % n)
            dx, dy = fwd_px(row, m)
            return [(im, (piv[0] + dx * K - fp[0], piv[1] + dy * K - fp[1]))]
        return ex

    sn, frs, fps, _ = frames_of(man, "salvo")
    plays = [(sn, f) for f in frs] + [(sn, frs[-1])] * 10
    write("missile_salvo_and_impact", render(man, sheet, plays, "salvo + impact", impact_at(30.0, 8), margin=190), fps)
    sn, frs, fps, _ = frames_of(man, "gun")
    plays = [(sn, frs[k % 3]) for k in range(15)] + [(sn, frs[3])] * 3
    write("minigun_burst_and_hits", render(man, sheet, plays, "minigun + hits", impact_at(22.0, 1, "hits", 4, True), margin=150), fps)
    f, fps = seq("chaff"); write("flares_and_chaff", f, fps, 6)
    a, fps = seq("land"); write("descend_and_ramp_down", a, fps, 6)
    f, fps = seq("unload", loops=3); write("troops_unload_landed", f, fps)
    f, fps = seq("drop", loops=3); write("troops_jump_low_hover", f, fps)
    a, fps = seq("land", reverse=True, title="take-off"); write("take_off", a, fps, 6)
    a, fps = seq("dmg1", loops=4); b, _ = seq("dmg2", loops=4); c, _ = seq("dmg3", loops=4); write("damage_stages", a + b + c, fps)
    f, fps = seq("crash"); write("crash", f, fps, 12)
    # a full turn: idle hover while the facing steps through all 16 rows
    sn, frs, fps, _ = frames_of(man, "idle")
    info = man["sheets"][sn]
    turn = []
    for k in range(32):
        fr = frs[k % len(frs)]
        row = (k // 2) % 16
        pw, ph = (info["fw"] + 2 * MARGIN) * K, (info["fh"] + 2 * MARGIN) * K + 16
        piv = (MARGIN * K + info["pivot"][0] * K, 16 + MARGIN * K + info["pivot"][1] * K)
        p = ground(pw, ph, piv)
        org = (piv[0] - info["pivot"][0] * K, piv[1] - info["pivot"][1] * K)
        p.alpha_composite(cell(sheet, info, fr, row, True), org)
        p.alpha_composite(cell(sheet, info, fr, row), org)
        ImageDraw.Draw(p).text((6, 3), "turn: 16 facings  facing %d" % row, fill=LABEL)
        turn.append(p)
    write("turn_16_facings", turn, 8)
    # effects on their own
    for kind, n, fps in (("impact", 10, 14), ("hits", 4, 12)):
        fr = []
        for i in range(n * (1 if kind == "impact" else 4)):
            im, fp = fx_cell(sheet, man, kind, i % n)
            g = ground(im.width, im.height, fp)
            g.alpha_composite(im)
            fr.append(g)
        write("fx_" + kind, fr, fps, 6 if kind == "impact" else 0)
    fr = []
    for i in range(16):
        tiles = []
        for t in range(4):
            im, fp = fx_cell(sheet, man, "wash", i % 8, t)
            g = ground(im.width, im.height, fp)
            g.alpha_composite(im)
            ImageDraw.Draw(g).text((6, 3), man["fx"]["wash"]["rows"][t], fill=LABEL)
            tiles.append(g)
        c = Image.new("RGBA", (tiles[0].width * 2, tiles[0].height * 2))
        for t, g in enumerate(tiles):
            c.alpha_composite(g, ((t % 2) * g.width, (t // 2) * g.height))
        fr.append(c)
    write("fx_ground_wash_by_terrain", fr, 10)
    print("G13_GRYPHON_PREVIEW gifs=%d dir=%s" % (len(made), pd))


if __name__ == "__main__":
    main()
