"""FLAKMAW (War-bug, mid tier, anti-air). Spec: horse-sized; a wide throat on its back pointing at the sky like a
gun mouth, ringed by fungal gills; spits bursts of hardened spore-shrapnel that shred aircraft and drones;
useless against ground units; its throat collapses when it dies; Flak Screen."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=241):
    tall = pose in ("attack", "special")
    S = Sculpt((-2.4, -2.4, -0.05), (3.6 if tall else 2.4, 2.4, 6.6 if tall else 3.0), 0.016)
    dead = pose == "death"
    segments(S, [np.array([0.45, 0, 0.85]), np.array([-0.35, 0, 0.9])], [(0.55, 0.5, 0.42), (0.7, 0.66, 0.5)], "ychitin", seed, k=0.08)
    head = np.array([1.0, 0, 0.8])
    S.add(ellipsoid(head, (0.25, 0.24, 0.22)), "ychitin", 0.07, (0.015, 9, seed + 1))
    eyes(S, head + np.array([0.18, 0, 0.08]), (1, 0, 0), 0.04)
    mandibles(S, head + np.array([0.18, 0, -0.08]), (1, 0, -0.3), 0.22, 0.04, "ychitin")
    base, top = np.array([-0.3, 0, 1.2]), (np.array([-0.4, 0, 2.2]) if not dead else np.array([-0.7, 0.3, 1.5]))
    rt = 0.62 if not dead else 0.42
    S.add(rcone(base, top, 0.5, rt), "ychitin", 0.12, (0.03, 5, seed + 2))
    S.add(rcone(base + np.array([0, 0, 0.3]), top + np.array([0, 0, 0.3]), 0.3, rt * 0.75), "flesh_dk", 0.04, None, "c")
    S.add(ellipsoid(base + np.array([0, 0, 0.45]), (0.22, 0.22, 0.15)), "glow", 0.04)
    for k in range(16):
        a = 2 * np.pi * k / 16
        d = np.array([np.cos(a), np.sin(a), 0.35])
        c = top + np.array([np.cos(a), np.sin(a), 0]) * (rt + 0.25)
        R = rot(a, 0.35, 0.0)
        S.add(ellipsoid(c, (0.3, 0.12, 0.03), R), "gill" if k % 2 else "flesh", 0.04, (0.012, 12, seed + 10 + k))
        S.add(rcone(top + np.array([np.cos(a), np.sin(a), 0]) * rt * 0.95, top + np.array([np.cos(a), np.sin(a), 0]) * rt * 0.55 + np.array([0, 0, -0.1]),
                    0.03, 0.004), "bone", 0.0)
    for i, (hx, fx) in enumerate(((0.45, 0.9), (0.0, 0.05), (-0.55, -0.95))):
        for s in (-1, 1):
            foot = np.array([fx, s * 1.25, 0.04]) if not dead else np.array([fx, s * 1.5, 0.05])
            leg(S, (hx, s * 0.45, 0.8), (hx, s * 0.95, 1.2), foot, 0.075, "ychitin", seed + 30 + i * 2 + s)
    for i in range(4):
        stalk(S, (-0.9 + 0.15 * i, (i - 1.5) * 0.3, 1.25), (-1.0, (i - 1.5) * 0.4, 0.9), 0.35 + 0.15 * hn(i, 3, seed), seed, i, "fungus", "spore", 0.045, 0.06)
    pores(S, [top + np.array([np.cos(k) * rt * 1.1, np.sin(k) * rt * 1.1, -0.15]) for k in range(6)], 0.03, 0.05, seed)
    if tall:
        n = 1 if pose == "attack" else 7
        for j in range(n):
            c = np.array([1.4 + 0.5 * j - (1.5 if j % 2 else 0), (hn(j, 1, seed) - 0.5) * 2.5 + (0.4 if pose == "attack" else 0), 5.2 - 0.25 * j])
            for k in range(18):
                a, b = 6.28 * hn(k, 2 + j, seed), 3.14 * hn(k, 3 + j, seed)
                d = 0.2 + 0.7 * hn(k, 4 + j, seed)
                q = c + np.array([np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), np.cos(b)]) * d
                S.add(ellipsoid(q, (0.05 + 0.05 * hn(k, 5, seed),) * 3), "ychitin" if k % 2 else "spore", 0.0)
        for k in range(14):
            q = top + (np.array([1.4, 0.4, 5.2]) - top) * (k / 14) + (np.array([hn(k, 6, seed), hn(k, 7, seed), hn(k, 8, seed)]) - 0.5) * 0.35
            S.add(ellipsoid(q, (0.05, 0.05, 0.05)), "ychitin", 0.0)
    if pose == "attack":
        D = np.array([1.5, 0.45, 5.3])
        Rd = rot(0.6, 0.4, 0.5)
        S.add(rbox(D, (0.35, 0.35, 0.08), 0.03, Rd), "metal", 0.0)
        for k in range(4):
            a = 0.785 + k * 1.571
            arm = Rd @ np.array([np.cos(a) * 0.55, np.sin(a) * 0.55, 0.05])
            S.add(rcone(D, D + arm, 0.04, 0.03), "gun", 0.0)
            S.add(ellipsoid(D + arm, (0.18, 0.18, 0.02), Rd), "gun", 0.0)
        for k in range(10):
            q = D + np.array([(hn(k, 9, seed) - 0.5) * 1.2, (hn(k, 10, seed) - 0.5) * 1.2, -0.6 - 3.5 * hn(k, 11, seed)])
            S.add(rbox(q, (0.08, 0.06, 0.02), 0.01, rot(hn(k, 12, seed) * 6, hn(k, 13, seed) * 3, 0)), "metal", 0.0)
        burst(S, D, 0.8, 12, seed + 70, ("molten", "molten_hot", "gun"))
    if dead:
        burst(S, top, 0.7, 14, seed + 80)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
