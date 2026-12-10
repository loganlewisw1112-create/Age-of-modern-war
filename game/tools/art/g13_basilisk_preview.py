"""G13 slice 5: looping previews of the UA-03 Basilisk animated sheets (owner 2026-12-08: "looping previews + sheet").

    python tools/art/g13_basilisk_preview.py [docs/g13/anim/basilisk]

Reads basilisk_manifest.json and the @2x sheets beside it and writes preview/<name>.gif: each sequence at its game
speed on two facings (rows 3 and 10) over grass, with the ground shadow, the ground wash ring only while it hovers
low on its lift turbines, and its weapon effects where the shots meet their air target (ahead of it, at its own
height). The team patches are shown in a sample team colour through the mask sheet. Panels, ground and GIF writing
are the Gryphon's (tools/art/g13_gryphon_preview.py). Deterministic.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import g13_gryphon_preview as GP  # noqa: E402

K = GP.K
LABEL = GP.LABEL
MARGIN = GP.MARGIN
TEAM = (64, 112, 196)     # sample team colour (blue) for the previews


def load(d):
    man = json.load(open(os.path.join(d, "basilisk_manifest.json"), encoding="utf-8"))
    cache = {}

    def sheet(name):
        if name not in cache:
            im = Image.open(os.path.join(d, name)).convert("RGBA")
            mname = None
            for s in man["sheets"].values():
                if s["hd"]["file"] == name:
                    mname = s["hd"]["mask"]
            if mname:   # tint the grey team pixels through the mask, as the game does
                m = Image.open(os.path.join(d, mname)).convert("RGBA").getchannel("A")
                grey = im.convert("L")
                tinted = Image.merge("RGBA", [
                    grey.point(lambda v: v * TEAM[0] // 160),
                    grey.point(lambda v: v * TEAM[1] // 160),
                    grey.point(lambda v: v * TEAM[2] // 160),
                    im.getchannel("A")])
                im = Image.composite(tinted, im, m)
            cache[name] = im
        return cache[name]
    return man, sheet


HPX = 9.8                 # 1x px per metre of height


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "docs/g13/anim/basilisk"
    man, sheet = load(d)
    pd = os.path.join(d, "preview")
    os.makedirs(pd, exist_ok=True)
    made = []
    # the ground ring shows only while it hovers low on its lift turbines
    GP.NO_WASH.clear()
    for sn, info in man["sheets"].items():
        for fr in info["frames"]:
            if sn in ("cruise", "gun", "damage", "shot") or fr.startswith(("exit_", "pitch_", "extend_", "away_")):
                GP.NO_WASH.add((sn, fr))

    def seq(name, reverse=False, loops=1, title=None, margin=MARGIN, extra=None):
        sn, frs, fps, loop = GP.frames_of(man, name)
        frs = list(reversed(frs)) if reverse else frs
        plays = [(sn, f) for f in frs] * loops
        return GP.render(man, sheet, plays, title or name, extra, True, margin), fps

    def write(name, frames, fps, hold=0):
        GP.save(frames, fps, os.path.join(pd, name + ".gif"), hold)
        made.append(name)

    def air_hit(m, alt, start, kind, n, loop=False):
        """Effect at an air target m metres ahead of the craft at height alt."""
        def ex(i, row, piv):
            j = i - start
            if j < 0 or (not loop and j >= n):
                return []
            im, fp = GP.fx_cell(sheet, man, kind, j % n)
            dx, dy = GP.fwd_px(row, m)
            return [(im, (piv[0] + dx * K - fp[0], piv[1] + (dy - alt * HPX) * K - fp[1]))]
        return ex

    f, fps = seq("idle", loops=3); write("idle", f, fps)
    a, fps = seq("slide_l", loops=4); b, _ = seq("slide_r", loops=4); write("slide", a + b, fps)
    a, fps = seq("pivot_l", loops=4); b, _ = seq("pivot_r", loops=4); write("pivot_on_the_spot", a + b, fps)
    a, fps = seq("move", loops=3); b, _ = seq("bank_l"); c, _ = seq("bank_r"); write("cruise_and_banks", a + b * 6 + a + c * 6, fps)
    a, fps = seq("to_cruise"); b, _ = seq("to_cruise", reverse=True, title="to_hover"); write("hover_to_cruise_and_back", a + a[-1:] * 6 + b + b[-1:] * 6, fps)
    a, _ = seq("dash", loops=5); b, _ = seq("break_l"); c, _ = seq("dive"); e, _ = seq("climb"); g, _ = seq("break_r")
    write("dash_break_dive_climb", a + b * 8 + a + c * 8 + e * 8 + g * 8, 8)
    f, fps = seq("launch"); write("launch_from_ramp_tube", f, fps, 10)
    f, fps = seq("home"); write("home_into_ramp_tube", f, fps, 10)
    sn, frs, fps, _ = GP.frames_of(man, "shot")
    plays = [(sn, x) for x in frs] + [(sn, frs[-1])] * 14
    write("missile_shot_and_air_burst", GP.render(man, sheet, plays, "missile shot + air burst", air_hit(40.0, 3.8, 8, "aam", 12), True, 230), fps)
    sn, frs, fps, _ = GP.frames_of(man, "gun")
    plays = [(sn, frs[k % 3]) for k in range(15)] + [(sn, frs[3])] * 3
    write("gun_burst_and_hits", GP.render(man, sheet, plays, "gun + hits", air_hit(24.0, 3.9, 1, "guns", 4, True), True, 160), fps)
    a, fps = seq("dmg1", loops=4); b, _ = seq("dmg2", loops=4); c, _ = seq("dmg3", loops=4); write("damage_stages", a + b + c, fps)
    f, fps = seq("crash", margin=90); write("crash", f, fps, 12)
    # a full turn: idle hover while the facing steps through all 16 rows
    sn, frs, fps, _ = GP.frames_of(man, "idle")
    info = man["sheets"][sn]
    turn = []
    for k in range(32):
        fr = frs[k % len(frs)]
        row = (k // 2) % 16
        pw, ph = (info["fw"] + 2 * MARGIN) * K, (info["fh"] + 2 * MARGIN) * K + 16
        piv = (MARGIN * K + info["pivot"][0] * K, 16 + MARGIN * K + info["pivot"][1] * K)
        p = GP.ground(pw, ph, piv)
        org = (piv[0] - info["pivot"][0] * K, piv[1] - info["pivot"][1] * K)
        p.alpha_composite(GP.cell(sheet, info, fr, row, True), org)
        p.alpha_composite(GP.cell(sheet, info, fr, row), org)
        ImageDraw.Draw(p).text((6, 3), "turn: 16 facings  facing %d" % row, fill=LABEL)
        turn.append(p)
    write("turn_16_facings", turn, 8)
    # effects on their own (the air effects over sky blue: they happen in the air)
    for kind, n, fps, loops, hold in (("aam", 12, 14, 1, 6), ("guns", 4, 12, 4, 0)):
        fr = []
        for i in range(n * loops):
            im, fp = GP.fx_cell(sheet, man, kind, i % n)
            g = Image.new("RGBA", im.size, (150, 178, 204, 255))
            g.alpha_composite(im)
            fr.append(g)
        write("fx_" + kind, fr, fps, hold)
    fr = []
    for i in range(16):
        tiles = []
        for t in range(4):
            im, fp = GP.fx_cell(sheet, man, "wash", i % 8, t)
            g = GP.ground(im.width, im.height, fp)
            g.alpha_composite(im)
            ImageDraw.Draw(g).text((6, 3), man["fx"]["wash"]["rows"][t], fill=LABEL)
            tiles.append(g)
        c = Image.new("RGBA", (tiles[0].width * 2, tiles[0].height * 2))
        for t, g in enumerate(tiles):
            c.alpha_composite(g, ((t % 2) * g.width, (t // 2) * g.height))
        fr.append(c)
    write("fx_ground_wash_by_terrain", fr, 10)
    print("G13_BASILISK_PREVIEW gifs=%d dir=%s" % (len(made), pd))


if __name__ == "__main__":
    main()
