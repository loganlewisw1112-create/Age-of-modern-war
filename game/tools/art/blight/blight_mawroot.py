"""MAW ROOT (Fungal Horror, mid tier, ambusher). Spec: a hidden mound that erupts into a car-sized mouth: white
fungal folds that open into a ring of bone-hard tooth petals around a throat leading underground; stays put once
planted; erupts under soldiers or animals and drags them below; invisible until it strikes; collapses into a pit;
Burrow: relocates underground."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins


def build(pose="idle", seed=91):
    S = Sculpt((-3.2, -3.2, -0.05), (3.2, 3.2, 3.2), 0.018)
    # Rot-stained ground patch around it.
    S.add(ellipsoid((0, 0, 0.0), (2.7, 2.5, 0.03)), "dirt", 0.0, (0.03, 2.0, seed))
    if pose in ("idle", "special"):
        sink = -0.3 if pose == "special" else 0.0
        S.add(ellipsoid((0, 0, sink), (1.5, 1.4, 0.6)), "fungus", 0.0, (0.06, 2.6, seed + 1))
        for i in range(8):
            a = 2 * np.pi * i / 8
            R = rot(a, -0.28, 0.0)
            S.add(ellipsoid((np.cos(a) * 0.7, np.sin(a) * 0.7, 0.35 + sink), (0.85, 0.5, 0.16), R), "fungus", 0.06,
                  (0.03, 5, seed + 10 + i))
            S.add(rcone((np.cos(a) * 0.15, np.sin(a) * 0.15, 0.62 + sink), (np.cos(a) * 1.25, np.sin(a) * 1.15, 0.18 + sink),
                        0.035, 0.02), "flesh_dk", 0.01, None, "c")
        for i in range(4):
            stalk(S, (np.cos(i * 1.7) * 0.5, np.sin(i * 1.7) * 0.45, 0.5 + sink), (np.cos(i * 1.7) * 0.3, 0.2, 1.0),
                  0.25 + 0.15 * hn(i, 20, seed), seed, i, "fungus", "spore", 0.045, 0.05)
        if pose == "special":
            for i in range(30):
                a = 2 * np.pi * hn(i, 1, seed)
                dd = 1.45 + 0.4 * hn(i, 2, seed)
                rr = 0.12 + 0.16 * hn(i, 3, seed)
                S.add(ellipsoid((np.cos(a) * dd, np.sin(a) * dd * 0.95, rr * 0.4), (rr, rr, rr * 0.7)), "dirt", 0.05)
    elif pose == "attack":
        # Erupted: a throat collar and a ring of tooth petals thrown open.
        S.add(rcone((0, 0, -0.1), (0, 0, 0.7), 1.05, 0.95), "fungus", 0.0, (0.05, 3.5, seed + 2))
        S.add(rcone((0, 0, -0.4), (0, 0, 1.0), 0.62, 0.78), "flesh_dk", 0.05, None, "c")
        for k in range(14):
            a = 2 * np.pi * k / 14
            d = np.array([np.cos(a), np.sin(a), 0])
            S.chain([d * 0.66 + (0, 0, 0.05), d * 0.6 + (0, 0, 0.4), d * 0.7 + (0, 0, 0.68)], [0.05, 0.06, 0.04], "gill" if k % 2 else "flesh", 0.02)
        S.add(ellipsoid((0, 0, 0.12), (0.4, 0.4, 0.12)), "glow", 0.05)
        for i in range(8):
            a = 2 * np.pi * i / 8
            dirv = np.array([np.cos(a), np.sin(a), 0])
            R = rot(a, 0.6 + 0.12 * hn(i, 30, seed), 0.0)
            ax = R[:, 0]
            c = dirv * 0.95 + (0, 0, 0.55) + ax * 0.75
            S.add(ellipsoid(c, (1.0, 0.6, 0.15), R), "fungus", 0.08, (0.035, 4.5, seed + 40 + i))
            inw = -dirv * 0.95 + np.array([0, 0, -0.3])
            for row in range(4):
                for col in range(3):
                    q = dirv * 0.95 + (0, 0, 0.55) + ax * (0.2 + 0.42 * row) + np.cross(ax, [0, 0, 1.0]) * (col - 1) * 0.28
                    q = q - dirv * 0.12
                    ln = 0.3 + 0.18 * hn(i * 12 + row * 3 + col, 1, seed)
                    S.chain([q, q + inw / np.linalg.norm(inw) * ln * 0.5 + ax * 0.05, q + inw / np.linalg.norm(inw) * ln],
                            [0.055, 0.035, 0.006], "bone", 0.015)
        for i in range(22):
            a = 2 * np.pi * hn(i, 50, seed)
            dd = 1.5 + 1.1 * hn(i, 51, seed)
            rr = 0.08 + 0.14 * hn(i, 52, seed)
            S.add(ellipsoid((np.cos(a) * dd, np.sin(a) * dd, rr + 0.9 * hn(i, 53, seed)), (rr, rr, rr * 0.8)), "dirt", 0.0)
        pores(S, [np.array([np.cos(i) * 1.0, np.sin(i) * 1.0, 0.45]) for i in range(8)], 0.04, 0.06, seed)
    else:
        # Dead: petals collapsed outward, a dark pit where the throat was.
        S.add(ellipsoid((0, 0, 0.0), (1.0, 1.0, 0.05)), "flesh_dk", 0.0)
        S.add(ellipsoid((0, 0, 0.02), (0.75, 0.75, 0.04)), "black", 0.05)
        for i in range(8):
            a = 2 * np.pi * i / 8 + 0.2
            R = rot(a, -0.08, 0.1)
            S.add(ellipsoid((np.cos(a) * 1.55, np.sin(a) * 1.5, 0.1), (0.9, 0.55, 0.1), R), "fungus_dk", 0.05,
                  (0.03, 5, seed + 60 + i))
        burst(S, (0.0, 0.0, 0.6), 0.9, 22, seed + 70)

    if pose == "attack":
        from blight_gore import chunks, limb, soldier, spray
        a0 = 0.43 + np.pi
        rim = np.array([np.cos(a0) * 0.62, np.sin(a0) * 0.62, 0.72])
        R = rot(a0, 0.55, 0.0)
        w = soldier(S, rim + R @ np.array([0.1, 0, 0.12]), a0, "prone_reach", 0.55, 0.0, drop=("leg_l",), rifle=False, seed=seed)
        spray(S, rim + (0, 0, 0.1), (np.cos(a0) * 0.4, np.sin(a0) * 0.4, 1.0), 18, 2.2, seed + 90, 0.045)
        S.add(ellipsoid(rim + R @ np.array([0.5, 0, 0.05]), (0.6, 0.18, 0.03), R), "blood", 0.02)
        for k in range(5):
            a = 2 * np.pi * k / 5
            spray(S, (np.cos(a) * 0.5, np.sin(a) * 0.5, 0.8), (np.cos(a) * 0.9, np.sin(a) * 0.9, 1.0), 8, 2.4, seed + 91 + k, 0.045)
        limb(S, (1.35, -1.05, 0.5), (1.75, -1.45, 0.35), 0.075, leg=True)
        chunks(S, (1.6, 0.6, 0.0), 0.7, 12, seed + 99)
    def paint(V):
        p = V["p"]
        veins(V, ["fungus"], 2.0, 0.86, "flesh", seed + 1)
        veins(V, ["dirt"], 1.6, 0.8, "root", seed + 2)
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.6, 3, seed + 3) - 0.6) * 4, 0, 1)
        blend(V, crust * np.isin(V["mat"], ["fungus", "fungus_dk"]) * 0.8, "black")
        if pose == "attack":
            blood(V, (0, 0, 0.9), 1.4, seed + 4, drip=0.4, strength=0.9)

    return S, paint
