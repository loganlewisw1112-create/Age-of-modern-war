import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=441):
    S = Sculpt((-2.6, -2.4, -0.05), (4.0 if pose != "idle" else 2.6, 2.4, 3.2), 0.014)
    if pose in ("attack", "special"):
        V = np.array([1.9, 0.0, 0.0])
        S.add(rbox(V + (0, 0, 0.62), (1.15, 0.78, 0.32), 0.08), "metal", 0.0)
        S.add(rbox(V + (-0.25, 0, 1.08), (0.55, 0.66, 0.22), 0.06), "metal", 0.03)
        S.add(rbox(V + (-0.25, 0, 1.31), (0.18, 0.2, 0.05), 0.02), "black", 0.0, None, "c")
        for sx in (-0.75, 0.75):
            for sy in (-0.8, 0.8):
                S.add(ellipsoid(V + (sx, sy, 0.36), (0.34, 0.14, 0.34)), "black", 0.0)
    if pose == "attack":
        c = V + np.array([-0.2, 0.0, 1.75])
        core(S, c, (0.48, 0.42, 0.4), seed)
        for k in range(10):
            a = 6.28 * k / 10
            end = V + np.array([np.cos(a) * 1.0, np.sin(a) * 0.7, 0.75 + 0.3 * np.sin(a * 2)])
            tentacle(S, c, end - c, np.linalg.norm(end - c), 0.065, seed + k, 0.3, "drill", end=end)
        from blight_gore import soldier, spray, splat
        w = soldier(S, V + np.array([0.6, 1.0, 1.25]), 0.9, "limp", -0.4, -1.1, rifle=False, seed=seed + 100)
        for k in range(3):
            tentacle(S, c, w["chest"] - c, np.linalg.norm(w["chest"] - c), 0.06, seed + 30 + k, 0.2, "drill", end=w["chest"] + np.array([0.05 * k, 0, 0.0]))
        spray(S, w["chest"], (0.3, 0.8, 0.3), 16, 1.5, seed + 40, 0.045)
        splat(S, V + np.array([0.6, 1.4, 0.0]), 0.9, 0.7, seed + 41)
    elif pose == "special":
        c = np.array([0.0, -1.2, 0.95])
        core(S, c, (0.48, 0.42, 0.4), seed)
        knot(S, c, None, 1.3, 0.07, 18, seed, tip="drill", legs=6)
        from blight_gore import soldier, splat
        for j in range(2):
            soldier(S, V + np.array([-0.3 + 0.8 * j, 1.35 + 0.3 * j, 0.0]), 0.8 + j, "supine", rifle=False, seed=seed + 100 + j)
        splat(S, V + np.array([0.2, 1.6, 0.0]), 1.2, 0.6, seed + 50)
    else:
        c = np.array([0, 0, 0.95 if pose == "idle" else 0.35])
        core(S, c, (0.48, 0.42, 0.4), seed, glow=pose == "idle")
        knot(S, c, None, 1.3, 0.07, 20, seed, tip="drill", legs=7 if pose == "idle" else 0, curl=0.7)
    return S, paint(seed)
