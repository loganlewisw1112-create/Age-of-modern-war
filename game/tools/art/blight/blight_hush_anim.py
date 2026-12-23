"""HUSH frame builder (handoff), from the approved concept blight_hush.py: a quiet core that can coil up and play dead.
Params: blight_lasherrig frame params plus coiled (0..1 tentacles wound round the core into a dead-looking ball)."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import paint
from blight_sdf import Sculpt

DEF = {"c": (0, 0, 0.9), "phase": 0.0, "curl": 0.7, "walk": None, "spread": 1.0, "legs": 7, "reach": [], "splay": 0.0, "glow": True,
       "coiled": 0.0, "fx": [], "fxseed": 0, "far": 2.6, "high": 3.0}


def build_frame(P_in, seed=451):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.6, -2.6, -0.05), (max(2.6, P["far"]), 2.6, P["high"]), 0.012)
    c = np.array(P["c"], float)
    co = P["coiled"]
    r = (0.42 + 0.13 * co, 0.38 + 0.12 * co, 0.36 + 0.12 * co)
    L.core(S, c, r, seed, glow=P["glow"] and co < 0.9)
    if co > 0:
        for k in range(14):
            a = 6.28 * k / 14
            pts = [c + np.array([np.cos(a + t * 3) * (0.5 + 0.05 * np.sin(t * 9)), np.sin(a + t * 3) * (0.5 + 0.05 * np.sin(t * 9)), -0.35 + 0.7 * t])
                   for t in np.linspace(0, 1, 10)]
            pts = [c + (p - c) * (0.6 + 0.4 * co) for p in pts]
            S.chain(pts, [0.07] * 10, "black", 0.02)
        if co > 0.9:
            from blight_sdf import ellipsoid
            for k in range(3):   # a faint glow left in the deepest pits: the only tell it is alive
                a = 2.1 * k + 0.5
                S.add(ellipsoid(c + np.array([np.cos(a) * 0.45, np.sin(a) * 0.42, 0.25]), (0.065, 0.065, 0.06)), "glow", 0.0)
    if co < 1.0:
        L.knot(S, c, 1.2 * (1 - 0.5 * co), 0.07, 24 if not P["reach"] else 16, seed, legs=P["legs"], curl=P["curl"], spread=P["spread"],
               phase=P["phase"], walk=P["walk"], splay=P["splay"])
    L.reach(S, c, P["reach"], 0.06, seed, None, P["phase"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
