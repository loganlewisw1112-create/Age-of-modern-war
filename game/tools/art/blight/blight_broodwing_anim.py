"""BROODWING frame builder (handoff), from the approved concept blight_broodwing.py: a huge flying beetle with a belly
cradle of chitin ribs. Params: c (body centre), pitch, roll, flap (-1..1 wing stroke), open (0..1 wing cases raised),
cradle (0..1 belly cradle opened to drop its load), young [(x, y, z, yaw, s)] half-grown Gnashers in or falling from the
cradle, gape (mandibles), fx, fxseed, high, far."""
import numpy as np

import blight_animfx
from blight_bug import eye_cluster, mandibles, segments
from blight_broodcap_anim import young
from blight_common import stalk
from blight_flyers import paint, wing
from blight_sdf import Sculpt, ellipsoid, rot

DEF = {"c": (0, 0, 5.2), "pitch": 0.0, "roll": 0.0, "flap": 0.0, "open": 1.0, "cradle": 0.0, "young": [], "gape": 0.4, "fx": [], "fxseed": 0,
       "high": 8.6, "far": 5.6}


def build_frame(P_in, seed=521):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-5.2, -5.2, -0.05), (max(5.6, P["far"]), 5.2, P["high"]), 0.03)
    c = np.array(P["c"], float)
    R = rot(0, P["pitch"], P["roll"])

    def bp(v):
        return c + R @ np.asarray(v, float)
    segments(S, [bp((1.6, 0, 0)), c, bp((-1.8, 0, 0))], [(1.2, 1.5, 1.0), (1.4, 1.8, 1.2), (1.5, 1.6, 1.1)], "black", seed, k=0.12, R=R)
    head = bp((2.8, 0, 0))
    S.add(ellipsoid(head, (0.8, 0.9, 0.7), R), "black", 0.15, (0.05, 4, seed + 1))
    eye_cluster(S, head + R @ np.array([0.6, 0, 0.3]), R @ np.array([1, 0, 0.2]), 0.12, 8, seed)
    mandibles(S, head + R @ np.array([0.65, 0, -0.3]), R @ np.array([1, 0, -0.3]), 0.7, 0.12, "black_hi", P["gape"])
    op = P["open"]
    for s in (-1, 1):
        S.add(ellipsoid(bp((-0.3, s * 1.6, 1.0 + 0.4 * op)), (2.4, 0.9, 0.12), R @ rot(0, 0.15, s * (0.5 + 0.6 * op))), "black", 0.05, (0.04, 3, seed + 2 + s))
        wing(S, bp((0.6, s * 1.3, 0.9)), R @ np.array([-0.3, s * 1.0, 0.0]), 4.2 * op + 0.8, 0.85, lift=0.2 + 0.5 * P["flap"])
    cr = P["cradle"]
    for k in range(7):
        x = 1.4 - 0.45 * k
        for s in (-1, 1):
            low = bp((x, s * (1.0 + 0.8 * cr), -1.6 + 0.4 * cr))
            S.chain([bp((x, s * 1.2, -0.7)), low, bp((x, s * 0.6 * cr, -2.0 + 0.6 * cr))], [0.12, 0.1, 0.08], "black_hi", 0.03)
    for i in range(3):
        for s in (-1, 1):
            hip = bp((1.0 - 1.0 * i, s * 1.2, -0.6))
            S.chain([hip, hip + R @ np.array([0.2, s * 0.8, -0.3]), hip + R @ np.array([0.0, s * 1.0, -1.2])], [0.18, 0.14, 0.02], "black", 0.03)
    for i in range(4):
        stalk(S, bp((-1.2 + 0.7 * i, (i - 1.5) * 0.4, 1.0)), R @ np.array([-0.4, (i - 1.5) * 0.3, 1.0]), 0.9, seed, i, "black_hi", "ychitin", 0.12, 0.0)
    for k in range(7):   # control-glow pores along the back (team mask)
        S.add(ellipsoid(bp((-1.8 + 0.6 * k, 0.5 * ((k % 2) * 2 - 1), 1.15 - 0.05 * abs(k - 3))), (0.15, 0.15, 0.12)), "glow", 0.03)
    for (x, y, z, yw, s_) in P["young"]:
        young(S, (x, y, z), yw, s_, seed + int(10 * x + 3 * y))
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "elite")
