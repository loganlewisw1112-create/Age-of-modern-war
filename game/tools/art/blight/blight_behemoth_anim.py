"""BEHEMOTH frame builder (handoff), from the approved concept blight_behemoth.py (fungal Titan: a colossal beetle with
tusks, fungus forests in its shell and living mortar-mouths on its back). Rig params (blight_bugrig; three leg pairs)
plus: tusk (0..1 tusks lifted), fore (None | (x, y_abs, z) front leg pair raised / stamping), sacs [(x, y, z)] acid sacs
in flight, mouths (mortar-mouth pump), far, high."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eye_cluster, fungus_burst, leg, segments
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone
from blight_titans import paint


def build_frame(P_in, seed=611):
    P = rig.params(P_in, {"tusk": 0.0, "fore": None, "sacs": [], "mouths": 1.0, "far": 10.0, "high": 10.0})
    S = Sculpt((-9.5 + min(P["dx"], 0), -7.0, -0.05), (max(10.0, P["far"]) + max(P["dx"], 0), 7.0, P["high"]), 0.07)
    B, bp = rig.body(P, (0.0, 0.0, 4.0))
    C = [bp((3.2, 0, 3.6)), bp((0.0, 0, 4.4)), bp((-3.6, 0, 4.0))]
    segments(S, C, [(2.4, 3.4, 2.4), (2.8, 3.8, 3.0), (2.8, 3.4, 2.6)], "black", seed, k=0.4, R=B)
    head = bp((6.0, 0, 3.0))
    S.add(ellipsoid(head, (1.8, 2.4, 1.7), B), "black", 0.5, (0.15, 1.5, seed + 1))
    eye_cluster(S, head + B @ np.array([1.5, 0, 0.6]), B @ np.array([1, 0, 0.2]), 0.22, 10, seed)
    tk = P["tusk"]
    for s in (-1, 1):
        b = head + B @ np.array([1.2, s * 1.2, -0.6])
        tip = b + B @ (np.array([2.8, s * 0.6, 1.0]) * (1 - tk) + np.array([2.6, s * 0.4, 2.2]) * tk)
        S.chain(list(bez(b, b + B @ np.array([1.2, s * 0.5, -0.6]), tip - B @ np.array([0.6, 0, 0.6]), tip, 5)), [0.6, 0.5, 0.4, 0.28, 0.15, 0.03], "bone", 0.1)
    for k in range(8):
        q = bp((-4.0 + 1.2 * k, (hn(k, 1, seed) - 0.5) * 4.0, 7.0 - abs(-4.0 + 1.2 * k) * 0.15))
        fungus_burst(S, q, 6, 0.45, seed + 30 + k)
        stalk(S, q, B @ np.array([0.0, 0.2, 1.0]), 1.4 + hn(k, 2, seed), seed, k, "fungus", "spore", 0.18, 0.0)
    for k in range(4):
        m = bp((-2.6 + 1.6 * k, (k % 2 - 0.5) * 2.4, 7.0))
        up = B @ np.array([0, 0, 1.0])
        mp = P["mouths"]
        S.add(rcone(m - up * 0.6, m + up * 0.9, 0.75, 0.6 * mp), "black_hi", 0.15)
        S.add(rcone(m, m + up * 1.2, 0.38, 0.44 * mp), "flesh_dk", 0.06, None, "c")
        S.add(ellipsoid(m + up * 0.3, (0.34, 0.34, 0.34)), "glow", 0.04)
    for i, hx in enumerate((3.8, 0.4, -3.2)):
        for s in (-1, 1):
            hip = bp((hx, s * 3.0, 3.0))
            kn = bp((hx + 0.4, s * 5.2, 5.0))
            ft = rig.foot(P, i, s, (hx + 0.8, s * 6.0, 0.1))
            if i == 0 and P["fore"] is not None:
                fx_, fy_, fz_ = P["fore"]
                ft = np.array([fx_ + P["dx"], s * fy_, fz_])
                kn = (hip + ft) / 2 + np.array([0.6, s * 1.6, 1.8])
            kn, ft = rig.fold(P, hip, kn, ft, s, 1.6, 1.6)
            leg(S, hip, kn, ft, 0.7, "black", seed + 50 + i * 2 + s, claw="black_hi")
    for k in range(8):   # control-glow pores along the shell (team mask)
        S.add(ellipsoid(bp((-4.0 + 1.15 * k, 2.2 * ((k % 2) * 2 - 1), 6.4 - 0.1 * abs(k - 3.5))), (0.3, 0.3, 0.24)), "glow", 0.06)
    for (x, y, z) in P["sacs"]:
        S.add(ellipsoid((x, y, z), (0.6, 0.6, 0.6)), "membrane", 0.05)
        S.add(ellipsoid((x, y, z), (0.22, 0.22, 0.22)), "glow", 0.0)
        for k in range(5):
            S.add(ellipsoid((x - 0.5 * (k + 1), y, z - 0.25 * (k + 1)), (0.12,) * 3), "slurry", 0.0)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "bug")
