import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=451):
    S = Sculpt((-2.4, -2.4, -0.05), (3.2 if pose == "attack" else 2.4, 2.4, 2.8), 0.012)
    if pose == "special":
        c = np.array([0, 0, 0.55])
        core(S, c, (0.55, 0.5, 0.48), seed, glow=False)
        for k in range(14):
            a = 6.28 * k / 14
            pts = [c + np.array([np.cos(a + t * 3) * (0.5 + 0.05 * np.sin(t * 9)), np.sin(a + t * 3) * (0.5 + 0.05 * np.sin(t * 9)), -0.35 + 0.7 * t]) for t in np.linspace(0, 1, 10)]
            S.chain(pts, [0.07] * 10, "black", 0.02)
        return S, paint(seed)
    c = np.array([0, 0, 0.9 if pose != "death" else 0.35])
    core(S, c, (0.42, 0.38, 0.36), seed, glow=pose != "death")
    if pose == "attack":
        for k in range(22):
            a = 6.28 * k / 22
            tentacle(S, c, (np.cos(a), np.sin(a), 0.5 * np.sin(a * 3)), 1.5, 0.065, seed + k, 0.4)
        from blight_gore import soldier, spray, splat
        w = soldier(S, (1.5, 0.3, 0.2), np.pi * 0.8, "fall_back", 0.0, 0.0, seed=seed + 100)
        for k in range(4):
            a = c + np.array([0.3, 0.1 * k, 0.05 * k])
            tip = w["chest"] + np.array([0.35, 0.05 * k - 0.1, 0.1 * k - 0.1])
            tentacle(S, a, tip - a, np.linalg.norm(tip - a), 0.06, seed + 60 + k, 0.1, end=tip)
        spray(S, w["chest"] + np.array([0.3, 0, 0]), (0.8, 0.3, 0.4), 18, 1.6, seed + 70, 0.045)
        splat(S, (1.8, 0.3, 0.0), 1.0, 0.8, seed + 71)
    elif pose == "death":
        S.add(ellipsoid(c + (0, 0, 0.3), (0.45, 0.06, 0.25)), "flesh_dk", 0.02, None, "c")
        for k in range(14):
            a = 6.28 * k / 14
            tentacle(S, c, (np.cos(a), np.sin(a), -0.1), 1.0, 0.06, seed + k, 0.5, end=c + np.array([np.cos(a) * 1.2, np.sin(a) * 1.2, -0.3]))
    else:
        knot(S, c, None, 1.2, 0.07, 24, seed, legs=7)
    return S, paint(seed)
