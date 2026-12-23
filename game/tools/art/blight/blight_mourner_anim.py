"""MOURNER frame builder for the handoff (derived from the approved concept model blight_mourner.py).
Rig params (blight_bugrig; three leg pairs ending in human hands) plus: dirge (0..1 the fused faces' mouths gape and
glow: the moaning aura), front (None | (x, y_abs, z) the front hands lifted / slammed to a point), scream (head face),
aura ([radius, ...] rings of the Dirge moan wave: soft see-through puffs collected in FOGS, rendered as the set's fog layer)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import face, fungus_burst, hand, paint_chitin
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone

DEF = {"dirge": 0.0, "front": None, "scream": 1.0, "aura": []}
FOGS = []


def aura_ring(r, seed):
    """One ring of the moan wave at radius r (m): pale violet puffs at head height, thinning as the ring spreads."""
    n = max(8, int(5.5 * r))
    dens = max(0.22, 0.62 - 0.1 * r)
    for k in range(n):
        a = 6.2832 * (k + 0.35 * hn(k, 1, seed)) / n
        rr = 0.38 + 0.12 * hn(k, 2, seed)
        z = 1.05 + 0.25 * (hn(k, 3, seed) - 0.5)
        FOGS.append([float(r * np.cos(a)), float(r * np.sin(a)), float(z), rr * 1.5, rr * 1.5, rr * 0.7, dens, 0.80, 0.74, 0.84])


def build_frame(P_in, seed=351):
    P = rig.params(P_in, DEF)
    FOGS.clear()
    for j, r in enumerate(P["aura"]):
        aura_ring(r, seed + 40 + j)
    S = Sculpt((-2.6, -2.6, -0.05), (2.8 + max(P["dx"], 0), 2.6, 3.0), 0.014)
    B, bp = rig.body(P, (0.0, 0.0, 1.0))
    c = bp((0, 0, 1.15))
    S.add(ellipsoid(c, (0.92, 0.78, 0.62), B), "ychitin", 0.0, (0.03, 4, seed))
    S.add(ellipsoid(bp((-0.7, 0, 1.0)), (0.6, 0.55, 0.45), B), "ychitin", 0.2, (0.03, 4, seed + 1))
    dg = P["dirge"]
    for k in range(10):
        th = 0.6 + 1.9 * hn(k, 1, seed)
        ph = 0.35 + 2.45 * hn(k, 2, seed)
        n = np.array([-np.cos(th), np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph)])
        p = c + B @ (np.array([0.92 * n[0], 0.78 * n[1], 0.62 * n[2]]) * 0.95)
        face(S, p, B @ n, 0.17 + 0.05 * hn(k, 3, seed), min(1.0, 0.5 + 0.5 * hn(k, 4, seed) + 0.5 * dg), dg > 0.3)
    hd = bp((0.85, 0, 0.9))
    face(S, hd, B @ np.array([1, 0, 0.1]), 0.3, P["scream"], dg > 0.3)
    fungus_burst(S, c + B @ np.array([-0.2, 0.3, 0.55]), 5, 0.12, seed + 5)
    fungus_burst(S, c + B @ np.array([-0.5, -0.35, 0.45]), 5, 0.12, seed + 6)
    for i, hx in enumerate((0.5, 0.0, -0.55)):
        for s in (-1, 1):
            hip = bp((hx, s * 0.55, 0.9))
            kn = bp((hx + 0.1, s * 1.05, 1.25))
            ft = rig.foot(P, i, s, (hx + 0.35 * (1 - i), s * 1.45, 0.25))
            ft[2] = max(ft[2], 0.25)
            if i == 0 and P["front"] is not None:
                fx_, fy_, fz_ = P["front"]
                ft = np.array([fx_ + P["dx"], s * fy_, fz_])
                kn = (hip + ft) / 2 + np.array([0.0, s * 0.35, 0.45])
            kn, ft = rig.fold(P, hip, kn, ft, s, 0.35, 0.4)
            S.add(rcone(hip, kn, 0.08, 0.07), "ychitin", 0.02)
            S.add(rcone(kn, ft, 0.07, 0.06), "ychitin", 0.02)
            hand(S, ft, (ft - kn) * np.array([1, 1, 0]) + np.array([0.3, 0, 0]), 0.09)
    for i in range(4):
        stalk(S, c + B @ np.array([-0.4 + 0.25 * i, 0.1 * (i - 1.5), 0.6]), B @ np.array([-0.4, 0.3 * (i - 1.5), 1.0]), 0.35, seed, i, "fungus", "spore", 0.04, 0.05)
    for k in range(6):   # control-glow pores between the faces (team mask)
        S.add(ellipsoid(c + B @ np.array([-0.65 + 0.27 * k, 0.25 * ((k % 2) * 2 - 1), 0.6]), (0.07, 0.07, 0.06)), "glow", 0.015)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
