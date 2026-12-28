import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=431):
    air = pose == "special"
    S = Sculpt((-2.4, -2.0, -0.05), (3.0, 2.0, 4.2 if air else 2.6), 0.012)
    c = np.array([0.2, 0, 2.6 if air else 0.95]) if pose != "death" else np.array([0, 0, 0.35])
    if pose == "attack":
        c = np.array([1.55, 0.05, 0.75])
    core(S, c, (0.42, 0.3, 0.3), seed, glow=pose != "death")
    for s in (-1, 1):   # two thick hind tentacles coiled like springs
        pts = []
        for i in range(16):
            t = i / 15
            a = t * 6.28 * (2.2 if not air else 1.2)
            base = c + np.array([-0.35, s * 0.18, -0.1])
            ln = 1.0 if not air else 2.0
            p = base + np.array([-0.15 * t, s * 0.12 * np.sin(a), 0]) + np.array([0, 0, -ln * t]) + np.array([0.18 * np.cos(a), 0, 0]) * (1 - t * 0.3)
            pts.append(p)
        if pts[-1][2] < 0.05:
            pts = [p + np.array([0, 0, 0.05 - pts[-1][2]]) * (i / 15) for i, p in enumerate(pts)]
        S.chain(pts, list(np.linspace(0.13, 0.08, 16)), "black", 0.03)
    knot(S, c, None, 0.9, 0.055, 14, seed, legs=0 if air else 3, curl=0.6)
    if pose == "attack":
        from blight_gore import soldier, spray, splat
        w = soldier(S, (1.7, 0.0, 0.0), 0.3, "flat", rifle=False, seed=seed + 100)
        for k in range(5):
            tentacle(S, c, (0.2, (k - 2) * 0.3, -1.0), 0.8, 0.05, seed + 60 + k, 0.2, "hook", end=w["chest"] + np.array([(k - 2) * 0.12, (k % 2 - 0.5) * 0.3, 0.04]))
        spray(S, w["chest"], (0.3, 0.6, 0.9), 18, 1.8, seed + 70, 0.045)
        splat(S, (1.9, 0.0, 0.0), 1.1, 0.9, seed + 71)
    if air:
        from blight_gore import soldier
        soldier(S, (2.4, 0.2, 0.0), np.pi * 0.9, "head_clutch", rifle=False, seed=seed + 100)
    return S, paint(seed)
