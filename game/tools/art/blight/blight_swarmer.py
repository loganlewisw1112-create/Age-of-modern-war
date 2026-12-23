import numpy as np
from blight_flyers import bugbody, paint, wing
from blight_bug import eye_cluster, mandibles, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

def one(S, c, seed, R=np.eye(3)):
    c = np.asarray(c, float)
    bugbody(S, c, 1.4, 0.2, seed)
    for s in (-1, 1):
        for j, (x, sp) in enumerate(((0.25, 0.9), (-0.1, 0.6))):
            wing(S, c + (x, s * 0.18, 0.12), (-0.2 + 0.1 * j, s * 1.0, 0.0), 1.0 - 0.2 * j, 0.22, lift=0.35 - 0.3 * j)
    for i in range(3):
        for s in (-1, 1):
            hip = c + (0.25 - 0.2 * i, s * 0.15, -0.1)
            S.chain([hip, hip + (0.05, s * 0.3, -0.25), hip + (0.2 - 0.15 * i, s * 0.35, -0.55)], [0.035, 0.028, 0.008], "ychitin", 0.01)
    stalk(S, c + (-0.3, 0, 0.18), (-0.6, 0, 1.0), 0.25, seed, 0, "fungus", "spore", 0.03, 0.04)


def build(pose="idle", seed=501):
    S = Sculpt((-2.4, -2.4, -0.05), (3.2, 2.4, 4.6), 0.012)
    if pose == "idle":
        one(S, (0, 0, 3.0), seed)
    elif pose == "attack":
        from blight_gore import chunks, soldier, splat, spray
        w = soldier(S, (1.6, 0.0, 0.0), 0.4, "supine", drop=("arm_r",), rifle=False, seed=seed + 100)
        for j, p in enumerate(((1.2, 0.1, 0.55), (2.0, -0.6, 1.1), (1.5, 0.8, 1.6))):
            one(S, p, seed + 10 * j)
        spray(S, w["chest"], (0.4, 0.4, 0.9), 18, 1.8, seed + 110, 0.045)
        splat(S, (1.8, 0.0, 0.0), 1.0, 0.8, seed + 111)
        chunks(S, (1.9, 0.2, 0.0), 0.8, 10, seed + 112)
    elif pose == "special":
        D = np.array([0.6, 0.0, 3.0])
        S.add(rbox(D, (0.45, 0.45, 0.1), 0.03), "metal", 0.0)
        for k in range(4):
            a = 0.785 + k * 1.571
            S.add(rcone(D, D + np.array([np.cos(a) * 0.7, np.sin(a) * 0.7, 0.05]), 0.05, 0.04), "gun", 0.0)
        for j in range(5):
            a = 6.28 * j / 5
            one(S, D + np.array([np.cos(a) * 0.9, np.sin(a) * 0.9, 0.3 * np.sin(a * 2)]), seed + 10 * j)
        burst(S, D + (0, 0, -0.4), 0.6, 10, seed + 50, ("molten", "molten_hot", "gun"))
    else:
        one(S, (0, 0, 0.25), seed)
        burst(S, (0.1, 0, 0.4), 0.6, 10, seed + 60)
    return S, paint(seed, "weak")
