"""LOBBER frame builder for the handoff (derived from the approved concept model blight_lobber.py).
Rig params (blight_bugrig; two thick leg pairs) plus: tilt (mortar-abdomen raise, rad), pump (abdomen swell), globs
[(x, y, z)] acid-and-spore sacs in flight, ruptured (bool: the abdomen burst open, dead), far, high."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, mandibles, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rot, veins


def build_frame(P_in, seed=231):
    P = rig.params(P_in, {"tilt": 0.85, "pump": 1.0, "globs": [], "ruptured": False, "far": 3.4, "high": 4.4})
    S = Sculpt((-3.4, -2.6, -0.05), (max(3.4, P["far"]), 2.6, P["high"]), 0.02)
    B, bp = rig.body(P, (0.0, 0.0, 1.0))
    segments(S, [bp((0.7, 0, 1.0)), bp((0.0, 0, 1.15))], [(0.62, 0.55, 0.45), (0.6, 0.62, 0.55)], "ychitin", seed, k=0.08, R=B)
    head = bp((1.35, 0, 0.9))
    S.add(ellipsoid(head, (0.3, 0.3, 0.26), B), "ychitin", 0.08, (0.02, 8, seed + 1))
    eyes(S, head + B @ np.array([0.22, 0, 0.08]), B @ np.array([1, 0, 0]), 0.045)
    mandibles(S, head + B @ np.array([0.22, 0, -0.1]), B @ np.array([1, 0, -0.3]), 0.28, 0.05, "ychitin")
    R = B @ rot(0, P["tilt"], 0)
    hinge = bp((-0.1, 0, 1.3))
    v0 = rot(0, 0.85, 0).T @ (np.array([-0.75, 0, 2.0]) - np.array([-0.1, 0, 1.3]))   # the approved pose at tilt 0.85
    ab = hinge + R @ v0 if not P["ruptured"] else bp((-1.0, 0, 0.9))
    pu = P["pump"]
    S.add(ellipsoid(ab, (1.45 * pu, 0.82 * pu, 0.82 * pu), R), "ychitin", 0.25, (0.04, 3.5, seed + 2))
    mouth = ab + R @ np.array([1.35 * pu, 0, 0])
    if not P["ruptured"]:
        S.add(ellipsoid(mouth, (0.25, 0.42, 0.42), R), "flesh_dk", 0.06, None, "c")
        for k in range(12):
            a = 2 * np.pi * k / 12
            S.add(ellipsoid(mouth + R @ np.array([-0.02, np.cos(a) * 0.45, np.sin(a) * 0.45]), (0.07, 0.07, 0.07)), "flesh", 0.03)
        S.add(ellipsoid(mouth - R @ np.array([0.3, 0, 0]), (0.2, 0.22, 0.22)), "glow", 0.04)
        for k in range(7):
            th = 0.6 + 1.6 * hn(k, 1, seed)
            ph = 6.28 * hn(k, 2, seed)
            q = ab + R @ (np.array([-1.45 * np.cos(th), 0.82 * np.sin(th) * np.cos(ph), 0.82 * np.sin(th) * np.sin(ph)]) * 0.92 * pu)
            rr = 0.2 + 0.1 * hn(k, 3, seed)
            S.add(ellipsoid(q, (rr, rr, rr)), "membrane", 0.1, (0.02, 8, seed + 10 + k))
    else:
        S.add(ellipsoid(ab + np.array([0.3, -0.5, 0.25]), (0.7, 0.4, 0.35)), "slurry", 0.08, None, "c")
    for i, (hx, fx) in enumerate(((0.6, 1.3), (-0.5, -1.4))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.5, 0.95))
            knee = bp((hx + 0.1 * (1 - 2 * i), s * 1.3, 1.35))
            ft = rig.foot(P, i, s, (fx, s * 1.75, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.5, 0.5)
            leg(S, hip, knee, ft, 0.16, "ychitin", seed + 30 + i * 2 + s)
    for i in range(5):
        th = 0.9 + 0.3 * i
        q = ab + R @ (np.array([-1.45 * np.cos(th), 0.0, 0.82 * np.sin(th)]) * 0.95 * pu)
        stalk(S, q, B @ np.array([-0.3, (i - 2) * 0.3, 1.0]), 0.45 + 0.2 * hn(i, 4, seed), seed, i, "fungus", "spore", 0.055, 0.08, i == 1)
    for k in range(6):   # control-glow pores (team mask)
        S.add(ellipsoid(bp((-0.25 + 0.2 * k, 0.3 * ((k % 2) * 2 - 1), 1.62)), (0.08, 0.08, 0.07)), "glow", 0.02)
    for (gx, gy, gz) in P["globs"]:
        S.add(ellipsoid((gx, gy, gz), (0.3, 0.3, 0.3)), "membrane", 0.0, (0.03, 8, seed + 40))
        S.add(ellipsoid((gx, gy, gz), (0.1, 0.1, 0.1)), "glow", 0.0)
        for k in range(4):
            S.add(ellipsoid((gx - 0.3 * (k + 1), gy, gz - 0.12 * (k + 1)), (0.06,) * 3), "slurry", 0.0)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)
        veins(V, ["membrane"], 3.0, 0.86, "slurry_dk", seed + 9)

    return S, paint
