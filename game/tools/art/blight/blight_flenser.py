"""FLENSER (War-bug, mid, lean mantis killer). A tall mantis with serrated raptorial arms and a human ribcage fused
into its thorax; stalks slowly, then strikes too fast to see; grabs a soldier and flays him; Ambush Stance."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, ribcage
from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, rcone, rot


def build(pose="idle", seed=331):
    S = Sculpt((-2.0, -2.6, -0.05), (2.6 if pose == "attack" else 1.8, 2.6, 3.2), 0.014)
    dead = pose == "death"
    crouch = pose == "special"
    lo = -0.5 if crouch else 0.0
    if dead:
        R, t = rot(0, 0, 1.4), np.array([0, 1.25, 0.15])
    else:
        R, t = np.eye(3), np.array([0, 0, lo])
    bp = lambda v: R @ np.asarray(v, float) + t
    ab = bp((-0.75, 0, 0.95))
    S.add(ellipsoid(ab, (0.75, 0.33, 0.3), R @ rot(0, 0.15, 0)), "ychitin", 0.0, (0.02, 6, seed))
    th0, th1 = bp((-0.05, 0, 1.0)), bp((0.25, 0, 1.95))
    S.add(rcone(th0, th1, 0.2, 0.13), "ychitin", 0.05, (0.015, 8, seed + 1))
    ribcage(S, (th0 + th1) / 2 + R @ np.array([0.12, 0, 0]), R @ np.array([1, 0, 0.3]), R @ np.array([-0.3, 0, 1]), 0.3)
    head = bp((0.38, 0, 2.2))
    S.add(ellipsoid(head, (0.14, 0.22, 0.14), R), "ychitin", 0.03)
    eyes(S, head + R @ np.array([0.02, 0, 0.04]), R @ np.array([1, 0, 0]), 0.07, 1, "black")
    mandibles(S, head + R @ np.array([0.1, 0, -0.1]), R @ np.array([1, 0, -0.5]), 0.15, 0.03, "black", 0.5)
    for s in (-1, 1):   # raptorial arms with serrated hooks
        sh = bp((0.25, s * 0.14, 1.85))
        if pose == "attack":
            el, wr, hk = bp((0.75, s * 0.25, 2.35)), bp((1.15, s * 0.2, 1.75)), bp((1.05, s * 0.12, 1.35))
        elif dead:
            el, wr, hk = bp((0.5, s * 0.3, 1.5)), bp((0.4, s * 0.2, 1.1)), bp((0.6, s * 0.15, 1.2))
        else:
            el, wr, hk = bp((0.65, s * 0.22, 2.05)), bp((0.5, s * 0.2, 1.45)), bp((0.7, s * 0.16, 1.65))
        S.add(rcone(sh, el, 0.08, 0.075), "ychitin", 0.02)
        S.add(rcone(el, wr, 0.09, 0.07), "ychitin", 0.02)
        S.chain(list(bez(wr, wr + (hk - wr) * 0.5 + np.array([0, 0, 0.05]), hk, hk + (hk - wr) * 0.35, 3)), [0.06, 0.05, 0.035, 0.006], "bone", 0.01)
        for k in range(5):
            p = el + (wr - el) * (0.15 + 0.17 * k)
            S.add(rcone(p, p + (np.cross(wr - el, R @ np.array([0, s * 1.0, 0])) * 0.25), 0.02, 0.003), "bone", 0.0)
    for i, hx in enumerate((-0.05, -0.3)):
        for s in (-1, 1):
            foot = bp((hx + 0.4 * (0.5 - i), s * 1.05, -0.0 - lo)) if not dead else bp((hx, s * 0.5, 0.6))
            foot[2] = max(foot[2], 0.04) if not dead else foot[2]
            leg(S, bp((hx, s * 0.12, 1.0)), bp((hx + 0.05, s * 0.65, 1.55 + lo * 0.6)), foot, 0.05, "ychitin", seed + 10 + i * 2 + s)
    fungus_burst(S, ab + R @ np.array([0.2, 0.15, 0.25]), 6, 0.12, seed + 20)
    fungus_burst(S, ab + R @ np.array([-0.4, -0.1, 0.22]), 5, 0.1, seed + 21)
    stalk(S, ab + R @ np.array([-0.2, 0.0, 0.28]), R @ np.array([-0.6, 0.2, 1.0]), 0.4, seed, 0, "fungus", "spore", 0.04, 0.05)
    pores(S, [ab + R @ np.array([-0.5 + 0.25 * k, 0, 0.3]) for k in range(4)], 0.025, 0.04, seed)
    if pose == "attack":
        from blight_gore import soldier, splat, spray
        w = soldier(S, (1.25, 0.0, 0.55), np.pi * 0.95, "limp", 0.15, 0.0, rifle=False, seed=seed, skull=True, ribs=True)
        for k in range(6):   # strips of flesh hanging off him
            a = w["chest"] + np.array([0.12, (k - 2.5) * 0.07, -0.05 * k])
            S.chain([a, a + np.array([0.05, 0.02, -0.35 - 0.1 * k])], [0.035, 0.02], "flesh", 0.01)
        spray(S, w["chest"], (0.6, 0.4, 0.4), 16, 1.5, seed + 30, 0.04)
        splat(S, (1.4, 0.0, 0.0), 0.9, 0.7, seed + 31)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
