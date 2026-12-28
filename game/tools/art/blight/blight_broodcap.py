"""BROODCAP (Fungal Horror, elite tier, carrier). Spec: bigger than a tank; a giant walking mushroom cap on a forest
of root-legs; under the cap its gills hang heavy with half-grown Gnashers in sacs; slow and steady; tramples; very
tough; when it dies the cap collapses and the sacs burst, releasing half-grown Gnashers; Drop Brood: on command it
releases a pack of Gnashers behind enemy lines."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins

SACS = [(3.0 * np.cos(a), 3.0 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 11)[:-1]] + \
       [(1.9 * np.cos(a + 0.4), 1.9 * np.sin(a + 0.4)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]]


def build(pose="idle", seed=101):
    S = Sculpt((-5.4, -5.4, -0.05), (6.4 if pose == "attack" else 5.4, 5.4, 8.8), 0.034)
    dead = pose == "death"
    if not dead:
        S.roots([np.array([0, 0, 1.3]), np.array([0.05, 0, 2.8]), np.array([-0.05, 0, 4.3]), np.array([0, 0, 5.9])],
                [1.0, 0.9, 0.82, 0.85], "black", 0.5, 5, 0.12, (0.08, 1.8, seed), seed)
        S.add(ellipsoid((0, 0, 4.7), (1.5, 1.5, 0.14)), "black_hi", 0.1, (0.06, 3, seed + 1))
        S.add(ellipsoid((0, 0, 6.15), (4.2, 4.2, 1.35)), "black", 0.15, (0.13, 1.1, seed + 2))
        S.add(ellipsoid((0, 0, 5.25), (4.15, 4.15, 1.05)), "gill", 0.25, None, "c")
        for i in range(44):
            a = 2 * np.pi * i / 44
            R = rot(a, 0.25, 0)
            S.add(ellipsoid((np.cos(a) * 2.6, np.sin(a) * 2.6, 5.45), (1.6, 0.045, 0.45), R), "gill", 0.04, (0.02, 4, seed + 10 + i))
        for i, (x, y) in enumerate(SACS):
            torn = pose == "special" and i % 2 == 0
            rim = np.hypot(x, y) > 2.5
            top = np.array([x, y, 5.15 if rim else 5.6])
            sc = np.array([x * 1.06, y * 1.06, (3.4 if rim else 4.1) - 0.35 * hn(i, 1, seed)])
            S.chain([top, (top + sc) / 2 + (0.05, 0, 0), sc + (0, 0, 0.5)], [0.1, 0.08, 0.12], "flesh", 0.05)
            if torn:
                for k in range(4):
                    a = 2 * np.pi * k / 4 + hn(i, k, seed)
                    S.add(ellipsoid(sc + (np.cos(a) * 0.3, np.sin(a) * 0.3, 0.05), (0.32, 0.18, 0.04), rot(a, 0.9, 0)), "membrane", 0.03)
                S.chain([sc + (0, 0, -0.1), sc + (0.05, 0, -1.2), sc + (0.1, 0, -2.6)], [0.05, 0.035, 0.03], "slime", 0.02)
            else:
                S.add(ellipsoid(sc, (0.48, 0.48, 0.62)), "membrane", 0.1, (0.03, 5, seed + 30 + i))
                S.add(ellipsoid(sc + (0, 0, -0.45), (0.13, 0.13, 0.1)), "glow", 0.04)
        for i in range(9):
            a = 2 * np.pi * i / 9 + 0.3
            r = 1.0 + 1.6 * hn(i, 50, seed)
            stalk(S, (np.cos(a) * r, np.sin(a) * r, 7.4 - r * r * 0.07), (np.cos(a) * 0.4, np.sin(a) * 0.4, 1.0),
                  1.0 + 0.6 * hn(i, 51, seed), seed, i, "black_hi", "ychitin", 0.17, 0.2, i == 4)
        pores(S, [np.array([np.cos(i * 0.9) * (1 + 0.25 * i), np.sin(i * 0.9) * (1 + 0.25 * i), 7.45 - 0.07 * (1 + 0.25 * i) ** 2]) for i in range(10)],
              0.08, 0.14, seed)
        for i in range(12):
            a = 2 * np.pi * i / 12 + 0.13
            hp = np.array([np.cos(a) * 0.85, np.sin(a) * 0.85, 1.7])
            kn = np.array([np.cos(a) * 2.4, np.sin(a) * 2.4, 2.2])
            ft = np.array([np.cos(a) * 3.5, np.sin(a) * 3.5, 0.05])
            if pose == "attack" and i == 11:
                ft = np.array([4.55, -1.6, 0.14])
                kn = np.array([np.cos(a) * 3.0, np.sin(a) * 2.9, 2.6])
            if pose == "attack" and i == 0:
                kn = np.array([np.cos(a) * 3.2, np.sin(a) * 2.6, 3.2])
                ft = np.array([5.0, 0.55, 1.9])
            pts = np.concatenate([bez(hp, hp + (kn - hp) * 0.5 + (0, 0, 0.6), kn, kn, 3)[:-1], bez(kn, kn, ft + (0, 0, 0.9), ft, 3)])
            S.roots(list(pts), list(np.linspace(0.42, 0.24, len(pts))), "black", 0.9, 3, 0.08, (0.05, 2.5, seed + 60 + i), seed + i)
            d = np.array([np.cos(a), np.sin(a), 0])
            for k in range(3):
                aa = (k - 1) * 0.55
                dd = np.array([d[0] * np.cos(aa) - d[1] * np.sin(aa), d[0] * np.sin(aa) + d[1] * np.cos(aa), 0])
                S.chain([ft + (0, 0, 0.1), ft + dd * 0.4 + (0, 0, 0.15), ft + dd * 0.7 + (0, 0, -0.04)], [0.16, 0.1, 0.02], "black_hi", 0.04)
    else:
        S.add(ellipsoid((1.6, 0.4, 1.4), (3.6, 3.5, 1.4), rot(0.3, -0.55, 0.25)), "black", 0.0, (0.12, 1.2, seed + 2))
        S.add(ellipsoid((2.1, 0.5, 0.75), (3.5, 3.4, 0.85), rot(0.3, -0.55, 0.25)), "gill", 0.15, None, "c")
        S.roots([np.array([-0.6, 0, 0.6]), np.array([-1.8, -0.3, 0.7]), np.array([-3.0, -0.4, 0.6])], [0.95, 0.9, 0.85], "black", 0.4, 5, 0.1,
                (0.07, 2, seed), seed)
        for i in range(12):
            a = 2 * np.pi * i / 12
            hp = np.array([-3.0 + np.cos(a) * 0.5, -0.4 + np.sin(a) * 0.5, 0.6])
            ft = hp + np.array([np.cos(a) * 1.8, np.sin(a) * 1.8, -0.55])
            S.roots([hp, (hp + ft) / 2 + (0, 0, 0.5), ft], [0.35, 0.3, 0.22], "black", 0.6, 3, 0.06, (0.04, 3, seed + 60 + i), seed + i)
        for i in range(8):
            q = np.array([-1.0 + 4.0 * hn(i, 1, seed), -2.5 + 5.0 * hn(i, 2, seed), 0.08])
            for k in range(4):
                a = 2 * np.pi * k / 4 + hn(i, k, seed)
                S.add(ellipsoid(q + (np.cos(a) * 0.3, np.sin(a) * 0.3, 0), (0.32, 0.2, 0.04), rot(a, 0.15, 0)), "membrane", 0.03)
        burst(S, (1.2, 0.3, 2.4), 2.4, 40, seed + 80, ("spore", "spore", "ychitin"))

    if pose == "attack":
        from blight_gore import chunks, soldier, splat, spray
        soldier(S, (4.7, 0.6, 0.0), 0.2, "supine", rifle=False, seed=seed)
        soldier(S, (4.25, -1.6, 0.0), -0.3, "flat", rifle=False, no_head=True, seed=seed + 1)
        for k, d in enumerate(((1, 0.2, 0.4), (0.3, -1, 0.4), (-0.4, 0.8, 0.5), (0.8, -0.5, 0.7))):
            spray(S, (4.55, -1.6, 0.25), d, 18, 2.6, seed + 70 + k, 0.06)
        splat(S, (4.6, -1.6, 0.0), 1.6, 1.3, seed + 80)
        chunks(S, (4.7, -1.5, 0.0), 1.5, 18, seed + 81)
        soldier(S, (5.6, -0.4, 0.0), 0.5, "fall_back", 0.0, 0.0, seed=seed + 2)
    def paint(V):
        veins(V, ["black", "black_hi"], 0.9, 0.9, "molten", seed + 1, glow=True)
        veins(V, ["black"], 2.2, 0.94, "molten_hot", seed + 2, glow=True)
        p = V["p"]
        mem = np.isin(V["mat"], ["membrane"])
        emb = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 3.5, 3, seed + 3) - 0.5) * 4, 0, 1)
        blend(V, emb * mem * 0.75, "flesh_dk")
        veins(V, ["membrane"], 3.0, 0.86, "flesh", seed + 4)
        for i, (x, y) in enumerate(SACS):
            if pose == "special" and i % 2 == 0:
                blood(V, (x, y, 3.8), 0.7, seed + 5 + i, strength=0.8)

    return S, paint
