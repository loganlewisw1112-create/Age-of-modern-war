"""PITLURKER (War-bug, mid, ambusher). A trapdoor-spider bug that waits in a pit under a lid of earth, long hooked
legs; bursts from the pit, drags a soldier under, and the lid shuts over the hole; Dig In: makes a new pit."""
import numpy as np

from blight_bug import eye_cluster, eyes, fungus_burst, leg, paint_chitin
from blight_common import pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rcone, rot


def spider(S, c, R, seed, reach=1.0, curled=False):
    bp = lambda v: R @ np.asarray(v, float) + c
    S.add(ellipsoid(bp((0.3, 0, 0.55)), (0.55, 0.5, 0.38), R), "ychitin", 0.0, (0.02, 6, seed))
    S.add(ellipsoid(bp((-0.6, 0, 0.6)), (0.8, 0.72, 0.6), R), "ychitin", 0.12, (0.03, 4, seed + 1))
    eye_cluster(S, bp((0.78, 0, 0.78)), R @ np.array([1, 0, 0.2]), 0.05, 8, seed)
    for e in (-1, 1):   # fangs
        b = bp((0.82, e * 0.14, 0.5))
        S.chain([b, b + R @ np.array([0.15, 0, -0.15]), b + R @ np.array([0.05, -e * 0.05, -0.38])], [0.07, 0.05, 0.006], "black", 0.01)
    for i in range(4):
        for s in (-1, 1):
            a = 0.9 - 0.55 * i
            hip = bp((0.3 - 0.12 * i, s * 0.35, 0.55))
            kn = bp((0.3 + np.cos(a) * 0.9, s * (0.9 + 0.2 * np.sin(a)), 1.4))
            ft = bp((0.3 + np.cos(a) * 1.8 * reach, s * 1.6 * reach, 0.0))
            ft[2] = 0.04
            if curled:
                kn, ft = bp((0.2, s * 0.6, 1.0)), bp((0.0, s * 0.3, 0.9))
            leg(S, hip, kn, ft, 0.06, "ychitin", seed + 10 + i * 2 + s)
    fungus_burst(S, bp((-0.6, 0.2, 1.1)), 6, 0.13, seed + 30)
    stalk(S, bp((-0.6, -0.1, 1.15)), R @ np.array([-0.4, 0.2, 1.0]), 0.4, seed, 0, "fungus", "spore", 0.045, 0.06)
    pores(S, [bp((-0.8 + 0.3 * k, 0, 1.15)) for k in range(3)], 0.03, 0.045, seed)


def lid(S, c, tilt, seed):
    S.add(ellipsoid(c, (1.1, 1.0, 0.12), rot(0, tilt, 0)), "dirt", 0.04, (0.04, 3, seed))


def build(pose="idle", seed=361):
    S = Sculpt((-3.0, -2.6, -0.05), (3.0, 2.6, 2.6), 0.016)
    if pose == "idle":
        spider(S, np.zeros(3), np.eye(3), seed)
    elif pose == "special":
        S.add(ellipsoid((0, 0, 0.0), (1.6, 1.5, 0.04)), "dirt", 0.0)
        lid(S, np.array([0, 0, 0.12]), 0.0, seed)
        for k in range(8):
            a = 6.28 * k / 8
            q = np.array([np.cos(a) * 1.08, np.sin(a) * 0.98, 0.08])
            S.add(rcone(q, q + np.array([np.cos(a) * 0.3, np.sin(a) * 0.3, 0.05]), 0.04, 0.005), "ychitin", 0.0)
    elif pose == "attack":
        from blight_gore import soldier, splat, spray
        lid(S, np.array([-1.1, 0, 0.9]), -1.1, seed)
        spider(S, np.array([0.2, 0, -0.35]), rot(0, -0.35, 0), seed, 0.85)
        w = soldier(S, (1.5, 0.1, 0.0), 0.0, "prone_reach", rifle=False, seed=seed)
        spray(S, w["hip_l"], (0.4, 0.5, 0.6), 14, 1.3, seed + 20, 0.04)
        S.add(ellipsoid((1.3, 0.1, 0.0), (1.0, 0.25, 0.025)), "blood", 0.0)
        for k in range(18):
            a = 6.28 * hn(k, 1, seed)
            d = 1.3 + 0.8 * hn(k, 2, seed)
            rr = 0.08 + 0.12 * hn(k, 3, seed)
            S.add(ellipsoid((np.cos(a) * d, np.sin(a) * d, rr + 0.6 * hn(k, 4, seed)), (rr, rr, rr * 0.8)), "dirt", 0.0)
    else:
        S.add(ellipsoid((0, 0, 0.0), (1.6, 1.5, 0.04)), "dirt", 0.0)
        spider(S, np.array([0, 0, 1.15]), rot(0, 0, np.pi * 0.92), seed, 0.6, curled=True)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
