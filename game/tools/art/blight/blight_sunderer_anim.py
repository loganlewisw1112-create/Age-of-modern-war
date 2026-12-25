"""SUNDERER frame builder for the handoff (derived from the approved concept model blight_sunderer.py).
Rig params (blight_bugrig; three leg pairs) plus: gap (saw-mandible gap: 0.75 open .. 0.05 shut), saw (+-1 the
mandibles grind sideways), lift (head raise, rad)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, rcone, rot


def build_frame(P_in, seed=371):
    P = rig.params(P_in, {"gap": 0.75, "saw": 0.0, "lift": 0.0})
    S = Sculpt((-3.2 + min(P["dx"], 0), -2.8, -0.05), (4.4 + max(P["dx"], 0), 2.8, 3.2), 0.022)
    B, bp = rig.body(P, (0.0, 0.0, 1.0))
    segments(S, [bp((0.4, 0, 1.15)), bp((-0.9, 0, 1.1))], [(0.75, 0.95, 0.6), (1.1, 1.05, 0.72)], "black", seed, k=0.08, R=B)
    H = B @ rot(0, P["lift"], 0)
    hpiv = bp((0.9, 0, 1.1))

    def hp(v):
        return hpiv + H @ (np.asarray(v, float) - np.array([0.9, 0, 1.1]))
    head = hp((1.35, 0, 1.05))
    S.add(ellipsoid(head, (0.55, 0.75, 0.45), H), "black", 0.12, (0.04, 5, seed + 1))
    eyes(S, head + H @ np.array([0.3, 0, 0.25]), H @ np.array([1, 0, 0]), 0.06, 2, "gun")
    S.add(ellipsoid(head + H @ np.array([0.45, 0, -0.1]), (0.12, 0.2, 0.1), H), "glow", 0.03)
    gap = P["gap"]
    for s in (-1, 1):
        sw = P["saw"] * 0.12
        b = head + H @ np.array([0.4, s * 0.45, 0.05])
        m = b + H @ np.array([0.9, s * (0.55 + gap * 0.3) + sw, 0.25])
        tp = b + H @ np.array([1.9, s * gap * 0.4 + sw, 0.15])
        pts = bez(b, m, m + H @ np.array([0.4, -s * 0.2, 0.0]), tp, 6)
        S.chain(list(pts), [0.2, 0.18, 0.16, 0.13, 0.1, 0.07, 0.02], "black_hi", 0.03, (0.01, 9, seed + 3 + s))
        for k in range(1, 6):
            d = pts[k + 1] - pts[k - 1]
            d /= np.linalg.norm(d)
            inw = np.cross(H @ np.array([0, 0, 1.0]), d) * -s
            S.add(rcone(pts[k], pts[k] + inw * 0.18 + d * 0.05, 0.05, 0.005), "bone", 0.0)
    for i, (hx, fx) in enumerate(((0.6, 1.1), (-0.3, -0.3), (-1.2, -1.6))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.75, 0.85))
            knee = bp((hx + 0.1, s * 1.35, 1.35))
            ft = rig.foot(P, i, s, (fx, s * 1.75, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.5, 0.5)
            leg(S, hip, knee, ft, 0.14, "black", seed + 10 + i * 2 + s, claw="black_hi")
    for i in range(4):
        stalk(S, bp((-1.3 + 0.45 * i, 0.2 * (i - 1.5), 1.75)), B @ np.array([-0.4, 0.3 * (i - 1.5), 1.0]), 0.5, seed, i, "black_hi", "ychitin", 0.07, 0.11)
    for k in range(7):   # control-glow pores along the back (team mask)
        S.add(ellipsoid(bp((-1.5 + 0.45 * k, 0.35 * ((k % 2) * 2 - 1), 1.72 - 0.05 * abs(k - 3))), (0.1, 0.1, 0.08)), "glow", 0.02)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
