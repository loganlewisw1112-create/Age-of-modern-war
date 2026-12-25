"""FLENSER frame builder for the handoff (derived from the approved concept model blight_flenser.py).
Rig params (blight_bugrig; two leg pairs) plus: arms {s: key | (key1, key2, t)} raptorial-arm poses
(rest, cocked, strike, grab, guard, dead), crouch (0..1 ambush stance, body lowered), gape (mandibles)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, ribcage
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, rcone, rot

ARMS = {"rest": ((0.65, 0.22, 2.05), (0.5, 0.2, 1.45), (0.7, 0.16, 1.65)),
        "cocked": ((0.5, 0.25, 2.45), (0.75, 0.2, 2.75), (0.95, 0.15, 2.55)),
        "strike": ((1.0, 0.2, 2.1), (1.8, 0.15, 1.5), (1.95, 0.1, 1.05)),
        "grab": ((0.75, 0.25, 2.35), (1.15, 0.2, 1.75), (1.05, 0.12, 1.35)),
        "guard": ((0.55, 0.3, 2.1), (0.75, 0.12, 2.3), (0.6, 0.02, 2.0)),
        "dead": ((0.5, 0.3, 1.5), (0.4, 0.2, 1.1), (0.6, 0.15, 1.2))}


def build_frame(P_in, seed=331):
    P = rig.params(P_in, {"arms": {}, "crouch": 0.0, "gape": 0.5})
    S = Sculpt((-2.2, -2.7, -0.05), (2.8 + max(P["dx"], 0), 2.7, 3.4), 0.014)
    lo = -0.5 * P["crouch"]
    P2 = dict(P)
    P2["z"] = P["z"] + lo
    B, bp = rig.body(P2, (0.0, 0.0, 1.0))
    ab = bp((-0.75, 0, 0.95))
    S.add(ellipsoid(ab, (0.75, 0.33, 0.3), B @ rot(0, 0.15, 0)), "ychitin", 0.0, (0.02, 6, seed))
    th0, th1 = bp((-0.05, 0, 1.0)), bp((0.25, 0, 1.95))
    S.add(rcone(th0, th1, 0.2, 0.13), "ychitin", 0.05, (0.015, 8, seed + 1))
    ribcage(S, (th0 + th1) / 2 + B @ np.array([0.12, 0, 0]), B @ np.array([1, 0, 0.3]), B @ np.array([-0.3, 0, 1]), 0.3)
    head = bp((0.38, 0, 2.2))
    S.add(ellipsoid(head, (0.14, 0.22, 0.14), B), "ychitin", 0.03)
    eyes(S, head + B @ np.array([0.02, 0, 0.04]), B @ np.array([1, 0, 0]), 0.07, 1, "black")
    mandibles(S, head + B @ np.array([0.1, 0, -0.1]), B @ np.array([1, 0, -0.5]), 0.15, 0.03, "black", P["gape"])
    for s in (-1, 1):
        spec = P["arms"].get(s, "rest")
        if isinstance(spec, str):
            spec = (spec, spec, 0.0)
        k1, k2, tt = spec
        el, wr, hk = [bp(np.array(a) * np.array([1, s, 1]) * (1 - tt) + np.array(b) * np.array([1, s, 1]) * tt) for a, b in zip(ARMS[k1], ARMS[k2])]
        sh = bp((0.25, s * 0.14, 1.85))
        S.add(rcone(sh, el, 0.08, 0.075), "ychitin", 0.02)
        S.add(rcone(el, wr, 0.09, 0.07), "ychitin", 0.02)
        S.chain(list(bez(wr, wr + (hk - wr) * 0.5 + np.array([0, 0, 0.05]), hk, hk + (hk - wr) * 0.35, 3)), [0.06, 0.05, 0.035, 0.006], "bone", 0.01)
        for k in range(5):
            p = el + (wr - el) * (0.15 + 0.17 * k)
            cr = np.cross(wr - el, B @ np.array([0, s * 1.0, 0]))
            S.add(rcone(p, p + cr * 0.25, 0.02, 0.003), "bone", 0.0)
    for i, hx in enumerate((-0.05, -0.3)):
        for s in (-1, 1):
            hip = bp((hx, s * 0.12, 1.0))
            knee = bp((hx + 0.05, s * 0.65, 1.55 - 0.3 * P["crouch"]))
            ft = rig.foot(P, i, s, (hx + 0.4 * (0.5 - i), s * (1.05 + 0.2 * P["crouch"]), 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.3, 0.3)
            leg(S, hip, knee, ft, 0.05, "ychitin", seed + 10 + i * 2 + s)
    fungus_burst(S, ab + B @ np.array([0.2, 0.15, 0.25]), 6, 0.12, seed + 20)
    fungus_burst(S, ab + B @ np.array([-0.4, -0.1, 0.22]), 5, 0.1, seed + 21)
    stalk(S, ab + B @ np.array([-0.2, 0.0, 0.28]), B @ np.array([-0.6, 0.2, 1.0]), 0.4, seed, 0, "fungus", "spore", 0.04, 0.05)
    for k in range(5):   # control-glow pores (team mask)
        S.add(ellipsoid(ab + B @ np.array([-0.55 + 0.25 * k, 0.12 * ((k % 2) * 2 - 1), 0.3]), (0.065, 0.065, 0.055)), "glow", 0.015)
    S.add(ellipsoid((th0 + th1) / 2 + B @ np.array([0.05, 0, 0]), (0.08, 0.08, 0.12)), "glow", 0.02)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
