#!/usr/bin/env python3
"""G14 Machine units: ORCH-owned check. Builders run it; nobody but ORCH edits it.

    python3 /home/claude/mach14/verify_unit.py <id> [--game <path to game/>]

Checks the unit's manifest against /home/claude/mach14/shotlists.json and CONTRACTS.md:
files exist, sheet/@2x/mask dimensions, no empty cells, pivots inside cells, every shot-list set present with its
min frames and kind, every required kind covered, icon 32x32, contact sheet, GIFs animated and looping, a GIF per
set plus turn_8_facings and showcase. Prints PASS/FAIL lines and a summary. Exit 0 only when every check passes.
"""
import json
import os
import sys

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
SHOT = "/tmp/bk/handoff/run/shotlists.json"
GAME = "/tmp/bk/handoff/game"
KINDS = ["idle", "move", "attack", "defense", "signature", "death"]


def main():
    args = sys.argv[1:]
    if not args:
        print("usage: verify_unit.py <id> [--game <dir>]")
        sys.exit(2)
    uid = args[0]
    game = args[args.index("--game") + 1] if "--game" in args else GAME
    shot = json.load(open(SHOT))
    if uid not in shot:
        print(f"FAIL unknown unit {uid}")
        sys.exit(1)
    want = shot[uid]["sets"]
    d = os.path.join(game, "docs/blight", uid)
    fails, n = [], 0

    def check(ok, what):
        nonlocal n
        n += 1
        if not ok:
            fails.append(what)
            print("FAIL", what)

    mpath = os.path.join(d, f"{uid}_manifest.json")
    check(os.path.isfile(mpath), f"manifest exists {mpath}")
    if not os.path.isfile(mpath):
        return finish(uid, n, fails)
    m = json.load(open(mpath))
    check(m.get("unit") == uid, "manifest unit id")
    check(int(m.get("facings", 0)) == 8, "facings == 8")
    check(int(m.get("px_per_m", 0)) == 10, "px_per_m == 10")
    sheets = {s.get("set"): s for s in m.get("sheets", [])}
    kinds_seen = set()
    for st, (minf, kind) in want.items():
        s = sheets.get(st)
        check(s is not None, f"set {st} present")
        if s is None:
            continue
        frames = s.get("frames", [])
        check(len(frames) >= minf, f"set {st} frames {len(frames)} >= {minf}")
        check(s.get("kind") == kind, f"set {st} kind {s.get('kind')} == {kind}")
        kinds_seen.add(s.get("kind"))
        cw, ch = s.get("cell", [0, 0])
        px, py = s.get("pivot", [-1, -1])
        check(0 <= px < cw and 0 <= py < ch, f"set {st} pivot inside cell")
        check(float(s.get("fps", 0)) > 0, f"set {st} fps > 0")
        nf = len(frames)
        p1 = os.path.join(d, s.get("file", ""))
        p2 = os.path.join(d, s.get("hd", ""))
        pm = os.path.join(d, s.get("mask", ""))
        for p, tag in [(p1, "1x"), (p2, "@2x"), (pm, "mask")]:
            check(os.path.isfile(p), f"set {st} {tag} file {os.path.basename(p)}")
        if not (os.path.isfile(p1) and os.path.isfile(p2) and os.path.isfile(pm)):
            continue
        im1, im2, imm = Image.open(p1), Image.open(p2), Image.open(pm)
        check(im1.size == (cw * nf, ch * 8), f"set {st} 1x size {im1.size} == {(cw * nf, ch * 8)}")
        check(im2.size == (cw * nf * 2, ch * 16), f"set {st} @2x size {im2.size} == {(cw * nf * 2, ch * 16)}")
        check(imm.size == im1.size, f"set {st} mask size == 1x")
        a = im1.convert("RGBA").getchannel("A")
        empty = []
        for r in range(8):
            for c in range(nf):
                box = (c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)
                if a.crop(box).getbbox() is None:
                    empty.append((r, c))
        check(not empty, f"set {st} no empty cells (empty: {empty[:6]})")
        # cells must differ: an animated set whose frames are all identical is a silent no-op
        if nf > 1:
            row = im1.convert("RGBA").crop((0, ch, cw * nf, 2 * ch))
            cells = [row.crop((c * cw, 0, (c + 1) * cw, ch)).tobytes() for c in range(nf)]
            check(len(set(cells)) > 1, f"set {st} frames are not all identical (facing 1)")
    for k in KINDS:
        check(k in kinds_seen, f"kind {k} covered")
    ic = os.path.join(d, m.get("icon", ""))
    check(os.path.isfile(ic) and Image.open(ic).size == (32, 32), "icon 32x32")
    ct = os.path.join(d, m.get("contact", ""))
    check(os.path.isfile(ct), "contact sheet exists")
    gifs = {p.get("file") for p in m.get("previews", [])}
    need = [f"preview/{st}.gif" for st in want] + ["preview/turn_8_facings.gif", "preview/showcase.gif"]
    for g in need:
        gp = os.path.join(d, g)
        check(g in gifs and os.path.isfile(gp), f"gif {g} listed and exists")
        if os.path.isfile(gp):
            im = Image.open(gp)
            check(getattr(im, "n_frames", 1) > 1, f"gif {g} animated")
            check(im.info.get("loop", None) == 0, f"gif {g} loops forever")
    doc = os.path.join(game, "docs/blight", f"{uid}.md")
    check(os.path.isfile(doc), "unit doc exists")
    return finish(uid, n, fails)


def finish(uid, n, fails):
    if fails:
        print(f"VERIFY {uid} FAIL failures={len(fails)} checks={n}")
        sys.exit(1)
    print(f"VERIFY {uid} PASS checks={n}")
    sys.exit(0)


if __name__ == "__main__":
    main()
