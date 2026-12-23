"""CRUSHER frame builder for the handoff (derived from the approved concept model blight_crusher.py).
Rig params (blight_bugrig; three huge leg pairs) plus: ram (head drive forward, m), head (head pitch), fore (None |
(x, y_abs, z) the front leg pair raised or stamping down on a point), far."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def build_frame(P_in, seed=261):
    P = rig.params(P_in, {"ram": 0.0, "head": 0.0, "fore": None, "far": 5.0})
    S = Sculpt((-4.8 + min(P["dx"], 0), -3.6, -0.05), (max(5.0, P["far"]) + max(P["dx"], 0), 3.6, 4.6), 0.03)
    B, bp = rig.body(P, (0.0, 0.0, 1.5))
    segments(S, [bp((0.9, 0, 1.6)), bp((-0.9, 0, 1.55)), bp((-2.5, 0, 1.35))], [(1.3, 1.75, 1.05), (1.3, 1.85, 1.15), (1.05, 1.55, 0.95)], "black", seed,
             k=0.12, R=B)
    H = B @ rot(0, P["head"], 0)
    hpiv = np.array([1.8, 0, 1.4])

    def hp(v):
        return bp(hpiv) + H @ (np.asarray(v, float) - hpiv) + B @ np.array([P["ram"], 0, 0])
    head = hp((2.6, 0, 1.25))
    S.add(ellipsoid(head, (1.0, 1.3, 0.95), H), "black", 0.2, (0.08, 2.5, seed + 1))
    for k in range(5):
        y = (k - 2) * 0.45
        S.add(rcone(head + H @ np.array([0.2, y, 0.55 - abs(y) * 0.2]), head + H @ np.array([1.1, y * 0.7, 0.1]), 0.28, 0.12), "black_hi", 0.1, (0.04, 5, seed + 2 + k))
    eyes(S, head + H @ np.array([0.75, 0, 0.35]), H @ np.array([1, 0, 0]), 0.07, 2)
    for i in range(6):
        x = 0.6 - 0.75 * i
        for s in (-1, 1):
            S.add(ellipsoid(bp((x, s * 1.78, 1.35)), (0.25, 0.1, 0.06), B @ rot(0, 0, s * 0.3)), "molten_hot", 0.03, None, "c")
    for i, (hx, fx) in enumerate(((1.4, 2.3), (0.0, 0.2), (-1.6, -2.3))):
        for s in (-1, 1):
            hip = bp((hx, s * 1.4, 1.2))
            knee = bp((hx + 0.2, s * 2.4, 1.9))
            ft = rig.foot(P, i, s, (fx, s * 2.9, 0.05))
            if i == 0 and P["fore"] is not None:
                fx_, fy_, fz_ = P["fore"]
                ft = np.array([fx_ + P["dx"], s * fy_, fz_])
                knee = (hip + ft) / 2 + np.array([0.2, s * 0.9, 0.9])
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.6, 0.7)
            leg(S, hip, knee, ft, 0.3, "black", seed + 20 + i * 2 + s, claw="black_hi")
    for i in range(7):
        stalk(S, bp((-2.6 + 0.6 * i, (hn(i, 1, seed) - 0.5) * 1.6, 2.55 - abs(-2.6 + 0.6 * i + 0.4) * 0.12)), B @ np.array([-0.4, (i - 3) * 0.15, 1.0]),
              0.7 + 0.4 * hn(i, 2, seed), seed, i, "black_hi", "ychitin", 0.11, 0.16, i == 4)
    for k in range(8):   # control-glow pores along the back (team mask)
        S.add(ellipsoid(bp((-2.4 + 0.65 * k, 0.75 * ((k % 2) * 2 - 1), 2.45 - 0.05 * abs(k - 3.5))), (0.15, 0.15, 0.12)), "glow", 0.03)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
