"""STINGER frame builder for the handoff (derived from the approved concept model blight_stinger.py).
Rig params (blight_bugrig; four leg pairs) plus: tail key | (key1, key2, t) (rest, raised, strike, dead), claws {s: key |
(key1, key2, t)} pincer poses (rest, open, grab, crush, guard), bulb (spore-bulb swell)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, rcone, rot

TAIL = {"rest": ((-1.6, 0, 1.6), (-1.0, 0, 2.9), (0.2, 0, 2.6)),
        "raised": ((-1.5, 0, 2.0), (-0.9, 0, 3.4), (0.0, 0, 3.4)),
        "strike": ((-1.6, 0, 1.8), (-0.2, 0, 3.1), (1.9, 0.1, 1.55)),
        "dead": ((-1.75, 0.3, 0.7), (-2.2, 0.8, 0.2), (-2.6, 1.2, 0.2))}
CLAW = {"rest": ((0.45, 0.45, 0.25), (2.2, 0.85, 0.85)), "open": ((0.55, 0.55, 0.4), (2.4, 1.0, 1.0)),
        "grab": ((0.6, 0.45, 0.4), (2.1, 0.25, 0.85)), "crush": ((0.6, 0.4, 0.35), (2.0, 0.12, 0.75)),
        "guard": ((0.35, 0.35, 0.5), (1.9, 0.5, 1.2))}


def _blend(table, spec, sgn=1):
    if isinstance(spec, str):
        spec = (spec, spec, 0.0)
    k1, k2, t = spec
    return [np.array(a) * np.array([1, sgn, 1]) * (1 - t) + np.array(b) * np.array([1, sgn, 1]) * t for a, b in zip(table[k1], table[k2])]


def build_frame(P_in, seed=341):
    P = rig.params(P_in, {"tail": "rest", "claws": {}, "bulb": 1.0})
    S = Sculpt((-3.2, -2.6, -0.05), (3.2 + max(P["dx"], 0), 2.6, 3.8), 0.018)
    B, bp = rig.body(P, (0.0, 0.0, 0.6))
    segments(S, [bp((0.6 - 0.5 * i, 0, 0.6)) for i in range(4)], [(0.4, 0.68 - 0.04 * i, 0.36) for i in range(4)], "ychitin", seed, k=0.04, R=B)
    head = bp((1.05, 0, 0.6))
    S.add(ellipsoid(head, (0.35, 0.5, 0.3), B), "black", 0.08, (0.02, 7, seed + 1))
    eyes(S, head + B @ np.array([0.25, 0, 0.18]), B @ np.array([1, 0, 0]), 0.04, 2, "black")
    for s in (-1, 1):
        sh = bp((1.15, s * 0.45, 0.55))
        eo, cp = _blend(CLAW, P["claws"].get(s, "rest"), s)
        el = sh + B @ eo
        cl = bp(cp)
        S.add(rcone(sh, el, 0.12, 0.11), "ychitin", 0.03)
        S.add(rcone(el, cl, 0.12, 0.14), "ychitin", 0.03)
        S.add(ellipsoid(cl, (0.3, 0.2, 0.18), B), "black", 0.06, (0.02, 7, seed + 3 + s))
        gap = 0.12 if (P["claws"].get(s) in ("open",) or (isinstance(P["claws"].get(s), tuple) and "open" in P["claws"][s][:2])) else 0.06
        for e in (-1, 1):
            f0 = cl + B @ np.array([0.2, e * 0.12, 0])
            S.chain([f0, f0 + B @ np.array([0.25, e * (0.06 + gap), 0.02]), f0 + B @ np.array([0.45, -e * 0.03 + e * gap * 0.8, 0])], [0.08, 0.06, 0.01], "black", 0.02)
    tail0 = bp((-0.95, 0, 0.7))
    a, b, c = _blend(TAIL, P["tail"])
    tp = bez(tail0, bp(a), bp(b), bp(c), 6)
    S.chain(list(tp), [0.22, 0.2, 0.18, 0.16, 0.14, 0.13, 0.12], "ychitin", 0.03, (0.012, 9, seed + 5))
    bulb = tp[-1]
    d = (tp[-1] - tp[-2]) / np.linalg.norm(tp[-1] - tp[-2])
    bs = P["bulb"]
    S.add(ellipsoid(bulb + d * 0.15, (0.24 * bs, 0.24 * bs, 0.24 * bs)), "membrane", 0.05, (0.02, 8, seed + 7))
    S.add(ellipsoid(bulb + d * 0.15, (0.1, 0.1, 0.1)), "glow", 0.03)
    S.add(rcone(bulb + d * 0.3, bulb + d * 0.65 + np.array([0, 0, -0.15]), 0.06, 0.004), "black", 0.0)
    for i in range(4):
        for s in (-1, 1):
            hx = 0.5 - 0.45 * i
            hip = bp((hx, s * 0.55, 0.5))
            knee = bp((hx, s * 1.05, 0.95))
            ft = rig.foot(P, i, s, (hx - 0.2 + 0.15 * (1.5 - i), s * 1.55, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s)
            leg(S, hip, knee, ft, 0.07, "ychitin", seed + 10 + i * 2 + s)
    for i in range(3):
        stalk(S, bp((0.3 - 0.5 * i, 0.1 * (i - 1), 0.95)), B @ np.array([-0.3, 0.3 * (i - 1), 1.0]), 0.35, seed, i, "fungus", "spore", 0.045, 0.06)
    for k in range(6):   # control-glow pores (team mask)
        S.add(ellipsoid(bp((0.45 - 0.33 * k, 0.2 * ((k % 2) * 2 - 1), 0.97)), (0.07, 0.07, 0.06)), "glow", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
