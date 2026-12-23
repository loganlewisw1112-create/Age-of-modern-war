"""RETCHER frame builder for the handoff (derived from the approved concept model blight_retcher.py).
Rig params (blight_bugrig) plus: gape (jaw), crop (acid-crop swell; 0 = ruptured), arcs [(y_end, progress)] acid
streams from the jaw to the ground at x 3.2, far (x extent)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eye_cluster, leg, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rcone, rot, veins


def build_frame(P_in, seed=311):
    P = rig.params(P_in, {"gape": 0.15, "crop": 1.0, "arcs": [], "far": 1.9})
    S = Sculpt((-1.9, -1.9, -0.05), (max(1.9, P["far"]), 1.9, 2.2), 0.014)
    B, bp = rig.body(P, (0.0, 0.0, 0.6))
    segments(S, [bp((0.0, 0, 0.62)), bp((-0.6, 0, 0.6))], [(0.6, 0.62, 0.48), (0.5, 0.55, 0.42)], "ychitin", seed, k=0.08, R=B)
    if P["crop"] > 0:
        c = P["crop"]
        S.add(ellipsoid(bp((0.6, 0, 0.55)), (0.42 * c, 0.45 * c, 0.4 * c), B), "membrane", 0.12, (0.025, 6, seed + 1))
    jaw = bp((0.98, 0, 0.6))
    gape = P["gape"]
    for e in (-1, 1):
        J = B @ rot(e * (0.35 + gape), 0, 0)
        S.add(ellipsoid(jaw + B @ np.array([0.08, e * 0.16, 0.0]), (0.26, 0.1, 0.2), J), "ychitin", 0.03)
        for k in range(5):
            q = jaw + B @ np.array([0.22, e * (0.1 + 0.15 * gape), -0.15 + 0.075 * k])
            S.add(rcone(q, q + B @ np.array([0.04, -e * 0.16, 0.0]), 0.03, 0.004), "bone", 0.0)
    S.add(ellipsoid(jaw, (0.14, 0.12, 0.18), B), "flesh_dk", 0.03)
    S.add(ellipsoid(jaw + B @ np.array([0.05, 0, 0]), (0.07, 0.07 + 0.08 * gape, 0.09), B), "glow", 0.02)
    eye_cluster(S, bp((0.88, 0, 0.9)), B @ np.array([1, 0, 0.2]), 0.05, 8, seed)
    for i, hx in enumerate((0.25, -0.15, -0.6)):
        for s in (-1, 1):
            hip = bp((hx, s * 0.45, 0.5))
            knee = bp((hx, s * 0.8, 0.75))
            ft = rig.foot(P, i, s, (hx + 0.1, s * 1.05, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s)
            leg(S, hip, knee, ft, 0.06, "ychitin", seed + 10 + i * 2 + s)
    stalk(S, bp((-0.3, 0.1, 1.05)), B @ np.array([-0.5, 0.3, 1.0]), 0.35, seed, 0, "fungus", "spore", 0.04, 0.05)
    stalk(S, bp((-0.55, -0.15, 0.98)), B @ np.array([-0.6, -0.3, 1.0]), 0.28, seed, 1, "fungus", "spore", 0.035, 0.045)
    for k in range(6):   # control-glow pores (team mask), sized to read at 1x
        S.add(ellipsoid(bp((-0.75 + 0.25 * k, 0.22 * ((k % 2) * 2 - 1), 1.05 - 0.03 * abs(k - 2.5))), (0.065, 0.065, 0.055)), "glow", 0.015)
    for yo, prog in P["arcs"]:
        arc = bez(jaw + B @ np.array([0.15, 0, 0]), jaw + np.array([1.0, yo * 0.3, 0.7]), np.array([2.4, yo * 0.75, 0.9]), np.array([3.2, yo, 0.3]), 10)
        n = max(1, int(round(10 * prog)))
        for k in range(1, n + 1):
            r = 0.06 + 0.04 * hn(k, int(yo * 10) + 3, seed)
            S.add(ellipsoid(arc[k], (r * 1.6, r, r)), "slurry", 0.03)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "weak", seed)
        veins(V, ["membrane"], 3.2, 0.84, "slurry_dk", seed + 9)
        blend(V, np.isin(V["mat"], ["membrane"]) * 0.55, "flesh_dk")
        veins(V, ["membrane"], 5.0, 0.8, "slurry", seed + 11)

    return S, paint
