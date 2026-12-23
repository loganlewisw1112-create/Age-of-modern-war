"""CRUSHER (War-bug, elite, heavy assault). Spec: bigger than a tank; a massive, low black-chitin beetle with molten
veins glowing between its plates and a battering-ram head of fused chitin; slow and unstoppable, walks through
walls; rams buildings, walls and tanks and crushes vehicles under its forelegs; very heavy front armour, weak
vents along its sides; collapses and its shell stays on the field as cover; Breach: smashes through walls, gates
and bunker doors."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, paint_chitin, segments
from blight_common import pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=261):
    S = Sculpt((-4.6, -3.4, -0.05), (7.4 if pose in ("attack", "special") else 4.6, 3.4, 4.2), 0.03)
    dead = pose == "death"
    t = np.array([0, 0, -0.5 if dead else 0.0])
    segments(S, [np.array([0.9, 0, 1.6]) + t, np.array([-0.9, 0, 1.55]) + t, np.array([-2.5, 0, 1.35]) + t],
             [(1.3, 1.75, 1.05), (1.3, 1.85, 1.15), (1.05, 1.55, 0.95)], "black", seed, k=0.12)
    head = np.array([2.6, 0, 1.25]) + t
    S.add(ellipsoid(head, (1.0, 1.3, 0.95)), "black", 0.2, (0.08, 2.5, seed + 1))
    for k in range(5):   # fused battering-ram ridges
        y = (k - 2) * 0.45
        S.add(rcone(head + np.array([0.2, y, 0.55 - abs(y) * 0.2]), head + np.array([1.1, y * 0.7, 0.1]), 0.28, 0.12), "black_hi", 0.1, (0.04, 5, seed + 2 + k))
    eyes(S, head + np.array([0.75, 0, 0.35]), (1, 0, 0), 0.07, 2)
    for i in range(6):   # glowing vents along the sides (weak spots)
        x = 0.6 - 0.75 * i
        for s in (-1, 1):
            S.add(ellipsoid(np.array([x, s * 1.78, 1.35]) + t, (0.25, 0.1, 0.06), rot(0, 0, s * 0.3)), "molten_hot", 0.03, None, "c")
    for i, (hx, fx) in enumerate(((1.4, 2.3), (0.0, 0.2), (-1.6, -2.3))):
        for s in (-1, 1):
            foot = np.array([fx, s * 2.9, 0.05])
            if dead:
                foot = np.array([fx * 0.7, s * 2.1, 0.05])
            if pose == "attack" and i == 0:
                foot = np.array([4.3, s * 1.0, 1.15])
            leg(S, np.array([hx, s * 1.4, 1.2]) + t, np.array([hx + 0.2, s * 2.4, 1.9]) + t, foot, 0.3, "black", seed + 20 + i * 2 + s, claw="black_hi")
    for i in range(7):
        stalk(S, np.array([-2.6 + 0.6 * i, (hn(i, 1, seed) - 0.5) * 1.6, 2.55 - abs(-2.6 + 0.6 * i + 0.4) * 0.12]) + t, (-0.4, (i - 3) * 0.15, 1.0),
              0.7 + 0.4 * hn(i, 2, seed), seed, i, "black_hi", "ychitin", 0.11, 0.13, i == 4)
    pores(S, [np.array([-1.8 + 0.7 * k, (k % 2 - 0.5) * 2.0, 2.4]) + t for k in range(6)], 0.06, 0.1, seed)
    if pose == "attack":   # a main battle tank crushed under the forelegs, crew dead
        from blight_gore import soldier, splat, spray
        T = rot(0.2, 0.18, -0.12)
        tc = np.array([4.6, 0.2, 0.55])
        S.add(rbox(tc, (1.9, 1.15, 0.42), 0.08, T), "metal", 0.0)
        S.add(rbox(tc + T @ np.array([-0.2, 0.0, 0.45]), (0.85, 0.7, 0.22), 0.06, T @ rot(0.4, 0, 0.3)), "metal", 0.0)
        S.add(rcone(tc + T @ np.array([0.4, 0.3, 0.5]), tc + T @ np.array([1.9, 1.4, 0.9]), 0.07, 0.06), "metal", 0.0)
        for k in range(6):
            S.add(ellipsoid(tc + T @ np.array([-1.5 + 0.6 * k, 1.2, -0.25]), (0.32, 0.12, 0.32), T), "black", 0.0)
        w = soldier(S, tc + np.array([0.35, -0.2, 0.55]), 2.6, "limp", 0.9, 0.0, rifle=False, seed=seed)
        spray(S, w["head"], (0.3, -0.6, 0.6), 14, 1.4, seed + 60, 0.045)
        soldier(S, (5.2, -1.6, 0.0), 0.4, "flat", rifle=False, no_head=True, seed=seed + 1)
        splat(S, (5.4, -1.5, 0.0), 1.2, 0.9, seed + 61)
        S.add(rcone(tc + np.array([0.6, 0.0, 0.8]), tc + np.array([0.3, 0.0, 0.2]), 0.12, 0.05), "molten", 0.0)
    if pose == "special":
        for k in range(14):
            q = np.array([4.0 + 1.8 * hn(k, 1, seed), (hn(k, 2, seed) - 0.5) * 4.0, 0.3 + 1.8 * hn(k, 3, seed)])
            sz = 0.15 + 0.3 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz * 0.9, sz * 0.7), 0.03, rot(hn(k, 5, seed) * 6, hn(k, 6, seed) * 2, 0)), "concrete", 0.0)
        for y in (-2.6, 2.6):
            S.add(rbox((4.1, y, 1.6), (0.35, 0.9, 1.6), 0.04), "concrete", 0.0)

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
