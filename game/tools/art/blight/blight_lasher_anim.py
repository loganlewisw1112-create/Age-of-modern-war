"""LASHER frame builder (handoff), from the approved concept blight_lasher.py via blight_lasherrig.
Params: blight_lasherrig frame params."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import paint
from blight_sdf import Sculpt

DEF = {"c": (0, 0, 0.95), "r": (0.42, 0.38, 0.36), "phase": 0.0, "curl": 0.7, "walk": None, "spread": 1.0, "legs": 7, "reach": [], "splay": 0.0,
       "glow": True, "fx": [], "fxseed": 0, "far": 2.6, "high": 3.0, "slit": False}


def build_frame(P_in, seed=401):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.4, -2.4, -0.05), (max(2.4, P["far"]), 2.4, P["high"]), 0.012)
    c = np.array(P["c"], float)
    L.core(S, c, P["r"], seed, glow=P["glow"])
    if P["slit"]:
        from blight_sdf import ellipsoid
        S.add(ellipsoid(c + (0, 0, 0.3), (0.45, 0.04, 0.2)), "flesh_dk", 0.02, None, "c")
    L.knot(S, c, 1.2, 0.07, 26 if not P["reach"] else 18, seed, legs=P["legs"], curl=P["curl"], spread=P["spread"], phase=P["phase"], walk=P["walk"],
           splay=P["splay"])
    L.reach(S, c, P["reach"], 0.06, seed, None, P["phase"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
