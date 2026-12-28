"""MAW ROOT frame builder for the handoff (derived from the approved concept model blight_mawroot.py).
Frame params: rise (0 = hidden mound, 1 = erupted throat and petals), pitch (petal tilt once risen: 0.6 thrown open,
1.5 upright, 2.1 closed over the throat), wilt (0..1 death: petals fall flat outward, the throat becomes a pit),
sink (0..1 the whole thing sinks into the ground: burrowing), heave (mound bulge), dirt (bool: dirt thrown up),
fx (blight_animfx effects)."""
import numpy as np

import blight_animfx
from blight_common import burst, stalk
from blight_sdf import Sculpt, blend, blood, ellipsoid, fbm, hn, rcone, rot, veins

DEF = {"rise": 0.0, "pitch": 0.6, "wilt": 0.0, "sink": 0.0, "heave": 0.0, "dirt": False, "fx": [], "fxseed": 0, "patch": 1.0}


def _lerp(a, b, t):
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


def build_frame(P_in, seed=91):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-3.4, -3.4, -0.05), (3.4, 3.4, 3.4), 0.018)
    rise, wilt, sink = P["rise"], P["wilt"], P["sink"]
    zo = -1.3 * sink
    S.add(ellipsoid((0, 0, -0.01), (2.7 * P["patch"], 2.5 * P["patch"], 0.05)), "dirt", 0.0, (0.02, 2.0, seed))
    # The mound (hidden state) shrinks away as the throat rises.
    m = max(0.0, 1.0 - rise * 1.4) * (1 - wilt)
    if m > 0.02:
        S.add(ellipsoid((0, 0, zo), (1.5, 1.4, 0.6 * m + 0.15 * P["heave"] + 0.05)), "fungus", 0.0, (0.06, 2.6, seed + 1))
        for i in range(4):
            stalk(S, (np.cos(i * 1.7) * 0.5, np.sin(i * 1.7) * 0.45, zo + 0.5 * m), (np.cos(i * 1.7) * 0.3, 0.2, 1.0),
                  0.25 + 0.15 * hn(i, 20, seed), seed, i, "fungus", "spore", 0.045, 0.05)
    # Throat collar, gill ribs and the control glow (rise > 0), or the dead pit.
    if rise > 0.02:
        r = rise * (1 - wilt)
        S.add(rcone((0, 0, -0.1 + zo), (0, 0, 0.7 * r + zo), 1.05, 0.95), "fungus", 0.0, (0.05, 3.5, seed + 2))
        S.add(rcone((0, 0, -0.4 + zo), (0, 0, 1.0 * r + 0.3 + zo), 0.62, 0.78), "flesh_dk", 0.05, None, "c")
        for k in range(14):
            a = 2 * np.pi * k / 14
            d = np.array([np.cos(a), np.sin(a), 0])
            S.chain([d * 0.66 + (0, 0, 0.05 + zo), d * 0.6 + (0, 0, 0.4 * r + zo), d * 0.7 + (0, 0, 0.68 * r + zo)], [0.05, 0.06, 0.04],
                    "gill" if k % 2 else "flesh", 0.02)
        S.add(ellipsoid((0, 0, 0.12 + zo), (0.4, 0.4, 0.12)), "glow", 0.05)
    if wilt > 0:
        S.add(ellipsoid((0, 0, 0.0), (1.0 * wilt, 1.0 * wilt, 0.05)), "flesh_dk", 0.0)
        S.add(ellipsoid((0, 0, 0.02), (0.75 * wilt, 0.75 * wilt, 0.04)), "black", 0.05)
    # Eight petals: folded over the mound, thrown open with tooth rows, closed over the throat, or wilted flat.
    for i in range(8):
        a = 2 * np.pi * i / 8
        dirv = np.array([np.cos(a), np.sin(a), 0])
        # folded (mound) petal
        cm = np.array([np.cos(a) * 0.7, np.sin(a) * 0.7, 0.35 * max(m, 0.15) + zo])
        Rm = rot(a, -0.28, 0.0)
        # risen petal
        pr = P["pitch"] + 0.12 * hn(i, 30, seed)
        Ro = rot(a, pr, 0.0)
        co = dirv * 0.95 + (0, 0, 0.55 * rise + zo) + Ro[:, 0] * 0.75
        # wilted petal
        ad = a + 0.2
        cd = np.array([np.cos(ad) * 1.55, np.sin(ad) * 1.5, 0.1])
        Rd = rot(ad, -0.08, 0.1)
        t1 = min(1.0, rise)
        c = _lerp(cm, co, t1)
        R = Rm if t1 < 0.5 else Ro
        size = _lerp((0.85, 0.5, 0.16), (1.0, 0.6, 0.15), t1)
        if wilt > 0:
            c = _lerp(c, cd, wilt)
            R = R if wilt < 0.5 else Rd
            size = _lerp(size, (0.9, 0.55, 0.1), wilt)
        S.add(ellipsoid(c, size, R), "fungus" if wilt < 0.7 else "fungus_dk", 0.06 if t1 < 0.5 else 0.08, (0.035, 4.5, seed + 40 + i))
        if t1 < 0.5 and wilt == 0:
            S.add(rcone((np.cos(a) * 0.15, np.sin(a) * 0.15, 0.62 * m + zo), (np.cos(a) * 1.25, np.sin(a) * 1.15, 0.18 * m + zo), 0.035, 0.02),
                  "flesh_dk", 0.01, None, "c")
        if t1 >= 0.5 and wilt < 0.6:
            ax = R[:, 0]
            side = np.cross(ax, [0, 0, 1.0])
            side = side / max(np.linalg.norm(side), 1e-6)
            inw = -c * np.array([1, 1, 0])
            inw = inw / max(np.linalg.norm(inw), 1e-6) + np.array([0, 0, -0.3])
            inw /= np.linalg.norm(inw)
            for row in range(4):
                for col in range(3):
                    q = c - ax * 0.55 + ax * (0.2 + 0.42 * row) * 0.9 + side * (col - 1) * 0.28 + inw * 0.1
                    ln = 0.3 + 0.18 * hn(i * 12 + row * 3 + col, 1, seed)
                    S.chain([q, q + inw * ln * 0.5 + ax * 0.05, q + inw * ln], [0.055, 0.035, 0.006], "bone", 0.015)
    if P["dirt"]:
        for i in range(22):
            a = 2 * np.pi * hn(i, 50, seed)
            dd = 1.5 + 1.1 * hn(i, 51, seed)
            rr = 0.08 + 0.14 * hn(i, 52, seed)
            S.add(ellipsoid((np.cos(a) * dd, np.sin(a) * dd, rr + 0.9 * hn(i, 53, seed)), (rr, rr, rr * 0.8)), "dirt", 0.0)
    # Control-glow pores where the creature is above ground.
    if sink < 0.7:
        xy = [(np.cos(i * 0.785 + 0.4) * (0.55 + 0.6 * hn(i, 54, seed)), np.sin(i * 0.785 + 0.4) * (0.55 + 0.6 * hn(i, 55, seed))) for i in range(12)]
        blight_animfx.surface_glow(S, xy, 0.06, 0.09, seed + 3, zmin=0.08)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    bloody = any(e[0] in ("blood", "spray") for e in P["fx"]) or P.get("stain", False)

    def paint(V):
        p = V["p"]
        veins(V, ["fungus"], 2.0, 0.86, "flesh", seed + 1)
        veins(V, ["dirt"], 1.6, 0.8, "root", seed + 2)
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.6, 3, seed + 3) - 0.6) * 4, 0, 1)
        blend(V, crust * np.isin(V["mat"], ["fungus", "fungus_dk"]) * 0.8, "black")
        if bloody:
            blood(V, (0, 0, 0.9), 1.4, seed + 4, drip=0.4, strength=0.9)

    return S, paint
