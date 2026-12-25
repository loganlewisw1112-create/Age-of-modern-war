"""VAULTER frame builder (handoff), from the approved concept blight_vaulter.py: a light core on two coiled spring-tentacles.
Params: c (core centre), coil (spring turns: compressed > 2.2 > stretched), sprung (0..1 springs stretched long, in the
air), phase, legs (small leg tentacles), reach [(x, y, z)] hooked tentacles to points, splay, glow, fx."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import paint
from blight_sdf import Sculpt

DEF = {"c": (0.2, 0, 0.95), "coil": 2.2, "sprung": 0.0, "phase": 0.0, "legs": 3, "reach": [], "splay": 0.0, "glow": True, "fx": [], "fxseed": 0,
       "far": 2.8, "high": 2.8}


def build_frame(P_in, seed=431):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.6, -2.2, -0.05), (max(2.8, P["far"]), 2.2, P["high"]), 0.012)
    c = np.array(P["c"], float)
    L.core(S, c, (0.42, 0.3, 0.3), seed, glow=P["glow"])
    sp = P["sprung"]
    for s in (-1, 1):
        pts = []
        base = c + np.array([-0.35, s * 0.18, -0.1])
        ln = max(0.3, c[2] - 0.05) if sp == 0 else 1.0 + 1.0 * sp
        for i in range(16):
            t = i / 15
            a = t * 6.28 * P["coil"]
            p = base + np.array([-0.15 * t, s * 0.12 * np.sin(a), 0]) + np.array([0, 0, -ln * t]) + np.array([0.18 * np.cos(a), 0, 0]) * (1 - t * 0.3)
            pts.append(p)
        if pts[-1][2] < 0.05:
            pts = [p + np.array([0, 0, 0.05 - pts[-1][2]]) * (i / 15) for i, p in enumerate(pts)]
        S.chain(pts, list(np.linspace(0.13, 0.08, 16)), "black", 0.03)
    L.knot(S, c, 0.9, 0.055, 14, seed, legs=P["legs"], curl=0.6, phase=P["phase"], splay=P["splay"])
    L.reach(S, c, P["reach"], 0.05, seed, "hook", P["phase"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
