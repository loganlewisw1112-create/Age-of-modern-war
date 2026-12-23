"""HATCHRIPPER frame builder (handoff), from the approved concept blight_hatchripper.py: a core with drill-tipped tentacles.
Params: blight_lasherrig frame params; reach tentacles end in drills."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_lashers import paint
from blight_sdf import Sculpt

DEF = {"c": (0, 0, 0.95), "phase": 0.0, "curl": 0.7, "walk": None, "spread": 1.0, "legs": 7, "reach": [], "splay": 0.0, "glow": True,
       "fx": [], "fxseed": 0, "far": 2.8, "high": 3.4}


def build_frame(P_in, seed=441):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.8, -2.6, -0.05), (max(2.8, P["far"]), 2.6, P["high"]), 0.014)
    c = np.array(P["c"], float)
    L.core(S, c, (0.48, 0.42, 0.4), seed, glow=P["glow"])
    L.knot(S, c, 1.3, 0.07, 20 if not P["reach"] else 12, seed, tip="drill", legs=P["legs"], curl=P["curl"], spread=P["spread"], phase=P["phase"],
           walk=P["walk"], splay=P["splay"])
    L.reach(S, c, P["reach"], 0.065, seed, "drill", P["phase"])
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed)
