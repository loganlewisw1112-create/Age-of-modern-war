"""BROODER (War-bug, mid tier, egg-layer). Spec: car-sized; a long bug dragging a swollen, segmented egg-sac abdomen,
pods ripening under the stretched chitin, fungus bursting through its seams, an egg-laying tail spike; slow; weak
mandibles, avoids fights; the egg sac is a big soft weak spot; its abdomen splits and unripe pods spill when it
dies, a few hatching early; Lay Pods: plants pods inside a Brain's radius that hatch units."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rcone, rot, veins


def build(pose="idle", seed=281):
    S = Sculpt((-4.2, -2.4, -0.05), (3.6 if pose == "attack" else 2.6, 2.4, 2.6), 0.018)
    dead = pose == "death"
    segments(S, [np.array([0.95, 0, 0.95]), np.array([0.35, 0, 0.9])], [(0.45, 0.42, 0.38), (0.4, 0.45, 0.4)], "ychitin", seed, k=0.06)
    head = np.array([1.55, 0, 0.95])
    S.add(ellipsoid(head, (0.3, 0.3, 0.27)), "ychitin", 0.07, (0.02, 8, seed + 1))
    eyes(S, head + np.array([0.22, 0, 0.1]), (1, 0, 0), 0.045)
    mandibles(S, head + np.array([0.22, 0, -0.1]), (1, 0, -0.25), 0.4, 0.06, "ychitin", 0.55 if pose == "attack" else 0.2)
    sac = [np.array([-0.35 - 0.6 * i, 0, 0.72 - 0.05 * i]) for i in range(5)]
    sr = [(0.42, 0.62 - 0.03 * i, 0.55 - 0.03 * i) for i in range(5)]
    segments(S, sac, sr, "membrane", seed + 2, k=0.06, burst=not dead)
    for i, (c, r) in enumerate(zip(sac, sr)):
        for k in range(4):   # pods under the stretched skin
            a = 2 * np.pi * hn(i, k, seed)
            q = c + np.array([(hn(i, k + 5, seed) - 0.5) * 0.4, np.cos(a) * r[1] * 0.72, np.sin(a) * r[2] * 0.6 + 0.05])
            S.add(ellipsoid(q, (0.16, 0.13, 0.13)), "ychitin", 0.08, (0.015, 10, seed + 20 + i * 4 + k))
    tail = bez(sac[-1] + np.array([-0.3, 0, 0.0]), np.array([-3.4, 0, 0.6]), np.array([-3.7, 0, 0.9]), np.array([-3.9, 0, 0.7]), 5)
    S.chain(list(tail), [0.16, 0.13, 0.1, 0.07, 0.04, 0.006], "ychitin", 0.04)
    if dead:
        S.add(ellipsoid(sac[2] + np.array([0, -0.5, 0.1]), (0.9, 0.3, 0.3)), "flesh_dk", 0.06, None, "c")
        for k in range(14):
            q = np.array([-1.6 + 1.6 * hn(k, 1, seed), -1.0 - 1.2 * hn(k, 2, seed), 0.12])
            S.add(ellipsoid(q, (0.17, 0.14, 0.12)), "ychitin" if k % 3 else "membrane", 0.0, (0.015, 10, seed + 40 + k))
        burst(S, sac[2] + np.array([0, -0.6, 0.4]), 0.8, 12, seed + 50)
    for i, (hx, fx) in enumerate(((1.0, 1.45), (0.45, 0.5), (-0.05, -0.4))):
        for s in (-1, 1):
            leg(S, (hx, s * 0.38, 0.85), (hx, s * 0.95, 1.25), (fx, s * 1.25, 0.04), 0.07, "ychitin", seed + 60 + i * 2 + s)
    for i in range(4):
        stalk(S, (0.95 - 0.55 * i, (i - 1.5) * 0.15, 1.3 - 0.05 * i), (-0.3, (i - 1.5) * 0.3, 1.0), 0.35 + 0.2 * hn(i, 3, seed), seed, i,
              "fungus", "spore", 0.045, 0.06)
    pores(S, [s_ + np.array([0, 0, 0.5]) for s_ in sac[:4]], 0.04, 0.06, seed)
    if pose == "attack":   # mandibles take a soldier's head off
        from blight_gore import soldier, splat, spray
        w = soldier(S, (2.45, 0.35, 0.0), 2.8, "fall_back", 0.0, 0.0, no_head=True, seed=seed)
        spray(S, w["chest"] + (w["chest"] - w["pelvis"]) * 0.4, (0.2, 0.3, 1.0), 22, 2.0, seed + 70, 0.045)
        hd = head + np.array([0.6, 0.0, -0.1])
        S.add(ellipsoid(hd, (0.105, 0.1, 0.11)), "skin", 0.01)
        S.add(ellipsoid(hd + np.array([-0.01, 0, 0.045]), (0.135, 0.13, 0.095)), "helmet", 0.005)
        S.add(ellipsoid(hd + np.array([0, 0, -0.1]), (0.06, 0.06, 0.05)), "flesh", 0.01)
        splat(S, (2.6, 0.3, 0.0), 0.9, 0.7, seed + 71)
    if pose == "special":   # laying pods, one planted in a corpse
        from blight_gore import soldier, spray
        for k in range(9):
            q = np.array([-4.0 + 0.45 * (k % 3), -1.0 + 0.5 * (k // 3), 0.18])
            S.add(ellipsoid(q, (0.2, 0.17, 0.2)), "ychitin", 0.04, (0.02, 10, seed + 80 + k))
            S.add(ellipsoid(q + np.array([0, 0, 0.12]), (0.06, 0.06, 0.04)), "glow", 0.01)
        w = soldier(S, (-3.4, 1.2, 0.0), 0.5, "supine", rifle=False, seed=seed + 1)
        for k in range(4):
            S.add(ellipsoid(w["chest"] + np.array([0.05 * k - 0.1, 0.05 * (k % 2), 0.16]), (0.11, 0.1, 0.1)), "ychitin", 0.03)
        spray(S, w["chest"], (0.2, 0.3, 0.9), 10, 1.0, seed + 85, 0.035)

    def paint(V):
        paint_chitin(V, "mid", seed)
        veins(V, ["membrane"], 2.8, 0.86, "flesh", seed + 3)

    return S, paint
