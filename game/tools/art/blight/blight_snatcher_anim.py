"""SNATCHER frame builder (handoff), from the approved concept blight_snatcher.py.
Params: c (body centre), pitch, flap (-1..1 wing stroke), grip (0..1 hooked forelegs closed on a load below),
dead (0..1 fallen, wings crumpled), fx, fxseed, high."""
import numpy as np

import blight_animfx
from blight_common import stalk
from blight_flyers import bugbody, paint, wing
from blight_sdf import Sculpt, ellipsoid, rot

DEF = {"c": (0, 0, 3.4), "pitch": 0.0, "flap": 0.0, "grip": 0.0, "dead": 0.0, "fx": [], "fxseed": 0, "high": 5.6, "far": 3.4}


def build_frame(P_in, seed=511):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.8, -3.2, -0.05), (max(3.4, P["far"]), 3.2, P["high"]), 0.014)
    c = np.array(P["c"], float)
    R = rot(0, P["pitch"], 0)
    bugbody(S, c, 2.2, 0.3, seed, "mid")
    d = P["dead"]
    for s in (-1, 1):
        for j in range(2):
            lift = (0.3 + 0.6 * P["flap"]) * (1 - d) - 0.2 * d
            wing(S, c + R @ np.array([0.3 - 0.45 * j, s * 0.28, 0.2]), (-0.35 * j, s * 1.0, 0.0), 1.9 - 0.3 * j, 0.32, lift=lift)
    g = P["grip"]
    for s in (-1, 1):
        hip = c + R @ np.array([0.55, s * 0.2, -0.2])
        k1 = hip + R @ np.array([0.25, s * 0.25, -0.45])
        k2 = c + R @ (np.array([0.55, s * 0.18, -0.95]) * (1 - g) + np.array([0.45, s * 0.12, -1.05]) * g)
        tp = c + R @ (np.array([0.75, s * 0.1, -1.1]) * (1 - g) + np.array([0.5, -s * 0.05, -1.15]) * g)
        S.chain([hip, k1, k2, tp], [0.06, 0.05, 0.04, 0.008], "bone", 0.015)
    for i in range(2):
        for s in (-1, 1):
            hip = c + R @ np.array([-0.1 - 0.35 * i, s * 0.2, -0.2])
            S.chain([hip, hip + R @ np.array([-0.2, s * 0.3, -0.4]), hip + R @ np.array([-0.5, s * 0.25, -0.8])], [0.05, 0.035, 0.008], "ychitin", 0.01)
    stalk(S, c + R @ np.array([-0.5, 0, 0.3]), R @ np.array([-0.8, 0, 1.0]), 0.35, seed, 0, "fungus", "spore", 0.04, 0.0)
    for k in range(5):   # control-glow pores (team mask)
        S.add(ellipsoid(c + R @ np.array([-0.75 + 0.3 * k, 0.13 * ((k % 2) * 2 - 1), 0.3]), (0.07, 0.07, 0.06)), "glow", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "mid")
