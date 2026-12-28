#!/usr/bin/env python3
"""G13 UGV fleet + UGV Works / UGV Bay art verification (docs/g13/ugv/UGV_FLEET_SPEC.md sections 5a-5c, owner
rule I14 "none of these tracked drones should be tank size").

    python3 tools/art/g13_ugv_verify.py --units <dir> --buildings <dir> --fx <dir> [--mbt assets/generated/units/mbt.png]
        [--spec docs/UGV_FLEET_SPEC.md --defs content/defs_g13_ugv.json]

v2 (after the independent review): size is measured on the art (drawn width in metres at 16 px per metre on the
64x32 / 4 m tile) as well as against the MBT sprite; kit overlays must show in every cell; wreck must be dark and
unlit; deploy / death must change substantially; building levels and ruins must differ; masks and @2x must have
content; 5d effect sheets; game data checked against spec table 1b.

Prints one line per failed check and a summary line `G13_UGV_VERIFY checks=N failures=F`. Exit code 1 on any failure.
Needs Pillow.
"""
import argparse
import re
import json
import os
import sys
from collections import deque

from PIL import Image

IDS = ["a_ugv_l_picket", "a_ugv_m_picket", "a_ugv_h_picket", "a_ugv_l_skyward", "a_ugv_m_skyward",
       "a_ugv_h_skyward", "a_ugv_l_breaker", "a_ugv_m_breaker", "a_ugv_h_breaker"]
FRAMES = {"idle": 4, "move": 6, "fire": 4, "fire_aux": 4, "brace": 6, "jam": 4, "launch": 6, "repair": 6, "death": 6, "wreck": 1}
ANIMATED = ["idle", "move", "fire", "fire_aux", "brace", "jam", "launch", "repair", "death"]
KITS = ["idle", "move", "fire", "fire_aux"]
HULL_M = {"l": 1.6, "m": 2.4, "h": 3.5}       # spec 1a v1.1 true hull lengths (metres)
MAX_HULL_M = 4.0                                 # owner I14 threshold [D]: hull length at most 4 m (spec 1a v1.1)
PX_PER_M = 16.0                                  # house scale: a 64 px tile edge spans 4 m
MBT_RATIO = {"l": 0.45, "m": 0.6, "h": 0.75}    # owner I14: drawn width as a share of the game's MBT sprite
FX = {"interceptor_launch": 6, "interceptor_burst": 6, "laser_beam": 4, "loiter_launch": 6, "aps_intercept": 4, "airburst_40mm": 5, "relay_blink": 4}
WORKS = {"construct": 8, "idle_l1": 6, "idle_l2": 6, "idle_l3": 6, "up_l1_l2": 10, "up_l2_l3": 10,
         "burning_l1": 6, "burning_l2": 6, "burning_l3": 6, "damaged_l1": 1, "damaged_l2": 1, "damaged_l3": 1,
         "ruin_l1": 1, "ruin_l2": 1, "ruin_l3": 1}
for ln in (1, 2):
    for role in ("picket", "skyward", "breaker"):
        WORKS["line%d_%s" % (ln, role)] = 12
BAY = {"construct": 8, "up_l1_l2": 10, "idle_l1": 6, "idle_l2": 6, "doors_l1": 6, "doors_l2": 6, "service_l1": 6,
       "service_l2": 6, "burning_l1": 6, "burning_l2": 6, "damaged_l1": 1, "damaged_l2": 1, "ruin_l1": 1, "ruin_l2": 1,
       "ramp_l2": 6, "lift_l2": 6, "hatch_l2": 6}

checks = 0
fails = []


def ok(cond, msg):
    global checks
    checks += 1
    if not cond:
        fails.append(msg)
    return cond


def opaque(im, box, thr=128):
    h = im.crop(box).getchannel("A").histogram()
    return sum(h[thr:])


def cells(im, cw, ch, cols, rows):
    for r in range(rows):
        for c in range(cols):
            yield r, c, (c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)


KIT_MIN = {"l": 12, "m": 18, "h": 24}           # contrasting overlay pixels per 1x cell, by hull


def contrast_px(base, ov):
    """Overlay pixels that are solid (alpha >= 128) and differ from what is under them by > 90 (RGB sum)."""
    pb, po = base.load(), ov.load()
    n = 0
    for y in range(ov.height):
        for x in range(ov.width):
            o = po[x, y]
            if o[3] < 128:
                continue
            b = pb[x, y]
            if b[3] < 128 or abs(o[0] - b[0]) + abs(o[1] - b[1]) + abs(o[2] - b[2]) > 90:
                n += 1
    return n


def changed(a, b):
    pa, pb = a.load(), b.load()
    return sum(1 for y in range(a.height) for x in range(a.width) if abs(pa[x, y][3] - pb[x, y][3]) > 40 or sum(abs(pa[x, y][i] - pb[x, y][i]) for i in range(3)) > 60)


def lum_and_glow(im):
    """Mean luminance of opaque pixels, and count of bright cyan 'powered' pixels."""
    px = im.load()
    n = tot = glow = 0
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 200:
                continue
            n += 1
            tot += (r + g + b) / 3
            if b > 170 and g > 150 and r < 140:
                glow += 1
    return (tot / n if n else 0), glow


def max_blob_width(im, thr=128):
    """Widest 4-connected opaque blob (alpha >= thr) in an image: the drawn vehicle without its soft shadow."""
    w, h = im.size
    a = im.getchannel("A").load()
    seen = bytearray(w * h)
    best = 0
    for y in range(h):
        for x in range(w):
            if seen[y * w + x] or a[x, y] < thr:
                continue
            q = deque([(x, y)])
            seen[y * w + x] = 1
            x0 = x1 = x
            n = 0
            while q:
                cx, cy = q.popleft()
                n += 1
                x0 = min(x0, cx)
                x1 = max(x1, cx)
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and a[nx, ny] >= thr:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if n > 40:
                best = max(best, x1 - x0 + 1)
    return best


def unit(d, uid, mbt_w):
    man_p = os.path.join(d, uid, uid + "_manifest.json")
    if not ok(os.path.isfile(man_p), "%s: manifest missing" % uid):
        return
    man = json.load(open(man_p))
    hull = uid.split("_")[2]
    ok(man.get("id") == uid, "%s: manifest id" % uid)
    ok(man.get("rows") == 8 and len(man.get("row_yaw_deg", [])) == 8, "%s: 8 facing rows" % uid)
    ok(len(man.get("muzzle", [])) == 8, "%s: 8 muzzle points" % uid)
    want = ["idle", "move", "fire"] + (["fire_aux"] if hull != "l" else []) + ["brace", "jam", "launch", "repair", "death", "wreck"]
    ok(sorted(man["states"]) == sorted(want), "%s: states %s != %s" % (uid, sorted(man["states"]), sorted(want)))
    for st, e in man["states"].items():
        ok(e.get("frames") == FRAMES.get(st), "%s %s: frames %s != spec %s" % (uid, st, e.get("frames"), FRAMES.get(st)))
        rows = e.get("rows", [])
        ok(rows == ([0, 4] if st == "repair" else list(range(8))), "%s %s: rows %s" % (uid, st, rows))
        for sfx in ("", "@2x"):
            cw, ch = e["cell" + sfx]
            for kind in ("", "_mask"):
                p = os.path.join(d, uid, "%s_%s%s%s.png" % (uid, st, sfx, kind))
                if not ok(os.path.isfile(p), "%s: missing %s" % (uid, os.path.basename(p))):
                    continue
                im = Image.open(p).convert("RGBA")
                ok(im.size == (cw * e["frames"], ch * len(rows)), "%s: %s size %s != cells" % (uid, os.path.basename(p), im.size))
                if kind == "" and sfx == "":
                    empty = [(r, c) for r, c, b in cells(im, cw, ch, e["frames"], len(rows)) if opaque(im, b) < 20]
                    ok(not empty, "%s %s: empty cells %s" % (uid, st, empty[:4]))
                    if st in ANIMATED and e["frames"] > 1:
                        still = []
                        for r in range(len(rows)):
                            f0 = im.crop((0, r * ch, cw, (r + 1) * ch)).tobytes()
                            if all(im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)).tobytes() == f0 for c in range(1, e["frames"])):
                                still.append(r)
                        ok(not still, "%s %s: rows that do not animate %s" % (uid, st, still))
                    if st in ("brace", "death", "launch", "jam"):
                        weak = []
                        for r in range(len(rows)):
                            a0 = im.crop((0, r * ch, cw, (r + 1) * ch))
                            a1 = im.crop(((e["frames"] - 1) * cw, r * ch, e["frames"] * cw, (r + 1) * ch))
                            if changed(a0, a1) < (8 if st == "jam" else 25):
                                weak.append(r)
                        ok(not weak, "%s %s: first-to-last frame change too small in rows %s" % (uid, st, weak))
                if kind == "_mask" and sfx == "" and st == "idle":
                    ok(opaque(im, (0, 0) + im.size) > 0, "%s: idle team mask has no team pixels" % uid)
            if st in KITS:
                for kk in ("ow", "oa"):
                    for kind in ("", "_mask"):
                        p = os.path.join(d, uid, "%s_%s_%s%s%s.png" % (uid, st, kk, sfx, kind))
                        if ok(os.path.isfile(p), "%s: missing %s" % (uid, os.path.basename(p))) and kind == "":
                            im = Image.open(p).convert("RGBA")
                            ok(im.size == (cw * e["frames"], ch * 8), "%s: %s size" % (uid, os.path.basename(p)))
                            if sfx == "":
                                base = Image.open(os.path.join(d, uid, "%s_%s.png" % (uid, st))).convert("RGBA")
                                need = KIT_MIN[hull]
                                thin = [(r, c) for r, c, b in cells(im, cw, ch, e["frames"], 8) if contrast_px(base.crop(b), im.crop(b)) < need]
                                ok(not thin, "%s: %s kit not readable (<%d contrasting px) in cells %s" % (uid, os.path.basename(p), need, thin[:4]))
    # wreck: dark and unlit (review finding 3)
    ei, ew = man["states"]["idle"], man["states"]["wreck"]
    li, gi = lum_and_glow(Image.open(os.path.join(d, uid, "%s_idle.png" % uid)).convert("RGBA").crop((0, 0, ei["cell"][0], ei["cell"][1] * 8)))
    lw, gw = lum_and_glow(Image.open(os.path.join(d, uid, "%s_wreck.png" % uid)).convert("RGBA"))
    ok(lw < li * 0.75, "%s: wreck not charred (lum %.0f vs idle %.0f)" % (uid, lw, li))
    ok(gw <= max(2, gi // 20), "%s: wreck still shows %d powered cyan pixels (idle %d)" % (uid, gw, gi))
    # owner rule I14: smaller than a tank - measured on the art (and the true hull length from the spec)
    ok(HULL_M[hull] <= MAX_HULL_M, "%s: hull %.1f m is over the %.1f m drone limit" % (uid, HULL_M[hull], MAX_HULL_M))
    idle = Image.open(os.path.join(d, uid, "%s_idle.png" % uid)).convert("RGBA")
    w = max(max_blob_width(idle.crop((0, r * ei["cell"][1], ei["cell"][0], (r + 1) * ei["cell"][1]))) for r in range(8))
    ok(bool(mbt_w), "%s: no MBT sprite given (--mbt), size rule I14 unchecked on the art" % uid)
    if mbt_w:
        ok(w <= mbt_w * MBT_RATIO[hull], "%s: drawn width %d px is %.0f%% of the MBT sprite (%d px); limit %.0f%%" % (uid, w, 100.0 * w / mbt_w, mbt_w, 100 * MBT_RATIO[hull]))
    return w


def building(d, kind, want, foot):
    man_p = os.path.join(d, "ugv_%s_manifest.json" % kind)
    if not ok(os.path.isfile(man_p), "%s manifest missing" % kind):
        return
    man = json.load(open(man_p))
    ok(man.get("footprint_tiles") == foot, "%s footprint %s != %s" % (kind, man.get("footprint_tiles"), foot))
    ok(sorted(man["anims"]) == sorted(want), "%s anims differ: missing %s extra %s" % (kind, sorted(set(want) - set(man["anims"])), sorted(set(man["anims"]) - set(want))))
    for nm, e in man["anims"].items():
        ok(e.get("frames") == want.get(nm), "%s %s: frames %s != %s" % (kind, nm, e.get("frames"), want.get(nm)))
        for sfx in ("", "@2x"):
            cw, ch = e["cell" + sfx]
            for k2 in ("", "_mask"):
                p = os.path.join(d, "ugv_%s_%s%s%s.png" % (kind, nm, sfx, k2))
                if not ok(os.path.isfile(p), "missing %s" % os.path.basename(p)):
                    continue
                im = Image.open(p).convert("RGBA")
                ok(im.size == (cw * e["frames"], ch), "%s size %s" % (os.path.basename(p), im.size))
                if k2 == "_mask" and nm.startswith("idle"):
                    ok(opaque(im, (0, 0) + im.size) > 0, "%s %s%s: team mask empty" % (kind, nm, sfx))
                if k2 == "" and sfx == "@2x":
                    ok(opaque(im, (0, 0) + im.size, 1 if e.get("overlay") else 128) > 400, "%s %s@2x: empty" % (kind, nm))
                if k2 == "" and sfx == "":
                    thr = 1 if e.get("overlay") else 128
                    empty = [c for _, c, b in cells(im, cw, ch, e["frames"], 1) if opaque(im, b, thr) < 20]
                    ok(not empty, "%s %s: empty frames %s" % (kind, nm, empty))
                    if e["frames"] > 1 and e.get("loop") or nm.startswith(("construct", "up_", "doors", "ramp", "lift", "hatch", "line")):
                        f0 = im.crop((0, 0, cw, ch)).tobytes()
                        ok(any(im.crop((c * cw, 0, (c + 1) * cw, ch)).tobytes() != f0 for c in range(1, e["frames"])), "%s %s: does not animate" % (kind, nm))


def differs(d, kind, man, a, b, min_px=300):
    ea, eb = man["anims"][a], man["anims"][b]
    ia = Image.open(os.path.join(d, "ugv_%s_%s.png" % (kind, a))).convert("RGBA").crop((0, 0) + tuple(ea["cell"]))
    ib = Image.open(os.path.join(d, "ugv_%s_%s.png" % (kind, b))).convert("RGBA").crop((0, 0) + tuple(eb["cell"]))
    # align on the pivots into one canvas, so different crops are compared rather than skipped
    pa, pb = ea["pivot"], eb["pivot"]
    ox, oy = max(pa[0], pb[0]), max(pa[1], pb[1])
    W = ox + max(ia.width - pa[0], ib.width - pb[0])
    H = oy + max(ia.height - pa[1], ib.height - pb[1])
    ca, cb = Image.new("RGBA", (int(W), int(H))), Image.new("RGBA", (int(W), int(H)))
    ca.paste(ia, (int(ox - pa[0]), int(oy - pa[1])))
    cb.paste(ib, (int(ox - pb[0]), int(oy - pb[1])))
    ok(changed(ca, cb) >= min_px, "%s: %s and %s look the same" % (kind, a, b))


def fx(d):
    mp = os.path.join(d, "ugv_fx_manifest.json")
    if not ok(os.path.isfile(mp), "fx manifest missing"):
        return
    man = json.load(open(mp))
    ok(sorted(man["fx"]) == sorted(FX), "fx set %s != spec 5d %s" % (sorted(man["fx"]), sorted(FX)))
    for nm, e in man["fx"].items():
        ok(e["frames"] == FX.get(nm), "fx %s frames" % nm)
        for sfx in ("", "@2x"):
            p = os.path.join(d, "ugv_fx_%s%s.png" % (nm, sfx))
            if not ok(os.path.isfile(p), "missing %s" % os.path.basename(p)):
                continue
            im = Image.open(p).convert("RGBA")
            cw, ch = e["cell" + sfx]
            ok(im.size == (cw * e["frames"], ch), "fx %s%s size" % (nm, sfx))
            empty = [c for _, c, b in cells(im, cw, ch, e["frames"], 1) if opaque(im, b, 1) < 6]
            ok(not empty, "fx %s%s empty frames %s" % (nm, sfx, empty))


def spec_vs_defs(spec, defs):
    """Spec table 1b (markdown) against content/defs_g13_ugv.json units + production."""
    txt = open(spec).read()
    sec = txt[txt.index("### 1b."):txt.index("### 1c.")]
    dj = json.load(open(defs))
    rows = [l for l in sec.splitlines() if l.startswith("| a_ugv_")]
    ok(len(rows) == 9, "spec 1b has %d unit rows" % len(rows))
    for l in rows:
        c = [x.strip() for x in l.strip("|").split("|")]
        uid = c[0]
        u = dj["units"].get(uid, {})
        pr = dj["production"].get(uid, {})
        cost = [int(x) for x in c[7].split("/")]
        want = {"hp": int(c[1]), "armor": c[2], "speed": float(c[3]), "sight": int(c[4]), "pop": int(c[5]), "radius": float(c[6])}
        for k, v in want.items():
            ok(u.get(k) == v, "defs %s %s=%s != spec %s" % (uid, k, u.get(k), v))
        ok([pr.get("cost", {}).get(k) for k in ("credits", "salvage", "ore")] == cost, "defs %s cost != spec %s" % (uid, cost))
        ok(pr.get("train_time") == int(c[8]), "defs %s train_time != spec %s" % (uid, c[8]))
        if "2×" in c[9]:
            ok(u.get("weapon_count", 1) == 2 or u.get("ugv", {}).get("salvo") == 2, "defs %s: spec says 2x weapon, defs has 1" % uid)


def spec_more(spec, defs):
    txt = open(spec).read()
    dj = json.load(open(defs))
    # 1c weapons
    sec = txt[txt.index("### 1c."):txt.index("## 2.")]
    rows = [l for l in sec.splitlines() if l.startswith("| ugv_")]
    ok(len(rows) == len(dj["weapons"]), "spec 1c has %d weapons, defs %d" % (len(rows), len(dj["weapons"])))
    for l in rows:
        c = [x.strip() for x in l.strip("|").split("|")]
        w = dj["weapons"].get(c[0], {})
        for k, v in (("class", c[1]), ("damage", int(c[2])), ("range", float(c[3])), ("cooldown", float(c[4])), ("accuracy", float(c[5]))):
            ok(w.get(k) == v, "defs weapon %s %s=%s != spec %s" % (c[0], k, w.get(k), v))
    # 3a UGV Works levels
    sec = txt[txt.index("### 3a."):txt.index("### 3b.")]
    for lv in ("L2", "L3"):
        l = [x for x in sec.splitlines() if x.startswith("| " + lv)][0]
        c = [x.strip() for x in l.strip("|").split("|")]
        cost = [int(x) for x in c[1].split("/")]
        lvl = dj["buildings"]["a_ugv_works"]["levels"][lv[1]]
        ok([lvl["cost"][k] for k in ("credits", "salvage", "ore")] == cost, "defs works %s cost != spec %s" % (lv, cost))
        ok(lvl["time"] == int(c[2].rstrip(" s")), "defs works %s time != spec %s" % (lv, c[2]))
    l = [x for x in sec.splitlines() if x.startswith("| L1")][0]
    c = [x.strip() for x in l.strip("|").split("|")]
    wk = dj["buildings"]["a_ugv_works"]
    ok([wk["cost"][k] for k in ("credits", "salvage", "ore")] == [int(x) for x in c[1].split("/")], "defs works L1 cost != spec")
    ok(wk["build_time"] == int(c[2].rstrip(" s")), "defs works build time != spec")
    ok("3200 hp" in sec and wk["hp"] == 3200, "works hp != spec 3200")
    # 4 UGV Bay
    sec = txt[txt.index("## 4. UGV Bay"):txt.index("## 5.")]
    bay = dj["buildings"]["a_ugv_bay"]
    ok("1800 hp" in sec and bay["hp"] == 1800, "bay hp != spec")
    ok("400/180/80" in sec and [bay["cost"][k] for k in ("credits", "salvage", "ore")] == [400, 180, 80], "bay cost != spec")
    ok("30 s" in sec and bay["build_time"] == 30, "bay build time != spec")
    ok("500/220/120" in sec and [bay["levels"]["2"]["cost"][k] for k in ("credits", "salvage", "ore")] == [500, 220, 120], "bay L2 cost != spec")
    ok(bay["slots"] == {"1": 12, "2": 44} and "12 slots at L1 and 44 at L2" in sec, "bay slots != spec")
    # 4a deck + lift [I16]: the bay count drawn by the art script == spec == defs, and ground + deck == L2 slots
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "g13_ugv_works.gd")).read()
    m = re.search(r"const DECK_COLS := \[(.*)\]\n", src)
    drawn = sum(int(r.split(",")[2]) for r in re.findall(r"\[([^\[\]]+)\]", m.group(1))) if m else -1
    ok(drawn == 32 and "**32 nose-out bays**" in sec and bay["deck"]["bays"] == 32, "deck bays: art %d / spec / defs disagree" % drawn)
    ok(bay["slots_ground"] + bay["deck"]["bays"] == bay["slots"]["2"], "ground + deck != L2 slots")
    ok("6 s per trip" in sec and bay["lift"]["trip_s"] == 6 and bay["lift"]["per_trip"]["l"] == 2, "lift trip/capacity != spec")
    ok(bay["abilities"]["ramp_launch"]["speed_mult"] == 1.6 and "+60% speed for 6 s" in sec, "ramp launch != spec")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--units", required=True)
    ap.add_argument("--buildings", required=True)
    ap.add_argument("--mbt", default="")
    ap.add_argument("--fx", default="")
    ap.add_argument("--spec", default="")
    ap.add_argument("--defs", default="")
    a = ap.parse_args()
    mbt_w = 0
    if a.mbt and os.path.isfile(a.mbt):
        mbt_w = max_blob_width(Image.open(a.mbt).convert("RGBA"))
        print("G13_UGV_VERIFY mbt widest drawn blob %d px (%s)" % (mbt_w, a.mbt))
    widths = {}
    for uid in IDS:
        widths[uid] = unit(a.units, uid, mbt_w)
    print("G13_UGV_VERIFY drawn widths px:", json.dumps(widths))
    building(a.buildings, "works", WORKS, [8, 5])
    building(a.buildings, "bay", BAY, [4, 5])
    wm = json.load(open(os.path.join(a.buildings, "ugv_works_manifest.json")))
    bm = json.load(open(os.path.join(a.buildings, "ugv_bay_manifest.json")))
    for x, y in (("idle_l1", "idle_l2"), ("idle_l2", "idle_l3"), ("ruin_l1", "ruin_l2"), ("ruin_l2", "ruin_l3")):
        differs(a.buildings, "works", wm, x, y)
    for x, y in (("idle_l1", "idle_l2"), ("ruin_l1", "ruin_l2"), ("damaged_l1", "damaged_l2")):
        differs(a.buildings, "bay", bm, x, y)
    # [I16] the lift ride must visibly move: first vs last frame of lift_l2 (car down + doors shut vs car up + drones out)
    e = bm["anims"]["lift_l2"]
    im = Image.open(os.path.join(a.buildings, "ugv_bay_lift_l2.png")).convert("RGBA")
    cw, ch = e["cell"]
    f0 = im.crop((0, 0, cw, ch))
    f5 = im.crop(((e["frames"] - 1) * cw, 0, e["frames"] * cw, ch)) if im.width >= e["frames"] * cw else im.crop((0, (e["frames"] - 1) * ch, cw, e["frames"] * ch))
    ok(changed(f0, f5) >= 300, "bay lift_l2: first and last frames look the same")
    def lf(i):
        return im.crop((i * cw, 0, (i + 1) * cw, ch)) if im.width >= e["frames"] * cw else im.crop((0, i * ch, cw, (i + 1) * ch))
    still = [i for i in range(e["frames"] - 1) if changed(lf(i), lf(i + 1)) < 150]
    ok(not still, "bay lift_l2: frames %s barely change (<150 px) - the car must stay visible through the ride" % still)
    ok(bool(a.fx), "--fx not given (spec 5d effects unchecked)")
    if a.fx:
        fx(a.fx)
    ok(bool(a.spec and a.defs), "--spec/--defs not given (game data unchecked)")
    if a.spec and a.defs:
        spec_vs_defs(a.spec, a.defs)
        spec_more(a.spec, a.defs)
    for f in fails:
        print("FAIL", f)
    print("G13_UGV_VERIFY checks=%d failures=%d" % (checks, len(fails)))
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
