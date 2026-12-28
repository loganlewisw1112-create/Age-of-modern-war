"""SOWER frame builder for the handoff (derived from the approved concept model blight_sower.py, redesign 2026-12-12).
Rig params (dx, z, fold, fx) plus: wave (phase of the body wave travelling down the spine), amp (wave amplitude, m),
arch (0..1 the spine arches up to fire), rooted (0..1 legs dug in), legs_t (gait phase), pods [(i, h)] pods leaving vent i
at height h above it, spilled (bool: unripe pods spilled, dead), split (0..1 death: spine split)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin
from blight_common import burst
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot

N = 14


def build_frame(P_in, seed=391):
    P = rig.params(P_in, {"wave": 0.0, "amp": 0.0, "arch": 0.0, "rooted": 0.0, "legs_t": None, "pods": [], "spilled": False, "split": 0.0, "high": 3.6})
    S = Sculpt((-5.9, -3.6, -0.05), (6.0, 3.6, P["high"]), 0.03)
    pts = []
    glow_xy = []
    for i in range(N):
        u = i / (N - 1)
        x = 4.2 - 9.0 * u + P["dx"]
        y = np.sin(u * np.pi * 1.6) * 1.1 + P["amp"] * np.sin(u * np.pi * 3 - P["wave"] * 2 * np.pi)
        z = 1.1 + 0.9 * np.sin(u * np.pi) * P["arch"] - 0.35 * P["fold"] + P["z"]
        pts.append(np.array([x, y, z]))
    for i, c in enumerate(pts):
        r = 0.82 - 0.25 * abs(i - 3) / N
        S.add(ellipsoid(c, (0.5, r * 1.05, r * 0.78)), "black", 0.1, (0.04, 3.5, seed + i))
        if i % 2 == 0:
            fungus_burst(S, c + np.array([0.3, r * 0.5, r * 0.5]), 3, 0.12, seed + 40 + i)
        d = pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        side = np.cross([0, 0, 1.0], d)
        if i % 2 == 1:   # control-glow pores on the back plates, either side of the pod row (team mask)
            glow_xy += [tuple((c + side * s * r * 0.52 + d * 0.12 * s)[:2]) for s in (-1, 1)]
        for s in (-1, 1):
            hip = c + side * s * r * 0.85 - np.array([0, 0, 0.2])
            kn = hip + side * s * 0.75 + np.array([0, 0, 0.45])
            ft = hip + side * s * (1.35 + 0.25 * P["rooted"]) - d * 0.2
            ft[2] = 0.04 - 0.15 * P["rooted"]
            if P["legs_t"] is not None:
                th = 2 * np.pi * (P["legs_t"] - i * 0.09 + (0.5 if s > 0 else 0.0))
                ft = ft + d * 0.3 * np.cos(th)
                ft[2] = max(0.04, ft[2] + 0.3 * max(0.0, np.sin(th)))
            if P["fold"] > 0:
                f = P["fold"]
                kn = kn * (1 - f) + (hip + side * s * 0.5 + np.array([0, 0, 0.5])) * f
                ft = ft * (1 - f) + (hip + side * s * 0.3 + np.array([0, 0, 0.45])) * f
            leg(S, hip, kn, ft, 0.1, "black", seed + 100 + i * 2 + s, spines=i % 2 == 0, claw="black_hi")
        if 1 <= i <= N - 2:
            v = c + np.array([0, 0, r * 0.72])
            if P["split"] > 0 and i % 3 == 0:
                continue
            S.add(rcone(v - np.array([0, 0, 0.1]), v + np.array([0, 0, 0.3]), 0.32, 0.36), "black_hi", 0.06)
            S.add(rcone(v, v + np.array([0, 0, 0.45]), 0.2, 0.26), "flesh_dk", 0.03, None, "c")
            launched = any(j == i for j, _ in P["pods"])
            if not launched:
                S.add(ellipsoid(v + np.array([0, 0, 0.12]), (0.2, 0.2, 0.24)), "ychitin", 0.02, (0.02, 8, seed + 60 + i))
            S.add(ellipsoid(v + np.array([0, 0, 0.3]), (0.11, 0.11, 0.08)), "glow", 0.01)
    blight_animfx.surface_glow(S, glow_xy, 0.12, 0.15, seed + 7, sink=0.35, zmin=0.5)
    head = pts[0] + np.array([0.6, 0, 0.05])
    S.add(ellipsoid(head, (0.7, 0.85, 0.5)), "black", 0.12, (0.04, 5, seed + 2))
    eyes(S, head + np.array([0.45, 0, 0.25]), (1, 0, 0), 0.07, 2, "gun")
    mandibles(S, head + np.array([0.5, 0, -0.15]), (1, 0, -0.2), 0.8, 0.12, "black_hi", 0.4)
    for e in (-1, 1):
        b = head + np.array([0.3, e * 0.55, -0.25])
        S.chain([b, b + np.array([0.6, e * 0.35, -0.1]), b + np.array([0.95, -e * 0.15, -0.3])], [0.13, 0.09, 0.01], "black_hi", 0.02)
    for (i, h) in P["pods"]:
        v = pts[i] + np.array([0, 0, 0.9])
        pod = v + np.array([0.25 * h, 0.1 * h, h])
        S.add(ellipsoid(pod, (0.3, 0.3, 0.42), rot(0, -0.3, 0)), "ychitin", 0.03, (0.02, 8, seed + 80 + i))
        S.add(ellipsoid(pod, (0.12, 0.12, 0.12)), "glow", 0.0)
        for k in range(5):
            S.add(ellipsoid(v + (pod - v) * (k / 6) + np.array([0, 0, 0.05]), (0.1 - 0.012 * k,) * 3), "spore", 0.0)
    if P["spilled"]:
        for k in range(10):
            q = np.array([-3.0 + 6.0 * hn(k, 1, seed), -2.6 + 1.0 * hn(k, 2, seed), 0.22])
            S.add(ellipsoid(q, (0.22, 0.22, 0.25)), "ychitin", 0.0)
    if P["split"] > 0.5:
        burst(S, pts[6] + np.array([0, 0, 1.0]), 1.2 * P["split"], 16, seed + 90)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
