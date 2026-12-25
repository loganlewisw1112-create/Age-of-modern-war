"""RETCHER (War-bug, weak, ranged swarm). A squat, bloated bug with a split jaw and an acid crop bulging in its throat;
vomits acid in an arc that strips the skin off infantry; its crop ruptures in an acid splash when it dies; Spew."""
import numpy as np

from blight_bug import eye_cluster, eyes, fungus_burst, leg, paint_chitin, segments
from blight_common import pool, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rot, veins


def build(pose="idle", seed=311):
    S = Sculpt((-1.8, -1.8, -0.05), (4.0 if pose in ("attack", "special") else 1.8, 1.8, 2.0), 0.014)
    dead = pose == "death"
    segments(S, [np.array([0.0, 0, 0.62]), np.array([-0.6, 0, 0.6])], [(0.6, 0.62, 0.48), (0.5, 0.55, 0.42)], "ychitin", seed, k=0.08)
    crop = np.array([0.6, 0, 0.55])
    if not dead:
        S.add(ellipsoid(crop, (0.42, 0.45, 0.4)), "membrane", 0.12, (0.025, 6, seed + 1))
    else:
        pool(S, (0.9, 0.2, 0.0), 1.2, 1.0, "slurry", seed + 2, rim="slurry_dk")
    jaw = np.array([0.98, 0, 0.6])
    gape = 0.5 if pose in ("attack", "special") else 0.15
    for e in (-1, 1):
        J = rot(e * (0.35 + gape), 0, 0)
        S.add(ellipsoid(jaw + np.array([0.08, e * 0.16, 0.0]), (0.26, 0.1, 0.2), J), "ychitin", 0.03)
        for k in range(5):
            q = jaw + np.array([0.22, e * 0.1, -0.15 + 0.075 * k])
            from blight_sdf import rcone as rc
            S.add(rc(q, q + np.array([0.04, -e * 0.16, 0.0]), 0.03, 0.004), "bone", 0.0)
    S.add(ellipsoid(jaw, (0.14, 0.12, 0.18)), "flesh_dk", 0.03)
    eye_cluster(S, np.array([0.88, 0, 0.9]), (1, 0, 0.2), 0.05, 8, seed)
    for i, hx in enumerate((0.25, -0.15, -0.6)):
        for s in (-1, 1):
            leg(S, (hx, s * 0.45, 0.5), (hx, s * 0.8, 0.75), (hx + 0.1, s * 1.05, 0.04), 0.06, "ychitin", seed + 10 + i * 2 + s)
    stalk(S, np.array([-0.3, 0.1, 1.05]), (-0.5, 0.3, 1.0), 0.35, seed, 0, "fungus", "spore", 0.04, 0.05)
    stalk(S, np.array([-0.55, -0.15, 0.98]), (-0.6, -0.3, 1.0), 0.28, seed, 1, "fungus", "spore", 0.035, 0.045)
    pores(S, [np.array([-0.2 + 0.2 * k, (k - 1.5) * 0.2, 1.05]) for k in range(4)], 0.025, 0.04, seed)
    if pose in ("attack", "special"):
        from blight_gore import soldier, spray
        n = 1 if pose == "attack" else 5
        for j in range(n):
            yo = (j - (n - 1) / 2) * 0.45
            arc = bez(jaw + np.array([0.15, 0, 0]), jaw + np.array([1.0, yo * 0.6, 0.7]), np.array([2.4, yo * 1.6, 0.9]), np.array([3.2, yo * 2.2, 0.3]), 10)
            for k in range(1, 11):
                r = 0.06 + 0.04 * hn(k, j, seed)
                S.add(ellipsoid(arc[k], (r * 1.6, r, r)), "slurry", 0.03)
        pool(S, (3.2, 0, 0.0), 1.0 if pose == "attack" else 1.8, 0.8 if pose == "attack" else 1.6, "slurry", seed + 5, rim="slurry_dk")
        soldier(S, (3.15, 0.2, 0.0), np.pi * 0.9, "head_clutch", rifle=False, seed=seed, skull=True, ribs=True)
        if pose == "special":
            soldier(S, (3.4, -1.0, 0.0), 2.4, "prone_reach", rifle=False, seed=seed + 1, skull=True)
            soldier(S, (3.0, 1.2, 0.0), -2.2, "kneel_choke", rifle=False, seed=seed + 2, ribs=True)
        spray(S, (3.1, 0.2, 1.0), (-0.3, 0.4, 0.5), 10, 1.0, seed + 6, 0.035)

    def paint(V):
        paint_chitin(V, "weak", seed)
        veins(V, ["membrane"], 3.2, 0.84, "slurry_dk", seed + 9)
        p = V["p"]
        blend(V, np.isin(V["mat"], ["membrane"]) * 0.55, "flesh_dk")
        veins(V, ["membrane"], 5.0, 0.8, "slurry", seed + 11)

    return S, paint
