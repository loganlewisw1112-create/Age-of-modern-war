"""PITLURKER frame builder for the handoff (derived from the approved concept model blight_pitlurker.py).
Rig params (blight_bugrig; four leg pairs) plus: reach (leg spread), curled (0..1 legs drawn in, dead), sink (0..1 the
spider sinks into its pit), lid (None | (x, z, tilt) the trapdoor lid of earth), pit (bool: a dark pit mouth),
gape (fangs), peek (bool: glowing eyes under the closed lid)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eye_cluster, fungus_burst, leg, paint_chitin
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def build_frame(P_in, seed=361):
    P = rig.params(P_in, {"reach": 1.0, "curled": 0.0, "sink": 0.0, "lid": None, "pit": False, "gape": 0.0, "peek": False, "spider": True})
    S = Sculpt((-3.2, -3.0, -0.05), (3.4 + max(P["dx"], 0), 3.0, 2.8), 0.016)
    if P["pit"] or P["lid"] is not None:
        S.add(ellipsoid((0, 0, -0.01), (1.6, 1.5, 0.05)), "dirt", 0.0, (0.02, 2, seed + 5))
        if P["pit"]:
            S.add(ellipsoid((0, 0, 0.01), (1.05, 0.95, 0.05)), "black", 0.03)
    if P["spider"]:
        P2 = dict(P)
        P2["z"] = P["z"] - 1.3 * P["sink"]
        B, bp = rig.body(P2, (0.0, 0.0, 0.6))
        S.add(ellipsoid(bp((0.3, 0, 0.55)), (0.55, 0.5, 0.38), B), "ychitin", 0.0, (0.02, 6, seed))
        S.add(ellipsoid(bp((-0.6, 0, 0.6)), (0.8, 0.72, 0.6), B), "ychitin", 0.12, (0.03, 4, seed + 1))
        eye_cluster(S, bp((0.78, 0, 0.78)), B @ np.array([1, 0, 0.2]), 0.05, 8, seed)
        for e in (-1, 1):
            b = bp((0.82, e * 0.14, 0.5))
            g = P["gape"]
            S.chain([b, b + B @ np.array([0.15 + 0.1 * g, e * 0.1 * g, -0.15 + 0.1 * g]), b + B @ np.array([0.05 + 0.25 * g, -e * 0.05 + e * 0.15 * g, -0.38 + 0.1 * g])],
                    [0.07, 0.05, 0.006], "black", 0.01)
        cu = P["curled"]
        for i in range(4):
            for s in (-1, 1):
                a = 0.9 - 0.55 * i
                hip = bp((0.3 - 0.12 * i, s * 0.35, 0.55))
                kn = bp((0.3 + np.cos(a) * 0.9, s * (0.9 + 0.2 * np.sin(a)), 1.4))
                f0 = np.array([0.3 + np.cos(a) * 1.8 * P["reach"], s * 1.6 * P["reach"], 0.04])
                ft = rig.foot(P, i, s, f0, ground=P["sink"] < 0.05)
                if P["sink"] > 0:
                    ft = ft + np.array([0, 0, -1.3 * P["sink"] * 0.6])
                if cu > 0:
                    kn = kn * (1 - cu) + bp((0.2, s * 0.6, 1.0)) * cu
                    ft = ft * (1 - cu) + bp((0.0, s * 0.3, 0.9)) * cu
                leg(S, hip, kn, ft, 0.06, "ychitin", seed + 10 + i * 2 + s)
        fungus_burst(S, bp((-0.6, 0.2, 1.1)), 6, 0.13, seed + 30)
        stalk(S, bp((-0.6, -0.1, 1.15)), B @ np.array([-0.4, 0.2, 1.0]), 0.4, seed, 0, "fungus", "spore", 0.045, 0.06)
        for k in range(6):   # control-glow pores on the abdomen (team mask)
            S.add(ellipsoid(bp((-0.95 + 0.25 * k, 0.25 * ((k % 2) * 2 - 1), 1.15 - 0.04 * abs(k - 2.5))), (0.07, 0.07, 0.06)), "glow", 0.015)
    if P["lid"] is not None:
        lx, lz, tilt = P["lid"]
        S.add(ellipsoid((lx, 0, lz), (1.1, 1.0, 0.12), rot(0, tilt, 0)), "dirt", 0.04, (0.04, 3, seed))
        if abs(tilt) < 0.05:
            for k in range(8):
                a = 6.28 * k / 8
                q = np.array([np.cos(a) * 1.08, np.sin(a) * 0.98, 0.08])
                S.add(rcone(q, q + np.array([np.cos(a) * 0.3, np.sin(a) * 0.3, 0.05]), 0.04, 0.005), "ychitin", 0.0)
    if P["peek"]:
        for k in range(4):   # eyes glinting in the gap under the lid
            S.add(ellipsoid((1.08, (k - 1.5) * 0.14, 0.1), (0.07, 0.07, 0.05)), "glow", 0.0)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
