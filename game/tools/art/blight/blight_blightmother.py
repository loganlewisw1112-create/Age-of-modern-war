import numpy as np
from blight_titans import building, paint, rain, squad, tank
from blight_bug import eye_cluster, fungus_burst, leg, segments
from blight_common import burst, pores, stalk
from blight_lashers import core, tentacle
from blight_gore import spray
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

def body(S, seed, z=0.0, glow=True, sacs_open=False):
    c = np.array([0, 0, 7.0 + z])
    S.add(ellipsoid(c + (0, 0, -2.2), (4.6, 4.3, 4.0)), "black", 0.0, (0.45, 0.6, seed))
    for k in range(7):
        a = 6.28 * k / 7
        S.add(ellipsoid(c + np.array([np.cos(a) * 2.8, np.sin(a) * 2.6, -1.0 + 1.2 * hn(k, 9, seed)]), (2.0, 1.8, 2.2)), "black", 1.2, (0.35, 0.8, seed + 60 + k))
    Rc = rot(0.3, 0.16, 0.1)
    S.add(ellipsoid(c + (0, 0, 2.6), (5.0, 4.8, 2.2), Rc), "black", 1.4, (0.5, 0.6, seed + 1))
    S.add(ellipsoid(c + (0, 0, 1.5), (4.9, 4.7, 1.3), Rc), "gill", 0.4, None, "c")
    for k in range(48):
        a = 6.28 * k / 48
        S.add(ellipsoid(c + np.array([np.cos(a) * 3.2, np.sin(a) * 3.2, 1.4]), (2.0, 0.07, 0.55), rot(a, 0.2, 0)), "gill", 0.08)
    for k in range(9):   # birthing sacs along the flanks
        a = 6.28 * k / 9 + 0.3
        q = c + np.array([np.cos(a) * 2.7, np.sin(a) * 2.5, -1.5 + 0.6 * np.sin(k)])
        if sacs_open and k % 2 == 0:
            S.add(ellipsoid(q, (0.8, 0.8, 1.0)), "flesh_dk", 0.2, (0.08, 3, seed + 20 + k))
            S.add(ellipsoid(q + np.array([np.cos(a) * 0.5, np.sin(a) * 0.5, 0]), (0.6, 0.6, 0.8)), "flesh_dk", 0.1, None, "c")
        else:
            S.add(ellipsoid(q, (0.85, 0.85, 1.05)), "membrane", 0.25, (0.08, 3, seed + 20 + k))
            S.add(ellipsoid(q + np.array([np.cos(a) * 0.7, np.sin(a) * 0.7, -0.6]), (0.18, 0.18, 0.12)), "glow" if glow else "flesh_dk", 0.04)
    for i in range(10):
        a = 6.28 * i / 10 + 0.15
        r = 2.0 + 2.6 * hn(i, 4, seed)
        stalk(S, c + np.array([np.cos(a) * r, np.sin(a) * r, 3.9 - 0.06 * r * r]), (np.cos(a) * 0.4, np.sin(a) * 0.4, 1.0), 2.0 + hn(i, 5, seed),
              seed, i, "black_hi", "ychitin", 0.28, 0.32 if glow else 0.0, i == 3)
    pores(S, [c + np.array([np.cos(k) * 2.0, np.sin(k) * 1.9, -0.4 - 0.3 * (k % 3)]) for k in range(10)], 0.15, 0.25, seed)
    return c


def legs(S, c, seed, raise_=None):
    feet = []
    for i in range(6):   # root-legs like tree trunks
        a = 6.28 * i / 6 + 0.5
        hip = c + np.array([np.cos(a) * 1.8, np.sin(a) * 1.7, -2.6])
        ft = np.array([np.cos(a) * 5.4, np.sin(a) * 5.2, 0.1])
        kn = (hip + ft) / 2 + np.array([np.cos(a) * 1.0, np.sin(a) * 1.0, 1.6])
        if raise_ is not None and i == raise_:
            ft = np.array([np.cos(a) * 6.4, np.sin(a) * 6.2, 0.45])
            kn = hip + np.array([np.cos(a) * 3.0, np.sin(a) * 2.8, 1.6])
        S.roots([hip, kn, ft], [1.45, 1.25, 1.05], "black", 0.8, 5, 0.2, (0.12, 1.4, seed + 40 + i), seed + i)
        for k in range(5):
            b = 6.28 * k / 5
            S.chain([ft, ft + np.array([np.cos(b) * 1.0, np.sin(b) * 1.0, -0.2])], [0.35, 0.08], "black_hi", 0.06)
        feet.append(ft)
    return feet


def build(pose="idle", seed=601):
    big = pose in ("attack", "special", "storm", "birth")
    S = Sculpt((-8.0, -8.0, -0.05), (11.0 if big else 8.0, 8.0, 13.5), 0.065)
    if pose == "death":
        S.add(ellipsoid((0, 0, 1.2), (6.0, 5.6, 2.2)), "black", 0.0, (0.35, 0.8, seed))
        S.add(ellipsoid((1.5, 1.0, 2.6), (4.2, 3.8, 1.2), rot(0.4, 0.3, 0.2)), "gill", 0.6, (0.2, 1.2, seed + 1))
        burst(S, (0, 0, 4.0), 4.5, 60, seed + 2)
        return S, paint(seed, "fungal")
    c = body(S, seed, sacs_open=pose in ("birth", "special"))
    feet = legs(S, c, seed, raise_=0 if pose == "attack" else None)
    if pose == "attack":   # a root-leg crushing a tank and its squad
        f = feet[0]
        tank(S, f + np.array([0.3, 0.0, -0.4]), 0.6, crush=1.0, tilt=(0.1, 0.15))
        squad(S, f + np.array([1.8, 1.4, -0.45]), 5, seed + 100)
        for k in range(6):
            a = 6.28 * k / 6
            spray(S, f + np.array([np.cos(a), np.sin(a), -0.2]), (np.cos(a), np.sin(a), 0.6), 14, 2.6, seed + 120 + k, 0.06)
    if pose == "storm":
        rain(S, c + np.array([3.0, 0, -4.0]), 5.0, 6.0, 160, seed + 5)
        squad(S, (7.0, 0.0, 0.0), 5, seed + 100, ("kneel_choke", "head_clutch", "prone_reach"), 2.0)
    if pose in ("birth", "special"):
        for k in range(16):
            q = np.array([4.0 + 4.0 * hn(k, 1, seed), -3.0 + 6.0 * hn(k, 2, seed), 0.02])
            S.add(ellipsoid(q, (0.9, 0.7, 0.03)), "dirt", 0.0)
        if pose == "birth":
            squad(S, (7.6, 0.5, 0.0), 4, seed + 100)
    return S, paint(seed, "fungal")
