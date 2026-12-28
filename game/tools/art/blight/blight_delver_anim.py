"""DELVER frame builder for the handoff (derived from the approved concept model blight_delver.py).
Rig params (blight_bugrig; two walking leg pairs) plus: shovels {s: key | (key1, key2, t)} forelimb poses (rest, dig,
raise, swipe), buried (0..1 sinks into the ground, nose first), mound (0..1 heaped dirt over a tunnel), slab (0..1 a
floor slab bursting apart around it), far."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, mandibles, paint_chitin, segments
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

SH = {"rest": ((1.75, 0.95, 0.9), (2.25, 0.85, 0.55)), "dig": ((1.85, 0.8, 0.6), (2.3, 0.6, 0.1)),
      "raise": ((1.8, 0.9, 1.4), (2.3, 0.7, 1.9)), "swipe": ((1.9, 0.75, 1.0), (2.6, 0.35, 0.7))}


def build_frame(P_in, seed=251):
    P = rig.params(P_in, {"shovels": {}, "buried": 0.0, "mound": 0.0, "slab": 0.0, "far": 3.4, "show": True})
    S = Sculpt((-3.4 + min(P["dx"], 0), -2.8, -0.05), (max(3.4, P["far"]) + max(P["dx"], 0), 2.8, 3.8), 0.02)
    if P["show"]:
        P2 = dict(P)
        P2["z"] = P["z"] - 1.6 * P["buried"]
        P2["pitch"] = P["pitch"] - 0.35 * P["buried"]
        B, bp = rig.body(P2, (0.0, 0.0, 0.85))
        C = [bp((1.0 - 0.55 * i, 0, 0.85)) for i in range(5)]
        segments(S, C, [(0.42, 0.62 - 0.02 * i, 0.55 - 0.02 * i) for i in range(5)], "ychitin", seed, k=0.04, R=B)
        head = bp((1.55, 0, 0.8))
        S.add(ellipsoid(head, (0.45, 0.55, 0.45), B), "black", 0.1, (0.04, 5, seed + 1))
        eyes(S, head + B @ np.array([0.38, 0, 0.12]), B @ np.array([1, 0, 0]), 0.04, 2)
        mandibles(S, head + B @ np.array([0.38, 0, -0.15]), B @ np.array([1, 0, -0.2]), 0.3, 0.05, "black")
        for s in (-1, 1):
            spec = P["shovels"].get(s, "rest")
            if isinstance(spec, str):
                spec = (spec, spec, 0.0)
            k1, k2, tt = spec
            el, sp = [bp(np.array(a) * np.array([1, s, 1]) * (1 - tt) + np.array(b) * np.array([1, s, 1]) * tt) for a, b in zip(SH[k1], SH[k2])]
            sh = bp((1.35, s * 0.5, 0.7))
            S.add(rcone(sh, el, 0.17, 0.15), "ychitin", 0.04)
            S.add(ellipsoid(sp, (0.45, 0.32, 0.08), B @ rot(s * 0.4, -0.4, s * 0.5)), "black", 0.04, (0.02, 7, seed + 5 + s))
            S.add(rcone(el, sp, 0.15, 0.12), "ychitin", 0.04)
            for k in range(4):
                a = -0.6 + 0.4 * k
                S.add(rcone(sp, sp + B @ np.array([0.45 * np.cos(a), s * 0.25 * np.sin(a) + s * 0.1, -0.1]), 0.06, 0.01), "bone", 0.01)
        for i in range(2):
            for s in (-1, 1):
                hx = -0.3 - 0.9 * i
                hip = bp((hx, s * 0.5, 0.65))
                knee = bp((hx - 0.1, s * 1.05, 1.0))
                ft = rig.foot(P, i, s, (hx - 0.4, s * 1.45, 0.04), ground=P["buried"] < 0.05)
                if P["buried"] > 0:
                    ft = ft + np.array([0, 0, -1.6 * P["buried"]])
                knee, ft = rig.fold(P, hip, knee, ft, s)
                leg(S, hip, knee, ft, 0.11, "ychitin", seed + 20 + i * 2 + s)
        for i in range(4):
            stalk(S, bp((0.4 - 0.55 * i, 0.0, 1.35)), B @ np.array([-0.4, (i - 1.5) * 0.3, 1.0]), 0.35 + 0.15 * hn(i, 3, seed), seed, i,
                  "fungus", "spore", 0.05, 0.06)
        for k in range(6):   # control-glow pores in the joints (team mask)
            S.add(ellipsoid(bp((0.75 - 0.5 * k, 0.38 * ((k % 2) * 2 - 1), 1.3)), (0.075, 0.075, 0.065)), "glow", 0.015)
    if P["mound"] > 0:
        m = P["mound"]
        S.add(ellipsoid((P["dx"], 0, 0.0), (1.9, 1.2, 0.5 * m)), "dirt", 0.1, (0.06, 3, seed + 70))
        for k in range(12):
            a = 6.28 * hn(k, 71, seed)
            d = 0.6 + 1.2 * hn(k, 72, seed)
            rr = 0.1 + 0.15 * hn(k, 73, seed)
            S.add(ellipsoid((P["dx"] + np.cos(a) * d * 1.2, np.sin(a) * d * 0.7, 0.2 * m + rr * 0.5), (rr, rr, rr * 0.8)), "dirt", 0.04)
        for k in range(4):   # glow seeping through the cracks of the heaving mound (team mask while underground)
            a = 1.57 * k + 0.4
            S.add(ellipsoid((P["dx"] + np.cos(a) * 0.5, np.sin(a) * 0.35, 0.42 * m), (0.08, 0.08, 0.06)), "glow", 0.0)
    if P["slab"] > 0:
        sl = P["slab"]
        for k in range(10):
            a = 2 * np.pi * k / 10
            c = np.array([1.2 + np.cos(a) * 1.4 * (0.6 + 0.4 * sl), np.sin(a) * 1.4 * (0.6 + 0.4 * sl), 0.15])
            S.add(rbox(c, (0.55, 0.4, 0.14), 0.03, rot(a, 0.25 * np.cos(a) * sl, 0.3 * np.sin(a) * sl)), "concrete", 0.0)
        for k in range(int(16 * sl)):
            q = np.array([1.2 + (hn(k, 1, seed) - 0.5) * 3.0, (hn(k, 2, seed) - 0.5) * 3.0, 0.4 + 1.6 * hn(k, 3, seed) * sl])
            sz = 0.08 + 0.14 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz * 0.8, sz * 0.6), 0.02, rot(hn(k, 5, seed) * 6, hn(k, 6, seed), 0)), "concrete", 0.0)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
