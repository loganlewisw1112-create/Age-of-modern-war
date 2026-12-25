"""DRIFTER frame builder (handoff), from the approved concept blight_drifter.py: a floating spore gas-bag trailing tendrils.
Params: c (bag centre), sc (bag swell), sway (tendril trail, m), burst (0 | radius: the bag has burst, spores fly), fx, fxseed."""
import numpy as np

import blight_animfx
from blight_common import burst
from blight_flyers import paint
from blight_sdf import Sculpt, ellipsoid, hn, rot

DEF = {"c": (0, 0, 3.4), "sc": 1.0, "sway": 0.0, "burst": 0.0, "fx": [], "fxseed": 0}


def build_frame(P_in, seed=531):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-3.2, -3.2, -0.05), (3.6, 3.2, 6.2), 0.016)
    c = np.array(P["c"], float)
    if P["burst"] > 0:
        for k in range(8):
            a = 6.28 * k / 8
            S.add(ellipsoid(c + (np.cos(a) * 0.6, np.sin(a) * 0.6, -0.1), (0.55, 0.3, 0.02), rot(a, -0.5, 0)), "membrane", 0.0)
        burst(S, c, P["burst"], 40, seed + 9)
        for k in range(4):
            S.add(ellipsoid(c + (np.cos(k * 1.6) * P["burst"] * 0.4, np.sin(k * 1.6) * P["burst"] * 0.4, 0.1), (0.08,) * 3), "glow", 0.0)
    else:
        sc = P["sc"]
        S.add(ellipsoid(c, (0.95 * sc, 0.9 * sc, 0.85 * sc)), "membrane", 0.0, (0.04, 2.5, seed))
        for k in range(6):
            a = 6.28 * hn(k, 1, seed)
            q = c + np.array([np.cos(a) * 0.4, np.sin(a) * 0.4, (hn(k, 2, seed) - 0.5) * 0.6]) * sc
            S.add(ellipsoid(q, (0.25, 0.25, 0.25)), "spore", 0.2)
        sw = P["sway"]
        for k in range(12):
            a = 6.28 * k / 12
            b = c + np.array([np.cos(a) * 0.55, np.sin(a) * 0.5, -0.7 * sc])
            S.chain([b, b + (0.1 * np.cos(a * 3) + sw * 0.4, 0.1, -0.9), b + (0.2 + sw, 0.1 * np.sin(a), -1.9 - 0.5 * hn(k, 3, seed))], [0.03, 0.02, 0.006], "fungus", 0.01)
        S.add(ellipsoid(c + (0, 0, 0.82 * sc), (0.15, 0.15, 0.08)), "glow", 0.03)
        for k in range(6):   # control-glow pores over the bag (team mask)
            a = 6.28 * k / 6 + 0.3
            S.add(ellipsoid(c + np.array([np.cos(a) * 0.55, np.sin(a) * 0.5, 0.55]) * np.array([sc, sc, sc]), (0.07, 0.07, 0.06)), "glow", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "weak")
