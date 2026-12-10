"""G13 slice 5: looping previews of the UA-05 Furies animated sheets (owner 2026-12-08: "looping previews + sheet").

    python tools/art/g13_furies_preview.py [docs/g13/anim/furies]

Reads furies_manifest.json and the @2x full sheets beside it (one per loadout variant) and writes preview/<name>.gif.
Each preview is a small scene on grass seen on two facings (rows 2 and 7) side by side: the drones are placed in the
world (metres ahead, metres aside; the sheet frames carry their height), so launches climb out of the portal, strikes
and bomblet runs move over the ground, and each weapon effect plays where it lands. The drones are tiny at true scale,
so the close-up previews are enlarged 2x again (nearest neighbour, labelled); the swarm preview is at game size.
Team patches are tinted through the mask sheets. Ground, cells and GIF writing are the Gryphon's
(tools/art/g13_gryphon_preview.py). Deterministic.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import g13_gryphon_preview as GP  # noqa: E402

K = GP.K
LABEL = GP.LABEL
TEAM = (64, 112, 196)
HPX = 9.8                 # 1x px per metre of height
ROWS = (2, 7)             # facings shown: 90 deg (three-quarter, toward) and 315 deg (side on)
PORTAL = (34, 34, 32, 255)


def load(d):
    man = json.load(open(os.path.join(d, "furies_manifest.json"), encoding="utf-8"))
    cache = {}

    def sheet(name):
        if name not in cache:
            im = Image.open(os.path.join(d, name)).convert("RGBA")
            mname = None
            for s in man["sheets"].values():
                if s["hd"]["file"] == name:
                    mname = s["hd"]["mask"]
            if mname:
                m = Image.open(os.path.join(d, mname)).convert("RGBA").getchannel("A")
                grey = im.convert("L")
                tinted = Image.merge("RGBA", [grey.point(lambda v: v * TEAM[0] // 160), grey.point(lambda v: v * TEAM[1] // 160),
                                              grey.point(lambda v: v * TEAM[2] // 160), im.getchannel("A")])
                im = Image.composite(tinted, im, m)
            cache[name] = im
        return cache[name]
    return man, sheet


def scr(row, x, y, z=0.0):
    """1x screen offset of world point (x metres ahead on the facing, y metres to the side, z up)."""
    fx, fy = GP.fwd_px(row * 2, x)
    sx, sy = GP.fwd_px(row * 2 + 4, y)
    return fx + sx, fy + sy - z * HPX


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "docs/g13/anim/furies"
    man, sheet = load(d)
    pd = os.path.join(d, "preview")
    os.makedirs(pd, exist_ok=True)
    made = []

    def frames(seq, reverse=False):
        s = man["sequences"][seq]
        fr = man["sheets"][s["sheet"]]["frames"]
        i0 = fr.index(s["first"])
        out = fr[i0:i0 + s["n"]]
        return list(reversed(out)) if reverse else out

    def fps(seq):
        return man["sequences"][seq]["fps"]

    def D(v, f, x=0.0, y=0.0):
        return {"t": "d", "v": v, "f": f, "x": x, "y": y}

    def FX(k, i, x=0.0, y=0.0, z=0.0, tr=0, a=1.0):
        return {"t": "fx", "k": k, "i": i, "x": x, "y": y, "z": z, "tr": tr, "a": a}

    def scene(shots, title, w=120, h=100, c=None, zoom=2, rows=ROWS):
        """shots: list of item lists, one per frame. Each facing's camera is fitted to everything the scene ever shows
        on that facing (ground points, drones at their height, air effects), so nothing leaves the panel; w, h are the
        smallest panel, in 1x px (c is unused, kept for the call sites)."""
        boxes = {}
        for row in rows:
            xs, ys = [], []
            for items in shots:
                for it in items:
                    z = it.get("z", 0.0)
                    if it["t"] == "d":
                        z = man["sheets"][it["v"]]["alt_m"][it["f"]]
                    for zz in (0.0, z):
                        sx, sy = scr(row, it["x"], it["y"], zz)
                        xs.append(sx)
                        ys.append(sy)
            boxes[row] = (min(xs), min(ys), max(xs), max(ys))
        pad = 46
        w = max(w, max(b[2] - b[0] for b in boxes.values()) + 2 * pad)
        h = max(h, max(b[3] - b[1] for b in boxes.values()) + 2 * pad)
        w, h = int(w), int(h)
        out = []
        for i, items in enumerate(shots):
            pw, ph = w * K, h * K + 16
            canvas = Image.new("RGBA", (pw * len(rows), ph), GP.GROUND)
            for pi, row in enumerate(rows):
                b = boxes[row]
                o = (int((w / 2 - (b[0] + b[2]) / 2) * K), int(16 + (h / 2 - (b[1] + b[3]) / 2 + 10) * K))
                panel = GP.ground(pw, ph, o)
                dr = ImageDraw.Draw(panel)

                def at(x, y, z=0.0):
                    sx, sy = scr(row, x, y, z)
                    return o[0] + sx * K, o[1] + sy * K
                for it in items:   # portals (stand-ins for the reload feed / tube mouth)
                    if it["t"] == "portal":
                        px, py = at(it["x"], it["y"])
                        dr.ellipse((px - 12 * K, py - 6 * K, px + 12 * K, py + 6 * K), fill=PORTAL, outline=(70, 70, 64, 255))
                for it in items:   # shadows, then ground effects
                    if it["t"] == "d":
                        info = man["sheets"][it["v"]]
                        px, py = at(it["x"], it["y"])
                        panel.alpha_composite(GP.cell(sheet, info, it["f"], row, True), (int(px - info["pivot"][0] * K), int(py - info["pivot"][1] * K)))
                for it in items:
                    if it["t"] == "fx" and it["z"] <= 0.0:
                        im, fp = GP.fx_cell(sheet, man, it["k"], it["i"], it["tr"])
                        if it["a"] < 1.0:
                            im = im.copy()
                            im.putalpha(im.getchannel("A").point(lambda v, a=it["a"]: int(v * a)))
                        px, py = at(it["x"], it["y"])
                        panel.alpha_composite(im, (int(px - fp[0]), int(py - fp[1])))
                top = [it for it in items if it["t"] == "d" or (it["t"] == "fx" and it["z"] > 0.0)]
                top.sort(key=lambda it: at(it["x"], it["y"])[1])
                for it in top:
                    px, py = at(it["x"], it["y"])
                    if it["t"] == "d":
                        info = man["sheets"][it["v"]]
                        panel.alpha_composite(GP.cell(sheet, info, it["f"], row), (int(px - info["pivot"][0] * K), int(py - info["pivot"][1] * K)))
                    else:
                        im, fp = GP.fx_cell(sheet, man, it["k"], it["i"])
                        panel.alpha_composite(im, (int(px - fp[0]), int(py - it["z"] * HPX * K - fp[1])))
                ImageDraw.Draw(panel).text((6, 3), "%s  facing %d" % (title, row), fill=LABEL)
                canvas.alpha_composite(panel, (pi * pw, 0))
            if zoom > 1:
                canvas = canvas.resize((canvas.width * zoom, canvas.height * zoom), Image.NEAREST)
                ImageDraw.Draw(canvas).text((6, canvas.height - 14), "shown %dx (true scale is 1/%d of this)" % (K * zoom, K * zoom), fill=LABEL)
            out.append(canvas)
        return out

    def write(name, fr, f, hold=0):
        GP.save(fr, f, os.path.join(pd, name + ".gif"), hold)
        made.append(name)

    def wash(i, x, y, alt, tr=0):
        a = max(0.0, 1.0 - alt / 5.0)
        return [FX("wash", i % 8, x, y, 0.0, tr, a)] if a > 0.0 else []

    def alt(v, f):
        return man["sheets"][v]["alt_m"][f]

    portal = {"t": "portal", "x": 0.0, "y": 0.0}

    # ------------------------------------------------ Strix
    v = "strix_b"
    sh = []
    for k, f in enumerate(frames("strix_b_launch")):
        x = max(0.0, k - 5) * 1.6
        sh.append([portal, D(v, f, x)])
    for k, f in enumerate(frames("strix_b_move") * 2):
        sh.append([portal, D(v, f, 8.0 + k * 1.6)])
    write("strix_launch_from_portal", scene(sh, "strix launch", 200, 150, (60, 120), zoom=1), fps("strix_b_launch"), 6)
    mv = frames("strix_b_move")
    sh = [[D(v, f)] for f in mv * 3] + [[D(v, "bank_l")]] * 8 + [[D(v, f)] for f in mv] + [[D(v, "bank_r")]] * 8 + \
         [[D(v, "dive")]] * 8 + [[D(v, "climb")]] * 8
    write("strix_cruise_banks_dive_climb", scene(sh, "strix flight"), 10)
    # warhead strike: runs in, terminal dive, the warhead fires on the target
    v = "strix_w"
    sh, x = [], -14.0
    for f in frames("strix_w_move") * 2:
        sh.append([D(v, f, x)])
        x += 1.6
    for f in frames("strix_w_terminal"):
        sh.append([D(v, f, x)])
        x += 1.2
    for i in range(12):
        sh.append([FX("warhead", i, x + 0.5)])
    write("strix_warhead_strike", scene(sh, "strix warhead", 220, 150, (120, 110), zoom=1), 10, 8)
    # bomblet run: a stick of 6 grenades along the track
    v = "strix_b"
    sh, x, rel = [], -16.0, []
    seqf = frames("strix_b_move") + frames("strix_b_bomblets") + frames("strix_b_move") * 4
    for k, f in enumerate(seqf):
        if 4 <= k < 10:
            rel.append((k, x))
        items = [D(v, f, x)]
        for (k0, x0) in rel:
            j = k - (k0 + 8)          # lands 8 frames after release, under the drone's path (it keeps its speed)
            if 0 <= j < 8:
                items.append(FX("grenade", j, x0 + 8 * 1.6))
        sh.append(items)
        x += 1.6
    write("strix_bomblet_run", scene(sh, "strix bomblets", 260, 150, (150, 110), zoom=1), 10, 4)
    v = "strix_j"
    sh = [[D(v, f), FX("jam", k % 8, 0, 0, alt(v, f))] for k, f in enumerate(frames("strix_j_jam") * 4)]
    write("strix_jammer", scene(sh, "strix jammer", 180, 120, (90, 85)), 10)
    sh = []
    hf = frames("strix_b_home")
    for k, f in enumerate(hf):
        sh.append([portal, D(v, f, [-3.2, -1.8, -0.8, -0.3, 0.0, 0.0, 0.0][k])])
    write("strix_home_parachute_into_feed", scene(sh, "strix home", 170, 150, (90, 125)), fps("strix_b_home"), 10)
    sh = [[D("strix_b", f)] for f in frames("strix_b_crash")]
    write("strix_crash", scene(sh, "strix crash", 170, 130, (85, 95)), 8, 10)

    # ------------------------------------------------ Harpy
    v = "harpy_g"
    sh = [[portal, D(v, f)] for f in frames("harpy_g_launch")] + [[portal, D(v, f)] + wash(k, 0, 0, alt(v, f)) for k, f in enumerate(frames("harpy_g_idle") * 2)]
    write("harpy_launch_from_portal", scene(sh, "harpy launch", 130, 120, (65, 95)), 8, 4)
    sh, x = [], 0.0
    for k, f in enumerate(frames("harpy_g_idle")):
        sh.append([D(v, f, x)] + wash(k, x, 0, alt(v, f)))
    for k, f in enumerate(frames("harpy_g_move") * 3):
        x += 0.5
        sh.append([D(v, f, x)] + wash(k, x, 0, alt(v, f)))
    for k, f in enumerate(frames("harpy_g_slide_l") * 4 + frames("harpy_g_slide_r") * 4):
        sh.append([D(v, f, x, (0.4 * (k + 1)) if k < 8 else 3.2 - 0.4 * (k - 7))] + wash(k, x, 0, 3.0))
    write("harpy_hover_fly_slide", scene(sh, "harpy hover / fly / slide", 170, 120, (60, 90)), 8)
    sh = []
    df = frames("harpy_g_drop") + frames("harpy_g_idle") * 2
    for k, f in enumerate(df):
        items = [D(v, f)] + wash(k, 0, 0, alt(v, f))
        for r0, yy in ((1, -0.05), (3, 0.05)):
            j = k - (r0 + 6)            # a 3 m fall takes about 6 frames
            if 0 <= j < 8:
                items.append(FX("grenade", j, 0.0, yy))
        sh.append(items)
    write("harpy_grenade_drop", scene(sh, "harpy grenades", 130, 120, (65, 90)), 8, 2)
    v = "harpy_d"
    sh, x = [], -5.0
    for k, f in enumerate(frames("harpy_d_idle")[:4]):
        sh.append([D(v, f, x)] + wash(k, x, 0, 3.0))
    for f in frames("harpy_d_dive"):
        x += 1.1
        sh.append([D(v, f, x)])
    for i in range(10):
        sh.append([FX("dive", i, x + 0.6)])
    write("harpy_kamikaze_dive", scene(sh, "harpy dive", 150, 130, (80, 95)), 8, 6)
    v = "harpy_j"
    sh = [[D(v, f), FX("jam", k % 8, 0, 0, alt(v, f))] + wash(k, 0, 0, 3.0) for k, f in enumerate(frames("harpy_j_jam") * 4)]
    write("harpy_jammer", scene(sh, "harpy jammer", 180, 120, (90, 85)), 8)
    v = "harpy_g"
    sh = [[portal, D(v, f, [-1.2, -0.6, -0.2, 0.0, 0.0, 0.0][k])] + wash(k, 0, 0, alt(v, f)) for k, f in enumerate(frames("harpy_g_home"))]
    write("harpy_home_into_feed", scene(sh, "harpy home", 130, 110, (65, 85)), 8, 10)
    sh = [[D(v, f)] for f in frames("harpy_g_crash")]
    write("harpy_crash", scene(sh, "harpy crash", 140, 120, (70, 90)), 8, 10)
    # the bunker-defence swarm: six Harpies fired one a second from the portal, each going out to its station
    sh = []
    lf, idle = frames("harpy_g_launch"), frames("harpy_g_idle")
    stations = [(6.0, -4.0), (7.0, 1.0), (3.0, 5.5), (-2.0, 6.0), (-4.0, -2.0), (1.0, -6.5)]
    for k in range(6 * 8 + 30):
        items = [portal]
        for n, (sx, sy) in enumerate(stations):
            j = k - n * 8
            if j < 0:
                continue
            if j < 8:
                items.append(D(v, lf[j]))
            else:
                u = min(1.0, (j - 8) / 16.0)
                u = u * u * (3 - 2 * u)
                items.append(D(v, idle[j % 6], sx * u, sy * u))
                items += wash(j, sx * u, sy * u, 3.0)
        sh.append(items)
    write("harpy_swarm_salvo_of_6", scene(sh, "harpy salvo of 6 (game size)", 230, 170, (115, 95), zoom=1), 8, 8)

    # ------------------------------------------------ Halo
    v = "halo_h"
    sh = [[portal, D(v, f)] for f in frames("halo_h_launch")] + [[portal, D(v, f)] + wash(k, 0, 0, 2.4) for k, f in enumerate(frames("halo_h_hover") * 3)]
    write("halo_launch_tail_sitter", scene(sh, "halo launch", 130, 120, (65, 95)), 10, 4)
    hv, tf, mv = frames("halo_h_hover"), frames("halo_h_to_flat"), frames("halo_h_move")
    sh = [[D(v, f)] + wash(k, 0, 0, 2.4) for k, f in enumerate(hv * 2)]
    sh += [[D(v, f)] for f in tf + mv * 3] + [[D(v, f)] for f in list(reversed(tf))] + [[D(v, f)] + wash(k, 0, 0, 2.4) for k, f in enumerate(hv * 2)]
    write("halo_hover_to_dart_and_back", scene(sh, "halo hover <-> dart"), 10)
    sh = [[D(v, f)] for f in mv * 2] + [[D(v, "bank_l")]] * 6 + [[D(v, "hard_l")]] * 6 + [[D(v, f)] for f in mv] + \
         [[D(v, "hard_r")]] * 6 + [[D(v, "dive")]] * 6 + [[D(v, "climb")]] * 6
    write("halo_dart_banks_turns", scene(sh, "halo flight"), 10)
    sh, x = [], -15.0
    sf = frames("halo_h_strike")
    for k in range(9):
        sh.append([D(v, sf[k % 2], x)])
        x += 1.7
    for i in range(10):
        sh.append([FX("prox", i, x, 0.0, 3.0)])
    write("halo_hunt_and_proximity_burst", scene(sh, "halo hunter", 230, 140, (140, 110), zoom=1), 10, 6)
    v = "halo_j"
    sh = [[D(v, f), FX("jam", k % 8, 0, 0, 3.0)] + wash(k, 0, 0, 2.4) for k, f in enumerate(frames("halo_j_jam") * 4)]
    write("halo_jammer", scene(sh, "halo jammer", 180, 120, (90, 85)), 10)
    v = "halo_h"
    sh = [[portal, D(v, f, [-2.0, -0.8, 0.0, 0.0, 0.0, 0.0][k])] + (wash(k, 0, 0, alt(v, f) - 0.6) if k >= 2 else []) for k, f in enumerate(frames("halo_h_home"))]
    write("halo_home_into_feed", scene(sh, "halo home", 140, 120, (70, 95)), 8, 10)
    sh = [[D(v, f)] for f in frames("halo_h_crash")]
    write("halo_crash", scene(sh, "halo crash", 170, 130, (85, 95)), 8, 10)

    # ------------------------------------------------ all variants: a full turn, and the damage stages
    vs = list(man["variants"].keys())
    turn = []
    for k in range(32):
        row = (k // 4) % 8
        tiles = []
        for vv in vs:
            dr_ = man["variants"][vv]["drone"]
            seqn = vv + ("_move" if dr_ != "harpy" else "_idle")
            fl = frames(seqn)
            info = man["sheets"][vv]
            tw, th = 70 * K, 64 * K
            o = (tw // 2, 48 * K)
            g = GP.ground(tw, th, o)
            f = fl[k % len(fl)]
            org = (int(o[0] - info["pivot"][0] * K), int(o[1] - info["pivot"][1] * K))
            g.alpha_composite(GP.cell(sheet, info, f, row, True), org)
            g.alpha_composite(GP.cell(sheet, info, f, row), org)
            ImageDraw.Draw(g).text((3, 2), vv, fill=LABEL)
            tiles.append(g)
        cnv = Image.new("RGBA", (tiles[0].width * 4, tiles[0].height * 2 + 14), (40, 40, 40, 255))
        for t, g in enumerate(tiles):
            cnv.alpha_composite(g, ((t % 4) * g.width, 14 + (t // 4) * g.height))
        ImageDraw.Draw(cnv).text((4, 1), "all 8 loadouts: 8 facings  facing %d  (shown 4x)" % row, fill=LABEL)
        turn.append(cnv.resize((cnv.width * 2, cnv.height * 2), Image.NEAREST))
    write("turn_8_facings_all_loadouts", turn, 8)
    sh = []
    for seqs in (("strix_b_dmg1", "harpy_g_dmg1", "halo_h_dmg1"), ("strix_b_dmg2", "harpy_g_dmg2", "halo_h_dmg2")):
        for k in range(8):
            sh.append([D(s.split("_dmg")[0], frames(s)[k % 2], 0.0, (i - 1) * 4.5) for i, s in enumerate(seqs)])
    write("damage_stages_all_three", scene(sh, "damage 1 then 2", 200, 140, (100, 100)), 6)

    # ------------------------------------------------ effects on their own
    for kind in ("warhead", "grenade", "dive", "prox", "jam"):
        f = man["fx"][kind]
        fr = []
        for i in range(f["n"] * (3 if kind == "jam" else 1)):
            im, fp = GP.fx_cell(sheet, man, kind, i % f["n"])
            g = Image.new("RGBA", im.size, (150, 178, 204, 255)) if kind in ("prox", "jam") else GP.ground(im.width, im.height, fp)
            g.alpha_composite(im)
            ImageDraw.Draw(g).text((4, 2), kind, fill=LABEL)
            fr.append(g.resize((g.width * 2, g.height * 2), Image.NEAREST))
        write("fx_" + kind, fr, f["fps"], 0 if kind == "jam" else 6)
    fr = []
    for i in range(16):
        tiles = []
        for t in range(4):
            im, fp = GP.fx_cell(sheet, man, "wash", i % 8, t)
            g = GP.ground(im.width, im.height, fp)
            g.alpha_composite(im)
            ImageDraw.Draw(g).text((4, 2), man["fx"]["wash"]["rows"][t], fill=LABEL)
            tiles.append(g)
        cnv = Image.new("RGBA", (tiles[0].width * 2, tiles[0].height * 2))
        for t, g in enumerate(tiles):
            cnv.alpha_composite(g, ((t % 2) * g.width, (t // 2) * g.height))
        fr.append(cnv.resize((cnv.width * 2, cnv.height * 2), Image.NEAREST))
    write("fx_ground_wash_by_terrain", fr, 10)
    print("G13_FURIES_PREVIEW gifs=%d dir=%s" % (len(made), pd))


if __name__ == "__main__":
    main()
