import numpy as np
from blight_flyers import bugbody, paint, wing
from blight_bug import eye_cluster, mandibles, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=521):
    S = Sculpt((-5.0, -5.0, -0.05), (5.4, 5.0, 8.4), 0.03)
    alt = 5.2 if pose != "death" else 1.0
    c = np.array([0, 0, alt])
    segments(S, [c + (1.6, 0, 0), c, c - (1.8, 0, 0)], [(1.2, 1.5, 1.0), (1.4, 1.8, 1.2), (1.5, 1.6, 1.1)], "black", seed, k=0.12)
    head = c + (2.8, 0, 0)
    S.add(ellipsoid(head, (0.8, 0.9, 0.7)), "black", 0.15, (0.05, 4, seed + 1))
    eye_cluster(S, head + (0.6, 0, 0.3), (1, 0, 0.2), 0.12, 8, seed)
    mandibles(S, head + (0.65, 0, -0.3), (1, 0, -0.3), 0.7, 0.12, "black_hi", 0.4)
    op = 1.0 if pose != "death" else 0.2
    for s in (-1, 1):   # wing cases raised, membrane wings spread
        S.add(ellipsoid(c + (-0.3, s * 1.6, 1.0 + 0.4 * op), (2.4, 0.9, 0.12), rot(0, 0.15, s * (0.5 + 0.6 * op))), "black", 0.05, (0.04, 3, seed + 2 + s))
        wing(S, c + (0.6, s * 1.3, 0.9), (-0.3, s * 1.0, 0.0), 4.2 * op + 0.8, 0.85, lift=0.2)
    for k in range(7):   # belly cradle of chitin ribs
        x = 1.4 - 0.45 * k
        for s in (-1, 1):
            S.chain([c + (x, s * 1.2, -0.7), c + (x, s * 1.0, -1.6), c + (x, 0.0, -2.0)], [0.12, 0.1, 0.08], "black_hi", 0.03)
    for i in range(3):
        for s in (-1, 1):
            hip = c + (1.0 - 1.0 * i, s * 1.2, -0.6)
            S.chain([hip, hip + (0.2, s * 0.8, -0.3), hip + (0.0, s * 1.0, -1.2)], [0.18, 0.14, 0.02], "black", 0.03)
    for i in range(4):
        stalk(S, c + (-1.2 + 0.7 * i, (i - 1.5) * 0.4, 1.0), (-0.4, (i - 1.5) * 0.3, 1.0), 0.9, seed, i, "black_hi", "ychitin", 0.12, 0.14)
    if pose == "attack":
        from blight_gore import soldier, splat, spray
        for j, p in enumerate(((3.0, -1.6, 0.0), (3.4, 1.2, 0.0), (2.2, 0.4, 0.0))):
            soldier(S, p, 2.5 + j, "flat" if j == 1 else "fall_back", -1.0 if j != 1 else 0.0, 0.0, rifle=False, seed=seed + 100 + j)
        splat(S, (3.0, 0.0, 0.0), 2.0, 1.6, seed + 110)
        spray(S, (3.2, -0.4, 0.3), (0.5, -0.5, 0.7), 20, 2.2, seed + 111, 0.05)
    return S, paint(seed, "elite")
