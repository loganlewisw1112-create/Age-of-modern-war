"""SHELFBACK (Fungal Horror, mid tier, frontline). Spec: horse-sized and heavy; a hunched brute plated in
overlapping shelf fungus like armour, two club arms of dense fungal flesh; slow plod that shoulders through fences;
club smashes; plates break off as it takes damage; topples into a mound that keeps puffing spores; Pin: grabs a
light vehicle and holds it. No head or eyes: a gill-lined slit splits the chest.
"""
import numpy as np

from blight_common import burst, dir_rot, drool, pool, pores, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rbox, rot, veins

POSES = {
    "idle": {"pitch": -0.32, "z": 0.0, "dx": 0.0, "roll": 0.0},
    "attack": {"pitch": -0.18, "z": 0.08, "dx": 0.0, "roll": -0.12},
    "special": {"pitch": -0.55, "z": -0.05, "dx": 0.25, "roll": 0.0},
    "death": {"pitch": -1.05, "z": -0.75, "dx": 0.55, "roll": 0.25},
}


def build(pose="idle", seed=41):
    P = POSES[pose]
    hi = 4.2 if pose == "special" else (3.6 if pose == "attack" else 2.8)
    S = Sculpt((-2.0, -2.1, -0.05), (hi, 2.1, 3.6), 0.018)
    B = rot(0.0, P["pitch"], P["roll"])
    piv = np.array([-0.6, 0, 0.95])
    t = np.array([P["dx"], 0, P["z"]])

    def bp(v):
        return B @ (np.asarray(v, float) - piv) + piv + t

    # ---------------------------------------------------------- torso, hump, hind mass
    S.add(ellipsoid(bp((-0.7, 0, 1.0)), (0.62, 0.58, 0.52), B), "fungus", 0.0, (0.05, 3.2, seed))
    S.add(ellipsoid(bp((0.05, 0, 1.45)), (0.98, 0.78, 0.68), B), "fungus", 0.28, (0.06, 2.8, seed + 1))
    S.add(ellipsoid(bp((0.35, 0, 1.85)), (0.72, 0.9, 0.52), B), "fungus", 0.3, (0.07, 3.4, seed + 2))
    # Chest slit: gill ribs, the control glow deep inside, drool.
    slit_c = bp((0.95, 0, 1.4))
    S.add(ellipsoid(slit_c, (0.2, 0.09, 0.45), B), "flesh_dk", 0.05, (0.02, 12, seed + 3), "c")
    for i in range(7):
        z = 1.05 + i * 0.11
        for s in (-1, 1):
            a = bp((0.82, s * 0.07, z))
            b = bp((0.98, s * 0.025, z + 0.03))
            S.chain([a, (a + b) / 2 + B @ np.array([0, s * 0.03, 0.02]), b], [0.035, 0.04, 0.02], "gill" if i % 2 else "flesh", 0.015)
    S.add(ellipsoid(bp((0.78, 0, 1.4)), (0.08, 0.06, 0.3), B), "glow", 0.04)
    for j in range(3):
        drool(S, bp((0.98, (j - 1) * 0.05, 1.08)), 0.2 + 0.1 * j, seed, j, "slime" if j != 1 else "blood", 0.022)
    # ---------------------------------------------------------- shelf-fungus armour: layered brackets, gill undersides
    plates = []
    for row in range(6):
        for k in range(7):
            u = -1.0 + 2.0 * k / 6
            x = -0.85 + row * 0.27 + 0.06 * hn(row, k, seed)
            zc = 1.4 + 0.5 * np.cos(u * 1.2) * (1.0 - abs(x - 0.1) * 0.35)
            yc = 0.82 * u
            if abs(u) > 0.85 and row < 2:
                continue
            n = np.array([0.15, yc, zc - 1.15])
            n /= np.linalg.norm(n)
            c = np.array([x, yc * 0.98, zc]) + n * 0.14
            R = B @ rot(np.arctan2(n[1], 0.6) * 0.4, -0.25 + 0.3 * abs(u), np.arctan2(n[1], n[2]) * 1.05)
            rr = (0.46 + 0.14 * hn(row, k + 9, seed), 0.38 + 0.12 * hn(row, k + 19, seed), 0.06)
            if pose == "death" and hn(row, k + 29, seed) > 0.7:
                continue
            S.add(ellipsoid(bp(c), rr, R), "bone", 0.04, (0.025, 7.0, seed + row * 10 + k))
            plates.append(bp(c))
    # Shoulder and upper-arm brackets.
    # ---------------------------------------------------------- club arms of dense fungal flesh
    clubs = []
    for s in (-1, 1):
        sh = bp((0.45, s * 0.85, 1.7))
        el = bp((0.75, s * 1.2, 1.05))
        wr = bp((1.0, s * 1.08, 0.5))
        cl = np.array([wr[0] + 0.1, wr[1] - s * 0.02, 0.33])
        if pose == "attack" and s > 0:
            el = sh + np.array([0.6, 0.15, 0.15])
            wr = np.array([1.75, 0.45, 0.75])
            cl = np.array([2.05, 0.4, 0.38])
        elif pose == "special":
            el = sh + np.array([0.55, s * 0.25, -0.1])
            wr = np.array([1.75, s * 0.75, 1.55])
            cl = np.array([2.1, s * 0.55, 1.35])
        elif pose == "death":
            el = sh + np.array([0.2, s * 0.6, -0.4])
            wr = np.array([sh[0] + 0.5, sh[1] + s * 0.9, 0.25])
            cl = np.array([wr[0] + 0.3, wr[1] + s * 0.3, 0.3])
        pts = np.concatenate([bez(sh, sh + (el - sh) * 0.5 + (0, 0, 0.12), el, el, 3)[:-1], bez(el, el, wr, cl, 4)])
        S.roots(list(pts), list(np.linspace(0.33, 0.26, len(pts))), "fungus", 0.8, 4, 0.04, (0.025, 6, seed + 50 + s), seed + s)
        d = cl - wr
        Rc = dir_rot(d)
        S.add(ellipsoid(cl, (0.5, 0.42, 0.4), Rc), "fungus", 0.12, (0.07, 4.0, seed + 60 + s))
        for k in range(9):
            q = cl + Rc @ (np.array([hn(k, 1, seed + s), hn(k, 2, seed + s), hn(k, 3, seed + s)]) - 0.5) * np.array([0.8, 0.7, 0.7])
            rr = 0.1 + 0.08 * hn(k, 4, seed + s)
            S.add(ellipsoid(q, (rr, rr, rr)), "black" if k % 3 == 0 else ("bone" if k % 3 == 1 else "ychitin"), 0.06, (0.02, 10, seed + 70 + k))
            if k % 2 == 0:
                tip = q + (q - cl) / np.linalg.norm(q - cl) * 0.32
                S.chain([q, (q + tip) / 2, tip], [0.07, 0.04, 0.008], "bone", 0.02)
        for k in range(3):
            pc = sh + (el - sh) * (0.3 + 0.3 * k) + np.array([0, s * 0.1, 0.15])
            S.add(ellipsoid(pc, (0.3, 0.26, 0.05), B @ rot(0, -0.6, s * 0.9)), "bone", 0.03, (0.02, 8, seed + 80 + k))
        clubs.append(cl)
    # ---------------------------------------------------------- short thick hind root-legs
    for s in (-1, 1):
        hp = bp((-0.75, s * 0.45, 0.85))
        kn = hp + np.array([0.15, s * 0.32, -0.25])
        ft = np.array([hp[0] - 0.1, hp[1] + s * 0.4, 0.03])
        pts = bez(hp, kn, kn, ft, 5)
        S.roots(list(pts), list(np.linspace(0.32, 0.24, len(pts))), "root", 1.0, 3, 0.04, (0.02, 7, seed + 90 + s), seed + 5 + s)
        for k in range(4):
            a = (k - 1.5) * 0.5
            d = np.array([np.cos(a) * 0.6, s * np.sin(a + s * 1.2), 0])
            d /= np.linalg.norm(d)
            S.chain([ft + (0, 0, 0.06), ft + d * 0.25 + (0, 0, 0.08), ft + d * 0.45 + (0, 0, -0.02)], [0.09, 0.06, 0.008], "root_dk", 0.02)
    # ---------------------------------------------------------- spore stalks on the hump (signature) + glow pores
    for i in range(7):
        u = -0.9 + 1.8 * hn(i, 100, seed)
        base = bp((0.1 + 0.4 * hn(i, 101, seed), u * 0.7, 2.25 - 0.25 * u * u))
        up = B @ np.array([-0.4, u * 0.5, 1.0])
        stalk(S, base, up, 0.55 + 0.45 * hn(i, 102, seed), seed + 3, i, "fungus", "spore", 0.07, 0.08, i == 4)
    pores(S, [bp((0.2 + 0.6 * hn(i, 110, seed), (hn(i, 111, seed) - 0.5) * 1.4, 1.95 + 0.25 * hn(i, 112, seed))) for i in range(10)],
          0.035, 0.06, seed + 4)
    # ---------------------------------------------------------- stand-in light vehicle for Pin; death burst
    if pose == "special":
        V = np.array([2.55, 0.0, 0.0])
        S.add(rbox(V + (0, 0, 0.62), (1.15, 0.78, 0.32), 0.08), "metal", 0.0)
        S.add(rbox(V + (-0.25, 0, 1.08), (0.55, 0.66, 0.22), 0.06), "metal", 0.03)
        for sx in (-0.75, 0.75):
            for sy in (-0.8, 0.8):
                S.add(ellipsoid(V + (sx, sy, 0.36), (0.34, 0.14, 0.34)), "black", 0.0)
        pool(S, V + (-0.4, 0, 0), 1.4, 1.1, "blood", seed + 9)
    if pose == "death":
        burst(S, bp((0.0, 0, 2.0)), 1.2, 30, seed + 11)
        for k in range(5):
            q = np.array([-1.2 + 0.9 * hn(k, 1, seed), (hn(k, 2, seed) - 0.5) * 3.0, 0.05])
            S.add(ellipsoid(q, (0.32, 0.26, 0.05), rot(hn(k, 3, seed) * 3, 0.1, 0.1)), "bone", 0.0, (0.02, 7, seed + 120 + k))

    if pose == "attack":
        from blight_gore import chunks, limb, soldier, splat, spray
        soldier(S, (1.55, 0.35, 0.0), 0.2, "flat", rifle=False, no_head=True, seed=seed)
        for k, d in enumerate(((1, 0.3, 0.5), (0.2, 1, 0.5), (-0.3, -1, 0.5), (1, -0.6, 0.6), (0.4, 0.2, 1.0))):
            spray(S, (2.0, 0.4, 0.25), d, 16, 2.2, seed + 20 + k, 0.045)
        splat(S, (2.0, 0.4, 0.0), 1.4, 1.1, seed + 30)
        chunks(S, (2.0, 0.4, 0.0), 1.3, 16, seed + 31)
        w = soldier(S, (2.55, -1.2, 0.75), -0.5, "fall_back", -1.0, 0.35, drop=("arm_r",), seed=seed + 1)
        spray(S, w["sh_r"], (0.3, 0.8, 0.4), 16, 1.8, seed + 32, 0.04)
        limb(S, (2.4, -0.3, 0.07), (2.85, 0.05, 0.06), 0.06)
    def paint(V):
        n = V["n"]
        under = (n[:, 2] < -0.25) & np.isin(V["mat"], ["bone"])
        blend(V, under * 0.95, "gill")
        p = V["p"]
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.6, 3, seed + 6) - 0.62) * 4.0, 0, 1)
        blend(V, crust * np.isin(V["mat"], ["fungus", "fungus_dk", "bone"]) * 0.8, "black")
        veins(V, ["fungus", "fungus_dk"], 2.2, 0.87, "flesh", seed + 7)
        for c in clubs:
            blood(V, c, 0.5, seed + 8, drip=0.4, strength=0.75)
        blood(V, slit_c, 0.5, seed + 10, drip=0.5)

    return S, paint
