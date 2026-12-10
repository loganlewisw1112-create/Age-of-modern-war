"""G13 slice 5: looping previews of the UA-04 Seraph animated sheets (owner 2026-12-08: "looping previews + sheet").

    python tools/art/g13_seraph_preview.py [docs/g13/anim/seraph]

Reads seraph_manifest.json and the @2x sheets beside it and writes preview/<name>.gif: each sequence at its game
speed on two facings (front three-quarter row 3, which shows the working left side, and rear row 10) over grass, with
the craft's ground shadow and the ground wash ring when it is low (fading out by 10 m). Reversed plays (recovery,
take-off, cruise-to-hover) are their own previews. Panels, ground and GIF writing are the Gryphon's
(tools/art/g13_gryphon_preview.py). Deterministic.
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import g13_gryphon_preview as GP  # noqa: E402

K = GP.K
LABEL = GP.LABEL
MARGIN = GP.MARGIN
GP.NO_WASH.clear()
GP.NO_WASH.update({("cradle", "cradle")} | {("load", "load_%d" % i) for i in range(6)} | {("land", "open_2")})


def load(d):
    import json
    man = json.load(open(os.path.join(d, "seraph_manifest.json"), encoding="utf-8"))
    cache = {}

    def sheet(name):
        if name not in cache:
            cache[name] = Image.open(os.path.join(d, name)).convert("RGBA")
        return cache[name]
    return man, sheet


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "docs/g13/anim/seraph"
    man, sheet = load(d)
    pd = os.path.join(d, "preview")
    os.makedirs(pd, exist_ok=True)
    made = []

    def seq(name, reverse=False, loops=1, title=None, margin=MARGIN):
        sn, frs, fps, loop = GP.frames_of(man, name)
        frs = list(reversed(frs)) if reverse else frs
        plays = [(sn, f) for f in frs] * loops
        return GP.render(man, sheet, plays, title or name, None, True, margin), fps

    def write(name, frames, fps, hold=0):
        GP.save(frames, fps, os.path.join(pd, name + ".gif"), hold)
        made.append(name)

    f, fps = seq("idle", loops=3); write("idle", f, fps)
    a, fps = seq("slide_l", loops=4); b, _ = seq("slide_r", loops=4); write("slide", a + b, fps)
    a, fps = seq("pivot_l", loops=4); b, _ = seq("pivot_r", loops=4); write("pivot_on_the_spot", a + b, fps)
    a, fps = seq("move", loops=3); b, _ = seq("bank_l"); c, _ = seq("bank_r"); write("cruise_and_banks", a + b * 6 + a + c * 6, fps)
    a, fps = seq("to_cruise"); b, _ = seq("to_cruise", reverse=True, title="to_hover"); write("hover_to_cruise_and_back", a + a[-1:] * 6 + b + b[-1:] * 6, fps)
    f, fps = seq("spiral", loops=6); write("corkscrew_descent", f, fps)
    f, fps = seq("launch"); write("launch_from_cradle", f, fps, 10)
    f, fps = seq("launch", reverse=True, title="recovery"); write("recovery_onto_cradle", f, fps, 10)
    f, fps = seq("land", margin=110); write("glide_flare_land_doors_open", f, fps, 8)
    f, fps = seq("load", loops=3, margin=110); write("litter_teams_loading", f, fps)
    f, fps = seq("land", reverse=True, title="take-off", margin=110); write("take_off", f, fps, 6)
    f, fps = seq("hoist", margin=90); write("hoist_rescue", f, fps, 6)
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
    # ground wash on its own, by terrain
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
    print("G13_SERAPH_PREVIEW gifs=%d dir=%s" % (len(made), pd))


if __name__ == "__main__":
    main()
