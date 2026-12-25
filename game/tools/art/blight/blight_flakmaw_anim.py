"""FLAKMAW frame builder for the handoff (derived from the approved concept model blight_flakmaw.py).
Rig params (blight_bugrig; three leg pairs) plus: aim (lx, ly) the sky-throat leans toward, flare (gill ring flare),
collapse (0..1 death: the throat folds over), shots [(x, y, z, r)] spore-shrapnel bursts in the air, trail (x, y, z)
the line of spore shrapnel leaving the throat toward a point, high."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, leg, mandibles, paint_chitin, segments
from blight_common import burst, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def build_frame(P_in, seed=241):
    P = rig.params(P_in, {"aim": (0.0, 0.0), "flare": 1.0, "collapse": 0.0, "shots": [], "trail": None, "high": 3.2})
    S = Sculpt((-2.6, -2.6, -0.05), (3.4, 2.6, P["high"]), 0.016)
    B, bp = rig.body(P, (0.0, 0.0, 0.85))
    segments(S, [bp((0.45, 0, 0.85)), bp((-0.35, 0, 0.9))], [(0.55, 0.5, 0.42), (0.7, 0.66, 0.5)], "ychitin", seed, k=0.08, R=B)
    head = bp((1.0, 0, 0.8))
    S.add(ellipsoid(head, (0.25, 0.24, 0.22), B), "ychitin", 0.07, (0.015, 9, seed + 1))
    eyes(S, head + B @ np.array([0.18, 0, 0.08]), B @ np.array([1, 0, 0]), 0.04)
    mandibles(S, head + B @ np.array([0.18, 0, -0.08]), B @ np.array([1, 0, -0.3]), 0.22, 0.04, "ychitin")
    cl = P["collapse"]
    base = bp((-0.3, 0, 1.2))
    top_up = bp((-0.4 + P["aim"][0], P["aim"][1], 2.2))
    top = top_up * (1 - cl) + bp((-0.7, 0.3, 1.5)) * cl
    rt = 0.62 * (1 - cl) + 0.42 * cl
    S.add(rcone(base, top, 0.5, rt), "ychitin", 0.12, (0.03, 5, seed + 2))
    ax = (top - base) / np.linalg.norm(top - base)
    S.add(rcone(base + ax * 0.3, top + ax * 0.3, 0.3, rt * 0.75), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(base + ax * 0.45, (0.24, 0.24, 0.17)), "glow", 0.04)
    u = np.cross(ax, [0, 1.0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(ax, u)
    fl = P["flare"]
    for k in range(16):
        a = 2 * np.pi * k / 16
        d = u * np.cos(a) + v * np.sin(a)
        c = top + d * (rt + 0.25 * fl)
        R = np.stack([d * np.cos(0.35 * fl) + ax * np.sin(0.35 * fl), np.cross(ax, d), ax], 1)
        S.add(ellipsoid(c, (0.3 * fl, 0.12, 0.03), R), "gill" if k % 2 else "flesh", 0.04, (0.012, 12, seed + 10 + k))
        S.add(rcone(top + d * rt * 0.95, top + d * rt * 0.55 - ax * 0.1, 0.03, 0.004), "bone", 0.0)
    for k in range(8):   # glow ring on the inner wall of the throat lip, seen when looking into the funnel (team mask)
        a = 2 * np.pi * k / 8
        S.add(ellipsoid(top - ax * 0.05 + (u * np.cos(a) + v * np.sin(a)) * rt * 0.74, (0.08, 0.08, 0.07)), "glow", 0.0)
    L = np.linalg.norm(top - base)
    for k in range(6):   # control-glow pores on the outside of the throat stalk, sized to read at game scale
        a = 2 * np.pi * k / 6 + 0.2
        t = 0.35 if k % 2 else 0.62
        rr = 0.07 + 0.015 * hn(k, 9, seed)
        S.add(ellipsoid(base + ax * t * L + (u * np.cos(a) + v * np.sin(a)) * (0.5 + (rt - 0.5) * t + 0.02), (rr, rr, rr)), "glow", 0.02)
    tc = bp((0.45, 0, 0.85))
    for n in ((0.6, 0.4, 0.7), (0.6, -0.4, 0.7), (0.9, 0.0, 0.45)):   # pores on the thorax
        n = np.array(n) / np.linalg.norm(n)
        S.add(ellipsoid(tc + B @ (np.array([0.55, 0.5, 0.42]) * n * 0.97), (0.07, 0.07, 0.06)), "glow", 0.02)
    for i, (hx, fx) in enumerate(((0.45, 0.9), (0.0, 0.05), (-0.55, -0.95))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.45, 0.8))
            knee = bp((hx, s * 0.95, 1.2))
            ft = rig.foot(P, i, s, (fx, s * 1.25, 0.04))
            knee, ft = rig.fold(P, hip, knee, ft, s)
            leg(S, hip, knee, ft, 0.075, "ychitin", seed + 30 + i * 2 + s)
    for i in range(4):
        stalk(S, bp((-0.9 + 0.15 * i, (i - 1.5) * 0.3, 1.25)), B @ np.array([-1.0, (i - 1.5) * 0.4, 0.9]), 0.35 + 0.15 * hn(i, 3, seed), seed, i,
              "fungus", "spore", 0.045, 0.06)
    for j, (cx, cy, cz, r) in enumerate(P["shots"]):
        c = np.array([cx, cy, cz])
        for k in range(18):
            a, b = 6.28 * hn(k, 2 + j, seed), 3.14 * hn(k, 3 + j, seed)
            d = 0.2 + r * hn(k, 4 + j, seed)
            q = c + np.array([np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), np.cos(b)]) * d
            S.add(ellipsoid(q, (0.05 + 0.05 * hn(k, 5, seed),) * 3), "ychitin" if k % 2 else "spore", 0.0)
    if P["trail"] is not None:
        tg = np.asarray(P["trail"], float)
        for k in range(14):
            q = top + (tg - top) * (k / 14) + (np.array([hn(k, 6, seed), hn(k, 7, seed), hn(k, 8, seed)]) - 0.5) * 0.35
            S.add(ellipsoid(q, (0.05, 0.05, 0.05)), "ychitin", 0.0)
    if cl > 0.6:
        burst(S, top, 0.7, 14, seed + 80)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
