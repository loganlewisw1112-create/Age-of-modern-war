"""MELTER (Fungal Horror, elite tier, anti-tank). Spec: a bulbous body that is mostly one huge digestion chamber,
with a gaping funnel-mouth ringed by gills and smoking slurry dripping from it; six root-legs; hard crust in front,
soft chamber behind (weak from the sides and rear); sprays digestive slurry that dissolves tank armour.
Redo brief (owner, 2026-12-11): smooth high detail, scarier silhouette, more gore, slime and texture.
Silhouette: a swollen, sagging, veined sac carried on six spiked crusted legs, a jagged volcanic crust with a ridge
of spikes, and a lamprey funnel full of tooth rings.
"""
import numpy as np

from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins
from blight_gnasher import _dir_rot

POSES = {
    "idle": {"pitch": -0.04, "z": 0.0, "roll": 0.0},
    "attack": {"pitch": -0.1, "z": 0.05, "roll": 0.0},
    "special": {"pitch": -0.06, "z": 0.0, "roll": 0.0},
    "death": {"pitch": -0.1, "z": -0.65, "roll": 0.16},
}


def build(pose="idle", seed=21):
    P = POSES[pose]
    far = 7.4 if pose in ("attack", "special") else 4.4
    S = Sculpt((-3.0, -2.7, -0.05), (far, 2.7, 3.4), 0.021)
    B = rot(0.0, P["pitch"], P["roll"])
    t = np.array([0.0, 0.0, P["z"]])

    def bp(v):
        return B @ np.asarray(v, float) + t

    # ---------------------------------------------------------- the chamber: swollen, sagging, veined, glowing sacs
    S.add(ellipsoid(bp((-0.55, 0, 1.45)), (1.95, 1.25, 1.12), B), "chamber", 0.0, (0.05, 2.4, seed))
    S.add(ellipsoid(bp((-0.75, 0, 0.92)), (1.45, 1.02, 0.62), B), "chamber", 0.35, (0.04, 3.0, seed + 1))
    for i in range(11):
        th = 0.5 + 1.6 * hn(i, 1, seed)
        ph = (hn(i, 2, seed) - 0.5) * 2.0 * np.pi
        c = np.array([-0.55, 0, 1.45]) + np.array([-1.95 * np.cos(th), 1.25 * np.sin(th) * np.cos(ph),
                                                  1.12 * np.sin(th) * np.sin(ph)]) * 0.97
        rr = 0.11 + 0.12 * hn(i, 3, seed)
        S.add(ellipsoid(bp(c), (rr, rr, rr * 0.8)), "glow", 0.06)
    # Raised veins: thin chains over the sac.
    for v in range(14):
        th = 0.3 + 1.9 * hn(v, 10, seed)
        ph = (hn(v, 11, seed) - 0.5) * 2.0 * np.pi
        pts = []
        for k in range(6):
            th2 = th + (hn(v, 20 + k, seed) - 0.5) * 0.5 * k / 5
            ph2 = ph + 0.22 * k
            pts.append(bp(np.array([-0.55, 0, 1.45]) + np.array([-1.95 * np.cos(th2), 1.25 * np.sin(th2) * np.cos(ph2),
                                                                 1.12 * np.sin(th2) * np.sin(ph2)]) * 1.0))
        S.chain(pts, list(np.linspace(0.05, 0.015, 6)), "molten", 0.03)
    if pose == "death":
        gash = ellipsoid(bp((-0.6, -1.15, 1.25)), (1.0, 0.35, 0.22), B @ rot(0.0, 0.0, 0.3))
        S.add(gash, "slurry", 0.06, None, "c")
        S.chain([bp((-0.6, -1.0, 1.1)), bp((-0.5, -1.5, 0.6)), np.array([-0.3, -1.9, 0.05])], [0.25, 0.28, 0.35], "slurry", 0.15)
    # ---------------------------------------------------------- the crust: jagged volcanic armour, spikes, molten cracks
    S.add(ellipsoid(bp((0.8, 0, 1.55)), (1.22, 1.34, 1.05), B), "black", 0.12, (0.09, 2.7, seed + 2))
    for i in range(9):
        th = 1.2 + 1.4 * hn(i, 30, seed)
        ph = 0.35 + 2.4 * hn(i, 31, seed)
        c = np.array([0.8, 0, 1.55]) + np.array([-1.22 * np.cos(th), 1.34 * np.sin(th) * np.cos(ph),
                                                1.05 * np.sin(th) * np.sin(ph)]) * 0.95
        R = B @ rot((ph - np.pi / 2) * 0.6, -0.5 - 0.4 * hn(i, 32, seed), (ph - np.pi / 2) * 0.8)
        S.add(ellipsoid(bp(c), (0.5, 0.42, 0.1), R), "black_hi", 0.05, (0.04, 5.5, seed + 40 + i))
    for i in range(11):
        u = -1.0 + 2.0 * i / 10
        base = np.array([0.55 + 0.35 * np.cos(u * 1.4), 1.1 * u, 2.35 - 0.55 * u * u])
        ln = 0.45 + 0.4 * hn(i, 33, seed)
        tip = base + np.array([-0.35, 0.35 * u, ln])
        S.chain([bp(base), bp(base + (tip - base) * 0.5 + (0.08, 0, 0)), bp(tip)], [0.14, 0.08, 0.012], "black", 0.04,
                (0.02, 9, seed + 60 + i))
    # ---------------------------------------------------------- lamprey funnel: tooth rings, gill flaps, glowing throat
    ax0, ax1 = bp((1.6, 0, 1.3)), bp((2.6, 0, 1.12))
    S.add(rcone(ax0, ax1, 0.6, 1.02), "black", 0.1, (0.03, 6, seed + 3))
    S.add(rcone(bp((1.35, 0, 1.33)), bp((2.85, 0, 1.08)), 0.3, 0.92), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(bp((1.5, 0, 1.3)), (0.32, 0.4, 0.4), B), "slurry", 0.08)
    S.add(ellipsoid(bp((1.42, 0, 1.3)), (0.18, 0.22, 0.22), B), "glow", 0.05)
    axis = (ax1 - ax0) / np.linalg.norm(ax1 - ax0)
    for ring, (x, n, rr) in enumerate(((2.5, 18, 0.84), (2.2, 15, 0.66), (1.9, 12, 0.5))):
        for i in range(n):
            a = 2 * np.pi * (i + 0.5 * ring) / n
            d = np.array([0, np.cos(a), np.sin(a)])
            base = bp(np.array([x, 0, 1.3 - (x - 1.6) * 0.18]) + d * rr)
            tip = bp(np.array([x - 0.2, 0, 1.3 - (x - 1.6) * 0.18]) + d * rr * (0.42 + 0.1 * hn(i, ring, seed)))
            S.chain([base, (base + tip) / 2 + axis * 0.04, tip], [0.06, 0.035, 0.008], "bone", 0.015)
    rim_c = bp((2.62, 0, 1.12))
    for i in range(20):
        a = 2 * np.pi * i / 20
        d = B @ np.array([0, np.cos(a), np.sin(a)])
        c = rim_c + d * 1.25 - axis * 0.12
        Rg = _dir_rot(d)
        S.add(ellipsoid(c, (0.38 + 0.12 * hn(i, 50, seed), 0.15, 0.035), Rg), "gill" if i % 2 else "flesh", 0.06,
              (0.015, 12, seed + 80 + i))
    # Slurry drooling from the lower lip; pool; bubbles.
    for j in range(7):
        a = np.pi * 1.5 + (j - 3) * 0.28
        lip = rim_c + B @ np.array([0.0, np.cos(a), np.sin(a)]) * 0.95
        g = np.array([lip[0] + 0.2 + 0.15 * hn(j, 60, seed), lip[1] * 1.1, 0.03])
        S.chain(list(bez(lip, lip + (0.08, 0, -0.35), g + (0, 0, 0.25), g, 5)), [0.06, 0.04, 0.03, 0.03, 0.035, 0.05], "slurry", 0.03)
    pc, pr = np.array([3.0, 0, 0.0]), (1.1, 0.85)
    if pose == "special":
        pc, pr = np.array([4.4, 0, 0.0]), (2.4, 1.9)
    if pose == "death":
        pc, pr = np.array([0.6, -0.8, 0.0]), (2.6, 2.1)
    S.add(ellipsoid(pc, (pr[0], pr[1], 0.035)), "slurry_dk", 0.0, (0.03, 2.5, seed + 90))
    S.add(ellipsoid(pc + (0, 0, 0.012), (pr[0] * 0.7, pr[1] * 0.7, 0.03)), "slurry", 0.05, (0.02, 3, seed + 91))
    for i in range(14):
        a = 2 * np.pi * hn(i, 70, seed)
        rr = 0.04 + 0.07 * hn(i, 71, seed)
        q = pc + np.array([np.cos(a) * pr[0] * 0.6 * hn(i, 72, seed), np.sin(a) * pr[1] * 0.6 * hn(i, 73, seed), 0.04])
        S.add(ellipsoid(q, (rr, rr, rr * 0.8)), "slurry" if i % 2 else "molten_hot", 0.02)
    if pose == "attack":
        pts = bez(bp((2.75, 0, 1.1)), bp((3.9, 0, 1.6)), np.array([5.1, 0, 1.0]), np.array([5.9, 0, 0.05]), 10)
        S.chain(list(pts), list(np.linspace(0.22, 0.3, 11)), "slurry", 0.1, (0.04, 4, seed + 95))
        for i in range(30):
            tt = hn(i, 1, seed + 7)
            q = pts[int(tt * 9.99)] + (np.array([hn(i, 2, seed), hn(i, 3, seed), hn(i, 4, seed)]) - 0.5) * (0.3 + 0.8 * tt)
            rr = 0.04 + 0.08 * hn(i, 5, seed)
            S.add(ellipsoid(q, (rr,) * 3), "slurry", 0.0)
        S.add(ellipsoid(np.array([5.9, 0, 0.0]), (1.3, 1.1, 0.04)), "slurry", 0.06, (0.03, 3, seed + 96))
    if pose == "special":
        for i in range(24):
            a = 2 * np.pi * hn(i, 1, seed + 3)
            dd = 0.4 + 2.0 * hn(i, 2, seed + 3)
            q = np.array([4.4 + np.cos(a) * dd, np.sin(a) * dd, 0.1 + 0.7 * hn(i, 3, seed + 3)])
            rr = 0.05 + 0.1 * hn(i, 4, seed + 3)
            S.add(ellipsoid(q, (rr,) * 3), "slurry", 0.0)
    if pose == "attack":
        from blight_gore import soldier, spray
        w = soldier(S, (5.45, 0.35, -0.75), 0.6, "fall_back", 0.25, 0.0, rifle=False, legs=False, seed=seed, skull=True, ribs=True)
        w2 = soldier(S, (6.25, -0.95, 0.0), -0.4, "prone_reach", rifle=False, legs=False, seed=seed + 1, skull=False, ribs=True)
        for k in range(10):
            q = np.array([5.3 + 1.3 * hn(k, 1, seed + 5), -1.2 + 2.0 * hn(k, 2, seed + 5), 0.4 + 1.2 * hn(k, 3, seed + 5)])
            rr = 0.1 + 0.1 * hn(k, 4, seed + 5)
            S.add(ellipsoid(q, (rr, rr, rr * 0.8)), "membrane", 0.0)
        S.add(rcone((5.9, 0.9, 0.08), (6.4, 1.3, 0.05), 0.06, 0.05), "bone", 0.0)
        S.add(ellipsoid((6.45, 1.35, 0.06), (0.11, 0.1, 0.1)), "bone", 0.0)
    # ---------------------------------------------------------- six crusted, spiked legs
    for fi, fx in enumerate((0.95, -0.3, -1.55)):
        for s in (-1, 1):
            sh = bp((fx, s * 1.0, 1.05))
            kn = sh + np.array([0.15, s * 0.75, 0.25])
            ft = np.array([sh[0] + 0.35, sh[1] + s * 1.05, 0.03])
            if pose == "death":
                kn = sh + np.array([0.1, s * 0.9, -0.15])
                ft = np.array([sh[0] + 0.5, sh[1] + s * 1.5, 0.03])
            pts = np.concatenate([bez(sh, sh + (0, s * 0.3, 0.25), kn, kn, 3)[:-1], bez(kn, kn, ft + (0, 0, 0.5), ft, 4)])
            S.chain(list(pts), list(np.linspace(0.36, 0.2, len(pts))), "black", 0.06, (0.05, 4.5, seed + 100 + fi * 2 + s))
            S.add(ellipsoid(kn, (0.3, 0.3, 0.28)), "black", 0.08, (0.05, 5, seed + 110))
            sp = kn + np.array([-0.1, s * 0.35, 0.45])
            S.chain([kn, (kn + sp) / 2, sp], [0.12, 0.07, 0.01], "black_hi", 0.03)
            dxy = np.array([0.35, s * 1.0, 0])
            dxy /= np.linalg.norm(dxy)
            for k in range(4):
                a = (k - 1.5) * 0.45
                d = np.array([dxy[0] * np.cos(a) - dxy[1] * np.sin(a), dxy[0] * np.sin(a) + dxy[1] * np.cos(a), 0])
                tip = ft + d * 0.5 + (0, 0, -0.02)
                S.chain([ft + (0, 0, 0.08), ft + d * 0.28 + (0, 0, 0.12), tip], [0.12, 0.07, 0.01], "black_hi", 0.03)
    # ---------------------------------------------------------- spore stalks on the spine (signature 2) + root glow
    for i in range(8):
        x = -2.0 + i * 0.32
        s_ = -1 if i % 2 else 1
        base = np.array([x, s_ * (0.25 + 0.2 * hn(i, 120, seed)), 2.52 - abs(x + 0.55) * 0.18])
        h = 0.6 + 0.5 * hn(i, 121, seed)
        pts = [bp(base)]
        for k in range(1, 5):
            jit = (np.array([hn(i, 130 + k, seed), hn(i, 140 + k, seed), 0.5]) - 0.5) * 0.2
            pts.append(bp(base + np.array([-0.25 * k / 4, s_ * 0.12 * k / 4, h * k / 4]) + jit))
        S.chain(pts, [0.1, 0.08, 0.065, 0.055, 0.05], "black_hi", 0.03, (0.015, 14, seed + 150 + i))
        d = pts[-1] - pts[-2]
        S.add(ellipsoid(pts[-1] + d / np.linalg.norm(d) * 0.12, (0.22, 0.1, 0.1), _dir_rot(d)), "ychitin", 0.03,
              (0.015, 18, seed + 160 + i))
        S.add(ellipsoid(pts[0], (0.14, 0.14, 0.08)), "glow", 0.03)
    mouth = bp((2.7, 0, 1.0))

    def paint(V):
        veins(V, ["chamber"], 1.6, 0.86, "molten", seed + 3, glow=True)
        veins(V, ["black", "black_hi"], 1.9, 0.93, "molten", seed + 4, glow=True)
        veins(V, ["black"], 4.2, 0.95, "molten_hot", seed + 5, glow=True)
        blood(V, mouth, 1.0, seed + 6, drip=0.6, strength=0.7)
        p = V["p"]
        burn = (np.linalg.norm(p[:, :2] - mouth[:2], axis=1) < 1.6) & (p[:, 2] < 0.6) & np.isin(V["mat"], ["black", "black_hi"])
        blend(V, burn * 0.6, "slurry_dk")

    return S, paint
