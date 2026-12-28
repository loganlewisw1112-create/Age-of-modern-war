"""BLISTER frame builder for the handoff (derived from the approved concept model blight_blister.py).
Frame params: sc (sx, sy, sz) sac swell/sag, pitch, roll, z, dx (body), legs {i: (dx, dy, lift)} for the six root-legs,
popped (False | "flaps" | "dead"), swirl (phase of the spore smoke inside the sac), vent (pucker 0..1),
holes [(x, y, z)] punctures, fx (blight_animfx effects), fxseed."""
import numpy as np

import blight_animfx
from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rot, veins

DEF = {"sc": (1.0, 1.0, 1.0), "pitch": 0.0, "roll": 0.0, "z": 0.0, "dx": 0.0, "legs": {}, "popped": False, "swirl": 0.0,
       "vent": 0.5, "holes": [], "fx": [], "fxseed": 0}


def build_frame(P_in, seed=51):
    P = dict(DEF)
    P.update(P_in)
    sc = np.array(P["sc"], float)
    S = Sculpt((-3.6, -3.6, -0.05), (4.2, 3.6, 4.6), 0.02)
    B = rot(0.0, P["pitch"], P["roll"])
    c0 = np.array([0.0, 0.0, 0.62])
    t = np.array([P["dx"], 0.0, P["z"]])

    def bp(v):
        return B @ ((np.asarray(v, float) - c0) * sc) + c0 + t

    popped = P["popped"]
    if not popped:
        S.add(ellipsoid(bp((0, 0, 0.98)), (1.2 * sc[0], 0.98 * sc[1], 0.74 * sc[2]), B), "membrane", 0.0, (0.06, 2.0, seed))
        S.add(ellipsoid(bp((0.05, 0, 0.62)), (1.0 * sc[0], 0.84 * sc[1], 0.42 * sc[2]), B), "membrane", 0.32, (0.04, 2.6, seed + 1))
        for i in range(9):
            th = 0.5 + 2.1 * hn(i, 1, seed)
            ph = (hn(i, 2, seed) - 0.5) * 3.0 + np.pi / 2
            c = np.array([-1.2 * np.cos(th), 0.98 * np.sin(th) * np.cos(ph), 0.98 + 0.74 * np.sin(th) * np.sin(ph)])
            rr = (0.2 + 0.18 * hn(i, 3, seed)) * (0.8 + 0.4 * sc[2])
            S.add(ellipsoid(bp(c), (rr, rr, rr * 0.8)), "membrane", 0.16, (0.03, 6, seed + 10 + i))
        vc = bp((1.18, 0, 0.92))
        pk = 0.1 + 0.06 * P["vent"]
        S.add(ellipsoid(vc, (0.12, pk + 0.04, pk + 0.02), B), "flesh_dk", 0.04, None, "c")
        for k in range(10):
            a = 2 * np.pi * k / 10
            S.add(ellipsoid(bp((1.17, (0.12 + pk * 0.4) * np.cos(a), 0.92 + (0.12 + pk * 0.4) * np.sin(a))), (0.05, 0.05, 0.05)), "flesh", 0.04)
        S.add(ellipsoid(bp((1.02, 0, 0.92)), (0.06, 0.06, 0.06)), "glow", 0.02)
        for (hx, hy, hz) in P["holes"]:
            h = bp((hx, hy, hz))
            S.add(ellipsoid(h, (0.09, 0.09, 0.09)), "flesh_dk", 0.03, None, "c")
            S.add(ellipsoid(h, (0.15, 0.15, 0.15)), "flesh", 0.03)
        xy = [bp((-0.9 + 1.7 * hn(i, 40, seed), (hn(i, 41, seed) - 0.5) * 1.5, 1.5))[:2] for i in range(13)]
        blight_animfx.surface_glow(S, xy, 0.065, 0.095, seed)
        for i in range(6):
            u = hn(i, 30, seed) - 0.5
            base = bp((-0.35 + 0.5 * hn(i, 31, seed), u * 1.2, 1.66 - u * u * 0.5))
            stalk(S, base, B @ np.array([-0.3, u, 1.0]), (0.45 + 0.35 * hn(i, 32, seed)) * (0.8 + 0.2 * sc[2]), seed, i, "fungus", "spore", 0.06, 0.07, i == 2)
    else:
        z0 = 0.0 if popped == "dead" else 0.35
        for i in range(9):
            a = 2 * np.pi * i / 9 + hn(i, 1, seed) * 0.4
            c = np.array([np.cos(a) * 0.7 + P["dx"], np.sin(a) * 0.6, z0 + 0.08])
            R = rot(a, 0.0, 0.0) @ rot(0, -0.25 if popped == "dead" else -0.9, 0)
            S.add(ellipsoid(c, (0.55, 0.35, 0.03), R), "membrane", 0.04, (0.03, 6, seed + 50 + i))
        S.add(ellipsoid((P["dx"], 0, z0 + 0.12), (0.45, 0.4, 0.14)), "flesh_dk", 0.08, (0.03, 7, seed + 60))
        S.add(ellipsoid((P["dx"], 0, z0 + 0.2), (0.08, 0.08, 0.06)), "glow", 0.02)
    # Six stubby root-legs.
    for i in range(6):
        side = -1 if i < 3 else 1
        ang = np.pi / 2 * side + (i % 3 - 1) * 0.6 * side
        hz = 0.45 if not popped else 0.2
        hp = np.array([np.cos(ang) * 0.65 * sc[0], np.sin(ang) * 0.6 * sc[1], hz]) + t * np.array([1, 1, 0.6])
        off = P["legs"].get(i, (0.0, 0.0, 0.0))
        ft = np.array([np.cos(ang) * 1.25 + off[0] + P["dx"], np.sin(ang) * 1.05 + off[1], 0.03 + off[2]])
        if popped == "dead":
            ft = np.array([ft[0] * 1.25, ft[1] * 1.25, 0.03])
        pts = bez(hp, hp + (ft - hp) * 0.4 + (0, 0, 0.2), ft + (0, 0, 0.25), ft, 5)
        S.roots(list(pts), list(np.linspace(0.2, 0.13, len(pts))), "root", 0.8, 3, 0.03, (0.015, 8, seed + 80 + i), seed + i)
        d = np.array([np.cos(ang), np.sin(ang)])
        for k in range(3):
            aa = (k - 1) * 0.6
            dd = np.array([d[0] * np.cos(aa) - d[1] * np.sin(aa), d[0] * np.sin(aa) + d[1] * np.cos(aa), 0])
            S.chain([ft + (0, 0, 0.04), ft + dd * 0.18 + (0, 0, 0.06), ft + dd * 0.3 + (0, 0, -off[2] * 0.3)], [0.06, 0.04, 0.006], "root_dk", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    sw_ph = P["swirl"]

    def paint(V):
        p = V["p"]
        mem = np.isin(V["mat"], ["membrane"])
        sw = fbm(p[:, 0] + sw_ph + fbm(p[:, 0] + sw_ph * 0.5, p[:, 1], p[:, 2], 1.5, 2, seed) * 1.5, p[:, 1] + sw_ph * 0.4, p[:, 2], 2.2, 4, seed + 1)
        blend(V, np.clip((sw - 0.45) * 3.5, 0, 1) * mem * 0.85, "spore")
        dark = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 5.0, 3, seed + 2) - 0.66) * 5, 0, 1)
        blend(V, dark * mem * 0.7, "ychitin")
        veins(V, ["membrane"], 2.6, 0.88, "flesh", seed + 3)

    return S, paint
