"""BROODER frame builder for the handoff (derived from the approved concept model blight_brooder.py).
Rig params (blight_bugrig; three leg pairs) plus: gape (mandibles), sway (egg-sac swing, m), tail (tail-spike dip, m),
laid [(x, y)] pods planted on the ground (with glowing tips), split (0..1 death: the sac splits, pods spill), pulse."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, mandibles, paint_chitin, segments
from blight_common import burst, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, veins


def build_frame(P_in, seed=281):
    P = rig.params(P_in, {"gape": 0.2, "sway": 0.0, "tail": 0.0, "laid": [], "split": 0.0, "pulse": 1.0})
    S = Sculpt((-4.6, -2.6, -0.05), (2.8 + max(P["dx"], 0), 2.6, 2.8), 0.018)
    B, bp = rig.body(P, (0.0, 0.0, 0.9))
    segments(S, [bp((0.95, 0, 0.95)), bp((0.35, 0, 0.9))], [(0.45, 0.42, 0.38), (0.4, 0.45, 0.4)], "ychitin", seed, k=0.06, R=B)
    head = bp((1.55, 0, 0.95))
    S.add(ellipsoid(head, (0.3, 0.3, 0.27), B), "ychitin", 0.07, (0.02, 8, seed + 1))
    eyes(S, head + B @ np.array([0.22, 0, 0.1]), B @ np.array([1, 0, 0]), 0.045)
    mandibles(S, head + B @ np.array([0.22, 0, -0.1]), B @ np.array([1, 0, -0.25]), 0.4, 0.06, "ychitin", P["gape"])
    pu = P["pulse"]
    sac = [bp((-0.35 - 0.6 * i, P["sway"] * (i / 4.0) ** 1.5, 0.72 - 0.05 * i)) for i in range(5)]
    sr = [(0.42 * pu, (0.62 - 0.03 * i) * pu, (0.55 - 0.03 * i) * pu) for i in range(5)]
    segments(S, sac, sr, "membrane", seed + 2, k=0.06, burst=P["split"] < 0.5, R=B)
    for i, (c, r) in enumerate(zip(sac, sr)):
        for k in range(4):
            a = 2 * np.pi * hn(i, k, seed)
            q = c + B @ np.array([(hn(i, k + 5, seed) - 0.5) * 0.4, np.cos(a) * r[1] * 0.72, np.sin(a) * r[2] * 0.6 + 0.05])
            S.add(ellipsoid(q, (0.16, 0.13, 0.13)), "ychitin", 0.08, (0.015, 10, seed + 20 + i * 4 + k))
            if k == 0:
                S.add(ellipsoid(q + B @ np.array([0, 0, 0.1]), (0.07, 0.07, 0.06)), "glow", 0.01)
    gxy = [tuple((c + B @ np.array([0.1 * (j % 2), s * 0.28, 0]))[:2]) for j, c in enumerate(sac) for s in (-1, 1)]
    blight_animfx.surface_glow(S, gxy, 0.085, 0.11, seed + 7, sink=0.35, zmin=0.4)   # control-glow pores on the egg sac (team mask)
    tl = sac[-1] + B @ np.array([-0.3, 0, 0.0])
    tail = bez(tl, bp((-3.4, P["sway"], 0.6 - P["tail"] * 0.5)), bp((-3.7, P["sway"], 0.9 - P["tail"])), bp((-3.9, P["sway"], 0.7 - P["tail"] * 1.3)), 5)
    tail = [np.array([p[0], p[1], max(p[2], 0.08)]) for p in tail]
    S.chain(list(tail), [0.16, 0.13, 0.1, 0.07, 0.04, 0.006], "ychitin", 0.04)
    if P["split"] > 0:
        sp = P["split"]
        S.add(ellipsoid(sac[2] + np.array([0, -0.5, 0.1]), (0.9 * sp, 0.3 * sp + 0.02, 0.3)), "flesh_dk", 0.06, None, "c")
        for k in range(int(14 * sp)):
            q = np.array([-1.6 + 1.6 * hn(k, 1, seed), -1.0 - 1.2 * hn(k, 2, seed), 0.12])
            S.add(ellipsoid(q, (0.17, 0.14, 0.12)), "ychitin" if k % 3 else "membrane", 0.0, (0.015, 10, seed + 40 + k))
        if sp > 0.5:
            burst(S, sac[2] + np.array([0, -0.6, 0.4]), 0.8, 12, seed + 50)
    for (lx, ly) in P["laid"]:
        q = np.array([lx, ly, 0.18])
        S.add(ellipsoid(q, (0.2, 0.17, 0.2)), "ychitin", 0.04, (0.02, 10, seed + 80 + int(lx * 7 + ly * 3) % 50))
        S.add(ellipsoid(q + np.array([0, 0, 0.13]), (0.08, 0.08, 0.06)), "glow", 0.01)
    for i, (hx, fx) in enumerate(((1.0, 1.45), (0.45, 0.5), (-0.05, -0.4))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.38, 0.85))
            knee = bp((hx, s * 0.95, 1.25))
            ft = rig.foot(P, i, s, (fx, s * 1.25, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s)
            leg(S, hip, knee, ft, 0.07, "ychitin", seed + 60 + i * 2 + s)
    for i in range(4):
        stalk(S, bp((0.95 - 0.55 * i, (i - 1.5) * 0.15, 1.3 - 0.05 * i)), B @ np.array([-0.3, (i - 1.5) * 0.3, 1.0]), 0.35 + 0.2 * hn(i, 3, seed), seed, i,
              "fungus", "spore", 0.045, 0.06)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)
        veins(V, ["membrane"], 2.8, 0.86, "flesh", seed + 3)

    return S, paint
