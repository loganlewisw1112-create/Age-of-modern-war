"""STINGHOUND frame builder for the handoff (derived from the approved concept model blight_stinghound.py).
Rig params (blight_bugrig) plus: flare (0..1 stub wings), curl (0..1 abdomen curls under to thrust the stinger),
gape (mandibles), tuck (0..1 legs drawn in mid-leap)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eye_cluster, fungus_burst, leg, mandibles, paint_chitin
from blight_common import stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, rcone, rot


def build_frame(P_in, seed=301):
    P = rig.params(P_in, {"flare": 0.25, "curl": 0.0, "gape": 0.45, "tuck": 0.0})
    S = Sculpt((-2.2 + min(P["dx"], 0), -1.9, -0.05), (2.4 + max(P["dx"], 0), 1.9, 2.6), 0.012)
    B, bp = rig.body(P, (0.0, 0.0, 0.9))
    S.add(ellipsoid(bp((0.35, 0, 0.95)), (0.33, 0.26, 0.26), B), "ychitin", 0.04, (0.012, 10, seed))
    S.add(rcone(bp((0.05, 0, 0.92)), bp((-0.2, 0, 0.88)), 0.08, 0.07), "ychitin", 0.03)
    w = np.array([-0.2, 0, 0.88])
    Ra = rot(0, 1.15 * P["curl"], 0)

    def ap(v):
        return bp(w + Ra @ (np.asarray(v, float) - w))
    ab = ap((-0.7, 0, 0.82))
    S.add(ellipsoid(ab, (0.58, 0.32, 0.3), B @ Ra @ rot(0, 0.25, 0)), "ychitin", 0.05, (0.015, 8, seed + 1))
    st = bez(ap((-1.22, 0, 0.7)), ap((-1.45, 0, 0.55)), ap((-1.4, 0, 0.35 - 0.2 * P["curl"])), ap((-1.15 + 0.3 * P["curl"], 0, 0.3 - 0.25 * P["curl"])), 5)
    S.chain(list(st), [0.08, 0.06, 0.045, 0.03, 0.018, 0.004], "black", 0.02)
    head = bp((0.78, 0, 1.05))
    S.add(ellipsoid(head, (0.2, 0.2, 0.18), B), "ychitin", 0.05)
    eye_cluster(S, head + B @ np.array([0.15, 0, 0.06]), B @ np.array([1, 0, 0]), 0.035, 8, seed)
    mandibles(S, head + B @ np.array([0.14, 0, -0.08]), B @ np.array([1, 0, -0.3]), 0.2, 0.035, "black", P["gape"])
    fl = P["flare"]
    for s in (-1, 1):
        S.add(ellipsoid(bp((0.1, s * 0.35, 1.15 + 0.25 * fl)), (0.38, 0.12, 0.02), B @ rot(s * 0.5, 0.2, s * (0.6 + fl * 0.6))), "membrane", 0.0)
    fungus_burst(S, bp((-0.15, 0, 0.98)), 4, 0.08, seed + 5)
    fungus_burst(S, ab + B @ np.array([0.1, 0.2, 0.2]), 4, 0.09, seed + 6)
    for i, hx in enumerate((0.5, 0.35, 0.2)):
        for s in (-1, 1):
            hip = bp((hx, s * 0.18, 0.85))
            knee = bp((hx + 0.1, s * 0.6, 1.25))
            f0 = np.array([hx + 0.45 * (1 - i), s * 0.95, 0.04])
            ft = rig.foot(P, i, s, f0)
            if P["tuck"] > 0:
                ft = ft * (1 - P["tuck"]) + bp((hx + 0.3, s * 0.7, 0.5)) * P["tuck"]
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.4, 0.3)
            leg(S, hip, knee, ft, 0.045, "ychitin", seed + 10 + i * 2 + s)
    stalk(S, bp((0.3, 0, 1.2)), B @ np.array([-0.5, 0.2, 1.0]), 0.3, seed, 0, "fungus", "spore", 0.035, 0.05)
    for k in range(5):   # control-glow pores along the abdomen (team mask), sized to read at 1x
        S.add(ellipsoid(ap((-0.95 + 0.17 * k, 0.1 * ((k % 2) * 2 - 1), 1.08)), (0.06, 0.06, 0.05)), "glow", 0.015)
    S.add(ellipsoid(bp((0.35, 0, 1.2)), (0.06, 0.06, 0.04)), "glow", 0.01)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "weak", seed)
        p = V["p"]
        bands = (np.sin(p[:, 0] * 14) > 0.35) & (p[:, 0] < -0.25 + P["dx"]) & np.isin(V["mat"], ["ychitin"])
        blend(V, bands * 0.85, "black")

    return S, paint
