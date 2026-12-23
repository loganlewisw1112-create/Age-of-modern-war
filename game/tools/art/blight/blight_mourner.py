"""MOURNER (War-bug, mid, terror melee). A hunched bug whose carapace is a crust of fused human faces, mouths open
and moaning, walking on legs that end in human hands; claws, and a moaning aura that breaks morale; Dirge."""
import numpy as np

from blight_bug import eyes, face, fungus_burst, hand, leg, paint_chitin
from blight_common import pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def build(pose="idle", seed=351):
    S = Sculpt((-2.4, -2.4, -0.05), (2.8 if pose in ("attack", "special") else 2.2, 2.4, 2.6), 0.014)
    dead = pose == "death"
    z = 0.0 if not dead else -0.45
    c = np.array([0, 0, 1.15 + z])
    S.add(ellipsoid(c, (0.92, 0.78, 0.62)), "ychitin", 0.0, (0.03, 4, seed))
    S.add(ellipsoid(c + (-0.7, 0, -0.15), (0.6, 0.55, 0.45)), "ychitin", 0.2, (0.03, 4, seed + 1))
    glow = pose == "special"
    for k in range(10):   # fused faces crusting the carapace
        th = 0.6 + 1.9 * hn(k, 1, seed)
        ph = 0.35 + 2.45 * hn(k, 2, seed)
        n = np.array([-np.cos(th), np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph)])
        p = c + np.array([0.92 * n[0], 0.78 * n[1], 0.62 * n[2]]) * 0.95
        face(S, p, n, 0.17 + 0.05 * hn(k, 3, seed), 0.5 + 0.5 * hn(k, 4, seed), glow)
    hd = c + (0.85, 0, -0.25)
    face(S, hd, (1, 0, 0.1), 0.3, 1.0, glow)
    fungus_burst(S, c + (-0.2, 0.3, 0.55), 5, 0.12, seed + 5)
    fungus_burst(S, c + (-0.5, -0.35, 0.45), 5, 0.12, seed + 6)
    for i, hx in enumerate((0.5, 0.0, -0.55)):
        for s in (-1, 1):
            hip = np.array([hx, s * 0.55, 0.9 + z])
            kn = np.array([hx + 0.1, s * 1.05, 1.25 + z])
            ft = np.array([hx + 0.35 * (1 - i), s * 1.45, 0.25]) if not dead else np.array([hx, s * 1.6, 0.2])
            if pose == "attack" and i == 0:
                ft = np.array([1.7, s * 0.45, 0.5])
            S.add(rcone(hip, kn, 0.08, 0.07), "ychitin", 0.02)
            S.add(rcone(kn, ft, 0.07, 0.06), "ychitin", 0.02)
            hand(S, ft, (ft - kn) * np.array([1, 1, 0]) + np.array([0.3, 0, 0]), 0.09)
    for i in range(4):
        stalk(S, c + (-0.4 + 0.25 * i, 0.1 * (i - 1.5), 0.6), (-0.4, 0.3 * (i - 1.5), 1.0), 0.35, seed, i, "fungus", "spore", 0.04, 0.05)
    pores(S, [c + (-0.6 + 0.3 * k, (k - 2) * 0.12, 0.62) for k in range(5)], 0.03, 0.045, seed)
    if pose in ("attack", "special"):
        from blight_gore import soldier, spray, splat
        if pose == "attack":
            w = soldier(S, (2.05, 0.1, 0.0), np.pi * 0.9, "supine", rifle=False, seed=seed)
            for k in range(3):
                spray(S, w["chest"] + np.array([0, 0.1 * (k - 1), 0.1]), (0.3, 0.4 * (k - 1), 0.8), 10, 1.2, seed + 30 + k, 0.035)
            splat(S, (2.2, 0.1, 0.0), 0.9, 0.7, seed + 33)
        else:
            for k, (p, y) in enumerate((((2.1, -0.8, 0.0), 2.6), ((2.4, 0.6, 0.0), -2.8), ((1.4, 1.6, 0.0), -2.0))):
                w = soldier(S, p, y, "head_clutch", rifle=False, seed=seed + k)
                for e in (-1, 1):
                    spray(S, w["head"] + rot(y) @ np.array([0, e * 0.1, 0]), rot(y) @ np.array([0.1, e * 1.0, 0.3]), 6, 0.7, seed + 40 + 2 * k + e, 0.025)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
