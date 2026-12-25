"""STINGHOUND (War-bug, weak, pack hunter). A lean, wasp-waisted hunting bug with a barbed stinger and stub wings it
flares when it charges; very fast, packs of 4; stings inject spores so victims stagger and begin to turn."""
import numpy as np

from blight_bug import eye_cluster, eyes, fungus_burst, leg, mandibles, paint_chitin
from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, rcone, rot


def body(S, T, pose, seed):
    bp = lambda v: T[0] @ np.asarray(v, float) + T[1]
    R = T[0]
    S.add(ellipsoid(bp((0.35, 0, 0.95)), (0.33, 0.26, 0.26), R), "ychitin", 0.04, (0.012, 10, seed))
    S.add(rcone(bp((0.05, 0, 0.92)), bp((-0.2, 0, 0.88)), 0.08, 0.07), "ychitin", 0.03)
    ab = bp((-0.7, 0, 0.82))
    S.add(ellipsoid(ab, (0.58, 0.32, 0.3), R @ rot(0, 0.25, 0)), "ychitin", 0.05, (0.015, 8, seed + 1))
    st = bez(bp((-1.22, 0, 0.7)), bp((-1.45, 0, 0.55)), bp((-1.4, 0, 0.35)), bp((-1.15, 0, 0.3)), 5)
    S.chain(list(st), [0.08, 0.06, 0.045, 0.03, 0.018, 0.004], "black", 0.02)
    head = bp((0.78, 0, 1.05))
    S.add(ellipsoid(head, (0.2, 0.2, 0.18), R), "ychitin", 0.05)
    eye_cluster(S, head + R @ np.array([0.15, 0, 0.06]), R @ np.array([1, 0, 0]), 0.035, 8, seed)
    mandibles(S, head + R @ np.array([0.14, 0, -0.08]), R @ np.array([1, 0, -0.3]), 0.2, 0.035, "black", 0.45)
    flare = 1.0 if pose in ("attack", "special") else 0.25
    for s in (-1, 1):
        S.add(ellipsoid(bp((0.1, s * 0.35, 1.15 + 0.25 * flare)), (0.38, 0.12, 0.02), R @ rot(s * 0.5, 0.2, s * (0.6 + flare * 0.6))), "membrane", 0.0)
    fungus_burst(S, bp((-0.15, 0, 0.98)), 4, 0.08, seed + 5)
    fungus_burst(S, ab + R @ np.array([0.1, 0.2, 0.2]), 4, 0.09, seed + 6)
    for i, hx in enumerate((0.5, 0.35, 0.2)):
        for s in (-1, 1):
            hip = bp((hx, s * 0.18, 0.85))
            foot = bp((hx + 0.45 * (1 - i), s * 0.95, -0.85)) if pose != "special" else bp((hx + 0.3, s * 0.7, -0.3))
            foot[2] = max(foot[2], 0.04)
            leg(S, hip, bp((hx + 0.1, s * 0.6, 1.25)), foot, 0.045, "ychitin", seed + 10 + i * 2 + s)
    stalk(S, bp((0.3, 0, 1.2)), R @ np.array([-0.5, 0.2, 1.0]), 0.3, seed, 0, "fungus", "spore", 0.035, 0.05)
    pores(S, [bp((-0.7 + 0.2 * k, 0, 1.1)) for k in range(4)], 0.025, 0.04, seed)
    return bp


def build(pose="idle", seed=301):
    S = Sculpt((-2.0, -1.8, -0.05), (2.8 if pose != "idle" else 1.6, 1.8, 2.2), 0.012)
    dead = pose == "death"
    T = (rot(0, 0, 1.4) if dead else rot(0, 0.15 if pose == "attack" else 0.0, 0), np.array([0, 0.9 if dead else 0.0, 0.25 if dead else (0.55 if pose == "special" else 0.0)]))
    bp = body(S, T, pose, seed)
    if pose in ("attack", "special"):
        from blight_gore import soldier, splat, spray
        from blight_common import stalk as stk
        if pose == "attack":
            w = soldier(S, (1.65, 0.0, 0.0), np.pi * 0.85, "kneel_choke", rifle=False, seed=seed)
            tip = bp((-1.15, 0, 0.3))
            S.chain([tip, w["chest"] + np.array([-0.1, 0, 0.1])], [0.02, 0.01], "black", 0.0)
        else:
            w = soldier(S, (1.6, 0.1, 0.0), 0.3, "supine", rifle=False, seed=seed)
        for k in range(3):
            stk(S, w["chest"] + np.array([0.0, 0.06 * (k - 1), 0.12]), (-0.2, 0.3 * (k - 1), 1.0), 0.2 + 0.06 * k, seed + 40, k, "fungus", "spore", 0.025, 0.0)
        spray(S, w["chest"], (0.4, 0.3, 0.6), 12, 1.1, seed + 30, 0.035)
        splat(S, w["pelvis"] * np.array([1, 1, 0]), 0.6, 0.45, seed + 31)

    def paint(V):
        paint_chitin(V, "weak", seed)
        p = V["p"]
        bands = (np.sin(p[:, 0] * 14) > 0.35) & (p[:, 0] < -0.25) & np.isin(V["mat"], ["ychitin"])
        blend(V, bands * 0.85, "black")

    return S, paint
