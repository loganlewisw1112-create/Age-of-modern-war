"""RUPTURE frame builder for the handoff (derived from the approved concept model blight_rupture.py).
Rig params (blight_bugrig) plus: swell (shell stretch), burst (0 alive, >0 = blast radius in m: the bug is gone, shrapnel
and acid fly), shell (bool: burst shell pieces lie on the ground), pool (acid pool radius)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import cracks, eye_cluster, leg, paint_chitin
from blight_common import pool
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot


def build_frame(P_in, seed=321):
    P = rig.params(P_in, {"swell": 1.0, "burst": 0.0, "shell": False, "pool": 0.0})
    S = Sculpt((-2.8, -2.8, -0.05), (3.4, 2.8, 3.0), 0.014)
    B, bp = rig.body(P, (0.0, 0.0, 0.6))
    sw = P["swell"]
    c0 = np.zeros(3)
    if P["burst"] <= 0 and not P["shell"]:
        cc = bp((0, 0, 0.6))
        S.add(ellipsoid(cc, (0.62 * sw, 0.55 * sw, 0.5 * sw), B), "ychitin", 0.0, (0.02, 6, seed))
        for k in range(9):
            a = 6.28 * hn(k, 1, seed)
            b = 0.3 + 1.2 * hn(k, 2, seed)
            q = cc + B @ (np.array([np.cos(a) * np.sin(b) * 0.6, np.sin(a) * np.sin(b) * 0.55, np.cos(b) * 0.5]) * sw)
            n = (q - cc) / np.linalg.norm(q - cc)
            S.add(rcone(q - n * 0.05, q + n * (0.12 + 0.1 * hn(k, 3, seed)), 0.035, 0.004), "bone", 0.0)
        cracks(S, cc, (0.62 * sw, 0.55 * sw, 0.5 * sw), 10, seed + 3)
        for k in range(7):   # glowing pressure blisters (control glow / team mask)
            a = 6.28 * hn(k, 40, seed)
            b = 0.25 + 0.9 * hn(k, 41, seed)
            q = cc + B @ (np.array([np.cos(a) * np.sin(b) * 0.6, np.sin(a) * np.sin(b) * 0.55, np.cos(b) * 0.5]) * sw)
            S.add(ellipsoid(q, (0.075, 0.075, 0.075)), "glow", 0.02)
        S.add(ellipsoid(bp((0.62 * sw, 0, 0.5)), (0.18, 0.18, 0.15), B), "ychitin", 0.05)
        eye_cluster(S, bp((0.76 * sw, 0, 0.58)), B @ np.array([1, 0, 0]), 0.035, 8, seed)
        for i, hx in enumerate((0.3, 0.0, -0.3)):
            for s in (-1, 1):
                hip = bp((hx, s * 0.42, 0.45))
                knee = bp((hx + 0.1, s * 0.8, 0.8))
                ft = rig.foot(P, i, s, (hx + 0.2 * (1 - i), s * 1.05, 0.04))
                knee, ft = rig.fold(P, hip, knee, ft, s)
                leg(S, hip, knee, ft, 0.05, "ychitin", seed + 10 + i * 2 + s)
    if P["burst"] > 0:
        r = P["burst"]
        c = np.array([P["dx"], 0, 0.6])
        for k in range(6):   # burning glow spores thrown from the burst core (keeps the team colour on the blast)
            a = 6.28 * hn(k, 7, seed)
            S.add(ellipsoid(c + np.array([np.cos(a) * r * 0.35, np.sin(a) * r * 0.35, 0.2 * hn(k, 8, seed)]), (0.08,) * 3), "glow", 0.0)
        for k in range(44):
            a, b = 6.28 * hn(k, 1, seed), 1.4 * hn(k, 2, seed)
            d = np.array([np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), np.cos(b) * 0.7 + 0.2])
            q = c + d * r * (0.3 + 0.7 * hn(k, 3, seed))
            if k % 3 == 0:
                S.add(rbox(q, (0.12, 0.08, 0.02), 0.01, rot(a, b, 0)), "ychitin", 0.0)
            elif k % 3 == 1:
                S.add(rcone(q, q + d * 0.2, 0.03, 0.004), "bone", 0.0)
            else:
                S.add(ellipsoid(q, (0.08, 0.08, 0.08)), "slurry", 0.0)
    if P["shell"]:
        for k in range(10):
            a = 6.28 * k / 10
            S.add(rbox((P["dx"] + np.cos(a) * 0.5, np.sin(a) * 0.5, 0.06), (0.22, 0.15, 0.03), 0.02, rot(a, 0.2, 0)), "ychitin", 0.0)
        S.add(ellipsoid((P["dx"], 0, 0.08), (0.09, 0.09, 0.06)), "glow", 0.01)
    if P["pool"] > 0:
        pool(S, (P["dx"], 0, 0), P["pool"], P["pool"] * 0.9, "slurry", seed + 5, rim="slurry_dk")
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "weak", seed)

    return S, paint
