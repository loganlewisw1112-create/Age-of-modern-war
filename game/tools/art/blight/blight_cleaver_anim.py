"""CLEAVER frame builder for the handoff (derived from the approved concept model blight_cleaver.py).
Rig params (blight_bugrig; two walking leg pairs) plus: scythes {s: key | (key1, key2, t)} forelimb poses (rest, raised,
slash, hook, guard, dead), gape (mandibles)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone

SC = {"rest": ((0.8, 0.5, 1.8), (1.4, 0.38, 0.85)), "raised": ((1.0, 0.45, 1.85), (1.95, 0.3, 1.6)),
      "high": ((0.75, 0.45, 2.35), (0.9, 0.35, 3.0)), "slash": ((1.15, 0.4, 1.35), (2.05, 0.2, 0.25)),
      "hook": ((1.2, 0.45, 1.5), (2.2, 0.3, 1.1)), "pull": ((0.9, 0.5, 1.45), (1.7, 0.35, 0.9)),
      "guard": ((0.9, 0.35, 1.7), (1.2, -0.05, 1.3)), "dead": ((0.7, 0.6, 1.4), (0.9, 0.3, 1.2))}


def build_frame(P_in, seed=201):
    P = rig.params(P_in, {"scythes": {}, "gape": 0.2})
    S = Sculpt((-2.6, -2.4, -0.05), (2.8 + max(P["dx"], 0), 2.4, 3.4), 0.015)
    B, bp = rig.body(P, (0.0, 0.0, 1.0))
    C = [bp(c) for c in ((0.3, 0, 1.05), (-0.3, 0, 1.0), (-0.8, 0, 0.95), (-1.22, 0, 0.88))]
    segments(S, C, [(0.5, 0.38, 0.34), (0.45, 0.42, 0.38), (0.42, 0.38, 0.34), (0.3, 0.26, 0.24)], "ychitin", seed, R=B)
    head = bp((0.88, 0, 1.15))
    S.add(ellipsoid(head, (0.27, 0.24, 0.22), B), "ychitin", 0.06, (0.015, 9, seed + 9))
    mandibles(S, head + B @ np.array([0.2, 0, -0.08]), B @ np.array([1, 0, -0.3]), 0.32, 0.05, "ychitin", P["gape"])
    eyes(S, head + B @ np.array([0.18, 0, 0.08]), B @ np.array([1, 0, 0.1]), 0.045)
    fungus_burst(S, head + B @ np.array([-0.05, 0.12, 0.2]), 5, 0.1, seed + 11)
    for s in (-1, 1):
        spec = P["scythes"].get(s, "rest")
        if isinstance(spec, str):
            spec = (spec, spec, 0.0)
        k1, k2, tt = spec
        el, tip = [bp(np.array(a) * np.array([1, s, 1]) * (1 - tt) + np.array(b) * np.array([1, s, 1]) * tt) for a, b in zip(SC[k1], SC[k2])]
        sh = bp((0.55, s * 0.3, 1.1))
        S.add(rcone(sh, el, 0.1, 0.08), "ychitin", 0.03)
        S.add(ellipsoid(el, (0.1, 0.1, 0.1)), "ychitin", 0.02)
        blade = bez(el, el + (tip - el) * 0.4 + np.array([0.15, 0, 0.12]), tip - (tip - el) * 0.15 + np.array([0.08, 0, 0]), tip, 6)
        S.chain(list(blade), [0.085, 0.08, 0.07, 0.055, 0.04, 0.022, 0.006], "bone", 0.02)
        for k in range(1, 6):
            p = blade[k]
            d = blade[k + 1] - blade[k - 1]
            d /= np.linalg.norm(d)
            inward = np.cross(d, B @ np.array([0, s * 1.0, 0]))
            inward = inward / max(np.linalg.norm(inward), 1e-3)
            S.add(rcone(p, p - inward * 0.11 + d * 0.04, 0.025, 0.003), "bone", 0.0)
    for i, (hx, kx, fx) in enumerate(((0.15, 0.3, 0.55), (-0.35, -0.35, -0.45))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.36, 0.95))
            knee = bp((kx, s * 1.0, 1.45))
            ft = rig.foot(P, i, s, (fx, s * 1.35, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s, 0.45, 0.35)
            leg(S, hip, knee, ft, 0.07, "ychitin", seed + 20 + i * 2 + s)
    for i in range(5):
        x = -1.1 + i * 0.35
        stalk(S, bp((x, (hn(i, 1, seed) - 0.5) * 0.3, 1.35 - abs(x + 0.3) * 0.12)), B @ np.array([-0.3, (i - 2) * 0.15, 1.0]),
              0.35 + 0.25 * hn(i, 2, seed), seed, i, "fungus", "spore", 0.045, 0.06, i == 3)
    for k in range(6):   # control-glow pores along the spine (team mask)
        S.add(ellipsoid(bp((-1.05 + 0.3 * k, 0.17 * ((k % 2) * 2 - 1), 1.3 - 0.03 * abs(k - 2.5))), (0.065, 0.065, 0.055)), "glow", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "weak", seed)

    return S, paint
