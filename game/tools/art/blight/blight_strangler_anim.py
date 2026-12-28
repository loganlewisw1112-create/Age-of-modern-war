"""STRANGLER frame builder for the handoff (derived from the approved concept model blight_strangler.py).
Frame params: lean (stalk pitch about its base; negative leans forward), roll, z, legs {i: (dx, dy, lift)} for the
five root legs, coil (crown coil radius scale), phase (coil twist phase), cords [(i, (x, y, z), progress, sag)] cords
fired from crown slot i (0..8) toward a target point, cocoon (x, y) a wrapped soldier-sized cocoon on the ground,
dead (0..1 cords go slack and the stalk topples), fx (blight_animfx effects)."""
import numpy as np

import blight_animfx
from blight_common import burst, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rot, veins

DEF = {"lean": -0.05, "roll": 0.0, "z": 0.0, "legs": {}, "coil": 1.0, "phase": 0.0, "cords": [], "cocoon": None, "dead": 0.0,
       "fx": [], "fxseed": 0, "far": 2.6}


def _coil(S, base, out, turns, r, h, seed, i, phase=0.0, rad=0.045):
    out = np.asarray(out, float) / np.linalg.norm(out)
    u = np.cross(out, [0, 0, 1.0])
    if np.linalg.norm(u) < 0.2:
        u = np.cross(out, [1.0, 0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(out, u)
    pts = []
    n = int(turns * 10)
    for k in range(n + 1):
        t = k / n
        a = 2 * np.pi * turns * t + phase
        rr = r * (1.0 - 0.55 * t)
        pts.append(np.asarray(base) + out * h * t + (u * np.cos(a) + v * np.sin(a)) * rr)
    S.chain(pts, list(np.linspace(rad, rad * 0.6, len(pts))), "membrane", 0.015)
    for k in range(0, n, 3):
        S.add(ellipsoid(pts[k] + out * 0.02, (rad * 0.7,) * 3), "slime", 0.01)


def build_frame(P_in, seed=71):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.6, -2.6, -0.05), (max(2.6, P["far"]), 2.6, 3.8), 0.016)
    dd = P["dead"]
    lean = rot(0.0, P["lean"] * (1 - dd) - 0.9 * dd, P["roll"] + 0.15 * dd)
    base = np.array([0, 0, 0.85])
    t = np.array([0.0, 0.0, P["z"]])

    def bp(v):
        return lean @ (np.asarray(v, float) - base) + base + t

    top = bp((0.1, 0, 2.35))
    col = bez(bp((0, 0, 0.7)), bp((0.05, 0, 1.4)), bp((-0.1, 0, 1.9)), top, 6)
    S.chain(list(col), list(np.linspace(0.36, 0.24, 7)), "fungus", 0.1, (0.04, 5.0, seed))
    for k in range(5):
        z = 1.0 + 0.25 * k
        S.add(ellipsoid(bp((0.3, 0.05 * k - 0.1, z)), (0.06, 0.18, 0.08)), "flesh", 0.03, None, "c")
    S.add(ellipsoid(top + (0, 0, 0.1), (0.42, 0.42, 0.3)), "fungus", 0.12, (0.04, 6, seed + 1))
    S.add(ellipsoid(top + (0.05, 0, 0.36), (0.16, 0.16, 0.08)), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(top + (0.05, 0, 0.27), (0.13, 0.13, 0.07)), "glow", 0.03)
    # Glow pores up the stalk and on the crown cap (signature 1 / team mask).
    for k in range(7):
        a = 2.3 * k + 0.4
        q = bp((0.27 * np.cos(a), 0.27 * np.sin(a), 1.1 + 0.18 * k))
        S.add(ellipsoid(q, (0.075, 0.075, 0.075)), "glow", 0.02)
    shot = {c[0]: c for c in P["cords"]}
    for i in range(9):
        a = 2 * np.pi * i / 9
        out = np.array([np.cos(a), np.sin(a), 0.7])
        b = top + np.array([np.cos(a) * 0.3, np.sin(a) * 0.3, 0.18])
        if dd > 0.5:
            e = np.array([np.cos(a) * 2.0, np.sin(a) * 1.8, 0.03])
            S.chain(list(bez(b, b + (np.cos(a) * 0.6, np.sin(a) * 0.6, 0.0), e + (0, 0, 0.4), e, 6)), [0.045] * 3 + [0.04] * 4, "membrane", 0.02)
        elif i in shot:
            _, tgt, prog, sag = shot[i]
            tgt = np.asarray(tgt, float)
            mid = (b + tgt) / 2 + np.array([0, 0, sag])
            pts = bez(b, mid, mid, tgt, 12)
            n = max(2, int(round(12 * prog)) + 1)
            pts = pts[:n]
            S.chain(list(pts), [0.05] * n, "membrane", 0.015)
            for k in range(1, n - 1, 2):
                S.add(ellipsoid(pts[k] + (0, 0, -0.04), (0.035, 0.035, 0.05)), "slime", 0.01)
            if prog >= 1.0:
                S.add(ellipsoid(tgt, (0.14, 0.14, 0.12)), "slime", 0.05, (0.03, 12, seed + 20 + i))
        else:
            _coil(S, b, out, 2.5 + hn(i, 2, seed), 0.16 * P["coil"], 0.45 * (0.6 + 0.4 * P["coil"]), seed, i, P["phase"] * 2 * np.pi)
    if P["cocoon"] is not None:
        cx, cy = P["cocoon"]
        cc = np.array([cx, cy, 0.3])
        S.add(ellipsoid(cc, (0.85, 0.28, 0.26)), "membrane", 0.0, (0.04, 6, seed + 30))
        for k in range(9):
            x = cc[0] - 0.75 + k * 0.19
            S.chain([np.array([x, cy - 0.3, 0.3]), np.array([x + 0.06, cy, 0.6]), np.array([x + 0.1, cy + 0.3, 0.3])], [0.035] * 3, "membrane", 0.01)
        S.add(ellipsoid(cc + (0.5, 0, 0.2), (0.12, 0.12, 0.08)), "skin", 0.02)
        S.add(ellipsoid(cc + (0, 0, -0.27), (0.9, 0.5, 0.05)), "blood", 0.0, (0.02, 4, seed + 31))
    # Root legs.
    for i in range(5):
        a = 2 * np.pi * i / 5 + 0.3
        hp = bp((np.cos(a) * 0.25, np.sin(a) * 0.25, 0.8))
        off = P["legs"].get(i, (0.0, 0.0, 0.0))
        ft = np.array([np.cos(a) * 1.15 * (1 + 0.2 * dd) + off[0], np.sin(a) * 1.15 * (1 + 0.2 * dd) + off[1], 0.03 + off[2]])
        pts = bez(hp, hp + (np.cos(a) * 0.5, np.sin(a) * 0.5, 0.15), ft + (0, 0, 0.45), ft, 5)
        S.roots(list(pts), list(np.linspace(0.22, 0.13, 6)), "root", 1.0, 3, 0.03, (0.015, 8, seed + 40 + i), seed + i)
        for k in range(3):
            aa = a + (k - 1) * 0.5
            d = np.array([np.cos(aa), np.sin(aa), 0])
            S.chain([ft + (0, 0, 0.04), ft + d * 0.2 + (0, 0, 0.06), ft + d * 0.32 + (0, 0, -off[2] * 0.3)], [0.06, 0.04, 0.006], "root_dk", 0.015)
    for i in range(5):
        u = (i - 2) * 0.5
        stalk(S, bp((-0.3, u * 0.3, 1.5 + 0.15 * i)), lean @ np.array([-1.0, u * 0.4, 0.6]), 0.35 + 0.2 * hn(i, 50, seed),
              seed, i, "fungus", "spore", 0.05, 0.06, i == 3)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        veins(V, ["fungus"], 2.6, 0.86, "flesh", seed + 1)
        p = V["p"]
        blend(V, np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 3, 3, seed + 2) - 0.6) * 3, 0, 1) * np.isin(V["mat"], ["fungus"]) * 0.6, "ychitin")

    return S, paint
