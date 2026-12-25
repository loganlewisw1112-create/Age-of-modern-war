"""BROODCAP frame builder for the handoff (derived from the approved concept model blight_broodcap.py).
Frame params: pitch, roll, yaw, z, dx (the stem, cap and hip ring, pivoting at the stem base), legs {i: (dx, dy, lift)}
foot offsets for the 12 root-legs, raise {i: (fx, fy, fz, kz)} absolute foot (and knee height) for a lifted leg,
bend (0..1 knees splay out as the body drops), torn [sac indices] torn open, pulse (sac swell), young [(x, y, z, yaw, s)]
half-grown Gnashers (falling, landing or running), collapsed (True: the concept's collapsed-cap death model),
fx (blight_animfx effects)."""
import numpy as np

import blight_animfx
from blight_common import burst, stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rot, veins

SACS = [(3.0 * np.cos(a), 3.0 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 11)[:-1]] + \
       [(1.9 * np.cos(a + 0.4), 1.9 * np.sin(a + 0.4)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]]

DEF = {"pitch": 0.0, "roll": 0.0, "yaw": 0.0, "z": 0.0, "dx": 0.0, "legs": {}, "raise": {}, "bend": 0.0, "torn": [],
       "pulse": 1.0, "young": [], "collapsed": False, "fx": [], "fxseed": 0}


def young(S, p, yaw, s=1.0, seed=0):
    """A half-grown Gnasher: a wet puffball with a split maw, bone teeth, four stubby root-legs and a control glow."""
    R = rot(yaw)
    p = np.asarray(p, float)

    def w(v):
        return p + R @ (np.asarray(v, float) * s)
    S.add(ellipsoid(w((-0.1, 0, 0.42)), (0.42 * s, 0.33 * s, 0.3 * s), R), "fungus", 0.0, (0.02, 8, seed))
    S.add(ellipsoid(w((0.28, 0, 0.4)), (0.12 * s, 0.05 * s, 0.17 * s), R), "flesh_dk", 0.02, None, "c")
    S.add(ellipsoid(w((0.22, 0, 0.4)), (0.06 * s, 0.03 * s, 0.09 * s), R), "glow", 0.01)
    for k in range(5):
        for e in (-1, 1):
            b = w((0.3, e * 0.06, 0.28 + 0.06 * k))
            S.chain([b, w((0.36, e * 0.01, 0.26 + 0.06 * k))], [0.025 * s, 0.004], "bone", 0.005)
    for fs in (1, -1):
        for e in (-1, 1):
            hp = w((0.15 * fs, e * 0.2, 0.3))
            ft = w((0.35 * fs, e * 0.42, 0.0))
            ft[2] = max(ft[2], p[2])
            S.chain([hp, (hp + ft) / 2 + np.array([0, 0, 0.08 * s]), ft], [0.08 * s, 0.06 * s, 0.04 * s], "root", 0.03)
    S.add(ellipsoid(w((-0.2, 0, 0.66)), (0.07 * s, 0.07 * s, 0.07 * s)), "spore", 0.02)
    S.add(ellipsoid(w((-0.05, 0.12, 0.62)), (0.08 * s,) * 3), "glow", 0.02)


def build_frame(P_in, seed=101):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-5.8, -5.8, -0.05), (6.2, 5.8, 9.3), 0.034)
    for (x, y, z, yw, s) in P["young"]:
        young(S, (x, y, z), yw, s, seed + int(10 * x + 3 * y))
    if P["collapsed"]:
        _collapsed(S, P, seed)
    else:
        _standing(S, P, seed)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    torn = list(P["torn"])
    col = P["collapsed"]

    def paint(V):
        veins(V, ["black", "black_hi"], 0.9, 0.9, "molten", seed + 1, glow=True)
        veins(V, ["black"], 2.2, 0.94, "molten_hot", seed + 2, glow=True)
        p = V["p"]
        mem = np.isin(V["mat"], ["membrane"])
        emb = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 3.5, 3, seed + 3) - 0.5) * 4, 0, 1)
        blend(V, emb * mem * 0.75, "flesh_dk")
        veins(V, ["membrane"], 3.0, 0.86, "flesh", seed + 4)
        for i, (x, y) in enumerate(SACS):
            if i in torn and not col:
                blood(V, (x, y, 3.8), 0.7, seed + 5 + i, strength=0.8)

    return S, paint


def _standing(S, P, seed):
    B = rot(P["yaw"], P["pitch"], P["roll"])
    piv = np.array([0.0, 0.0, 1.3])
    t = np.array([P["dx"], 0.0, P["z"]])

    def bp(v):
        return B @ (np.asarray(v, float) - piv) + piv + t

    S.roots([bp((0, 0, 1.3)), bp((0.05, 0, 2.8)), bp((-0.05, 0, 4.3)), bp((0, 0, 5.9))],
            [1.0, 0.9, 0.82, 0.85], "black", 0.5, 5, 0.12, (0.08, 1.8, seed), seed)
    S.add(ellipsoid(bp((0, 0, 4.7)), (1.5, 1.5, 0.14), B), "black_hi", 0.1, (0.06, 3, seed + 1))
    S.add(ellipsoid(bp((0, 0, 6.15)), (4.2, 4.2, 1.35), B), "black", 0.15, (0.13, 1.1, seed + 2))
    S.add(ellipsoid(bp((0, 0, 5.25)), (4.15, 4.15, 1.05), B), "gill", 0.25, None, "c")
    for i in range(44):
        a = 2 * np.pi * i / 44
        S.add(ellipsoid(bp((np.cos(a) * 2.6, np.sin(a) * 2.6, 5.45)), (1.6, 0.045, 0.45), B @ rot(a, 0.25, 0)), "gill", 0.04,
              (0.02, 4, seed + 10 + i))
    pu = P["pulse"]
    for i, (x, y) in enumerate(SACS):
        rim = np.hypot(x, y) > 2.5
        top = bp((x, y, 5.15 if rim else 5.6))
        sc = bp((x * 1.06, y * 1.06, (3.4 if rim else 4.1) - 0.35 * hn(i, 1, seed)))
        if i in P["torn"]:
            S.chain([top, (top + sc) / 2 + (0.05, 0, 0), sc + (0, 0, 0.5)], [0.1, 0.08, 0.12], "flesh", 0.05)
            for k in range(4):
                a = 2 * np.pi * k / 4 + hn(i, k, seed)
                S.add(ellipsoid(sc + (np.cos(a) * 0.3, np.sin(a) * 0.3, 0.05), (0.32, 0.18, 0.04), rot(a, 0.9, 0)), "membrane", 0.03)
            S.chain([sc + (0, 0, -0.1), sc + (0.05, 0, -1.2), sc + (0.1, 0, -2.6)], [0.05, 0.035, 0.03], "slime", 0.02)
        else:
            S.chain([top, (top + sc) / 2 + (0.05, 0, 0), sc + (0, 0, 0.5)], [0.1, 0.08, 0.12], "flesh", 0.05)
            rr = 0.48 * (pu if i % 2 == 0 else 2.0 - pu)
            S.add(ellipsoid(sc, (rr, rr, 0.62 * rr / 0.48)), "membrane", 0.1, (0.03, 5, seed + 30 + i))
            S.add(ellipsoid(sc + (0, 0, -0.45), (0.16, 0.16, 0.12)), "glow", 0.04)
    for i in range(9):
        a = 2 * np.pi * i / 9 + 0.3
        r = 1.0 + 1.6 * hn(i, 50, seed)
        stalk(S, bp((np.cos(a) * r, np.sin(a) * r, 7.4 - r * r * 0.07)), B @ np.array([np.cos(a) * 0.4, np.sin(a) * 0.4, 1.0]),
              1.0 + 0.6 * hn(i, 51, seed), seed, i, "black_hi", "ychitin", 0.17, 0.2, i == 4)
    xy = []
    for i in range(16):
        a = 2 * np.pi * hn(i, 52, seed)
        r = 0.6 + 3.0 * hn(i, 53, seed)
        q = bp((np.cos(a) * r, np.sin(a) * r, 7.0))
        xy.append((q[0], q[1]))
    blight_animfx.surface_glow(S, xy, 0.13, 0.19, seed + 6, zmin=4.0)
    bend = P["bend"]
    for i in range(12):
        a = 2 * np.pi * i / 12 + 0.13
        hp = bp((np.cos(a) * 0.85, np.sin(a) * 0.85, 1.7))
        off = P["legs"].get(i, (0.0, 0.0, 0.0))
        ft = np.array([np.cos(a) * (3.5 + 0.5 * bend) + off[0] + P["dx"], np.sin(a) * (3.5 + 0.5 * bend) + off[1], 0.05 + off[2]])
        kn = np.array([np.cos(a) * (2.4 + 0.6 * bend) + P["dx"] + off[0] * 0.5, np.sin(a) * (2.4 + 0.6 * bend) + off[1] * 0.5,
                       max(hp[2], 0.8) + 0.5 + off[2] * 0.7 - 0.2 * bend])
        if i in P["raise"]:
            fx, fy, fz, kz = P["raise"][i]
            ft = np.array([fx, fy, fz])
            kn = np.array([(hp[0] + fx) / 2 + 0.3 * np.cos(a), (hp[1] + fy) / 2 + 0.3 * np.sin(a), kz])
        pts = np.concatenate([bez(hp, hp + (kn - hp) * 0.5 + (0, 0, 0.6), kn, kn, 3)[:-1], bez(kn, kn, ft + (0, 0, 0.9), ft, 3)])
        S.roots(list(pts), list(np.linspace(0.42, 0.24, len(pts))), "black", 0.9, 3, 0.08, (0.05, 2.5, seed + 60 + i), seed + i)
        d = np.array([np.cos(a), np.sin(a), 0])
        curl = -0.04 if ft[2] < 0.3 else -0.25
        for k in range(3):
            aa = (k - 1) * 0.55
            dd = np.array([d[0] * np.cos(aa) - d[1] * np.sin(aa), d[0] * np.sin(aa) + d[1] * np.cos(aa), 0])
            S.chain([ft + (0, 0, 0.1), ft + dd * 0.4 + (0, 0, 0.15), ft + dd * 0.7 + (0, 0, curl)], [0.16, 0.1, 0.02], "black_hi", 0.04)


def _collapsed(S, P, seed):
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
    xy = [(1.6 + 3.0 * (hn(i, 70, seed) - 0.5) * 2, 0.4 + 3.0 * (hn(i, 71, seed) - 0.5) * 2) for i in range(14)]
    blight_animfx.surface_glow(S, xy, 0.13, 0.19, seed + 6, zmin=0.5)
