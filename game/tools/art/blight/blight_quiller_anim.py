"""QUILLER frame builder for the handoff (derived from the approved concept model blight_quiller.py).
Rig params (blight_bugrig; three leg pairs) plus: fan (spine fan raise, rad), spent (share of spines fired: gaps in the
fan), volley [(x, y, z, dx, dy, dz)] spines in flight, stuck [(x, y, z, dx, dy, dz)] spines stuck in the ground,
flip (0..1 rolls onto its back, dead), far."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def _spine(S, base, d, ln, r=0.05, mat="ychitin"):
    d = np.asarray(d, float) / np.linalg.norm(d)
    base = np.asarray(base, float)
    S.add(rcone(base, base + d * ln, r, r * 0.15), mat, 0.01)
    side = np.cross(d, [0, 0, 1.0])
    side = side / max(np.linalg.norm(side), 1e-3)
    S.add(rcone(base + d * ln * 0.85, base + d * ln * 0.75 + side * 0.05, r * 0.25, 0.004), "bone", 0.0)


def build_frame(P_in, seed=211):
    P = rig.params(P_in, {"fan": 0.0, "spent": 0.0, "volley": [], "stuck": [], "flip": 0.0, "far": 2.2})
    S = Sculpt((-2.4, -2.4, -0.05), (max(2.4, P["far"]), 2.4, 2.8), 0.014)
    P2 = dict(P)
    P2["roll"] = P["roll"] + np.pi * 0.95 * P["flip"]
    P2["z"] = P["z"] - 0.1 * P["flip"]
    B, bp = rig.body(P2, (0.0, 0.0, 0.65))
    body = bp((0, 0, 0.65))
    S.add(ellipsoid(body, (0.82, 0.68, 0.46), B), "ychitin", 0.0, (0.03, 4, seed))
    head = body + B @ np.array([0.78, 0, -0.05])
    S.add(ellipsoid(head, (0.24, 0.22, 0.2), B), "ychitin", 0.08, (0.015, 9, seed + 1))
    mandibles(S, head + B @ np.array([0.18, 0, -0.08]), B @ np.array([1, 0, -0.2]), 0.25, 0.04, "ychitin")
    eyes(S, head + B @ np.array([0.15, 0, 0.07]), B @ np.array([1, 0, 0.1]), 0.04)
    Rf = B @ rot(0, -P["fan"], 0)
    for i in range(24):
        a = (i / 23 - 0.5) * 2.6
        el = 0.6 + 0.45 * hn(i, 1, seed)
        d = Rf @ np.array([-np.sin(el) * 0.6, np.sin(a) * np.cos(el), np.cos(a) * np.cos(el) + 0.4])
        base = body + B @ np.array([-0.15, np.sin(a) * 0.45, 0.3 * np.cos(a)])
        if hn(i, 9, seed) < P["spent"]:
            continue
        _spine(S, base, d, 0.7 + 0.35 * hn(i, 2, seed))
        fungus_burst(S, base + d * 0.12, 2, 0.08, seed + 40 + i)
    for i in range(6):
        s = -1 if i < 3 else 1
        k = i % 3
        hip = body + B @ np.array([0.35 - k * 0.35, s * 0.55, -0.15])
        knee = hip + B @ np.array([0.0, s * 0.45, 0.25])
        ft = rig.foot(P, k, s, (0.35 - k * 0.35 + 0.1 * (1 - k), s * 1.3, 0.04))
        if P["flip"] > 0:
            f = P["flip"]
            ft = ft * (1 - f) + (hip + B @ np.array([0, s * 0.3, 0.55])) * f
            knee = knee * (1 - f) + (hip + B @ np.array([0.0, s * 0.45, 0.35])) * f
        leg(S, hip, knee, ft, 0.06, "ychitin", seed + 60 + i)
    stalk(S, body + B @ np.array([-0.55, 0.1, 0.35]), B @ np.array([-1, 0.2, 0.8]), 0.35, seed, 0, "fungus", "spore", 0.045, 0.06)
    stalk(S, body + B @ np.array([-0.55, -0.15, 0.3]), B @ np.array([-1, -0.3, 0.8]), 0.3, seed, 1, "fungus", "spore", 0.04, 0.05)
    for k in range(6):   # control-glow pores between the spine roots (team mask)
        S.add(ellipsoid(body + B @ np.array([-0.35 + 0.15 * k, 0.32 * ((k % 2) * 2 - 1), 0.42]), (0.065, 0.065, 0.055)), "glow", 0.015)
    for (x, y, z, dx, dy, dz) in P["volley"]:
        _spine(S, (x, y, z), (dx, dy, dz), 0.7)
    for (x, y, z, dx, dy, dz) in P["stuck"]:
        _spine(S, (x, y, z), (dx, dy, dz), 0.7)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "weak", seed)

    return S, paint
