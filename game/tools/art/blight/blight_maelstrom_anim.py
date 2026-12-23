"""MAELSTROM frame builder (handoff), from the approved concept blight_maelstrom.py (Lasher Titan: a towering whirlwind of
tentacles round a huge core). Params: c (core centre), phase (writhe), swirl (whirl rotation, rad), walk (None | gait
phase of the ground tentacles), reach [((x, y, z), hook)] tentacles thrown to points, lift (None | (x, y, z) a tentacle
coiled round a lifted load), splay (0..1 dead), glow, fx, fxseed, far, high."""
import numpy as np

import blight_animfx
import blight_lasherrig as L
from blight_sdf import Sculpt, hn
from blight_titans import paint

DEF = {"c": (0, 0, 6.0), "phase": 0.0, "swirl": 0.0, "walk": None, "reach": [], "lift": None, "splay": 0.0, "glow": True, "fx": [], "fxseed": 0,
       "far": 9.5, "high": 15.5}


def build_frame(P_in, seed=621):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-9.5, -9.5, -0.05), (max(9.5, P["far"]), 9.5, P["high"]), 0.07)
    c = np.array(P["c"], float)
    L.core(S, c, (2.4, 2.2, 2.2), seed, pits=16, glow=P["glow"])
    sp = P["splay"]
    for k in range(46):
        a = 6.28 * k / 46 + P["swirl"] * (0.0 if k < 10 else 1.0)
        if sp > 0:
            end = c + np.array([np.cos(a) * 7.0, np.sin(a) * 7.0, -c[2] + 0.1])
            end[2] = max(0.1, end[2])
            L.tentacle(S, c, end - c, 7.0, 0.4, seed + k, 0.8 * (1 - sp) + 0.3, None, 9, end=end if sp > 0.5 else None, ph_off=P["phase"])
            continue
        if k < 10:
            end = np.array([np.cos(a) * 6.0, np.sin(a) * 6.0, 0.1])
            if P["walk"] is not None:
                th = 6.28 * (P["walk"] + (k % 2) * 0.5)
                end = end + np.array([-0.8 * np.cos(th), 0.0, 0.8 * max(0.0, np.sin(th))])
            L.tentacle(S, c, end - c, np.linalg.norm(end - c), 0.5, seed + k, 0.5, None, 9, end=end, ph_off=P["phase"])
        else:
            el = -0.2 + 1.2 * hn(k, 1, seed)
            sw = a + 1.0 * hn(k, 2, seed)
            d = np.array([np.cos(sw) * np.cos(el), np.sin(sw) * np.cos(el), np.sin(el)])
            L.tentacle(S, c, d, 5.0 + 4.0 * hn(k, 3, seed), 0.35, seed + k, 1.4, "hook" if k % 3 == 0 else None, 11, ph_off=P["phase"])
    for j, (tg, hook) in enumerate(P["reach"]):
        tg = np.asarray(tg, float)
        L.tentacle(S, c, tg - c, np.linalg.norm(tg - c), 0.32, seed + 200 + j, 0.25, "hook" if hook else None, 9, end=tg, ph_off=P["phase"])
    if P["lift"] is not None:
        T = np.asarray(P["lift"], float)
        pts = [T + np.array([np.cos(t * 12) * 1.8, np.sin(t * 12) * 1.3, -0.4 + 0.8 * t]) for t in np.linspace(0, 1, 18)]
        L.tentacle(S, c + np.array([1.0, 0.5, 1.0]), T - c, np.linalg.norm(T - c), 0.6, seed + 300, 0.2, None, 9, end=pts[0], ph_off=P["phase"])
        S.chain(pts, [0.42] * 18, "black", 0.1)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "bug")
