"""ALPHA frame builder (handoff), from the approved concept blight_alpha.py via blight_lasherrig (bigger, hooked tentacles).
Params: blight_lasherrig frame params; reach tentacles end in hooks."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import paint
from blight_sdf import Sculpt

DEF = {"c": (0, 0, 1.55), "phase": 0.0, "curl": 0.8, "walk": None, "spread": 1.0, "legs": 8, "reach": [], "splay": 0.0, "glow": True,
       "fx": [], "fxseed": 0, "far": 3.6, "high": 4.2}


def build_frame(P_in, seed=411):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-3.6, -3.6, -0.05), (max(3.6, P["far"]), 3.6, P["high"]), 0.018)
    c = np.array(P["c"], float)
    L.core(S, c, (0.72, 0.62, 0.6), seed, pits=12, glow=P["glow"])
    L.knot(S, c, 2.2, 0.1, 30 if not P["reach"] else 22, seed, tip="hook", legs=P["legs"], curl=P["curl"], spread=P["spread"], phase=P["phase"],
           walk=P["walk"], splay=P["splay"])
    L.reach(S, c, P["reach"], 0.1, seed, "hook", P["phase"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
