"""GNAWROOT (Fungal Horror, elite tier, siege). Spec: a car-sized black-crusted fungal trunk with molten veins and
roots as thick as arms spreading far underground; slow, roots itself and stays; sends roots under buildings,
walls and bunker floors in range, cracking foundations and rotting them from below; tough but cannot move while
rooted; the roots wither when it dies, leaving cracked ground; Undermine: the building it is eating collapses."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rbox, rcone, rot, veins


def build(pose="idle", seed=111):
    far = 5.6 if pose in ("attack", "special") else 4.0
    S = Sculpt((-4.0, -4.0, -0.05), (far, 4.0, 3.9), 0.02)
    dead = pose == "death"
    k = 0.8 if dead else 1.0
    S.roots([np.array([0, 0, 0.0]), np.array([0.05, 0.05, 0.9]), np.array([-0.05, 0, 1.8]), np.array([0.1, -0.05, 2.6])],
            [0.95 * k, 0.78 * k, 0.66 * k, 0.6 * k], "black", 0.7, 6, 0.1, (0.05, 3.5, seed), seed)
    S.add(ellipsoid((0.05, 0, 2.55), (0.75 * k, 0.72 * k, 0.4)), "black", 0.2, (0.08, 3.0, seed + 1))
    if not dead:
        for i in range(3):   # glowing fissures split the trunk
            a = 2 * np.pi * i / 3 + 0.5
            S.add(ellipsoid((np.cos(a) * 0.72, np.sin(a) * 0.72, 1.3 + 0.2 * i), (0.08, 0.08, 0.5), rot(a)), "molten_hot", 0.04, None, "c")
        for i in range(7):
            a = 2 * np.pi * i / 7
            c = np.array([np.cos(a) * 0.65, np.sin(a) * 0.65, 2.5 + 0.2 * hn(i, 1, seed)])
            S.add(ellipsoid(c, (0.5, 0.36, 0.07), rot(a, -0.3, 0)), "black_hi", 0.04, (0.03, 6, seed + 10 + i))
        for i in range(6):
            a = 2 * np.pi * i / 6 + 0.25
            stalk(S, (np.cos(a) * 0.35, np.sin(a) * 0.35, 2.85), (np.cos(a) * 0.5, np.sin(a) * 0.5, 1.0), 0.7 + 0.5 * hn(i, 20, seed),
                  seed, i, "black_hi", "ychitin", 0.1, 0.11, i == 2)
        pores(S, [np.array([np.cos(i * 1.1) * 0.75, np.sin(i * 1.1) * 0.72, 0.6 + 0.25 * i]) for i in range(8)], 0.05, 0.08, seed)
    # Roots as thick as arms, arching out and diving into the ground.
    wall = pose in ("attack", "special")
    for i in range(13):
        a = 2 * np.pi * i / 13 + (hn(i, 30, seed) - 0.5) * 0.25
        d = np.array([np.cos(a), np.sin(a), 0])
        ln = 2.6 + 0.9 * hn(i, 31, seed)
        r0 = (0.32 + 0.1 * hn(i, 32, seed)) * (0.65 if dead else 1.0)
        pts = [d * 0.75 + (0, 0, 0.45), d * 1.5 + (0, 0, 0.5 + 0.2 * hn(i, 33, seed)), d * (ln * 0.75) + (0, 0, 0.18), d * ln + (0, 0, -0.25)]
        if wall and abs(a) < 0.6:
            y = np.sin(a) * 1.4
            pts = [d * 0.75 + (0, 0, 0.45), np.array([1.8, y * 0.6, 0.8]), np.array([3.1, y, 1.6]), np.array([3.7, y, 2.35]),
                   np.array([4.3, y, 2.1]), np.array([4.5, y, 0.9 if pose == "attack" else 0.5])]
            r0 *= 0.85
        S.chain(pts, list(np.linspace(r0, 0.1, len(pts))), "black", 0.08, (0.03, 4.0, seed + 40 + i))
        for b in range(2):
            j = 1 + b
            if j >= len(pts) - 1:
                continue
            nrm = np.array([-d[1], d[0], 0]) * (1 if (i + b) % 2 else -1)
            e = pts[j] + d * 0.5 + nrm * 0.6 + (0, 0, -0.5)
            S.chain([pts[j], (pts[j] + e) / 2 + (0, 0, 0.1), e], [r0 * 0.5, r0 * 0.35, 0.05], "black", 0.04)
    if wall:
        if pose == "attack":
            S.add(rbox((4.1, 0, 1.15), (0.35, 1.9, 1.15), 0.04), "concrete", 0.0)
            for c in range(6):
                y = -1.5 + 0.6 * c
                S.add(rbox((3.78, y, 0.8 + 0.6 * hn(c, 1, seed)), (0.06, 0.025, 0.5), 0.01, rot(0, 0, 0.4 * (hn(c, 2, seed) - 0.5))), "black", 0.0, None, "c")
        else:
            for c, (y, tilt, h) in enumerate(((-1.25, 0.35, 0.9), (0.05, -0.5, 0.7), (1.3, 0.25, 0.95))):
                S.add(rbox((4.2 + 0.25 * c, y, h * 0.5 + 0.15), (0.35, 0.6, h), 0.04, rot(0.2 * c, tilt, 0.15 * (c - 1))), "concrete", 0.0)
            for i in range(18):
                q = np.array([3.6 + 1.6 * hn(i, 1, seed), -2.0 + 4.0 * hn(i, 2, seed), 0.1])
                sz = 0.08 + 0.16 * hn(i, 3, seed)
                S.add(rbox(q, (sz, sz * 0.8, sz * 0.6), 0.02, rot(hn(i, 4, seed) * 3, hn(i, 5, seed), 0)), "concrete", 0.0)
            burst(S, (4.3, 0, 1.0), 1.2, 16, seed + 70, ("concrete", "dirt"))
    if pose == "attack":
        from blight_gore import soldier, splat, spray
        w = soldier(S, (5.0, 0.55, 0.55), -0.8, "fall_back", 0.1, 0.0, seed=seed)
        a, b = np.array([5.15, 0.6, -0.3]), w["chest"]
        tip = b + (b - a) / np.linalg.norm(b - a) * 0.9
        S.chain([a, (a + b) / 2 + (0.05, 0, 0), b, tip], [0.22, 0.17, 0.12, 0.01], "black", 0.04)
        spray(S, tip - (tip - b) * 0.3, (0.3, 0.4, 0.9), 18, 2.0, seed + 90, 0.045)
        spray(S, b, (0.6, 0.2, -0.2), 12, 1.2, seed + 91, 0.04)
        splat(S, (5.1, 0.6, 0.0), 0.7, 0.5, seed + 92)
        w2 = soldier(S, (5.0, -1.2, 0.0), -0.2, "supine", rifle=False, seed=seed + 1)
        p = w2["ft_r"]
        S.chain([np.array([4.55, -1.0, -0.1]), np.array([4.7, -1.1, 0.25]), p + (0, 0, 0.08), p + (0.1, 0.1, 0.0)], [0.14, 0.11, 0.08, 0.02], "black", 0.03)
        S.add(ellipsoid((5.4, -1.2, 0.0), (0.5, 0.3, 0.025)), "blood", 0.0)
    if dead:
        for i in range(10):
            a = 2 * np.pi * hn(i, 60, seed)
            dd = 1.0 + 2.2 * hn(i, 61, seed)
            S.add(ellipsoid((np.cos(a) * dd, np.sin(a) * dd, 0.0), (0.7, 0.08, 0.03), rot(a + 1.2)), "black", 0.0)
        S.add(ellipsoid((0, 0, 0.0), (2.6, 2.4, 0.03)), "dirt", 0.0, (0.03, 2, seed + 62))

    def paint(V):
        if not dead:
            veins(V, ["black", "black_hi"], 1.4, 0.9, "molten", seed + 1, glow=True)
            veins(V, ["black"], 3.4, 0.94, "molten_hot", seed + 2, glow=True)
        else:
            p = V["p"]
            blend(V, np.isin(V["mat"], ["black"]) * 0.45, "root")
            veins(V, ["black"], 1.4, 0.9, "slurry_dk", seed + 1)

    return S, paint
