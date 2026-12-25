"""MELTER frame builder for the handoff (derived from the approved concept model blight_melter.py).
Frame params: pitch, roll, yaw, z, dx (body), cs (chamber swell), flare (funnel flare), legs {(fi, s): (dx, dy, lift)}
for the six legs (fi 0 front .. 2 rear, s side), splay (0..1, legs spread flat as in death), gash (0..1, side rupture),
arc (x_end, progress 0..1, width) slurry stream from the funnel to the ground, glob (x, z, r) a flying slurry glob,
drool (0..1), far (x extent of the sculpt box), fx (blight_animfx effects; slurry pools use mat "slurry")."""
import numpy as np

import blight_animfx
from blight_gnasher import _dir_rot
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, hn, rcone, rot, veins

DEF = {"pitch": -0.04, "roll": 0.0, "yaw": 0.0, "z": 0.0, "dx": 0.0, "cs": 1.0, "flare": 1.0, "legs": {}, "splay": 0.0,
       "gash": 0.0, "arc": None, "glob": None, "drool": 1.0, "far": 4.4, "fx": [], "fxseed": 0}


def build_frame(P_in, seed=21):
    P = dict(DEF)
    P.update(P_in)
    far = max(4.4, P["far"])
    S = Sculpt((-3.0 + min(P["dx"], 0), -2.9, -0.05), (far, 2.9, 4.4), 0.021)
    B = rot(P["yaw"], P["pitch"], P["roll"])
    t = np.array([P["dx"], 0.0, P["z"]])
    cs = P["cs"]

    def bp(v):
        return B @ np.asarray(v, float) + t

    # ---------------------------------------------------------- the chamber: swollen, sagging, veined, glowing sacs
    S.add(ellipsoid(bp((-0.55, 0, 1.45)), (1.95 * cs, 1.25 * cs, 1.12 * cs), B), "chamber", 0.0, (0.05, 2.4, seed))
    S.add(ellipsoid(bp((-0.75, 0, 0.92)), (1.45 * cs, 1.02 * cs, 0.62), B), "chamber", 0.35, (0.04, 3.0, seed + 1))
    C0 = np.array([-0.55, 0, 1.45])
    for i in range(11):
        th = 0.5 + 1.6 * hn(i, 1, seed)
        ph = (hn(i, 2, seed) - 0.5) * 2.0 * np.pi
        c = C0 + np.array([-1.95 * np.cos(th), 1.25 * np.sin(th) * np.cos(ph), 1.12 * np.sin(th) * np.sin(ph)]) * 0.97 * cs
        rr = 0.11 + 0.12 * hn(i, 3, seed)
        S.add(ellipsoid(bp(c), (rr, rr, rr * 0.8)), "glow", 0.06)
    for v in range(14):
        th = 0.3 + 1.9 * hn(v, 10, seed)
        ph = (hn(v, 11, seed) - 0.5) * 2.0 * np.pi
        pts = []
        for k in range(6):
            th2 = th + (hn(v, 20 + k, seed) - 0.5) * 0.5 * k / 5
            ph2 = ph + 0.22 * k
            pts.append(bp(C0 + np.array([-1.95 * np.cos(th2), 1.25 * np.sin(th2) * np.cos(ph2), 1.12 * np.sin(th2) * np.sin(ph2)]) * cs))
        S.chain(pts, list(np.linspace(0.05, 0.015, 6)), "molten", 0.03)
    if P["gash"] > 0:
        g = P["gash"]
        S.add(ellipsoid(bp((-0.6, -1.15 * cs, 1.25)), (1.0 * g, 0.35 * g + 0.05, 0.22 * g + 0.03), B @ rot(0.0, 0.0, 0.3)), "slurry", 0.06, None, "c")
        a = bp((-0.6, -1.0 * cs, 1.1))
        S.chain([a, bp((-0.5, -1.5, 0.6)) * np.array([1, 1, 0]) + np.array([0, 0, max(0.3, a[2] * 0.5)]), np.array([-0.3, -1.9 - 0.4 * g, 0.05])],
                [0.12 + 0.13 * g, 0.15 + 0.13 * g, 0.2 + 0.15 * g], "slurry", 0.15)
    # ---------------------------------------------------------- the crust: jagged volcanic armour, spikes
    S.add(ellipsoid(bp((0.8, 0, 1.55)), (1.22, 1.34, 1.05), B), "black", 0.12, (0.09, 2.7, seed + 2))
    for i in range(9):
        th = 1.2 + 1.4 * hn(i, 30, seed)
        ph = 0.35 + 2.4 * hn(i, 31, seed)
        c = np.array([0.8, 0, 1.55]) + np.array([-1.22 * np.cos(th), 1.34 * np.sin(th) * np.cos(ph), 1.05 * np.sin(th) * np.sin(ph)]) * 0.95
        R = B @ rot((ph - np.pi / 2) * 0.6, -0.5 - 0.4 * hn(i, 32, seed), (ph - np.pi / 2) * 0.8)
        S.add(ellipsoid(bp(c), (0.5, 0.42, 0.1), R), "black_hi", 0.05, (0.04, 5.5, seed + 40 + i))
    for i in range(11):
        u = -1.0 + 2.0 * i / 10
        base = np.array([0.55 + 0.35 * np.cos(u * 1.4), 1.1 * u, 2.35 - 0.55 * u * u])
        ln = 0.45 + 0.4 * hn(i, 33, seed)
        tip = base + np.array([-0.35, 0.35 * u, ln])
        S.chain([bp(base), bp(base + (tip - base) * 0.5 + (0.08, 0, 0)), bp(tip)], [0.14, 0.08, 0.012], "black", 0.04, (0.02, 9, seed + 60 + i))
    # ---------------------------------------------------------- lamprey funnel: tooth rings, gill flaps, glowing throat
    fl = P["flare"]
    ax0, ax1 = bp((1.6, 0, 1.3)), bp((2.6, 0, 1.12))
    S.add(rcone(ax0, ax1, 0.6, 1.02 * fl), "black", 0.1, (0.03, 6, seed + 3))
    S.add(rcone(bp((1.35, 0, 1.33)), bp((2.85, 0, 1.08)), 0.3, 0.92 * fl), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(bp((1.5, 0, 1.3)), (0.32, 0.4, 0.4), B), "slurry", 0.08)
    S.add(ellipsoid(bp((1.42, 0, 1.3)), (0.18, 0.22, 0.22), B), "glow", 0.05)
    axis = (ax1 - ax0) / np.linalg.norm(ax1 - ax0)
    for ring, (x, n, rr) in enumerate(((2.5, 18, 0.84), (2.2, 15, 0.66), (1.9, 12, 0.5))):
        rr *= 1.0 + (fl - 1.0) * (1.0 - ring * 0.3)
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
        c = rim_c + d * 1.25 * fl - axis * 0.12
        S.add(ellipsoid(c, (0.38 + 0.12 * hn(i, 50, seed), 0.15, 0.035), _dir_rot(d + axis * (fl - 1.0))), "gill" if i % 2 else "flesh", 0.06,
              (0.015, 12, seed + 80 + i))
    if P["drool"] > 0:
        for j in range(7):
            if hn(j, 61, seed) > P["drool"]:
                continue
            a = np.pi * 1.5 + (j - 3) * 0.28
            lip = rim_c + B @ np.array([0.0, np.cos(a), np.sin(a)]) * 0.95 * fl
            g = np.array([lip[0] + 0.2 + 0.15 * hn(j, 60, seed), lip[1] * 1.1, 0.03])
            S.chain(list(bez(lip, lip + (0.08, 0, -0.35), g + (0, 0, 0.25), g, 5)), [0.06, 0.04, 0.03, 0.03, 0.035, 0.05], "slurry", 0.03)
    if P["arc"]:
        xe, prog, wd = P["arc"]
        m0 = bp((2.75, 0, 1.1))
        pts = bez(m0, m0 + B @ np.array([1.1, 0, 0.55]), np.array([xe - 0.9, 0, 1.2]), np.array([xe, 0, 0.05]), 12)
        n = max(2, int(round(12 * prog)) + 1)
        pts = pts[:n]
        S.chain(list(pts), list(np.linspace(0.2 * wd, 0.28 * wd, n)), "slurry", 0.1, (0.04, 4, seed + 95))
        for i in range(26):
            tt = hn(i, 1, seed + 7) * (n - 1) / 12
            q = pts[min(n - 1, int(tt * 12))] + (np.array([hn(i, 2, seed), hn(i, 3, seed), hn(i, 4, seed)]) - 0.5) * (0.3 + 0.8 * tt)
            rr = 0.04 + 0.07 * hn(i, 5, seed)
            S.add(ellipsoid(q, (rr,) * 3), "slurry", 0.0)
    if P["glob"]:
        gx, gz, gr = P["glob"]
        S.add(ellipsoid((gx, 0, gz), (gr * 1.2, gr, gr * 0.9)), "slurry", 0.0, (0.05, 5, seed + 97))
        for i in range(8):
            q = np.array([gx - 0.3 - 0.4 * hn(i, 1, seed), (hn(i, 2, seed) - 0.5) * 0.4, gz + (hn(i, 3, seed) - 0.5) * 0.5])
            S.add(ellipsoid(q, (0.06 + 0.06 * hn(i, 4, seed),) * 3), "slurry", 0.0)
    # ---------------------------------------------------------- six crusted, spiked legs
    sp_ = P["splay"]
    for fi, fx in enumerate((0.95, -0.3, -1.55)):
        for s in (-1, 1):
            sh = bp((fx, s * 1.0, 1.05))
            off = P["legs"].get((fi, s), (0.0, 0.0, 0.0))
            kn = sh + np.array([0.15, s * 0.75, 0.25]) * (1 - sp_) + np.array([0.1, s * 0.9, -0.15]) * sp_
            ft = np.array([sh[0] + 0.35 + 0.15 * sp_ + off[0], sh[1] + s * (1.05 + 0.45 * sp_) + off[1], 0.03 + off[2]])
            kn = kn + np.array([off[0] * 0.4, 0, off[2] * 0.6])
            pts = np.concatenate([bez(sh, sh + (0, s * 0.3, 0.25), kn, kn, 3)[:-1], bez(kn, kn, ft + (0, 0, 0.5), ft, 4)])
            S.chain(list(pts), list(np.linspace(0.36, 0.2, len(pts))), "black", 0.06, (0.05, 4.5, seed + 100 + fi * 2 + s))
            S.add(ellipsoid(kn, (0.3, 0.3, 0.28)), "black", 0.08, (0.05, 5, seed + 110))
            spk = kn + np.array([-0.1, s * 0.35, 0.45])
            S.chain([kn, (kn + spk) / 2, spk], [0.12, 0.07, 0.01], "black_hi", 0.03)
            dxy = np.array([0.35, s * 1.0, 0])
            dxy /= np.linalg.norm(dxy)
            for k in range(4):
                a = (k - 1.5) * 0.45
                d = np.array([dxy[0] * np.cos(a) - dxy[1] * np.sin(a), dxy[0] * np.sin(a) + dxy[1] * np.cos(a), 0])
                tip = ft + d * 0.5 + (0, 0, -0.02 - off[2] * 0.4)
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
        S.add(ellipsoid(pts[-1] + d / np.linalg.norm(d) * 0.12, (0.22, 0.1, 0.1), _dir_rot(d)), "ychitin", 0.03, (0.015, 18, seed + 160 + i))
        S.add(ellipsoid(pts[0], (0.14, 0.14, 0.08)), "glow", 0.03)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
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
