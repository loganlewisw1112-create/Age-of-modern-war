"""GNASHER (Fungal Horror, weak tier, horde). Spec: a squat, wet puffball body with no eyes, split by a vertical
mouth lined with hardened spore-spines and raw red gill folds; loping on thick root-limbs; bites tear chunks.
Redo brief (owner, 2026-12-11): smooth high detail, scarier silhouette, more gore, slime and texture.
Silhouette: low front, swollen knobby back bristling with crooked spore stalks, a maw that splits the whole
front, long hooked fangs, spider-splayed jointed root-legs with hooked claws.
"""
import numpy as np

from blight_sdf import (Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins)

def _dir_rot(d):
    """Rotation whose local x axis points along d."""
    d = np.asarray(d, float)
    d = d / np.linalg.norm(d)
    up = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([0, 1.0, 0])
    y = np.cross(up, d)
    y /= np.linalg.norm(y)
    z = np.cross(d, y)
    return np.stack([d, y, z], 1)


DEF = {"open": 0.38, "pitch": -0.1, "roll": 0.0, "yaw": 0.0, "z": 0.95, "dx": 0.0, "dy": 0.0, "sway": 0.0, "dead": 0.0,
       "legs": {}, "fx": []}


def build_frame(P_in, seed=3):
    """One animation frame. P: open (maw), pitch, roll, yaw (body twist), z, dx, dy (body offset, m), sway (spore
    stalks), dead (0..1 legs folding up), legs {(fs, s): (dx, dy, lift)} foot offsets from the planted stance (m),
    fx: in-cell effects [("blood", x, y, z, power), ("chunks", ...), ("dust", x, y), ("burst", r), ("pool", r)]."""
    P = dict(DEF)
    P.update(P_in)
    pose = "frame"
    lo = (-2.6 + min(P["dx"], 0.0) - 0.4, -2.3, -0.05)
    hi = (3.3 + max(P["dx"], 0.0) + 0.6, 2.3, 2.7 + max(P["z"] - 0.95, 0.0))
    S = Sculpt(lo, hi, 0.016)
    B = rot(P["yaw"], P["pitch"], P["roll"])
    t = np.array([P["dx"], P["dy"], P["z"]])

    def bp(v):
        return B @ np.asarray(v, float) + t

    hinge = np.array([-0.62, 0.0, 0.0])
    op = P["open"]

    def lobe(s, v):
        """Lobe-local point (hinge frame) -> world."""
        return bp(hinge + rot(s * op) @ np.asarray(v, float))

    # ---------------------------------------------------------- body masses
    S.add(ellipsoid(bp((-0.45, 0, 0.5)), (0.86, 0.66, 0.68), B), "fungus", 0.0, (0.08, 3.2, seed))
    S.add(ellipsoid(bp((-0.9, 0, 0.02)), (0.62, 0.56, 0.56), B), "fungus", 0.22, (0.05, 3.6, seed + 1))
    for s in (-1, 1):
        R = B @ rot(s * op) @ rot(0.0, -0.12)
        S.add(ellipsoid(lobe(s, (1.08, s * 0.36, 0.0)), (1.08, 0.5, 0.72), R), "fungus", 0.2, (0.038, 4.6, seed + 2 + s))
    # The maw: a vertical slot splitting the whole front, wider toward the lips.
    Bt = B.T

    def slot(X, Y, Z):
        qx = Bt[0, 0] * (X - t[0]) + Bt[0, 1] * (Y - t[1]) + Bt[0, 2] * (Z - t[2])
        qy = Bt[1, 0] * (X - t[0]) + Bt[1, 1] * (Y - t[1]) + Bt[1, 2] * (Z - t[2])
        qz = Bt[2, 0] * (X - t[0]) + Bt[2, 1] * (Y - t[1]) + Bt[2, 2] * (Z - t[2])
        w = 0.035 + (0.1 + op * 0.9) * np.clip((qx + 0.2) / 1.5, 0, 1)
        d = np.abs(qy) - w
        e = np.sqrt(((qx - 0.55) / 1.15) ** 2 + (qy / 1.0) ** 2 + (qz / 0.6) ** 2) - 1.0
        return np.maximum(np.maximum(d, e * 0.6), -(qx + 0.3))

    c = bp((0.6, 0, 0))
    S.add((slot, (c - 1.4, c + 1.4)), "flesh_dk", 0.03, None, "c")
    # Throat, gill ribs, the control glow deep inside.
    S.add(ellipsoid(bp((0.1, 0, 0.0)), (0.85, 0.12 + op * 0.25, 0.5), B), "flesh_dk", 0.06, (0.02, 9.0, seed + 5))
    for i in range(10):
        x = -0.25 + i * 0.13
        hz = 0.5 - abs(x - 0.3) * 0.3
        for s in (-1, 1):
            y0 = s * (0.05 + op * 0.25 * np.clip((x + 0.2) / 1.5, 0, 1) + 0.03 * hn(i, s, seed))
            pts = bez(bp((x, y0, hz)), bp((x + 0.14, y0 * 1.5, hz * 0.4)), bp((x + 0.14, y0 * 1.5, -hz * 0.4)),
                      bp((x, y0, -hz)), 6)
            S.chain(pts, [0.03, 0.045, 0.055, 0.055, 0.055, 0.045, 0.03], "gill" if i % 2 == 0 else "flesh", 0.02)
    S.add(ellipsoid(bp((0.05, 0, 0.0)), (0.28, 0.08 + op * 0.12, 0.34), B), "glow", 0.05)
    # ---------------------------------------------------------- lips: two rows of hooked spines, gum glow pores
    lips = {}
    for s in (-1, 1):
        lips[s] = []
        for i in range(15):
            psi = -1.25 + i * 2.55 / 14
            base_l = np.array([1.08 + 1.08 * 0.82 * np.cos(psi), s * 0.08, 0.72 * 0.84 * np.sin(psi)])
            base = lobe(s, base_l)
            lips[s].append(base)
            ln = (0.3 + 0.36 * hn(i, 7 + s, seed)) * (1.25 if i in (5, 9) else 1.0)
            jit = (hn(i, 17 + s, seed) - 0.5) * 0.22
            broken = hn(i, 27 + s, seed) > 0.82
            if hn(i, 37 + s, seed) > 0.12:
                tip = lobe(s, base_l + (0.05 + jit * 0.4, -s * ln * (0.55 if broken else 1.0), -0.06 * np.sin(psi) - 0.03 + jit))
                mid = lobe(s, base_l + (0.16, -s * ln * 0.5, 0.04 * np.sin(psi) + jit * 0.5))
                S.chain(bez(base, mid, mid, tip, 4), [0.066, 0.054, 0.04, 0.03 if broken else 0.022, 0.024 if broken else 0.008],
                        "bone", 0.012)
            b2 = lobe(s, base_l + (-0.13, s * 0.02, 0.0))
            t2 = lobe(s, base_l + (-0.06, -s * ln * 0.55, -0.05))
            S.chain([b2, (b2 + t2) / 2, t2], [0.032, 0.02, 0.006], "ychitin", 0.01)
            if i % 2 == 0:
                S.add(ellipsoid(lobe(s, base_l + (-0.04, s * 0.06, 0.0)), (0.05, 0.05, 0.05)), "glow", 0.01)
        # Long fangs top and bottom of each lip, hooking into the maw.
        for psi, sz in ((1.05, 1.0), (-0.95, 0.85)):
            bl = np.array([1.08 + 1.08 * 0.7 * np.cos(psi), s * 0.12, 0.72 * 0.9 * np.sin(psi)])
            pts = bez(lobe(s, bl), lobe(s, bl + (0.35 * sz, -s * 0.05, -0.15 * np.sign(psi) * sz)),
                      lobe(s, bl + (0.55 * sz, -s * 0.2, -0.4 * np.sign(psi) * sz)),
                      lobe(s, bl + (0.4 * sz, -s * 0.3, -0.55 * np.sign(psi) * sz)), 6)
            S.chain(pts, [0.095, 0.088, 0.076, 0.058, 0.04, 0.022, 0.008], "bone", 0.02)
    for j in range(7):
        s_ = -1 if j % 2 else 1
        q = lips[s_][2 + j * 2 % 12] + rot(0) @ np.array([0.06, -s_ * 0.18, -0.05])
        rr = 0.06 + 0.05 * hn(j, 120, seed)
        S.add(ellipsoid(q, (rr, rr * 0.8, rr * 0.7)), "flesh" if j % 3 else "blood", 0.02, (0.02, 20, seed + 120 + j))
    # Slime strands across the maw.
    for j in range(8):
        a, b = lips[-1][2 + j], lips[1][min(14, 2 + j + int(hn(j, 1, seed) * 3))]
        sag = np.array([0.06, 0.0, -0.12 - 0.12 * hn(j, 2, seed)])
        pts = bez(a, a + (b - a) * 0.3 + sag, a + (b - a) * 0.7 + sag, b, 5)
        S.chain(pts, [0.016, 0.011, 0.009, 0.009, 0.011, 0.016], "slime", 0.008)
    for j in range(5):
        s_ = -1 if j % 2 else 1
        a = lips[s_][1 + j] + np.array([0.05, -s_ * 0.1, 0.0])
        gnd = np.array([a[0] + 0.15 + 0.1 * hn(j, 140, seed), a[1] * 0.8, 0.02])
        pts = bez(a, a + np.array([0.08, 0, -0.25]), gnd + np.array([0.0, 0, 0.3]), gnd, 6)
        S.chain(pts, [0.024, 0.016, 0.012, 0.011, 0.012, 0.018, 0.04], "slime" if j % 3 else "blood", 0.01)
    for i in range(12):
        th = 0.3 + 1.6 * hn(i, 160, seed)
        ph = 0.5 * np.pi + (hn(i, 161, seed) - 0.5) * 2.2
        v = np.array([-0.45, 0, 0.5]) + np.array([-0.86 * np.cos(th), 0.66 * np.sin(th) * np.cos(ph), 0.68 * np.sin(th) * np.sin(ph)])
        rr = 0.035 + 0.03 * hn(i, 162, seed)
        S.add(ellipsoid(bp(v), (rr, rr, rr)), "glow", 0.015)
    # ---------------------------------------------------------- skin: pustules, burst pits, ragged flaps
    for cl in range(9):
        th = 0.4 + 2.2 * hn(cl, 1, seed)
        ph = 0.5 * np.pi + (hn(cl, 2, seed) - 0.5) * 2.6
        cc = np.array([-0.45, 0, 0.42]) + np.array([-0.82 * np.cos(th), 0.64 * np.sin(th) * np.cos(ph),
                                                   0.6 * np.sin(th) * np.sin(ph)]) * 0.97
        for j in range(5):
            o = (np.array([hn(cl, 10 + j, seed), hn(cl, 20 + j, seed), hn(cl, 30 + j, seed)]) - 0.5) * 0.3
            rr = 0.035 + 0.06 * hn(cl, 40 + j, seed)
            p = bp(cc + o)
            S.add(ellipsoid(p, (rr, rr, rr * 0.9)), "ychitin" if j % 2 else "spore", 0.02, (0.008, 30, seed + j))
            if j % 2 == 0:
                S.add(ellipsoid(p + B @ np.array([0, 0, rr * 0.8]), (rr * 0.6,) * 3), "flesh_dk", 0.01, None, "c")
            if j == 1:
                S.add(ellipsoid(p + B @ np.array([0, 0, rr * 0.2]), (0.03, 0.03, 0.03)), "glow", 0.01)
    # Burst boils over the lobes: open red craters.
    for i in range(10):
        s_ = -1 if i % 2 else 1
        th = 0.5 + 2.0 * hn(i, 101, seed)
        ph = 0.5 * np.pi - s_ * (0.2 + 1.3 * hn(i, 102, seed))
        v = np.array([1.08 - 1.08 * np.cos(th), s_ * 0.36 + 0.5 * np.sin(th) * np.cos(ph), 0.72 * np.sin(th) * np.sin(ph)])
        c0 = lobe(s_, v)
        rr = 0.035 + 0.075 * hn(i, 103, seed) ** 2
        S.add(ellipsoid(c0, (rr * 1.25, rr * 1.1, rr * 1.0)), "ychitin", 0.04, (0.016, 22, seed + 130 + i))
        S.add(ellipsoid(c0 + (c0 - bp((0.4, 0, 0))) * 0.07, (rr * 0.85,) * 3), "flesh_dk", 0.02, (0.01, 30, seed + 150 + i), "c")
        if i % 3 == 0:
            S.add(ellipsoid(c0 - (c0 - bp((0.4, 0, 0))) * 0.02, (rr * 0.45,) * 3), "spore", 0.01)
    for s in (-1, 1):
        for j in range(4):
            psi = -0.2 - 0.5 * hn(j, 50 + s, seed)
            th = 0.6 + 0.35 * j
            v = np.array([1.08 - 1.08 * np.cos(th + 0.6), s * (0.36 + 0.5 * 0.92), 0.72 * np.sin(psi)])
            R = B @ rot(s * op) @ rot(s * 0.2, -0.9, s * (0.4 + 0.3 * hn(j, 52, seed)))
            S.add(ellipsoid(lobe(s, v), (0.2, 0.025, 0.15 + 0.06 * hn(j, 53, seed)), R), "fungus_dk", 0.03,
                  (0.02, 9, seed + 60 + j))
    # ---------------------------------------------------------- spore stalks (signature 2), root glow (signature 1)
    for i in range(12):
        th = 0.35 + 1.5 * hn(i, 60, seed)
        ph = 0.5 * np.pi + (hn(i, 61, seed) - 0.5) * 1.5
        base_l = np.array([-0.45, 0, 0.42]) + np.array([-0.82 * np.cos(th), 0.64 * np.sin(th) * np.cos(ph),
                                                       0.6 * np.sin(th) * np.sin(ph)]) * 0.94
        h = 0.5 + 0.6 * hn(i, 62, seed)
        broken = i % 5 == 3
        if broken:
            h *= 0.4
        pts = [base_l]
        for k in range(1, 5):
            jit = (np.array([hn(i, 70 + k, seed), hn(i, 80 + k, seed), 0.5]) - 0.5) * 0.16
            pts.append(base_l + np.array([-0.14 * k / 4 + P["sway"] * h * (k / 4) ** 2 * (0.7 + 0.6 * hn(i, 63, seed)),
                                          (ph - np.pi / 2) * 0.12 * k / 4, h * k / 4]) + jit)
        W = [bp(p) for p in pts]
        S.chain(W, [0.075, 0.058, 0.048, 0.042, 0.038], "fungus", 0.025, (0.012, 18, seed + i))
        if not broken:
            d = W[-1] - W[-2]
            S.add(ellipsoid(W[-1] + d / np.linalg.norm(d) * 0.08, (0.16, 0.075, 0.075), _dir_rot(d)), "spore", 0.02,
                  (0.012, 26, seed + 90 + i))
            if i % 3 == 0:
                side = W[2] + np.array([0.15, 0.1 * (hn(i, 3, seed) - 0.5), 0.12])
                S.chain([W[2], (W[2] + side) / 2, side], [0.025, 0.018, 0.01], "fungus_dk", 0.01)
        S.add(ellipsoid(W[0], (0.085, 0.085, 0.055)), "glow", 0.02)
    for i in range(8):
        x = -1.15 + i * 0.22
        zt = 0.5 + 0.68 * np.sqrt(max(0.0, 1 - ((x + 0.45) / 0.86) ** 2))
        b0 = bp((x, 0.0, zt - 0.06))
        tip = bp((x - 0.12, (hn(i, 5, seed) - 0.5) * 0.15, zt + 0.22 + 0.2 * hn(i, 6, seed)))
        S.chain([b0, (b0 + tip) / 2 + B @ np.array([0.03, 0, 0]), tip], [0.09, 0.05, 0.008], "ychitin", 0.04, (0.012, 20, seed + 30 + i))
    # ---------------------------------------------------------- legs: spider-splayed, jointed, gnarled; hooked claws
    feet = []
    for fs in (1, -1):
        for s in (-1, 1):
            sh = bp((0.45 * fs, s * 0.45, -0.12))
            off = P["legs"].get((fs, s), (0.0, 0.0, 0.0))
            ft = np.array([1.3 * fs + off[0] + P["dx"], s * 1.5 + off[1], 0.03 + off[2]])
            el = sh + np.array([0.3 * fs, s * 0.55, 0.3])
            dd = P["dead"]
            if dd > 0:   # legs fold up toward the body as it dies
                fold = sh + np.array([-0.15 * fs, s * 0.35, 0.75])
                ft = ft * (1 - dd) + fold * dd
                el = el * (1 - dd) + (sh + np.array([0.3 * fs, s * 0.55, 0.65])) * dd
            wr = ft + (el - ft) * 0.3 + np.array([0.0, s * 0.08, 0.2])
            pts = np.concatenate([bez(sh, (sh + el) / 2 + (0, 0, 0.1), el, el, 3)[:-1], bez(el, el, wr, wr, 2)[:-1],
                                  bez(wr, wr, ft, ft, 2)])
            radii = list(np.linspace(0.3, 0.15, len(pts)))
            S.roots(list(pts), radii, "root", 1.3, 3, 0.03, (0.02, 7.0, seed + int(10 + fs * 3 + s)), seed + int(fs * 5 + s))
            S.add(ellipsoid(el, (0.22, 0.22, 0.2)), "root", 0.07, (0.035, 8, seed + 20))
            S.add(ellipsoid(wr, (0.17, 0.17, 0.15)), "root", 0.06, (0.03, 8, seed + 21))
            dxy = np.array([0.5 * fs, s * 0.9, 0.0])
            dxy /= np.linalg.norm(dxy)
            curl = -0.12 if off[2] > 0.05 else -0.03
            for k in range(3):
                a = (k - 1) * 0.6
                d = np.array([dxy[0] * np.cos(a) - dxy[1] * np.sin(a), dxy[0] * np.sin(a) + dxy[1] * np.cos(a), 0])
                tip = ft + d * 0.38 + (0, 0, curl)
                S.chain([ft + (0, 0, 0.04), ft + d * 0.2 + (0, 0, 0.09), tip, tip + d * 0.07 + (0, 0, -0.06)],
                        [0.085, 0.06, 0.03, 0.008], "root_dk", 0.015)
            feet.append(ft)
    # ---------------------------------------------------------- in-cell effects (no victims in the game sheets)
    from blight_gore import chunks, spray
    for e in P["fx"]:
        if e[0] == "blood":
            _, x, y, z, pw = e
            spray(S, bp((x, y, z)), (0.6, 0.35, 0.8), 18, pw, seed + 7, 0.045)
            spray(S, bp((x, y, z)), (0.5, -0.45, 0.7), 14, pw * 0.85, seed + 8, 0.04)
        elif e[0] == "chunks":
            _, x, y, n = e
            chunks(S, np.array([bp((x, y, 0))[0], bp((x, y, 0))[1], 0.0]), 0.8, n, seed + 9)
        elif e[0] == "dust":
            _, x, y = e
            for k in range(14):
                a_ = 6.28 * hn(k, 1, seed)
                r_ = 0.5 + 0.9 * hn(k, 2, seed)
                q = np.array([x + np.cos(a_) * r_, y + np.sin(a_) * r_ * 0.8, 0.08 + 0.5 * hn(k, 3, seed)])
                rr = 0.07 + 0.08 * hn(k, 4, seed)
                S.add(ellipsoid(q, (rr, rr, rr)), "dirt", 0.0)
        elif e[0] == "burst":
            _, br, n = e
            for k in range(n):
                d = np.array([hn(k, 1, seed) - 0.5, hn(k, 2, seed) - 0.5, hn(k, 3, seed) * 0.9])
                d /= np.linalg.norm(d)
                p = bp((-0.3, 0, 0.5)) + d * br * (0.5 + 0.5 * hn(k, 4, seed))
                rr = 0.06 + 0.12 * hn(k, 5, seed)
                S.add(ellipsoid(p, (rr, rr, rr * 0.85)), "spore" if k % 4 else "flesh_dk", 0.0, (0.02, 18, seed + k))
        elif e[0] == "pool":
            _, pr = e
            gp = bp((0.4, 0, 0))
            gp[2] = 0.0
            S.add(ellipsoid(gp + np.array([0, 0, -0.015]), (pr * 1.3, pr * 1.05, 0.06)), "blood", 0.0, (0.008, 4, seed + 99))
    mouth = bp((1.35, 0, -0.1))

    def paint(V):
        veins(V, ["fungus", "fungus_dk"], 2.4, 0.86, "flesh", seed + 3)
        veins(V, ["fungus"], 5.5, 0.93, "flesh_dk", seed + 4)
        p = V["p"]
        nz = fbm(p[:, 0], p[:, 1], p[:, 2], 3.0, 3, seed + 6)
        blend(V, np.clip((nz - 0.62) * 3.0, 0, 1) * np.isin(V["mat"], ["fungus"]) * 0.5, "ychitin")
        blood(V, mouth, 0.85, seed + 8, drip=0.35)
        blood(V, bp((1.0, 0, 0.0)), 0.45, seed + 9, strength=1.0 if P["open"] > 0.2 else 0.6)
        for ft in feet[:2]:
            blood(V, ft + (0.1, 0, 0.1), 0.3, seed + 10, strength=0.8)
        slick = np.isin(V["mat"], ["flesh", "flesh_dk", "gill", "slime", "blood", "bone"])
        V["rough"] = np.where(slick, np.minimum(V["rough"], 0.12), V["rough"])

    return S, paint
