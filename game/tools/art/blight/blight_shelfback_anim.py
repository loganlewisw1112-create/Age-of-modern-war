"""SHELFBACK frame builder for the handoff (derived from the approved concept model blight_shelfback.py).
Frame params: pitch, roll, yaw, z, dx, dy (body), arms {s: key | (key1, key2, t)} (club-arm poses, s = -1 left, +1 right),
hind {s: (dx, dy, lift)} (hind-foot offsets), lost (0..1 share of shelf plates broken off), sway (spore stalks),
fx (blight_animfx effects). No victims are sculpted: the previews composite the game's own sprites."""
import numpy as np

import blight_animfx
from blight_common import dir_rot, drool, pores, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rot, veins

DEF = {"pitch": -0.32, "roll": 0.0, "yaw": 0.0, "z": 0.0, "dx": 0.0, "dy": 0.0, "arms": {}, "hind": {}, "lost": 0.0,
       "sway": 0.0, "fx": []}


def _arm(key, s, sh, bp, W):
    """Club-arm pose -> (elbow, wrist, club centre), world."""
    if key == "rest":
        wr = bp((1.0, s * 1.08, 0.5))
        return bp((0.75, s * 1.2, 1.05)), wr, np.array([wr[0] + 0.1, wr[1] - s * 0.02, 0.33])
    if key == "plant_f":
        wr = bp((1.45, s * 1.05, 0.6))
        return bp((0.95, s * 1.18, 1.2)), wr, np.array([wr[0] + 0.12, wr[1], 0.33])
    if key == "plant_b":
        wr = bp((0.62, s * 1.1, 0.45))
        return bp((0.5, s * 1.22, 1.0)), wr, np.array([wr[0] + 0.05, wr[1], 0.33])
    if key == "lift":
        wr = bp((1.2, s * 1.1, 0.95))
        return bp((0.85, s * 1.2, 1.3)), wr, np.array([wr[0] + 0.15, wr[1], wr[2] - 0.12])
    if key == "raise":
        return sh + (0.0, s * 0.3, 0.55), sh + (-0.3, s * 0.22, 1.2), sh + (-0.5, s * 0.12, 1.6)
    if key == "smash":
        return sh + (0.6, s * 0.15, 0.15), W(1.75, s * 0.45, 0.75), W(2.05, s * 0.4, 0.38)
    if key == "hammer":
        return sh + (0.55, s * 0.1, 0.25), W(1.8, s * 0.55, 1.45), W(2.12, s * 0.48, 1.18)
    if key == "grab":
        return sh + (0.55, s * 0.25, -0.1), W(1.75, s * 0.8, 1.45), W(2.05, s * 0.9, 1.12)
    if key == "brace":
        return sh + (0.45, s * 0.25, -0.45), W(1.35, s * 0.5, 0.95), W(1.5, s * 0.22, 1.3)
    if key == "dead":
        wr = np.array([sh[0] + 0.5, sh[1] + s * 0.9, 0.25])
        return sh + (0.2, s * 0.6, -0.4), wr, np.array([wr[0] + 0.3, wr[1] + s * 0.3, 0.3])
    raise KeyError(key)


def build_frame(P_in, seed=41):
    P = dict(DEF)
    P.update(P_in)
    dx = P["dx"]
    S = Sculpt((-2.4 + min(dx, 0.0), -2.7, -0.05), (4.4 + max(dx, 0.0), 2.7, 4.3), 0.02)
    B = rot(P["yaw"], P["pitch"], P["roll"])
    piv = np.array([-0.6, 0, 0.95])
    t = np.array([dx, P["dy"], P["z"]])

    def bp(v):
        return B @ (np.asarray(v, float) - piv) + piv + t

    def W(x, y, z):
        return np.array([x + dx, y + P["dy"], z])

    # ---------------------------------------------------------- torso, hump, hind mass
    S.add(ellipsoid(bp((-0.7, 0, 1.0)), (0.62, 0.58, 0.52), B), "fungus", 0.0, (0.05, 3.2, seed))
    S.add(ellipsoid(bp((0.05, 0, 1.45)), (0.98, 0.78, 0.68), B), "fungus", 0.28, (0.06, 2.8, seed + 1))
    S.add(ellipsoid(bp((0.35, 0, 1.85)), (0.72, 0.9, 0.52), B), "fungus", 0.3, (0.07, 3.4, seed + 2))
    slit_c = bp((0.95, 0, 1.4))
    S.add(ellipsoid(slit_c, (0.2, 0.09, 0.45), B), "flesh_dk", 0.05, (0.02, 12, seed + 3), "c")
    for i in range(7):
        z = 1.05 + i * 0.11
        for s in (-1, 1):
            a = bp((0.82, s * 0.07, z))
            b = bp((0.98, s * 0.025, z + 0.03))
            S.chain([a, (a + b) / 2 + B @ np.array([0, s * 0.03, 0.02]), b], [0.035, 0.04, 0.02], "gill" if i % 2 else "flesh", 0.015)
    S.add(ellipsoid(bp((0.84, 0, 1.4)), (0.12, 0.08, 0.36), B), "glow", 0.04)
    for j in range(3):
        drool(S, bp((0.98, (j - 1) * 0.05, 1.08)), 0.2 + 0.1 * j, seed, j, "slime" if j != 1 else "blood", 0.022)
    # ---------------------------------------------------------- shelf-fungus armour (plates break off with P["lost"])
    for row in range(6):
        for k in range(7):
            u = -1.0 + 2.0 * k / 6
            x = -0.85 + row * 0.27 + 0.06 * hn(row, k, seed)
            zc = 1.4 + 0.5 * np.cos(u * 1.2) * (1.0 - abs(x - 0.1) * 0.35)
            yc = 0.82 * u
            if abs(u) > 0.85 and row < 2:
                continue
            if hn(row, k + 29, seed) > 1.0 - P["lost"]:
                continue
            n = np.array([0.15, yc, zc - 1.15])
            n /= np.linalg.norm(n)
            c = np.array([x, yc * 0.98, zc]) + n * 0.14
            R = B @ rot(np.arctan2(n[1], 0.6) * 0.4, -0.25 + 0.3 * abs(u), np.arctan2(n[1], n[2]) * 1.05)
            rr = (0.46 + 0.14 * hn(row, k + 9, seed), 0.38 + 0.12 * hn(row, k + 19, seed), 0.06)
            S.add(ellipsoid(bp(c), rr, R), "bone", 0.04, (0.025, 7.0, seed + row * 10 + k))
            if P["lost"] > 0 and hn(row, k + 29, seed) > 0.95 - P["lost"]:   # raw scar where a neighbour broke away
                S.add(ellipsoid(bp(c - n * 0.06), (rr[0] * 0.5, rr[1] * 0.5, 0.05), R), "flesh", 0.02, None)
    # Control-glow pores (signature 1, the team mask) dropped onto the hump between the plates, sized to read at 1x.
    xy = []
    for i in range(13):
        lx, ly = -0.7 + 1.5 * hn(i, 113, seed), (hn(i, 114, seed) - 0.5) * 1.5
        q = bp((lx, ly, 2.0))
        xy.append((q[0], q[1]))
    blight_animfx.surface_glow(S, xy, 0.065, 0.095, seed + 4)
    # ---------------------------------------------------------- club arms of dense fungal flesh
    clubs = []
    for s in (-1, 1):
        sh = bp((0.45, s * 0.85, 1.7))
        spec = P["arms"].get(s, "rest")
        if isinstance(spec, str):
            el, wr, cl = _arm(spec, s, sh, bp, W)
        else:
            k1, k2, tt = spec
            A1, A2 = _arm(k1, s, sh, bp, W), _arm(k2, s, sh, bp, W)
            el, wr, cl = [np.asarray(a) * (1 - tt) + np.asarray(b) * tt for a, b in zip(A1, A2)]
        el, wr, cl = np.asarray(el, float), np.asarray(wr, float), np.asarray(cl, float)
        cl[2] = max(cl[2], 0.33)
        pts = np.concatenate([bez(sh, sh + (el - sh) * 0.5 + (0, 0, 0.12), el, el, 3)[:-1], bez(el, el, wr, cl, 4)])
        S.roots(list(pts), list(np.linspace(0.33, 0.26, len(pts))), "fungus", 0.8, 4, 0.04, (0.025, 6, seed + 50 + s), seed + s)
        d = cl - wr
        Rc = dir_rot(d if np.linalg.norm(d) > 1e-3 else np.array([1.0, 0, 0]))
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
        off = P["hind"].get(s, (0.0, 0.0, 0.0))
        ft = np.array([hp[0] - 0.1 + off[0], hp[1] + s * 0.4 + off[1], 0.03 + off[2]])
        kn = (hp + ft) / 2 + np.array([0.2, s * 0.3, 0.1])
        pts = bez(hp, kn, kn, ft, 5)
        S.roots(list(pts), list(np.linspace(0.32, 0.24, len(pts))), "root", 1.0, 3, 0.04, (0.02, 7, seed + 90 + s), seed + 5 + s)
        for k in range(4):
            a = (k - 1.5) * 0.5
            d = np.array([np.cos(a) * 0.6, s * np.sin(a + s * 1.2), 0])
            d /= np.linalg.norm(d)
            S.chain([ft + (0, 0, 0.06), ft + d * 0.25 + (0, 0, 0.08), ft + d * 0.45 + (0, 0, -0.02 + off[2] * 0.3)], [0.09, 0.06, 0.008], "root_dk", 0.02)
    # ---------------------------------------------------------- spore stalks on the hump (signature 2) + glow pores
    for i in range(7):
        u = -0.9 + 1.8 * hn(i, 100, seed)
        base = bp((0.1 + 0.4 * hn(i, 101, seed), u * 0.7, 2.25 - 0.25 * u * u))
        up = B @ np.array([-0.4 + P["sway"], u * 0.5, 1.0])
        stalk(S, base, up, 0.55 + 0.45 * hn(i, 102, seed), seed + 3, i, "fungus", "spore", 0.07, 0.08, i == 4)

    blight_animfx.apply(S, P["fx"], seed)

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
