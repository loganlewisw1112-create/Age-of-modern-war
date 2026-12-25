"""STRANGLER (Fungal Horror, weak tier, snare). Spec: horse-sized; a fungal stalk-body on root legs, topped with a
crown of pale, sticky coiled cords; fires cords at range, snares a soldier, reels him in and wraps him up to infect
him; can snare wheels and tracks; fire cuts its cords; Reel: pulls soldiers out of cover, trenches or garrisons."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins

def _coil(S, base, out, turns, r, h, seed, i, rad=0.045):
    out = np.asarray(out, float) / np.linalg.norm(out)
    u = np.cross(out, [0, 0, 1.0])
    if np.linalg.norm(u) < 0.2:
        u = np.cross(out, [1.0, 0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(out, u)
    pts = []
    n = int(turns * 10)
    for k in range(n + 1):
        t = k / n
        a = 2 * np.pi * turns * t
        rr = r * (1.0 - 0.55 * t)
        pts.append(np.asarray(base) + out * h * t + (u * np.cos(a) + v * np.sin(a)) * rr)
    S.chain(pts, list(np.linspace(rad, rad * 0.6, len(pts))), "membrane", 0.015)
    for k in range(0, n, 3):   # sticky droplets
        S.add(ellipsoid(pts[k] + out * 0.02, (rad * 0.7,) * 3), "slime", 0.01)


def build(pose="idle", seed=71):
    far = 5.2 if pose in ("attack", "special") else 2.4
    S = Sculpt((-2.3, -2.3, -0.05), (far, 2.3, 3.6), 0.016)
    dead = pose == "death"
    lean = rot(0.0, -0.9 if dead else (-0.2 if pose != "idle" else -0.05), 0.15 if dead else 0.0)
    base = np.array([0, 0, 0.85])

    def bp(v):
        return lean @ (np.asarray(v, float) - base) + base

    top = bp((0.1, 0, 2.35))
    col = bez(bp((0, 0, 0.7)), bp((0.05, 0, 1.4)), bp((-0.1, 0, 1.9)), top, 6)
    S.chain(list(col), list(np.linspace(0.36, 0.24, 7)), "fungus", 0.1, (0.04, 5.0, seed))
    for k in range(5):   # ribbed splits in the stalk showing raw flesh
        z = 1.0 + 0.25 * k
        S.add(ellipsoid(bp((0.3, 0.05 * k - 0.1, z)), (0.06, 0.18, 0.08)), "flesh", 0.03, None, "c")
    S.add(ellipsoid(top + (0, 0, 0.1), (0.42, 0.42, 0.3)), "fungus", 0.12, (0.04, 6, seed + 1))
    S.add(ellipsoid(top + (0.05, 0, 0.36), (0.16, 0.16, 0.08)), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(top + (0.05, 0, 0.25), (0.1, 0.1, 0.06)), "glow", 0.03)
    # Crown of coiled cords; in attack and special, three cords shoot out.
    shot = [] if pose in ("idle", "death") else [0, 3, 5]
    ends = []
    for i in range(9):
        a = 2 * np.pi * i / 9
        out = np.array([np.cos(a), np.sin(a), 0.7])
        b = top + np.array([np.cos(a) * 0.3, np.sin(a) * 0.3, 0.18])
        if dead:
            e = np.array([np.cos(a) * 2.0, np.sin(a) * 1.8, 0.03])
            S.chain(list(bez(b, b + (np.cos(a) * 0.6, np.sin(a) * 0.6, 0.0), e + (0, 0, 0.4), e, 6)),
                    [0.045] * 3 + [0.04] * 4, "membrane", 0.02)
        elif i in shot:
            tgt = np.array([3.6 + 0.5 * hn(i, 1, seed), (i - 3) * 0.35, 0.25 if pose == "attack" else 0.5])
            if pose == "attack":
                tgt = {0: np.array([3.5, -1.05, 0.12]), 3: np.array([3.55, 0.0, 1.15]), 5: np.array([3.35, 0.75, 0.33])}[i]
            mid = (b + tgt) / 2 + np.array([0, 0, 0.6 if pose == "attack" else 0.15])
            pts = bez(b, mid, mid, tgt, 10)
            S.chain(list(pts), [0.05] * 11, "membrane", 0.015)
            for k in range(1, 10, 2):
                S.add(ellipsoid(pts[k] + (0, 0, -0.04), (0.035, 0.035, 0.05)), "slime", 0.01)
            S.add(ellipsoid(tgt, (0.14, 0.14, 0.12)), "slime", 0.05, (0.03, 12, seed + 20 + i))
            ends.append(tgt)
        else:
            _coil(S, b, out, 2.5 + hn(i, 2, seed), 0.16, 0.45, seed, i)
    if pose == "special":
        # Reel: a soldier-sized cocoon wrapped in cords, being dragged in.
        cc = np.array([3.4, 0.0, 0.32])
        S.add(ellipsoid(cc, (0.85, 0.28, 0.26)), "membrane", 0.0, (0.04, 6, seed + 30))
        for k in range(9):
            x = cc[0] - 0.75 + k * 0.19
            S.chain([np.array([x, -0.3, 0.32]), np.array([x + 0.06, 0, 0.6]), np.array([x + 0.1, 0.3, 0.32])],
                    [0.035, 0.035, 0.035], "membrane", 0.01)
    if pose == "attack":
        from blight_gore import soldier, splat, spray
        w = soldier(S, (3.75, 0.0, 0.3), np.pi, "fall_back", -0.25, 0.0, seed=seed)
        for k in range(4):
            S.add(ellipsoid(w["pelvis"] + (w["chest"] - w["pelvis"]) * (0.3 + 0.2 * k), (0.2, 0.2, 0.04)), "membrane", 0.02)
        spray(S, w["chest"], (0.6, 0.3, 0.6), 14, 1.5, seed + 90, 0.04)
        w2 = soldier(S, (4.45, -1.05, 0.0), 0.0, "prone_reach", rifle=False, seed=seed + 1)
        S.add(ellipsoid((3.9, -1.05, 0.0), (0.9, 0.14, 0.025)), "blood", 0.0, (0.02, 4, seed + 91))
        cc = np.array([3.9, 0.75, 0.32])
        S.add(ellipsoid(cc, (0.85, 0.28, 0.26)), "membrane", 0.0, (0.04, 6, seed + 30))
        for k in range(9):
            x = cc[0] - 0.75 + k * 0.19
            S.chain([np.array([x, 0.45, 0.32]), np.array([x + 0.06, 0.75, 0.6]), np.array([x + 0.1, 1.05, 0.32])], [0.035] * 3, "membrane", 0.01)
        S.add(ellipsoid(cc + (0.5, 0, 0.2), (0.12, 0.12, 0.08)), "skin", 0.02)
        splat(S, cc + (0, 0, -0.3), 0.9, 0.5, seed + 92)
    # Root legs.
    for i in range(5):
        a = 2 * np.pi * i / 5 + 0.3
        hp = bp((np.cos(a) * 0.25, np.sin(a) * 0.25, 0.8))
        ft = np.array([np.cos(a) * 1.15, np.sin(a) * 1.15, 0.03])
        if dead:
            ft = ft * 1.2
        pts = bez(hp, hp + (np.cos(a) * 0.5, np.sin(a) * 0.5, 0.15), ft + (0, 0, 0.45), ft, 5)
        S.roots(list(pts), list(np.linspace(0.22, 0.13, 6)), "root", 1.0, 3, 0.03, (0.015, 8, seed + 40 + i), seed + i)
        for k in range(3):
            aa = a + (k - 1) * 0.5
            d = np.array([np.cos(aa), np.sin(aa), 0])
            S.chain([ft + (0, 0, 0.04), ft + d * 0.2 + (0, 0, 0.06), ft + d * 0.32], [0.06, 0.04, 0.006], "root_dk", 0.015)
    for i in range(5):
        u = (i - 2) * 0.5
        stalk(S, bp((-0.3, u * 0.3, 1.5 + 0.15 * i)), lean @ np.array([-1.0, u * 0.4, 0.6]), 0.35 + 0.2 * hn(i, 50, seed),
              seed, i, "fungus", "spore", 0.05, 0.06, i == 3)
    pores(S, [bp((0.28 * np.cos(2.1 * i), 0.28 * np.sin(2.1 * i), 1.2 + 0.2 * i)) for i in range(6)], 0.03, 0.05, seed)
    if dead:
        burst(S, bp((0.1, 0, 2.0)), 1.3, 34, seed + 60)

    def paint(V):
        veins(V, ["fungus"], 2.6, 0.86, "flesh", seed + 1)
        p = V["p"]
        blend(V, np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 3, 3, seed + 2) - 0.6) * 3, 0, 1) * np.isin(V["mat"], ["fungus"]) * 0.6, "ychitin")
        if pose in ("special", "attack"):
            from blight_sdf import blood as bl
            bl(V, (3.4, 0, 0.4), 0.9, seed + 3, strength=0.8)

    return S, paint
