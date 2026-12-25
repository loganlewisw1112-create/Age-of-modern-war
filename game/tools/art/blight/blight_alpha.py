import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=411):
    S = Sculpt((-3.4, -3.4, -0.05), (4.4 if pose == "attack" else 3.4, 3.4, 4.0), 0.018)
    c = np.array([0, 0, 1.55]) if pose != "death" else np.array([0, 0, 0.5])
    core(S, c, (0.72, 0.62, 0.6), seed, pits=12, glow=pose != "death")
    if pose == "death":
        for k in range(24):
            a = 6.28 * k / 24
            tentacle(S, c, (np.cos(a), np.sin(a), -0.1), 2.2, 0.1, seed + k, 0.9, "hook", end=c + np.array([np.cos(a) * 2.4, np.sin(a) * 2.4, -0.45]))
        return S, paint(seed)
    knot(S, c, None, 2.2, 0.1, 30, seed, tip="hook", legs=8, curl=0.8)
    if pose == "attack":
        from blight_gore import soldier, spray, splat
        for j, (p, y) in enumerate((((2.3, -1.5, 1.9), 2.4), ((2.6, 1.3, 2.5), -2.5))):
            w = soldier(S, p, y, "limp", 0.3, 0.2 * (j * 2 - 1), rifle=False, seed=seed + 100 + j)
            a = c + np.array([0.6, (j * 2 - 1) * 0.3, 0.1])
            tip = w["chest"] + (w["chest"] - a) / np.linalg.norm(w["chest"] - a) * 0.5
            tentacle(S, a, w["chest"] - a, np.linalg.norm(w["chest"] - a), 0.1, seed + 200 + j, 0.1, end=tip)
            S.add(rcone(tip, tip + (tip - a) / np.linalg.norm(tip - a) * 0.25, 0.05, 0.004), "bone", 0.0)
            spray(S, tip, (0.4, (j * 2 - 1) * 0.5, -0.2), 14, 1.2, seed + 210 + j, 0.04)
            S.chain([w["ft_l"], w["ft_l"] * np.array([1, 1, 0]) + np.array([0, 0, 0.02])], [0.02, 0.03], "blood", 0.0)
            splat(S, w["pelvis"] * np.array([1, 1, 0]), 0.6, 0.5, seed + 230 + j)
        splat(S, (2.7, 0.0, 0.0), 1.4, 1.2, seed + 220)
    return S, paint(seed)
