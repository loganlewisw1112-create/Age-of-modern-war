"""GORER frame builder for the handoff (derived from the approved concept model blight_gorer.py).
Rig params (blight_bugrig; three leg pairs) plus: head (head/horn pitch: + tosses up, - lowers the horn), split (0..1
death: the back splits open), far."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import burst, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone, rot


def build_frame(P_in, seed=221):
    P = rig.params(P_in, {"head": 0.0, "split": 0.0, "far": 4.2})
    P["pitch"] = P["pitch"] - 0.06
    S = Sculpt((-3.2 + min(P["dx"], 0), -2.8, -0.05), (max(4.2, P["far"]) + max(P["dx"], 0), 2.8, 4.4), 0.02)
    B, bp = rig.body(P, (0.0, 0.0, 1.2))
    segments(S, [bp((0.55, 0, 1.35)), bp((-0.75, 0, 1.2))], [(1.0, 1.0, 0.78), (1.15, 0.98, 0.78)], "ychitin", seed, R=B, k=0.08)
    for i in range(6):
        c = bp((-0.2 - 0.3 * i, (hn(i, 1, seed) - 0.5) * 0.8, 1.95 - 0.05 * i))
        S.add(ellipsoid(c, (0.45, 0.38, 0.09), B @ rot(hn(i, 2, seed) * 2, -0.2, 0)), "fungus", 0.05, (0.03, 6, seed + 10 + i))
    H = B @ rot(0, P["head"], 0)
    hpiv = np.array([1.1, 0, 1.2])

    def hp(v):
        return bp(hpiv) + H @ (np.asarray(v, float) - hpiv)
    head = hp((1.45, 0, 1.0))
    S.add(ellipsoid(head, (0.62, 0.66, 0.55), H), "ychitin", 0.14, (0.03, 5, seed + 2))
    eyes(S, head + H @ np.array([0.35, 0, 0.1]), H @ np.array([1, 0, 0]), 0.06)
    S.add(ellipsoid(head + H @ np.array([0.45, 0, -0.15]), (0.1, 0.16, 0.08), H), "glow", 0.02)
    mandibles(S, head + H @ np.array([0.4, 0, -0.25]), H @ np.array([1, 0, -0.4]), 0.35, 0.06, "ychitin")
    horn = bez(hp((1.75, 0, 1.25)), hp((2.5, 0, 1.3)), hp((2.85, 0, 2.3)), hp((2.6, 0, 3.4)), 8)
    S.chain(list(horn), [0.34, 0.3, 0.26, 0.22, 0.18, 0.14, 0.1, 0.06, 0.012], "bone", 0.05, (0.012, 7, seed + 3))
    for k in range(2, 7):
        S.add(rcone(horn[k], horn[k] + np.array([-0.05, 0.0, 0.18]), 0.06, 0.005), "bone", 0.0)
    S.chain(list(bez(bp((0.9, 0, 2.0)), bp((1.2, 0, 2.3)), bp((1.4, 0, 2.5)), bp((1.45, 0, 2.75)), 4)), [0.18, 0.14, 0.1, 0.06, 0.01], "bone", 0.04)
    if P["split"] > 0:
        sp = P["split"]
        S.add(ellipsoid(bp((-0.3, 0, 1.95)), (1.6 * sp, 0.18 * sp + 0.02, 0.4)), "flesh_dk", 0.06, None, "c")
        fungus_burst(S, bp((-0.3, 0, 1.9)), int(4 + 6 * sp), 0.25 * sp + 0.05, seed + 41)
    for i, (hx, fx) in enumerate(((0.9, 1.4), (0.0, 0.1), (-1.0, -1.4))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.85, 0.9))
            knee = bp((hx + 0.1, s * 1.55, 1.25))
            ft = rig.foot(P, i, s, (fx, s * 1.9, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.5, 0.5)
            leg(S, hip, knee, ft, 0.15, "ychitin", seed + 50 + i * 2 + s)
    for i in range(6):
        stalk(S, bp((-1.6 + 0.3 * i, (hn(i, 5, seed) - 0.5) * 0.8, 1.9)), B @ np.array([-0.5, (i - 2.5) * 0.15, 1.0]),
              0.5 + 0.3 * hn(i, 6, seed), seed, i, "fungus", "spore", 0.06, 0.08, i == 2)
    for k in range(6):   # control-glow pores between the plates (team mask)
        S.add(ellipsoid(bp((-1.3 + 0.4 * k, 0.45 * ((k % 2) * 2 - 1), 1.83)), (0.085, 0.085, 0.07)), "glow", 0.02)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
