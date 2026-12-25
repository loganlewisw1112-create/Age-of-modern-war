#!/usr/bin/env python3
"""G18 Vhessar v2: ORCH-owned check (frozen at M4 kickoff, 2026-12-10). Builders run it; nobody but ORCH edits it.
    python3 /home/claude/vh18/v2/verify_v2.py <id>
Copy of v1 verify_unit.py pointed at v2. Adds: palette check (no Machine greys: <= 4% low-saturation mid-grey pixels
among the opaque non-team pixels of every 1x sheet). Checks docs/g18/vhessar_v2/<id>/ against /home/claude/vh18/v2/shotlists_v2.json: manifest, every shot-list set with its min
frames and kind, sheet / @2x / masks sizes, no empty cells, no clipped cells (opaque pixels on a cell border), frames
not all identical, required kinds (+feral for beasts, +disrupted for vehicles), infantry height at true scale, icon,
contact sheet, GIFs (one per set + turn_8_facings + showcase, animated, looping), unit doc, and a clean build log
(/home/claude/vh18/evidence/<id>/build.log with no SCRIPT ERROR / ERROR lines). Exit 0 only when every check passes."""
import json, os, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
SHOT = "/home/claude/vh18/v2/shotlists_v2.json"
GAME = "/home/claude/loganlewisw1112-create/age-of-modern-war/game"
EVD = "/home/claude/vh18/v2/evidence"
KINDS = ["idle", "move", "attack", "defense", "signature", "death"]


def main():
    uid = sys.argv[1]
    shot = json.load(open(SHOT))
    if uid not in shot:
        print(f"FAIL unknown unit {uid}"); sys.exit(1)
    spec = shot[uid]; want = spec["sets"]
    d = os.path.join(GAME, "docs/g18/vhessar_v2", uid)
    fails, n = [], [0]

    def check(ok, what):
        n[0] += 1
        if not ok:
            fails.append(what); print("FAIL", what)

    mp = os.path.join(d, f"{uid}_manifest.json")
    check(os.path.isfile(mp), "manifest exists")
    if not os.path.isfile(mp):
        return finish(uid, n[0], fails)
    m = json.load(open(mp))
    check(m.get("unit") == uid, "manifest unit id")
    check(int(m.get("facings", 0)) == 8, "facings == 8")
    check(int(m.get("px_per_m", 0)) == 10, "px_per_m == 10")
    sheets = {s.get("set"): s for s in m.get("sheets", [])}
    kinds = set()
    for st, (minf, kind) in want.items():
        s = sheets.get(st)
        check(s is not None, f"set {st} present")
        if s is None:
            continue
        nf = len(s.get("frames", []))
        check(nf >= minf, f"set {st} frames {nf} >= {minf}")
        check(s.get("kind") == kind, f"set {st} kind {s.get('kind')} == {kind}")
        kinds.add(s.get("kind"))
        cw, ch = s["cell"]; px, py = s["pivot"]
        check(0 <= px < cw and 0 <= py < ch, f"set {st} pivot inside cell")
        check(float(s.get("fps", 0)) > 0, f"set {st} fps > 0")
        paths = {t: os.path.join(d, s.get(t, "")) for t in ["file", "hd", "mask", "hd_mask"]}
        for t, p in paths.items():
            check(os.path.isfile(p), f"set {st} {t} file exists")
        if not all(os.path.isfile(p) for p in paths.values()):
            continue
        im1 = Image.open(paths["file"]).convert("RGBA"); im2 = Image.open(paths["hd"]).convert("RGBA")
        check(im1.size == (cw * nf, ch * 8), f"set {st} 1x size {im1.size} == {(cw * nf, ch * 8)}")
        check(im2.size == (cw * nf * 2, ch * 16), f"set {st} @2x size")
        check(Image.open(paths["mask"]).size == im1.size, f"set {st} mask size == 1x")
        check(Image.open(paths["hd_mask"]).size == im2.size, f"set {st} @2x mask size == @2x")
        for im, k, tag in [(im1, 1, "1x"), (im2, 2, "@2x")]:
            a = im.getchannel("A"); W, H = cw * k, ch * k
            empty, clip = [], []
            for r in range(8):
                for c in range(nf):
                    cell = a.crop((c * W, r * H, (c + 1) * W, (r + 1) * H))
                    if cell.getbbox() is None:
                        empty.append((r, c)); continue
                    px_ = cell.load()
                    edge = any(px_[x, 0] > 128 or px_[x, H - 1] > 128 for x in range(W)) or \
                        any(px_[0, y] > 128 or px_[W - 1, y] > 128 for y in range(H))
                    if edge:
                        clip.append((r, c))
            check(not empty, f"set {st} {tag} no empty cells {empty[:5]}")
            check(not clip, f"set {st} {tag} no clipped cells (opaque on cell border) {clip[:5]}")
        if nf > 1:
            row = im1.crop((0, ch, cw * nf, 2 * ch))
            cells = [row.crop((c * cw, 0, (c + 1) * cw, ch)).tobytes() for c in range(nf)]
            check(len(set(cells)) > 1, f"set {st} frames not all identical")
        # v2 palette: no Machine-faction greys (low-saturation mid-grey) outside the team mask
        mk1 = Image.open(paths["mask"]).convert("L")
        g = tot = 0
        for (r_, g_, b_, a_), mv_ in zip(im1.getdata(), mk1.getdata()):
            if a_ < 200 or mv_ > 0:
                continue
            tot += 1
            mx, mn = max(r_, g_, b_), min(r_, g_, b_)
            if 70 <= mx <= 225 and (mx - mn) <= 0.10 * mx:
                g += 1
        frac = g / tot if tot else 0.0
        check(frac <= 0.04, f"set {st} palette: Machine-grey px {frac:.3f} <= 0.04")
    need = list(KINDS) + (["feral"] if spec.get("group") == "beast" else []) + (["disrupted"] if spec.get("group") == "vehicle" else [])
    for k in need:
        check(k in kinds, f"kind {k} covered")
    if spec.get("group") == "infantry":   # true-scale height: idle frame 0, facing 1, opaque body (not shadow)
        s = sheets.get(list(want.keys())[0])
        if s:
            cw, ch = s["cell"]
            c = Image.open(os.path.join(d, s["file"])).convert("RGBA").crop((0, ch, cw, 2 * ch))
            bb = c.getchannel("A").point(lambda v: 255 if v > 200 else 0).getbbox()
            hpx = (bb[3] - bb[1]) if bb else 0
            exp = spec["size_m"] * 9.8
            check(0.75 * exp <= hpx <= 1.75 * exp, f"infantry height {hpx}px within 0.75..1.75 x {exp:.0f}px (weapon/horns allowed)")
    # team colour readable in every facing (added after review rev-1, 05:40): >= 4 team-mask px per facing, 1x idle f0
    s0 = sheets.get(list(want.keys())[0])
    if s0 and os.path.isfile(os.path.join(d, s0.get("mask", "x"))):
        cw, ch = s0["cell"]
        mk = Image.open(os.path.join(d, s0["mask"])).convert("L")
        per = [sum(1 for v in mk.crop((0, r * ch, cw, (r + 1) * ch)).get_flattened_data() if v > 0) if hasattr(mk, "get_flattened_data")
               else sum(1 for v in mk.crop((0, r * ch, cw, (r + 1) * ch)).getdata() if v > 0) for r in range(8)]
        check(min(per) >= 4, f"team colour in every facing (team px per facing {per} >= 4)")
    # and through the move cycle (review rev-2): every frame of the first move-kind set, every facing, >= 3 team px
    mv = next((sheets[st] for st, (mf, kd) in want.items() if kd == "move" and st in sheets), None)
    if mv and os.path.isfile(os.path.join(d, mv.get("mask", "x"))):
        cw, ch = mv["cell"]; nf = len(mv["frames"])
        mk = Image.open(os.path.join(d, mv["mask"])).convert("L")
        low = []
        for r in range(8):
            for j in range(nf):
                c = mk.crop((j * cw, r * ch, (j + 1) * cw, (r + 1) * ch)).histogram()
                n_ = sum(c[1:])
                if n_ < 3:
                    low.append((r, j, n_))
        check(not low, f"team colour through the {mv['set']} cycle (>= 3 px every frame/facing; low: {low[:6]})")
    ic = os.path.join(d, m.get("icon", "x"))
    check(os.path.isfile(ic) and Image.open(ic).size == (32, 32), "icon 32x32")
    check(os.path.isfile(os.path.join(d, m.get("contact", "x"))), "contact sheet exists")
    listed = {p.get("file") for p in m.get("previews", [])}
    for g in [f"preview/{st}.gif" for st in want] + ["preview/turn_8_facings.gif", "preview/showcase.gif"]:
        gp = os.path.join(d, g)
        check(g in listed and os.path.isfile(gp), f"gif {g} listed and exists")
        if os.path.isfile(gp):
            im = Image.open(gp)
            check(getattr(im, "n_frames", 1) > 1, f"gif {g} animated")
            check(im.info.get("loop", None) == 0, f"gif {g} loops forever")
    check(os.path.isfile(os.path.join(GAME, "docs/g18/vhessar_v2", f"{uid}.md")), "unit doc exists")
    bl = os.path.join(EVD, uid, "build.log")
    check(os.path.isfile(bl), "build log exists")
    if os.path.isfile(bl):
        t = open(bl, errors="replace").read()
        check("SCRIPT ERROR" not in t and "\nERROR:" not in "\n" + t, "build log has no SCRIPT ERROR / ERROR")
        check(f"G18_VH2_SHEET unit={uid}" in t, "build log shows a full sheet run")
    return finish(uid, n[0], fails)


def finish(uid, n, fails):
    if fails:
        print(f"VERIFY {uid} FAIL failures={len(fails)} checks={n}"); sys.exit(1)
    print(f"VERIFY {uid} PASS checks={n}"); sys.exit(0)


if __name__ == "__main__":
    main()
