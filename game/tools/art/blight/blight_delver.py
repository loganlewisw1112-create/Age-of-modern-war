"""DELVER (War-bug, mid tier, tunneler). Spec: car-sized; an armoured digging bug with shovel forelimbs and a ringed,
plated body, fungus packed into its joints; digs fast underground, slow on the surface; claws; heavy front plate;
dies in its tunnel and collapses it; Tunnel Raid: carries a squad underground and bursts up through bunker floors
and walls (temporary tunnels, the Machine's tunnel rights)."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=251):
    S = Sculpt((-3.2, -2.6, -0.05), (4.4 if pose == "attack" else 3.2, 2.6, 3.6), 0.02)
    emerge = pose in ("attack", "special")
    dead = pose == "death"
    pitch = 0.55 if emerge else (-0.25 if dead else 0.0)
    B = rot(0, pitch, 0)
    t = np.array([0.4 if emerge else 0.0, 0, -0.9 if emerge else (-0.55 if dead else 0.0)])
    bp = lambda v: B @ np.asarray(v, float) + t
    C = [bp((1.0 - 0.55 * i, 0, 0.85)) for i in range(5)]
    segments(S, C, [(0.42, 0.62 - 0.02 * i, 0.55 - 0.02 * i) for i in range(5)], "ychitin", seed, k=0.04, R=B)
    head = bp((1.55, 0, 0.8))
    S.add(ellipsoid(head, (0.45, 0.55, 0.45), B), "black", 0.1, (0.04, 5, seed + 1))
    eyes(S, head + B @ np.array([0.38, 0, 0.12]), B @ np.array([1, 0, 0]), 0.04, 2)
    mandibles(S, head + B @ np.array([0.38, 0, -0.15]), B @ np.array([1, 0, -0.2]), 0.3, 0.05, "black")
    for s in (-1, 1):   # shovel forelimbs
        sh = bp((1.35, s * 0.5, 0.7))
        el = bp((1.75, s * 0.95, 0.9))
        sp = bp((2.25, s * 0.85, 0.55)) if not (pose == "attack" and s > 0) else bp((2.5, s * 0.6, 1.3))
        S.add(rcone(sh, el, 0.17, 0.15), "ychitin", 0.04)
        S.add(ellipsoid(sp, (0.45, 0.32, 0.08), B @ rot(s * 0.4, -0.4, s * 0.5)), "black", 0.04, (0.02, 7, seed + 5 + s))
        S.add(rcone(el, sp, 0.15, 0.12), "ychitin", 0.04)
        for k in range(4):
            a = -0.6 + 0.4 * k
            S.add(rcone(sp, sp + B @ np.array([0.45 * np.cos(a), s * 0.25 * np.sin(a) + s * 0.1, -0.1]), 0.06, 0.01), "bone", 0.01)
    if not emerge:
        for i in range(2):
            for s in (-1, 1):
                hx = -0.3 - 0.9 * i
                leg(S, bp((hx, s * 0.5, 0.65)), bp((hx - 0.1, s * 1.05, 1.0)), np.array([hx - 0.4, s * 1.45, 0.04]), 0.11, "ychitin", seed + 20 + i * 2 + s)
    for i in range(4):
        stalk(S, bp((0.4 - 0.55 * i, 0.0, 1.35)), B @ np.array([-0.4, (i - 1.5) * 0.3, 1.0]), 0.35 + 0.15 * hn(i, 3, seed), seed, i,
              "fungus", "spore", 0.05, 0.06)
    pores(S, [bp((0.6 - 0.5 * k, (k % 2 - 0.5) * 0.7, 1.25)) for k in range(5)], 0.035, 0.05, seed)
    if emerge:   # bursting up through a bunker floor slab
        for k in range(10):
            a = 2 * np.pi * k / 10
            c = np.array([1.2 + np.cos(a) * 1.4, np.sin(a) * 1.4, 0.15])
            S.add(rbox(c, (0.55, 0.4, 0.14), 0.03, rot(a, 0.25 * np.cos(a), 0.3 * np.sin(a))), "concrete", 0.0)
        for k in range(16):
            q = np.array([1.2 + (hn(k, 1, seed) - 0.5) * 3.0, (hn(k, 2, seed) - 0.5) * 3.0, 0.4 + 1.6 * hn(k, 3, seed)])
            sz = 0.08 + 0.14 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz * 0.8, sz * 0.6), 0.02, rot(hn(k, 5, seed) * 6, hn(k, 6, seed), 0)), "concrete", 0.0)
    if pose == "attack":
        from blight_gore import soldier, splat, spray
        w = soldier(S, (2.85, 0.75, 1.0), 0.6, "fall_back", -1.0, -0.4, drop=("leg_l",), seed=seed)
        spray(S, w["hip_l"], (0.4, -0.5, 0.5), 16, 1.6, seed + 60, 0.04)
        sp = bp((2.5, -0.6, 1.3))
        soldier(S, sp + np.array([0.3, -0.25, -1.1]), -0.6, "limp", 0.2, 0.0, rifle=False, seed=seed + 1)
        spray(S, sp + np.array([0.25, -0.2, -0.1]), (0.8, -0.4, 0.3), 14, 1.4, seed + 61, 0.04)
        splat(S, (3.2, 0.0, 0.0), 1.0, 0.8, seed + 62)
    if dead:
        for k in range(14):
            a = 2 * np.pi * hn(k, 1, seed)
            d = 1.4 + 0.9 * hn(k, 2, seed)
            rr = 0.2 + 0.25 * hn(k, 3, seed)
            S.add(ellipsoid((np.cos(a) * d * 1.3, np.sin(a) * d, rr * 0.5), (rr, rr, rr * 0.7)), "dirt", 0.06)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
