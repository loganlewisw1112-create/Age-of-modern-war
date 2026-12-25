"""DRAGGER frame builder for the handoff (derived from the approved concept model blight_dragger.py).
Frame params: zs (height scale, 1 = alive, 0.35 = dead stain), stretch (front-back elongation), shift (lump shift
forward, m), dx (body), wave (tendril wave phase), reach (front tendrils extend, m), lash {i: (x, y, z)} tendrils
raised to a point (i in 0..17), haul (True: drag a log and a carcass behind on coiled tendrils), load (x of the load),
fade (0..1 colour drains to a dead stain), bubbles (bool), fx (blight_animfx effects)."""
import numpy as np

import blight_animfx
from blight_common import stalk
from blight_sdf import Sculpt, bez, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins

DEF = {"glow": True, "zs": 1.0, "stretch": 1.0, "shift": 0.0, "dx": 0.0, "wave": 0.0, "reach": 0.0, "lash": {}, "haul": False, "load": -1.9,
       "fade": 0.0, "bubbles": True, "fx": [], "fxseed": 0}


def build_frame(P_in, seed=61):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-3.4, -2.8, -0.05), (3.6, 2.8, 2.4), 0.016)
    zs, st, sh = P["zs"], P["stretch"], P["shift"]
    o = np.array([P["dx"], 0.0, 0.0])
    S.add(ellipsoid(o + (sh * 0.5, 0, 0.4 * zs), (1.1 * st, 0.92 / np.sqrt(st), 0.4 * zs)), "slime", 0.0, (0.07, 2.2, seed))
    for i in range(7):
        a = 2 * np.pi * hn(i, 1, seed)
        c = o + np.array([np.cos(a) * 0.55 * st + sh * (0.3 + 0.7 * hn(i, 4, seed)), np.sin(a) * 0.45, (0.35 + 0.2 * hn(i, 2, seed)) * zs])
        rr = 0.3 + 0.2 * hn(i, 3, seed)
        S.add(ellipsoid(c, (rr * 1.2, rr, rr * 0.75 * zs)), "slime", 0.25, (0.04, 3.5, seed + 10 + i))
    if P["bubbles"] and zs > 0.5:
        for i in range(26):
            th = 0.4 + 2.3 * hn(i, 20, seed)
            ph = hn(i, 21, seed) * np.pi
            c = o + np.array([-0.95 * np.cos(th) * st + sh * 0.5, 0.78 * np.sin(th) * np.cos(ph), (0.45 + 0.44 * np.sin(th) * np.sin(ph)) * zs])
            rr = 0.04 + 0.08 * hn(i, 22, seed)
            S.add(ellipsoid(c, (rr,) * 3), "slime", 0.03)
            if i % 3 == 0:
                S.add(ellipsoid(c + (0, 0, rr * 0.7), (rr * 0.55,) * 3), "flesh_dk", 0.01, None, "c")
    # Glowing network nodes (control glow) on top of the mass, before the tendrils.
    xy = [(o[0] + sh * 0.5 + (-0.7 + 1.4 * hn(i, 50, seed)) * st, (hn(i, 51, seed) - 0.5) * 1.2) for i in range(8)]
    if P["glow"]:
        blight_animfx.surface_glow(S, xy, 0.05, 0.065, seed, zmin=0.1)
    # Dozens of tendrils pouring outward along the ground: wavy, branching, thick where they leave the body.
    for i in range(18):
        a = 2 * np.pi * i / 18 + (hn(i, 30, seed) - 0.5) * 0.35
        ln = 0.8 + 1.1 * hn(i, 31, seed) + (0.5 if np.cos(a) > 0.5 else 0.0) + P["reach"] * max(0.0, np.cos(a)) - 0.3 * P["reach"] * max(0.0, -np.cos(a))
        if zs < 0.5:
            ln *= 1.3
        d = np.array([np.cos(a), np.sin(a) * 0.9, 0.0])
        nrm = np.array([-d[1], d[0], 0.0])
        b = o + np.array([np.cos(a) * 0.7 * st + sh * 0.4, np.sin(a) * 0.6, 0.18 * zs])
        pts = [b]
        for k in range(1, 7):
            tt = k / 6
            wav = np.sin(tt * np.pi * (1.5 + hn(i, 36, seed)) + hn(i, 37, seed) * 6 + P["wave"] * 2 * np.pi) * 0.22 * tt
            pts.append(b + d * ln * tt + nrm * wav + np.array([0, 0, 0.12 * (1 - tt) * zs + 0.04]))
        if i in P["lash"]:
            top = np.asarray(P["lash"][i], float)
            mid = (b + top) / 2 + np.array([-0.2, 0, 0.5 + 0.3 * max(0.0, top[2] - 0.5)])
            pts = list(bez(b + (0.1, 0, 0.15), mid, top + (-0.3, 0, 0.2), top, 6)) + [top + (0.25, 0.05, -0.12)]
        if P["haul"] and np.cos(a) < -0.6:
            L = np.array([P["load"], np.sin(a) * 0.6, 0.35])
            pts = list(bez(b, b + (-0.5, 0, 0.35), L + (0.4, 0, 0.3), L, 6))
        r0 = 0.16 + 0.06 * hn(i, 35, seed)
        S.chain(pts, list(np.linspace(r0, 0.035, len(pts))), "slime" if i % 5 else "root", 0.08, (0.02, 7, seed + 40 + i))
        if i not in P["lash"] and not (P["haul"] and np.cos(a) < -0.6):
            for bnk in range(2):
                j = 2 + 2 * bnk
                if j >= len(pts) - 1:
                    continue
                side = 1 if (i + bnk) % 2 else -1
                bd = d * 0.5 + nrm * side * 0.8
                e2 = pts[j] + bd * (0.35 + 0.3 * hn(i, 38 + bnk, seed)) + np.array([0, 0, -0.02])
                S.chain([pts[j], (pts[j] + e2) / 2 + nrm * side * 0.05, e2], [0.07, 0.05, 0.02], "slime", 0.04)
    if zs > 0.5:
        for i in range(4):
            stalk(S, o + (-0.4 + 0.5 * hn(i, 60, seed) + sh * 0.5, (hn(i, 61, seed) - 0.5) * 0.8, 0.85 * zs), (-0.2, 0.3 * (i - 1.5), 1.0),
                  0.4 + 0.25 * hn(i, 62, seed), seed, i, "fungus", "spore", 0.055, 0.06)
    if P["haul"]:
        lx = P["load"]
        S.add(rcone((lx + 0.3, -0.9, 0.22), (lx + 0.5, 1.1, 0.24), 0.22, 0.2), "wood", 0.0, (0.02, 6, seed + 70))
        S.add(ellipsoid((lx, 0.2, 0.28), (0.55, 0.32, 0.26), rot(0.4)), "flesh", 0.05, (0.06, 5, seed + 71))
        S.add(ellipsoid((lx - 0.35, 0.35, 0.3), (0.2, 0.16, 0.16)), "bone", 0.04, (0.02, 9, seed + 72))
        for k in range(5):
            y = -0.8 + 0.4 * k
            S.chain(list(bez(o + (-0.7, y * 0.4, 0.3), (lx + 0.7, y, 0.6), (lx + 0.4, y, 0.5), (lx + 0.35, y, 0.2), 5)),
                    [0.08, 0.07, 0.06, 0.05, 0.05, 0.05], "slime", 0.04)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    fade = P["fade"]
    haul = P["haul"]
    lx = P["load"]

    def paint(V):
        veins(V, ["slime"], 2.2, 0.82, "flesh", seed + 1)
        veins(V, ["slime"], 4.6, 0.9, "flesh_dk", seed + 2)
        p = V["p"]
        blend(V, np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 2.5, 3, seed + 3) - 0.55) * 3, 0, 1) * np.isin(V["mat"], ["slime"]) * 0.6, "spore")
        if fade > 0:
            blend(V, np.isin(V["mat"], ["slime", "flesh", "flesh_dk", "spore"]) * 0.55 * fade, "root")
        if haul:
            blood(V, (lx, 0.2, 0.3), 0.9, seed + 4, strength=0.9)

    return S, paint
