"""DRAGGER (Fungal Horror, weak tier, worker). Spec: bear-sized; a flowing, slime-mould-like mass with dozens of
thick root-tendrils and no fixed shape; fast ooze that squeezes through gaps; weak tendril lash, avoids fights;
spreads into a dead stain when killed; Haul: builds Nests by spreading fungal roots and drags bodies, carcasses,
logs and wounded soldiers back to them."""
import numpy as np

from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins

def build(pose="idle", seed=61):
    S = Sculpt((-2.8, -2.6, -0.05), (3.2, 2.6, 2.2), 0.016)
    flat = pose == "death"
    zs = 0.35 if flat else 1.0
    S.add(ellipsoid((0, 0, 0.4 * zs), (1.1, 0.92, 0.4 * zs)), "slime", 0.0, (0.07, 2.2, seed))
    for i in range(7):
        a = 2 * np.pi * hn(i, 1, seed)
        c = np.array([np.cos(a) * 0.55, np.sin(a) * 0.45, (0.35 + 0.2 * hn(i, 2, seed)) * zs])
        rr = 0.3 + 0.2 * hn(i, 3, seed)
        S.add(ellipsoid(c, (rr * 1.2, rr, rr * 0.75 * zs)), "slime", 0.25, (0.04, 3.5, seed + 10 + i))
    if not flat:
        for i in range(26):   # bubbles and blisters on the surface
            th = 0.4 + 2.3 * hn(i, 20, seed)
            ph = (hn(i, 21, seed)) * np.pi
            c = np.array([-0.95 * np.cos(th), 0.78 * np.sin(th) * np.cos(ph), 0.45 + 0.44 * np.sin(th) * np.sin(ph)])
            rr = 0.04 + 0.08 * hn(i, 22, seed)
            S.add(ellipsoid(c, (rr,) * 3), "slime", 0.03)
            if i % 3 == 0:
                S.add(ellipsoid(c + (0, 0, rr * 0.7), (rr * 0.55,) * 3), "flesh_dk", 0.01, None, "c")
    # Dozens of tendrils pouring outward along the ground: wavy, branching, thick where they leave the body.
    tips = []
    for i in range(18):
        a = 2 * np.pi * i / 18 + (hn(i, 30, seed) - 0.5) * 0.35
        ln = 0.8 + 1.1 * hn(i, 31, seed) + (0.5 if np.cos(a) > 0.5 else 0.0)
        if flat:
            ln *= 1.3
        d = np.array([np.cos(a), np.sin(a) * 0.9, 0.0])
        nrm = np.array([-d[1], d[0], 0.0])
        b = np.array([np.cos(a) * 0.7, np.sin(a) * 0.6, 0.18 * zs])
        pts = [b]
        for k in range(1, 7):
            t = k / 6
            wav = np.sin(t * np.pi * (1.5 + hn(i, 36, seed)) + hn(i, 37, seed) * 6) * 0.22 * t
            pts.append(b + d * ln * t + nrm * wav + np.array([0, 0, 0.12 * (1 - t) * zs + 0.04]))
        if pose == "attack" and i in (1, 17):
            top = np.array([1.3, (i % 3 - 1) * 0.35, 1.5 + 0.3 * hn(i, 34, seed)])
            pts = list(bez(b + (0.1, 0, 0.15), b + (0.7, 0, 0.6), top + (-0.2, 0, -0.3), top, 6)) + [top + (0.25, 0.1, -0.15)]
        r0 = 0.16 + 0.06 * hn(i, 35, seed)
        S.chain(pts, list(np.linspace(r0, 0.035, len(pts))), "slime" if i % 5 else "root", 0.08, (0.02, 7, seed + 40 + i))
        if pose != "attack" or i not in (0, 1, 17):
            for bnk in range(2):
                j = 2 + 2 * bnk
                if j >= len(pts) - 1:
                    continue
                side = 1 if (i + bnk) % 2 else -1
                bd = d * 0.5 + nrm * side * 0.8
                e2 = pts[j] + bd * (0.35 + 0.3 * hn(i, 38 + bnk, seed)) + np.array([0, 0, -0.02])
                S.chain([pts[j], (pts[j] + e2) / 2 + nrm * side * 0.05, e2], [0.07, 0.05, 0.02], "slime", 0.04)
        tips.append(pts[-1])
    # Glowing network nodes (control glow) and short spore stalks.
    pores(S, [np.array([-0.6 + 1.2 * hn(i, 50, seed), (hn(i, 51, seed) - 0.5) * 1.1, 0.78 * zs]) for i in range(9)], 0.04, 0.07, seed)
    if not flat:
        for i in range(4):
            stalk(S, (-0.4 + 0.5 * hn(i, 60, seed), (hn(i, 61, seed) - 0.5) * 0.8, 0.85), (-0.2, 0.3 * (i - 1.5), 1.0),
                  0.4 + 0.25 * hn(i, 62, seed), seed, i, "fungus", "spore", 0.055, 0.06)
    if pose == "special":
        # Haul: a log and a bloody carcass dragged in tendril coils.
        S.add(rcone((-1.6, -0.9, 0.22), (-1.4, 1.1, 0.24), 0.22, 0.2), "wood", 0.0, (0.02, 6, seed + 70))
        S.add(ellipsoid((-1.9, 0.2, 0.28), (0.55, 0.32, 0.26), rot(0.4)), "flesh", 0.05, (0.06, 5, seed + 71))
        S.add(ellipsoid((-2.25, 0.35, 0.3), (0.2, 0.16, 0.16)), "bone", 0.04, (0.02, 9, seed + 72))
        for k in range(5):
            y = -0.8 + 0.4 * k
            S.chain(list(bez((-0.7, y * 0.4, 0.3), (-1.2, y, 0.6), (-1.5, y, 0.5), (-1.55, y, 0.2), 5)),
                    [0.08, 0.07, 0.06, 0.05, 0.05, 0.05], "slime", 0.04)

    if pose == "attack":
        from blight_gore import soldier, splat, spray
        w = soldier(S, (1.25, -0.75, 1.1), -0.9, "fall_back", -1.25, 0.2, rifle=False, seed=seed)
        a, b = np.array([0.55, -0.35, 0.35]), w["chest"] + np.array([0.0, 0, -0.04])
        tip = b + (b - a) / np.linalg.norm(b - a) * 0.7
        S.chain([a, (a + b) / 2 + (0, 0, 0.05), b, tip], [0.15, 0.12, 0.08, 0.008], "slime", 0.04)
        spray(S, tip, (0.6, -0.4, 0.5), 16, 1.6, seed + 80, 0.04)
        spray(S, b, (0.5, -0.6, -0.3), 10, 1.0, seed + 81, 0.035)
        w2 = soldier(S, (2.55, 0.75, 0.0), 0.25, "prone_reach", rifle=False, seed=seed + 1)
        for f in ("ft_l", "ft_r"):
            p = w2[f]
            S.chain([np.array([0.8, 0.45, 0.2]), (np.array([0.8, 0.45, 0.2]) + p) / 2 + (0, 0, 0.1), p], [0.1, 0.07, 0.05], "slime", 0.04)
            for k in range(3):
                S.add(ellipsoid(p + np.array([0.05 * k, 0, 0.02]), (0.04, 0.1, 0.1)), "slime", 0.02)
        S.add(ellipsoid((1.7, 0.6, 0.0), (1.1, 0.16, 0.025), rot(0.25)), "blood", 0.0, (0.02, 4, seed + 82))
        splat(S, (1.55, -0.3, 0.0), 0.6, 0.5, seed + 83)
    def paint(V):
        veins(V, ["slime"], 2.2, 0.82, "flesh", seed + 1)
        veins(V, ["slime"], 4.6, 0.9, "flesh_dk", seed + 2)
        p = V["p"]
        blend(V, np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 2.5, 3, seed + 3) - 0.55) * 3, 0, 1) * np.isin(V["mat"], ["slime"]) * 0.6, "spore")
        if flat:
            blend(V, np.isin(V["mat"], ["slime"]) * 0.55, "root")
        if pose == "special":
            blood(V, (-1.9, 0.2, 0.3), 0.9, seed + 4, strength=0.9)

    return S, paint
