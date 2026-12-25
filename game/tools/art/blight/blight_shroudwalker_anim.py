"""SHROUDWALKER frame builder (handoff), from the approved concept blight_shroudwalker.py (fungal Titan: a vast ribbed body
hidden in a permanent spore fog on six impossibly long stilt-legs; sticky tendrils sweep the ground; parasites cling
to its legs). Fog is not sculpted: FOGS collects soft transparent puffs that the handoff renders as a separate
see-through fog layer over the sprite (<set>_fog.png). Params:
    c (body centre), sway (tendril sway, m), phase, legs {i: (dx, dy, lift)} stilt-foot offsets, stab (None | (x, y, z):
    leg 0's lower leg becomes a bone spike driven to that point), haul [(x, y, z)] tendrils hauling things up into the fog,
    drop [(x, y, z)] parasites dropping off the legs, shroud (0 | radius: the ground-level Shroud fog), collapse (0..1 death),
    fogseed (puff drift per frame), fx, fxseed."""
import numpy as np

import blight_animfx
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone
from blight_titans import paint

FOGS = []
DEF = {"c": (0.0, 0.0, 28.0), "sway": 0.0, "phase": 0.0, "legs": {}, "stab": None, "haul": [], "drop": [], "shroud": 0.0, "collapse": 0.0,
       "fogseed": 0, "fx": [], "fxseed": 0}


def fog(c, r, n, seed, flat=False, dens=None):
    c = np.asarray(c, float)
    for k in range(n):
        a = 6.28 * hn(k, 1, seed)
        d = r * np.sqrt(hn(k, 2, seed))
        z = (hn(k, 3, seed) - 0.5) * (r * 0.3 if flat else r * 0.7)
        rr = 1.6 + 2.2 * hn(k, 4, seed)
        q = c + np.array([np.cos(a) * d, np.sin(a) * d, z])
        g = 1.0 if flat else 1.55
        FOGS.append([float(q[0]), float(q[1]), float(max(q[2], rr * 0.25)), rr * 1.3 * g, rr * 1.3 * g, rr * (0.55 if flat else 0.85) * g,
                     dens if dens is not None else (0.5 if flat else 0.95)])


def build_frame(P_in, seed=631):
    P = dict(DEF)
    P.update(P_in)
    FOGS.clear()
    S = Sculpt((-18.5, -18.5, -0.05), (20.0, 18.5, 38.5), 0.15)
    col = P["collapse"]
    c = np.array(P["c"], float)
    c = c * (1 - col) + np.array([0.0, 0.0, 3.0]) * col
    rz = 3.4 * (1 - col) + 3.2 * col
    S.add(ellipsoid(c, (6.2 + 0.8 * col, 5.2 + 0.8 * col, rz)), "black", 0.0, (0.45, 0.35, seed))
    if col < 0.9:
        for k in range(10):
            x = -5.0 + k * 1.1
            S.add(ellipsoid(c + np.array([x, 0, 2.4 - abs(x) * 0.25]), (0.5, 4.2, 0.6)), "black_hi", 0.6, (0.15, 1.0, seed + 10 + k))
        for k in range(14):
            a = 6.28 * hn(k, 5, seed)
            S.add(ellipsoid(c + np.array([np.cos(a) * 4.0, np.sin(a) * 3.4, -2.6]), (0.7, 0.7, 0.5)), "flesh_dk", 0.2, None, "c")
    for i in range(6):
        a = 6.28 * i / 6 + 0.3
        hip = c + np.array([np.cos(a) * 4.0, np.sin(a) * 3.5, -0.5])
        off = P["legs"].get(i, (0.0, 0.0, 0.0))
        kn = np.array([np.cos(a) * 10.5 + off[0] * 0.5, np.sin(a) * 9.5 + off[1] * 0.5, 34.0 + off[2] * 0.6])
        ft = np.array([np.cos(a) * 15.5 + off[0], np.sin(a) * 14.5 + off[1], 0.2 + off[2]])
        if col > 0:
            kn = kn * (1 - col) + np.array([np.cos(a) * 10, np.sin(a) * 9, 6.0]) * col
            ft = ft * (1 - col) + np.array([np.cos(a + 0.4) * 15, np.sin(a + 0.4) * 14, 0.5]) * col
        S.chain([hip, kn], [1.0, 0.75], "black", 0.3, (0.12, 1.2, seed + 30 + i))
        S.add(ellipsoid(kn, (0.95, 0.95, 0.95)), "black_hi", 0.3)
        if i == 0 and P["stab"] is not None:
            ft = np.asarray(P["stab"], float)
            top = ft + np.array([-0.9, -0.3, 6.0])
            S.chain([kn, top], [0.7, 0.45], "black", 0.25, (0.1, 1.4, seed + 40 + i))
            S.add(rcone(top, ft, 0.3, 0.03), "bone", 0.15)
        else:
            S.chain([kn, kn + (ft - kn) * 0.5, ft], [0.7, 0.55, 0.3], "black", 0.25, (0.1, 1.4, seed + 40 + i))
        for k in range(5):
            q = kn + (ft - kn) * (0.25 + 0.15 * k) + np.array([0.4, 0.3, 0.0])
            S.add(ellipsoid(q, (0.45, 0.35, 0.35)), "ychitin", 0.2, (0.08, 3, seed + 50 + i * 5 + k))
            S.add(ellipsoid(q + np.array([0.3, 0.0, 0.25]), (0.18, 0.18, 0.15)), "glow", 0.0)
    if col < 0.9:
        ph = P["phase"] * 6.28
        for k in range(40):
            a = 6.28 * hn(k, 6, seed)
            r = 4.5 * np.sqrt(hn(k, 7, seed))
            b = c + np.array([np.cos(a) * r, np.sin(a) * r * 0.85, -2.8])
            e = np.array([b[0] + np.cos(a) * 3.0 + P["sway"] * np.sin(ph + k), b[1] + np.sin(a) * 3.0 + P["sway"] * np.cos(ph + k * 0.7),
                          0.3 + 10.0 * hn(k, 8, seed)])
            S.chain(list(bez(b, b + np.array([0.5, 0.3, -8.0]), e + np.array([0.0, 0.4, 6.0]), e, 6)), [0.25, 0.22, 0.2, 0.18, 0.16, 0.14, 0.12], "black", 0.08)
        for i in range(6):
            stalk(S, c + np.array([-3.0 + 1.2 * i, (i % 2 - 0.5) * 3.0, 3.0]), (-0.3, (i % 2 - 0.5), 1.0), 3.0, seed, i, "black_hi", "ychitin", 0.45, 0.5)
    for k in range(10):   # control-glow pores (team mask)
        S.add(ellipsoid(c + np.array([np.cos(k) * 5.0, np.sin(k) * 4.2, 1.2 * (1 - col) + 2.4 * col]), (0.4, 0.4, 0.32)), "glow", 0.08)
    for j, tg in enumerate(P["haul"]):
        tg = np.asarray(tg, float)
        S.chain([tg, tg + np.array([-3.0, 1.0, 12.0]) * 0.5, c + np.array([2.0, 0.5 * j, -2.6])], [0.18, 0.17, 0.2], "black", 0.05)
        S.add(ellipsoid(tg, (0.3, 0.3, 0.3)), "slime", 0.05)
    for (x, y, z) in P["drop"]:
        S.add(ellipsoid((x, y, z), (0.45, 0.35, 0.35)), "ychitin", 0.0, (0.08, 3, seed + int(x * 10)))
        S.add(ellipsoid((x + 0.2, y, z + 0.25), (0.15, 0.15, 0.12)), "glow", 0.0)
    fs = P["fogseed"]
    if col < 0.6:
        fog(c + np.array([0, 0, -0.5]), 8.0, 95, seed + 5 + fs)
    else:
        fog((0, 0, 2.0), 12.0, 40, seed + 5 + fs, flat=True)
    if P["shroud"] > 0:
        fog((8.0, 0.0, 1.5), P["shroud"], int(20 + 50 * P["shroud"] / 12.0), seed + 9 + fs, flat=True)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "fungal")
