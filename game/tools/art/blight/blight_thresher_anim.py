"""THRESHER frame builder (handoff), from the approved concept blight_thresher.py: a core with ten bladed tentacles.
Params: c (core centre), spin (0..1 blades swept flat into a spinning disc), turn (disc rotation, rad), phase, walk, splay,
glow, fx."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import _rot_to, paint
from blight_sdf import Sculpt, ellipsoid

DEF = {"c": (0, 0, 1.1), "spin": 0.0, "turn": 0.0, "phase": 0.0, "walk": None, "splay": 0.0, "glow": True, "fx": [], "fxseed": 0, "far": 2.9}


def build_frame(P_in, seed=421):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.9, -2.9, -0.05), (max(2.9, P["far"]), 2.9, 3.0), 0.014)
    c = np.array(P["c"], float)
    L.core(S, c, (0.5, 0.45, 0.42), seed, glow=P["glow"])
    sp = P["spin"]
    for k in range(10):
        a = 6.28 * k / 10 + P["turn"]
        pts = []
        for i in range(10):
            t = i / 9
            ang = a + t * (0.5 + 0.9 * sp)
            rr = 0.4 + 1.6 * t
            wob = np.sin(t * 3 + k + P["phase"] * 6.28) * 0.3 * (1 - sp) + 0.15 * np.sin(k) * sp
            z = c[2] + wob - 0.9 * t * P["splay"]
            pts.append(np.array([c[0] + np.cos(ang) * rr, c[1] + np.sin(ang) * rr, max(z, 0.08)]))
        S.chain(pts, list(np.linspace(0.08, 0.03, 10)), "black", 0.03)
        for i in range(2, 10, 2):
            d = pts[min(i + 1, 9)] - pts[i - 1]
            d /= np.linalg.norm(d)
            S.add(ellipsoid(pts[i], (0.22, 0.09, 0.012), _rot_to(d, np.array([0, 0, 1.0]))), "bone", 0.0)
    L.knot(S, c, 1.2, 0.08, 6, seed + 30, legs=6, curl=0.4, phase=P["phase"], walk=P["walk"], splay=P["splay"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
