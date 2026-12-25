"""SOWER (War-bug, elite, strategic launcher) - redesign 2026-12-12. A giant centipede-bug, black and molten, with a
row of pod-launching vents along its spine and pods ripening in each vent; very slow, roots its many legs down to
fire; heavy but a high-value target; its spine splits and unripe pods spill when it dies; Seed Pod: a pod lands
among the enemy and cracks into a new Nest."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone, rot

N = 14


def spine(pose):
    pts = []
    for i in range(N):
        u = i / (N - 1)
        x = 4.2 - 9.0 * u
        y = np.sin(u * np.pi * 1.6) * 1.1
        z = 1.1 + (0.9 * np.sin(u * np.pi) if pose == "attack" else 0.0)
        if pose == "death":
            z = 0.75
        pts.append(np.array([x, y, z]))
    return pts


def build(pose="idle", seed=391):
    far = 11.0 if pose == "special" else 5.6
    S = Sculpt((-5.8, -3.4, -0.05), (far, 3.4, 6.2 if pose == "attack" else 3.4), 0.03)
    P = spine(pose)
    for i, c in enumerate(P):
        r = 0.82 - 0.25 * abs(i - 3) / N
        S.add(ellipsoid(c, (0.5, r * 1.05, r * 0.78)), "black", 0.1, (0.04, 3.5, seed + i))
        if i % 2 == 0:
            fungus_burst(S, c + np.array([0.3, r * 0.5, r * 0.5]), 3, 0.12, seed + 40 + i)
        d = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)])
        d /= np.linalg.norm(d)
        side = np.cross([0, 0, 1.0], d)
        for s in (-1, 1):
            hip = c + side * s * r * 0.85 - np.array([0, 0, 0.2])
            kn = hip + side * s * 0.75 + np.array([0, 0, 0.45])
            ft = hip + side * s * 1.35 - d * 0.2
            ft[2] = 0.04
            if pose == "death":
                kn, ft = hip + side * s * 0.5 + np.array([0, 0, 0.5]), hip + side * s * 0.3 + np.array([0, 0, 0.45])
            leg(S, hip, kn, ft, 0.1, "black", seed + 100 + i * 2 + s, spines=i % 2 == 0, claw="black_hi")
        if 1 <= i <= N - 2:   # pod vents along the spine
            v = c + np.array([0, 0, r * 0.72])
            if pose == "death" and i % 3 == 0:
                continue
            S.add(rcone(v - np.array([0, 0, 0.1]), v + np.array([0, 0, 0.3]), 0.32, 0.36), "black_hi", 0.06)
            S.add(rcone(v, v + np.array([0, 0, 0.45]), 0.2, 0.26), "flesh_dk", 0.03, None, "c")
            S.add(ellipsoid(v + np.array([0, 0, 0.12]), (0.2, 0.2, 0.24)), "ychitin", 0.02, (0.02, 8, seed + 60 + i))
            S.add(ellipsoid(v + np.array([0, 0, 0.3]), (0.07, 0.07, 0.05)), "glow", 0.01)
    head = P[0] + np.array([0.6, 0, 0.05])
    S.add(ellipsoid(head, (0.7, 0.85, 0.5)), "black", 0.12, (0.04, 5, seed + 2))
    eyes(S, head + np.array([0.45, 0, 0.25]), (1, 0, 0), 0.07, 2, "gun")
    mandibles(S, head + np.array([0.5, 0, -0.15]), (1, 0, -0.2), 0.8, 0.12, "black_hi", 0.4)
    for e in (-1, 1):   # forcipules
        b = head + np.array([0.3, e * 0.55, -0.25])
        S.chain([b, b + np.array([0.6, e * 0.35, -0.1]), b + np.array([0.95, -e * 0.15, -0.3])], [0.13, 0.09, 0.01], "black_hi", 0.02)
    pores(S, [P[i] + np.array([0.25, 0, 0.6]) for i in range(1, N - 1, 2)], 0.05, 0.08, seed)
    if pose == "attack":
        for j, i in enumerate((4, 8)):
            v = P[i] + np.array([0, 0, 0.9])
            pod = v + np.array([0.8 + 0.6 * j, 0.3, 2.2 + 0.8 * j])
            S.add(ellipsoid(pod, (0.3, 0.3, 0.42), rot(0, -0.5, 0)), "ychitin", 0.03, (0.02, 8, seed + 80 + j))
            for k in range(6):
                S.add(ellipsoid(v + (pod - v) * (k / 6) + np.array([0, 0, 0.05]), (0.1 - 0.01 * k,) * 3), "spore", 0.0)
    if pose == "death":
        for k in range(10):
            q = np.array([-3.0 + 6.0 * hn(k, 1, seed), -2.6 + 1.0 * hn(k, 2, seed), 0.22])
            S.add(ellipsoid(q, (0.22, 0.22, 0.25)), "ychitin", 0.0)
        burst(S, P[6] + np.array([0, 0, 1.0]), 1.2, 16, seed + 90)
    if pose == "special":   # the pod impact among the dead
        from blight_gore import chunks, soldier, splat, spray
        from blight_common import stalk as stk
        c = np.array([9.0, 0.2, 0.0])
        for k in range(6):
            a = 2 * np.pi * k / 6
            S.add(ellipsoid(c + np.array([np.cos(a) * 0.5, np.sin(a) * 0.5, 0.45]), (0.5, 0.3, 0.12), rot(a, 0.9, 0)), "ychitin", 0.04)
        S.add(ellipsoid(c + np.array([0, 0, 0.2]), (0.6, 0.6, 0.35)), "fungus", 0.1, (0.05, 4, seed + 60))
        S.add(ellipsoid(c, (2.0, 1.8, 0.03)), "dirt", 0.0, (0.03, 2, seed + 61))
        soldier(S, c + np.array([0.6, 0.2, 0.0]), 0.3, "flat", rifle=False, seed=seed)
        w = soldier(S, c + np.array([-1.0, 1.0, 0.0]), 1.6, "kneel_choke", rifle=False, seed=seed + 1)
        for k in range(3):
            stk(S, w["chest"] + np.array([-0.1, 0.05 * k, 0.12]), (-0.4, 0.3 * (k - 1), 1.0), 0.3, seed + 70, k, "fungus", "spore", 0.035, 0.0)
        spray(S, c + np.array([0.6, 0.2, 0.2]), (0.6, 0.4, 0.6), 18, 1.8, seed + 62, 0.045)
        splat(S, c + np.array([0.5, 0.0, 0.0]), 1.2, 1.0, seed + 63)
        chunks(S, c + np.array([0.6, 0.3, 0.0]), 1.0, 12, seed + 64)

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
