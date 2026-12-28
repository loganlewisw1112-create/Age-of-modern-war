"""SWARMER frame builder (handoff), from the approved concept blight_swarmer.py (one bug of the swarm).
Params: c (body centre), pitch, flap (-1..1 wing stroke), legs_out (0..1 legs reach forward to grip), dead (bool: burst
on the ground), fx, fxseed."""
import numpy as np

import blight_animfx
from blight_common import burst, stalk
from blight_flyers import bugbody, paint, wing
from blight_sdf import Sculpt, ellipsoid, rot

DEF = {"c": (0, 0, 3.0), "pitch": 0.0, "flap": 0.0, "legs_out": 0.0, "dead": False, "fx": [], "fxseed": 0}


def build_frame(P_in, seed=501):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.4, -2.4, -0.05), (3.4, 2.4, 4.6), 0.012)
    c = np.array(P["c"], float)
    if P["dead"]:
        c = np.array([c[0], c[1], 0.25])
    R = rot(0, P["pitch"], 0)
    bugbody(S, c, 1.4, 0.2, seed)
    fl = P["flap"]
    for s in (-1, 1):
        for j, x in enumerate((0.25, -0.1)):
            lift = (0.35 - 0.3 * j) + 0.55 * fl if not P["dead"] else -0.3
            wing(S, c + R @ np.array([x, s * 0.18, 0.12]), (-0.2 + 0.1 * j, s * 1.0, 0.0), 1.0 - 0.2 * j, 0.22, lift=lift)
    lo = P["legs_out"]
    for i in range(3):
        for s in (-1, 1):
            hip = c + R @ np.array([0.25 - 0.2 * i, s * 0.15, -0.1])
            ft = hip + R @ (np.array([0.2 - 0.15 * i, s * 0.35, -0.55]) * (1 - lo) + np.array([0.55, s * 0.2, -0.25]) * lo)
            S.chain([hip, hip + R @ np.array([0.05, s * 0.3, -0.25]), ft], [0.035, 0.028, 0.008], "ychitin", 0.01)
    stalk(S, c + R @ np.array([-0.3, 0, 0.18]), R @ np.array([-0.6, 0, 1.0]), 0.25, seed, 0, "fungus", "spore", 0.03, 0.0)
    for k in range(4):   # control-glow pores on the abdomen (team mask)
        S.add(ellipsoid(c + R @ np.array([-0.55 + 0.17 * k, 0.1 * ((k % 2) * 2 - 1), 0.2]), (0.06, 0.06, 0.05)), "glow", 0.01)
    if P["dead"]:
        burst(S, c + (0.1, 0, 0.15), 0.6, 10, seed + 60)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "weak")
