import numpy as np
from blight_flyers import bugbody, paint, wing
from blight_bug import eye_cluster, mandibles, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

def one(S, c, seed, burst_=False):
    c = np.asarray(c, float)
    if burst_:
        for k in range(8):
            a = 6.28 * k / 8
            S.add(ellipsoid(c + (np.cos(a) * 0.6, np.sin(a) * 0.6, -0.1), (0.55, 0.3, 0.02), rot(a, -0.5, 0)), "membrane", 0.0)
        burst(S, c, 1.4, 40, seed + 9)
        return
    S.add(ellipsoid(c, (0.95, 0.9, 0.85)), "membrane", 0.0, (0.04, 2.5, seed))
    for k in range(6):
        a = 6.28 * hn(k, 1, seed)
        q = c + np.array([np.cos(a) * 0.4, np.sin(a) * 0.4, (hn(k, 2, seed) - 0.5) * 0.6])
        S.add(ellipsoid(q, (0.25, 0.25, 0.25)), "spore", 0.2)
    for k in range(12):
        a = 6.28 * k / 12
        b = c + np.array([np.cos(a) * 0.55, np.sin(a) * 0.5, -0.7])
        S.chain([b, b + (0.1 * np.cos(a * 3), 0.1, -0.9), b + (0.2, 0.1 * np.sin(a), -1.9 - 0.5 * hn(k, 3, seed))], [0.03, 0.02, 0.006], "fungus", 0.01)
    S.add(ellipsoid(c + (0, 0, 0.82), (0.12, 0.12, 0.06)), "glow", 0.03)


def build(pose="idle", seed=531):
    S = Sculpt((-3.0, -3.0, -0.05), (3.6, 3.0, 6.0), 0.016)
    if pose == "idle":
        one(S, (0, 0, 3.4), seed)
    elif pose == "attack":
        from blight_gore import soldier, splat, spray
        from blight_common import stalk as stk
        one(S, (1.0, 0.0, 2.6), seed, True)
        for j, (p, y, ps) in enumerate((((1.0, -0.6, 0.0), 2.6, "kneel_choke"), ((1.4, 0.8, 0.0), -2.4, "prone_reach"))):
            w = soldier(S, p, y, ps, rifle=False, seed=seed + 100 + j)
            for k in range(3):
                stk(S, w["chest"] + (0, 0.05 * (k - 1), 0.12), (-0.3, 0.3 * (k - 1), 1.0), 0.22, seed + 120 + j, k, "fungus", "spore", 0.03, 0.0)
            spray(S, w["head"], (0.4, 0.2, -0.3), 8, 0.8, seed + 130 + j, 0.03)
    elif pose == "special":
        for j, p in enumerate(((0, 0, 3.4), (-1.6, 1.4, 4.0), (1.4, -1.6, 3.0), (-1.2, -1.4, 4.6), (1.6, 1.5, 4.4))):
            one(S, p, seed + 10 * j)
    else:
        one(S, (0, 0, 2.6), seed, True)
    return S, paint(seed, "weak")
