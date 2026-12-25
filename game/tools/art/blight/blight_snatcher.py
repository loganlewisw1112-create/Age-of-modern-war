import numpy as np
from blight_flyers import bugbody, paint, wing
from blight_bug import eye_cluster, mandibles, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=511):
    S = Sculpt((-2.8, -3.0, -0.05), (3.4, 3.0, 5.4), 0.014)
    alt = 3.4 if pose != "death" else 0.35
    c = np.array([0, 0, alt])
    bugbody(S, c, 2.2, 0.3, seed, "mid")
    for s in (-1, 1):
        for j in range(2):
            wing(S, c + (0.3 - 0.45 * j, s * 0.28, 0.2), (-0.35 * j, s * 1.0, 0.0), 1.9 - 0.3 * j, 0.32, lift=0.3 if pose != "death" else -0.2)
    talon_z = alt - 0.95
    for s in (-1, 1):   # hooked grasping forelegs
        hip = c + (0.55, s * 0.2, -0.2)
        S.chain([hip, hip + (0.25, s * 0.25, -0.45), c + (0.55, s * 0.18, -0.95), c + (0.75, s * 0.1, -1.1)], [0.06, 0.05, 0.04, 0.008], "bone", 0.015)
    for i in range(2):
        for s in (-1, 1):
            hip = c + (-0.1 - 0.35 * i, s * 0.2, -0.2)
            S.chain([hip, hip + (-0.2, s * 0.3, -0.4), hip + (-0.5, s * 0.25, -0.8)], [0.05, 0.035, 0.008], "ychitin", 0.01)
    stalk(S, c + (-0.5, 0, 0.3), (-0.8, 0, 1.0), 0.35, seed, 0, "fungus", "spore", 0.04, 0.05)
    pores(S, [c + (-0.4 + 0.3 * k, 0, 0.32) for k in range(3)], 0.025, 0.04, seed)
    from blight_gore import soldier, splat, spray
    if pose == "attack":
        w = soldier(S, c + (0.6, 0.0, -2.75), 0.0, "fall_back", 0.0, 0.0, seed=seed + 100)
        spray(S, w["chest"], (0.2, 0.3, -1.0), 10, 0.9, seed + 110, 0.035)
        S.chain([w["ft_r"], w["ft_r"] * np.array([1, 1, 0]) + (0, 0, 0.02)], [0.02, 0.03], "blood", 0.0)
        splat(S, w["pelvis"] * np.array([1, 1, 0]), 0.5, 0.4, seed + 111)
    elif pose == "special":
        soldier(S, c + (1.6, 0.6, -2.8), 0.8, "fall_back", 0.9, 0.6, seed=seed + 100)
        soldier(S, (2.4, -1.0, 0.0), 0.3, "flat", rifle=False, seed=seed + 101)
        splat(S, (2.6, -1.0, 0.0), 1.3, 1.0, seed + 112)
        spray(S, (2.6, -1.0, 0.2), (0.5, -0.4, 0.6), 18, 2.0, seed + 113, 0.045)
    elif pose == "death":
        soldier(S, (1.4, 0.4, 0.0), 0.5, "supine", rifle=False, seed=seed + 100)
        splat(S, (1.2, 0.2, 0.0), 1.0, 0.8, seed + 114)
    return S, paint(seed, "mid")
