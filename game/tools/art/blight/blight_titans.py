"""TITANS (elite, building-sized): Blightmother (fungal), Behemoth (bug), Maelstrom (Lasher). Shared props: tanks,
buildings, squads, spore rain."""
import numpy as np

from blight_bug import paint_chitin
from blight_sdf import blend, ellipsoid, fbm, hn, rbox, rcone, rot, veins


def tank(S, c, yaw=0.0, crush=0.0, tilt=(0.0, 0.0)):
    c = np.asarray(c, float)
    R = rot(yaw, tilt[0], tilt[1])
    hz = 0.42 * (1 - crush * 0.6)
    S.add(rbox(c + R @ np.array([0, 0, hz + 0.1]), (1.9, 1.15, hz), 0.08, R), "metal", 0.0)
    S.add(rbox(c + R @ np.array([-0.2, 0, 2 * hz + 0.35 - crush * 0.3]), (0.85, 0.7, 0.22 * (1 - crush * 0.5)), 0.06, R @ rot(0.2 * crush, 0, 0.3 * crush)), "metal", 0.0)
    S.add(rcone(c + R @ np.array([0.5, 0, 2 * hz + 0.38]), c + R @ np.array([2.3, 0.4 * crush, 2 * hz + 0.38 - 0.6 * crush]), 0.07, 0.06), "metal", 0.0)
    for k in range(6):
        for s in (-1, 1):
            S.add(ellipsoid(c + R @ np.array([-1.5 + 0.6 * k, s * 1.2, 0.32]), (0.32, 0.12, 0.32 * (1 - crush * 0.4)), R), "black", 0.0)


def squad(S, c, n, seed, poses=("flat", "supine", "fall_back", "prone_reach"), spread=1.6, skull=False):
    from blight_gore import soldier, splat
    c = np.asarray(c, float)
    for k in range(n):
        a = 6.28 * hn(k, 1, seed)
        d = spread * (0.3 + 0.7 * hn(k, 2, seed))
        soldier(S, c + np.array([np.cos(a) * d, np.sin(a) * d, 0.0]), 6.28 * hn(k, 3, seed), poses[k % len(poses)], rifle=False,
                no_head=k % 4 == 0, seed=seed + k, skull=skull)
    splat(S, c, spread * 1.1, spread * 0.9, seed + 50)


def rain(S, c, r, h, n, seed, mat="spore"):
    c = np.asarray(c, float)
    for k in range(n):
        q = c + np.array([(hn(k, 1, seed) - 0.5) * 2 * r, (hn(k, 2, seed) - 0.5) * 2 * r, h * hn(k, 3, seed)])
        S.add(ellipsoid(q, (0.07, 0.07, 0.14)), mat, 0.0)


def building(S, c, torn=False, seed=0):
    c = np.asarray(c, float)
    S.add(rbox(c + (0, 0, 3.0), (2.2, 2.0, 3.0), 0.05), "concrete", 0.0)
    for fl in range(3):
        for k in range(3):
            S.add(rbox(c + (2.2, -1.2 + 1.2 * k, 1.2 + 2.0 * fl), (0.08, 0.35, 0.45), 0.02), "black", 0.0, None, "c")
    if torn:
        S.add(ellipsoid(c + (2.2, 0.4, 4.2), (1.3, 1.5, 1.8)), "concrete", 0.2, (0.3, 2.0, seed), "c")
        for k in range(16):
            q = c + np.array([2.5 + 2.0 * hn(k, 1, seed), -2.0 + 4.0 * hn(k, 2, seed), 0.3 + 5.0 * hn(k, 3, seed)])
            sz = 0.2 + 0.4 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz * 0.8, sz * 0.6), 0.03, rot(hn(k, 5, seed) * 6, hn(k, 6, seed) * 2, 0)), "concrete", 0.0)


def paint(seed, kind):
    def f(V):
        if kind == "fungal":
            veins(V, ["black", "black_hi"], 0.8, 0.9, "molten", seed + 1, glow=True)
            veins(V, ["black"], 2.0, 0.94, "molten_hot", seed + 2, glow=True)
            veins(V, ["membrane"], 2.5, 0.86, "flesh", seed + 3)
        else:
            paint_chitin(V, "elite", seed)
    return f
