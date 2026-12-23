"""BLISTER (Fungal Horror, weak tier). Spec: horse-sized, low and wide; a walking see-through sac with spores
swirling inside like yellow smoke, on stubby root-legs; leaks a thin spore haze; any hit punctures it; bursts into a
big spore cloud carried by the wind; the player can detonate it on command."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rot, veins

POSES = {"idle": 0, "attack": 1, "special": 2, "death": 3}


def build(pose="idle", seed=51):
    S = Sculpt((-2.6, -2.4, -0.05), (3.6 if pose == "attack" else 2.6, 2.4, 3.6 if pose == "special" else 2.6), 0.018)
    popped = pose in ("special", "death")
    if not popped:
        S.add(ellipsoid((0, 0, 0.98), (1.2, 0.98, 0.74)), "membrane", 0.0, (0.06, 2.0, seed))
        S.add(ellipsoid((0.05, 0, 0.62), (1.0, 0.84, 0.42)), "membrane", 0.32, (0.04, 2.6, seed + 1))
        for i in range(9):   # spore-packed bulges straining the membrane
            th = 0.5 + 2.1 * hn(i, 1, seed)
            ph = (hn(i, 2, seed) - 0.5) * 3.0 + np.pi / 2
            c = np.array([-1.2 * np.cos(th), 0.98 * np.sin(th) * np.cos(ph), 0.98 + 0.74 * np.sin(th) * np.sin(ph)])
            rr = 0.2 + 0.18 * hn(i, 3, seed)
            S.add(ellipsoid(c, (rr, rr, rr * 0.8)), "membrane", 0.16, (0.03, 6, seed + 10 + i))
        # Puckered vent at the front, leaking haze.
        S.add(ellipsoid((1.18, 0, 0.92), (0.12, 0.14, 0.12)), "flesh_dk", 0.04, None, "c")
        for k in range(10):
            a = 2 * np.pi * k / 10
            S.add(ellipsoid((1.17, 0.16 * np.cos(a), 0.92 + 0.16 * np.sin(a)), (0.05, 0.05, 0.05)), "flesh", 0.04)
        S.add(ellipsoid((1.02, 0, 0.92), (0.06, 0.06, 0.06)), "glow", 0.02)
        haze = 6 if pose == "idle" else 26
        burst(S, (1.7 if pose == "idle" else 2.0, 0, 1.0), 0.5 if pose == "idle" else 1.0, haze, seed + 20)
        for i in range(6):
            u = hn(i, 30, seed) - 0.5
            stalk(S, (-0.35 + 0.5 * hn(i, 31, seed), u * 1.2, 1.66 - u * u * 0.5), (-0.3, u, 1.0), 0.45 + 0.35 * hn(i, 32, seed),
                  seed, i, "fungus", "spore", 0.06, 0.07, i == 2)
        pores(S, [np.array([-0.8 + 1.4 * hn(i, 40, seed), (hn(i, 41, seed) - 0.5) * 1.4, 1.5]) for i in range(8)], 0.03, 0.05, seed)
    else:
        # Torn membrane flaps lying open, the swollen body gone.
        z0 = 0.0 if pose == "death" else 0.35
        for i in range(9):
            a = 2 * np.pi * i / 9 + hn(i, 1, seed) * 0.4
            c = np.array([np.cos(a) * 0.7, np.sin(a) * 0.6, z0 + 0.08])
            R = rot(a, 0.0, 0.0) @ rot(0, -0.25 if pose == "death" else -0.9, 0)
            S.add(ellipsoid(c, (0.55, 0.35, 0.03), R), "membrane", 0.04, (0.03, 6, seed + 50 + i))
        S.add(ellipsoid((0, 0, z0 + 0.12), (0.45, 0.4, 0.14)), "flesh_dk", 0.08, (0.03, 7, seed + 60))
        burst(S, (0.0, 0.0, 1.7 if pose == "special" else 0.9), 2.0 if pose == "special" else 1.4, 60, seed + 70)
    # Six stubby root-legs.
    for i in range(6):
        a = (i - 2.5) * 0.48
        side = -1 if i < 3 else 1
        ang = np.pi / 2 * side + (i % 3 - 1) * 0.6 * side
        hp = np.array([np.cos(ang) * 0.65, np.sin(ang) * 0.6, 0.45 if not popped else 0.2])
        ft = np.array([np.cos(ang) * 1.25, np.sin(ang) * 1.05, 0.03])
        if pose == "death":
            ft = ft * 1.25 + (0, 0, 0.03)
        pts = bez(hp, hp + (ft - hp) * 0.4 + (0, 0, 0.2), ft + (0, 0, 0.25), ft, 5)
        S.roots(list(pts), list(np.linspace(0.2, 0.13, len(pts))), "root", 0.8, 3, 0.03, (0.015, 8, seed + 80 + i), seed + i)
        d = ft[:2] / np.linalg.norm(ft[:2])
        for k in range(3):
            aa = (k - 1) * 0.6
            dd = np.array([d[0] * np.cos(aa) - d[1] * np.sin(aa), d[0] * np.sin(aa) + d[1] * np.cos(aa), 0])
            S.chain([ft + (0, 0, 0.04), ft + dd * 0.18 + (0, 0, 0.06), ft + dd * 0.3], [0.06, 0.04, 0.006], "root_dk", 0.015)

    if pose == "attack":
        from blight_common import stalk as stk
        from blight_gore import soldier, splat, spray
        w = soldier(S, (2.35, -0.55, 0.0), -0.4, "kneel_choke", rifle=False, seed=seed)
        spray(S, w["head"] + np.array([0.1, 0, -0.05]), (0.6, -0.2, -0.4), 14, 1.0, seed + 90, 0.035)
        splat(S, (2.75, -0.6, 0.0), 0.45, 0.35, seed + 91)
        w2 = soldier(S, (2.4, 0.85, 0.0), 0.3, "prone_reach", rifle=False, seed=seed + 1)
        for k in range(4):
            stk(S, w2["chest"] + np.array([-0.05 + 0.08 * k, (k - 1.5) * 0.06, 0.12]), (-0.2, (k - 1.5) * 0.3, 1.0), 0.22 + 0.08 * k,
                seed + 95, k, "fungus", "spore", 0.03, 0.0)
        spray(S, w2["head"] + np.array([0.08, 0, 0]), (1.0, 0.2, -0.2), 12, 0.9, seed + 92, 0.03)
    def paint(V):
        p = V["p"]
        mem = np.isin(V["mat"], ["membrane"])
        sw = fbm(p[:, 0] + fbm(p[:, 0], p[:, 1], p[:, 2], 1.5, 2, seed) * 1.5, p[:, 1], p[:, 2], 2.2, 4, seed + 1)
        blend(V, np.clip((sw - 0.45) * 3.5, 0, 1) * mem * 0.85, "spore")
        dark = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 5.0, 3, seed + 2) - 0.66) * 5, 0, 1)
        blend(V, dark * mem * 0.7, "ychitin")
        veins(V, ["membrane"], 2.6, 0.88, "flesh", seed + 3)

    return S, paint
