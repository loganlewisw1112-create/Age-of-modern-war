"""WEAVER (War-bug, elite, web layer). A giant spider-bug, black chitin with molten veins, spinning sticky fungal
webs; slow, climbs buildings; webs whole squads and cocoons them for the Nests; collapses in its own web;
Web Field: covers an area in webs that trap infantry and light vehicles."""
import numpy as np

from blight_bug import cocoon, eyes, fungus_burst, leg, paint_chitin, strand
from blight_common import pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=381):
    S = Sculpt((-5.6, -5.4, -0.05), (7.6 if pose in ("attack", "special") else 5.6, 5.4, 6.4), 0.032)
    dead = pose == "death"
    z = -1.6 if dead else 0.0
    ceph = np.array([1.1, 0, 2.6 + z])
    abd = np.array([-1.5, 0, 3.1 + z])
    S.add(ellipsoid(ceph, (1.15, 1.05, 0.8)), "black", 0.0, (0.06, 2.5, seed))
    S.add(ellipsoid(abd, (1.9, 1.7, 1.55), rot(0, 0.25, 0)), "black", 0.3, (0.08, 1.8, seed + 1))
    eyes(S, ceph + np.array([1.0, 0, 0.35]), (1, 0, 0.2), 0.1, 4, "gun")
    for e in (-1, 1):
        b = ceph + np.array([1.0, e * 0.3, -0.35])
        S.chain([b, b + np.array([0.35, 0, -0.3]), b + np.array([0.2, -e * 0.1, -0.9])], [0.16, 0.12, 0.01], "black_hi", 0.02)
    feet = []
    for i in range(4):
        for s in (-1, 1):
            a = 1.05 - 0.62 * i
            hip = ceph + np.array([-0.2 - 0.3 * i, s * 0.7, -0.2])
            kn = np.array([1.0 + np.cos(a) * 2.6, s * (2.6 + 0.5 * np.sin(a)), 4.4 + z])
            ft = np.array([1.0 + np.cos(a) * 4.4, s * 4.4, 0.05])
            if dead:
                kn = hip + np.array([np.cos(a) * 0.9, s * 1.0, 0.6])
                ft = hip + np.array([np.cos(a) * 0.4, s * 0.6, 0.3])
            leg(S, hip, kn, ft, 0.22, "black", seed + 10 + i * 2 + s, claw="black_hi")
            feet.append(ft)
    for i in range(5):
        stalk(S, abd + np.array([-0.6 + 0.4 * i, 0.3 * (i - 2), 1.4]), (-0.3, 0.3 * (i - 2), 1.0), 0.9, seed, i, "black_hi", "ychitin", 0.12, 0.14)
    pores(S, [abd + np.array([-1.0 + 0.5 * k, (k % 2 - 0.5) * 1.2, 1.3]) for k in range(5)], 0.08, 0.12, seed)
    spin = abd + np.array([-1.8, 0, -0.4])
    S.add(ellipsoid(spin, (0.25, 0.3, 0.25)), "flesh_dk", 0.08)
    for k in range(8):   # webs strung between legs and the ground
        a, b = feet[k] + np.array([0, 0, 0.1]), feet[(k + 2) % 8] + np.array([0, 0, 0.1])
        strand(S, a + (np.array([0, 0, 2.5]) if k % 2 else 0), b, 0.4, 0.03)
        strand(S, spin, feet[k] * np.array([0.7, 0.7, 0]) + np.array([0, 0, 0.1]), 0.6, 0.025)
    if dead:
        for k in range(10):
            a = 6.28 * k / 10
            strand(S, np.array([np.cos(a) * 1.5, np.sin(a) * 1.5, 0.1]), np.array([np.cos(a + 0.6) * 3.2, np.sin(a + 0.6) * 3.2, 0.1]), 0.05, 0.03)
    if pose in ("attack", "special"):
        from blight_gore import soldier, spray
        for k in range(3):
            cocoon(S, np.array([4.6 + 0.6 * k, -1.0 + 1.0 * k, 0.3 + 0.6 * (k == 1) * 2]), rot(0.5 * k, 0.0 if k != 1 else 1.4, 0), 1.6)
        strand(S, spin, np.array([5.2, 0.0, 1.5]), -0.5, 0.035)
        w = soldier(S, (5.8, 1.5, 0.0), 0.3, "fall_back", -0.2, 0.0, seed=seed)
        for k in range(5):
            strand(S, ceph + np.array([0.8, 0.2 * k - 0.4, 0.0]), w["chest"] + np.array([0.0, 0.05 * k, -0.2 + 0.1 * k]), 0.2, 0.03)
        spray(S, np.array([4.6, -1.0, 0.5]), (0.3, -0.5, 0.6), 10, 1.0, seed + 30, 0.035)
        if pose == "special":
            for k in range(12):
                a = 6.28 * k / 12
                strand(S, np.array([5.0, 0, 0.1]) + np.array([np.cos(a), np.sin(a), 0]) * 0.3, np.array([5.0, 0, 0.1]) + np.array([np.cos(a), np.sin(a), 0]) * 2.4, 0.0, 0.03)
            S.add(rbox((5.2, -2.2, 0.62), (1.1, 0.7, 0.3), 0.06, rot(0.6)), "metal", 0.0)
            for k in range(6):
                strand(S, np.array([4.4 + 0.3 * k, -2.8, 1.0]), np.array([4.6 + 0.3 * k, -1.6, 0.1]), 0.1, 0.03)

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
