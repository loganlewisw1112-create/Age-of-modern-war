"""STINGER (War-bug, mid, scorpion infector). An armoured scorpion-bug with crushing pincers and a tail bulb full of
spores; pins a soldier in its pincers and stings him; Fast Turn: its sting makes victims turn within seconds."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, rcone, rot


def build(pose="idle", seed=341):
    S = Sculpt((-3.0, -2.4, -0.05), (3.4 if pose in ("attack", "special") else 2.4, 2.4, 3.4), 0.018)
    dead = pose == "death"
    segments(S, [np.array([0.6 - 0.5 * i, 0, 0.6]) for i in range(4)], [(0.4, 0.68 - 0.04 * i, 0.36) for i in range(4)], "ychitin", seed, k=0.04)
    head = np.array([1.05, 0, 0.6])
    S.add(ellipsoid(head, (0.35, 0.5, 0.3)), "black", 0.08, (0.02, 7, seed + 1))
    eyes(S, head + np.array([0.25, 0, 0.18]), (1, 0, 0), 0.04, 2, "black")
    for s in (-1, 1):   # crushing pincers
        sh = np.array([1.15, s * 0.45, 0.55])
        el = sh + np.array([0.45, s * 0.45, 0.25])
        cl = el + np.array([0.6, -s * 0.05, 0.05]) if not (pose == "attack" and s > 0) else np.array([2.1, 0.25, 0.85])
        S.add(rcone(sh, el, 0.12, 0.11), "ychitin", 0.03)
        S.add(rcone(el, cl, 0.12, 0.14), "ychitin", 0.03)
        S.add(ellipsoid(cl, (0.3, 0.2, 0.18)), "black", 0.06, (0.02, 7, seed + 3 + s))
        for e in (-1, 1):
            f0 = cl + np.array([0.2, e * 0.12, 0])
            S.chain([f0, f0 + np.array([0.25, e * 0.12, 0.02]), f0 + np.array([0.45, -e * 0.03, 0])], [0.08, 0.06, 0.01], "black", 0.02)
    tail0 = np.array([-0.95, 0, 0.7])
    if dead:
        tpts = bez(tail0, tail0 + np.array([-0.8, 0.3, 0.0]), np.array([-2.2, 0.8, 0.2]), np.array([-2.6, 1.2, 0.2]), 6)
    elif pose == "attack":
        tpts = bez(tail0, np.array([-1.6, 0, 1.8]), np.array([-0.2, 0, 3.1]), np.array([1.9, 0.1, 1.55]), 6)
    else:
        tpts = bez(tail0, np.array([-1.6, 0, 1.6]), np.array([-1.0, 0, 2.9]), np.array([0.2, 0, 2.6]), 6)
    S.chain(list(tpts), [0.22, 0.2, 0.18, 0.16, 0.14, 0.13, 0.12], "ychitin", 0.03, (0.012, 9, seed + 5))
    bulb = tpts[-1]
    d = tpts[-1] - tpts[-2]
    d /= np.linalg.norm(d)
    if dead:
        burst(S, bulb, 0.6, 12, seed + 6)
    else:
        S.add(ellipsoid(bulb + d * 0.15, (0.24, 0.24, 0.24)), "membrane", 0.05, (0.02, 8, seed + 7))
        S.add(rcone(bulb + d * 0.3, bulb + d * 0.65 + np.array([0, 0, -0.15]), 0.06, 0.004), "black", 0.0)
    for i in range(4):
        for s in (-1, 1):
            hx = 0.5 - 0.45 * i
            leg(S, (hx, s * 0.55, 0.5), (hx, s * 1.05, 0.95), (hx - 0.2 + 0.15 * (1.5 - i), s * 1.55, 0.04), 0.07, "ychitin", seed + 10 + i * 2 + s)
    for i in range(3):
        stalk(S, np.array([0.3 - 0.5 * i, 0.1 * (i - 1), 0.95]), (-0.3, 0.3 * (i - 1), 1.0), 0.35, seed, i, "fungus", "spore", 0.045, 0.06)
    pores(S, [np.array([0.4 - 0.45 * k, 0, 0.98]) for k in range(4)], 0.03, 0.05, seed)
    if pose in ("attack", "special"):
        from blight_gore import soldier, spray, splat
        from blight_common import stalk as stk
        if pose == "attack":
            w = soldier(S, (2.15, 0.25, 0.0), np.pi * 0.85, "fall_back", 0.0, 0.0, seed=seed)
            spray(S, w["chest"], (0.4, 0.5, 0.6), 14, 1.4, seed + 30, 0.04)
        else:
            w = soldier(S, (2.3, 0.2, 0.0), np.pi * 0.8, "head_clutch", rifle=False, seed=seed)
            for k in range(6):
                stk(S, w["head"] + np.array([0.0, 0.05 * (k - 2.5), 0.05]), (0.2 * (k - 2.5), 0.3, 1.0), 0.25 + 0.05 * k, seed + 40, k, "fungus", "spore", 0.03, 0.0)
            for k in range(4):
                stk(S, w["chest"] + np.array([-0.1, 0.06 * (k - 1.5), 0.15]), (-0.5, 0.2 * (k - 1.5), 1.0), 0.3, seed + 50, k, "fungus", "spore", 0.03, 0.04)
        splat(S, (2.3, 0.2, 0.0), 0.8, 0.6, seed + 31)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
