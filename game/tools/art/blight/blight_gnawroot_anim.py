"""GNAWROOT frame builder for the handoff (derived from the approved concept model blight_gnawroot.py).
Frame params: z, pitch, roll (trunk), lift (0 rooted .. 1 roots lifted off the ground to walk), legs {i: (dx, dy, lift)}
offsets for the 13 root tips, reach (0..1 the three front roots arch out and dive under a target at x 4.4),
heave (front roots thicken and arch higher), impale (x, y, h) a root spike erupting from the ground, pulse
(fissure glow size), wither (0..1 death), fx (blight_animfx effects; concrete debris uses mat "concrete")."""
import numpy as np

import blight_animfx
from blight_common import stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rot, veins

DEF = {"z": 0.0, "pitch": 0.0, "roll": 0.0, "lift": 0.0, "legs": {}, "reach": 0.0, "heave": 0.0, "impale": None, "pulse": 1.0,
       "wither": 0.0, "fx": [], "fxseed": 0, "far": 4.2}


def _trim(pts, prog):
    """The first prog share of a polyline (by segments), interpolating the last point."""
    pts = [np.asarray(p, float) for p in pts]
    L = np.array([np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(pts) - 1)])
    goal = prog * L.sum()
    out = [pts[0]]
    acc = 0.0
    for i, l in enumerate(L):
        if acc + l >= goal:
            out.append(pts[i] + (pts[i + 1] - pts[i]) * max(goal - acc, 0.0) / max(l, 1e-6))
            break
        out.append(pts[i + 1])
        acc += l
    return out


def build_frame(P_in, seed=111):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-4.2, -4.2, -0.05), (max(4.2, P["far"]), 4.2, 4.0), 0.02)
    wd = P["wither"]
    k = 1.0 - 0.2 * wd
    B = rot(0.0, P["pitch"], P["roll"])
    t = np.array([0.0, 0.0, P["z"]])

    def bp(v):
        return B @ np.asarray(v, float) + t

    S.roots([bp((0, 0, 0.0)), bp((0.05, 0.05, 0.9)), bp((-0.05, 0, 1.8)), bp((0.1, -0.05, 2.6))],
            [0.95 * k, 0.78 * k, 0.66 * k, 0.6 * k], "black", 0.7, 6, 0.1, (0.05, 3.5, seed), seed)
    S.add(ellipsoid(bp((0.05, 0, 2.55)), (0.75 * k, 0.72 * k, 0.4)), "black", 0.2, (0.08, 3.0, seed + 1))
    if wd < 0.6:
        pu = P["pulse"] * (1 - wd)
        for i in range(3):
            a = 2 * np.pi * i / 3 + 0.5
            S.add(ellipsoid(bp((np.cos(a) * 0.72, np.sin(a) * 0.72, 1.3 + 0.2 * i)), (0.08 * pu + 0.02, 0.08 * pu + 0.02, 0.5), rot(a)),
                  "molten_hot", 0.04, None, "c")
        for i in range(7):
            a = 2 * np.pi * i / 7
            c = np.array([np.cos(a) * 0.65, np.sin(a) * 0.65, 2.5 + 0.2 * hn(i, 1, seed)])
            S.add(ellipsoid(bp(c), (0.5, 0.36, 0.07), B @ rot(a, -0.3, 0)), "black_hi", 0.04, (0.03, 6, seed + 10 + i))
        for i in range(6):
            a = 2 * np.pi * i / 6 + 0.25
            stalk(S, bp((np.cos(a) * 0.35, np.sin(a) * 0.35, 2.85)), B @ np.array([np.cos(a) * 0.5, np.sin(a) * 0.5, 1.0]),
                  0.7 + 0.5 * hn(i, 20, seed), seed, i, "black_hi", "ychitin", 0.1, 0.11, i == 2)
        xy = []
        for i in range(12):
            a = 2.4 * i
            q = bp((np.cos(a) * 0.55 * hn(i, 40, seed), np.sin(a) * 0.55 * hn(i, 41, seed), 3.0))
            xy.append((q[0], q[1]))
        blight_animfx.surface_glow(S, xy, 0.08, 0.12, seed + 5, zmin=1.5)
        for i in range(8):   # glow pores down the trunk
            a = 1.1 * i
            S.add(ellipsoid(bp((np.cos(a) * 0.8 * k, np.sin(a) * 0.77 * k, 0.6 + 0.25 * i)), (0.085,) * 3), "glow", 0.02)
    # Roots as thick as arms, arching out and diving into the ground (or lifted to walk, or reaching for a target).
    lift = P["lift"]
    for i in range(13):
        a = 2 * np.pi * i / 13 + (hn(i, 30, seed) - 0.5) * 0.25
        d = np.array([np.cos(a), np.sin(a), 0])
        ln = 2.6 + 0.9 * hn(i, 31, seed)
        r0 = (0.32 + 0.1 * hn(i, 32, seed)) * (1.0 - 0.35 * wd)
        off = np.asarray(P["legs"].get(i, (0.0, 0.0, 0.0)), float)
        pts = [bp(d * 0.75 + (0, 0, 0.45)), d * 1.5 + (0, 0, 0.5 + 0.2 * hn(i, 33, seed) + 0.25 * lift) + t * 0.5,
               d * (ln * 0.75) + (0, 0, 0.18 + 0.25 * lift) + off * 0.6, d * ln + (0, 0, -0.25 + 0.35 * lift) + off]
        if wd > 0:
            pts[-1] = pts[-1] + np.array([0, 0, 0.1 * wd])
        front = abs(np.arctan2(np.sin(a), np.cos(a))) < 0.6
        if front and P["reach"] > 0:
            y = np.sin(a) * 1.4
            hv = P["heave"]
            path = [pts[0], np.array([1.8, y * 0.6, 0.75 + 0.3 * hv]), np.array([2.9, y, 1.05 + 0.5 * hv]), np.array([3.8, y, 0.75 + 0.4 * hv]),
                    np.array([4.4, y * 1.05, 0.05]), np.array([4.7, y * 1.1, -0.45])]
            pts = _trim(path, P["reach"])
            r0 *= 0.85 + 0.25 * hv
        S.chain(pts, list(np.linspace(r0, 0.1, len(pts))), "black", 0.08, (0.03, 4.0, seed + 40 + i))
        for b in range(2):
            j = 1 + b
            if j >= len(pts) - 1:
                continue
            nrm = np.array([-d[1], d[0], 0]) * (1 if (i + b) % 2 else -1)
            e = pts[j] + d * 0.5 + nrm * 0.6 + (0, 0, -0.5 + 0.45 * lift)
            S.chain([pts[j], (pts[j] + e) / 2 + (0, 0, 0.1), e], [r0 * 0.5, r0 * 0.35, 0.05], "black", 0.04)
        if lift > 0.3 and not (front and P["reach"] > 0):
            tip = pts[-1]
            for c in range(3):   # root-tip claws that grip the ground while walking
                aa = a + (c - 1) * 0.5
                dd = np.array([np.cos(aa), np.sin(aa), 0])
                S.chain([tip, tip + dd * 0.25 + (0, 0, -0.05), tip + dd * 0.4 + (0, 0, -0.2)], [0.08, 0.05, 0.01], "black_hi", 0.02)
    if P["impale"]:
        x, y, h = P["impale"]
        base = np.array([x - 0.4, y, -0.2])
        tip = np.array([x, y, h])
        S.chain(list(bez(base, base + (0.1, 0, 0.6 * h), tip + (-0.15, 0, -0.4 * h), tip, 6)), list(np.linspace(0.26, 0.02, 7)), "black", 0.04,
                (0.02, 6, seed + 90))
        for j in range(4):
            q = base + (tip - base) * (0.3 + 0.15 * j)
            S.chain([q, q + (0.15, 0.2 * (j % 2 * 2 - 1), 0.25)], [0.06, 0.008], "black_hi", 0.02)
        S.add(ellipsoid((x - 0.35, y, 0.0), (0.6, 0.5, 0.08)), "dirt", 0.04, (0.03, 5, seed + 91))
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        if wd < 0.5:
            veins(V, ["black", "black_hi"], 1.4, 0.9, "molten", seed + 1, glow=True)
            veins(V, ["black"], 3.4, 0.94, "molten_hot", seed + 2, glow=True)
        if wd > 0:
            blend(V, np.isin(V["mat"], ["black"]) * 0.45 * wd, "root")
            veins(V, ["black"], 1.4, 0.9, "slurry_dk", seed + 1)

    return S, paint
