import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=401):
    S = Sculpt((-2.2, -2.2, -0.05), (3.2 if pose != "idle" else 2.2, 2.2, 2.8), 0.012)
    if pose == "idle":
        c = np.array([0, 0, 0.95]); core(S, c, (0.42, 0.38, 0.36), seed); knot(S, c, None, 1.2, 0.07, 26, seed, legs=7)
    elif pose == "attack":
        c = np.array([1.05, 0.1, 0.75]); core(S, c, (0.42, 0.38, 0.36), seed)
        w = soldier_kill(S, "shred", (1.6, 0.0, 0.0), seed + 100)
        for k in range(8):
            tentacle(S, c, (0.3 + 0.2 * hn(k, 1, seed), (k - 3.5) * 0.25, -0.6), 0.9, 0.06, seed + k, 0.3, end=w["chest"] + np.array([(k - 3.5) * 0.08, (k % 3 - 1) * 0.15, 0.05]))
        knot(S, c, None, 1.1, 0.065, 18, seed + 20, legs=5)
    elif pose == "special":
        c = np.array([0.6, 0, 1.7]); core(S, c, (0.42, 0.38, 0.36), seed)
        for k in range(20):
            a = 6.28 * k / 20
            tentacle(S, c, (-0.8 + 0.6 * np.cos(a), np.sin(a), 0.2 * np.cos(a * 2)), 1.3, 0.065, seed + k, 0.5)
        for k in range(6):
            a = 6.28 * k / 6
            tentacle(S, c, (0.9, np.sin(a) * 0.6, -0.5 + 0.3 * np.cos(a)), 0.9, 0.07, seed + 40 + k, 0.2, "hook")
        from blight_gore import soldier
        soldier(S, (2.4, 0.0, 0.0), np.pi * 0.85, "fall_back", 0.0, 0.0, seed=seed + 100)
    else:
        c = np.array([0, 0, 0.32]); core(S, c, (0.42, 0.38, 0.3), seed, glow=False)
        S.add(ellipsoid(c + (0, 0, 0.3), (0.45, 0.04, 0.2)), "flesh_dk", 0.02, None, "c")
        for k in range(22):
            a = 6.28 * k / 22
            tentacle(S, c, (np.cos(a), np.sin(a), -0.15), 1.2 + 0.4 * hn(k, 2, seed), 0.065, seed + k, 0.6, end=c + np.array([np.cos(a) * 1.5, np.sin(a) * 1.5, -0.28]))
    return S, paint(seed)
