"""GORER (War-bug, mid tier, charger). Spec: car-sized; a rhino-beetle body with a forward-curving horn of fused
chitin and fungus plates over its back; slow to start, then a fast straight-line charge that scatters infantry,
flips light vehicles and gores whatever it hits; thick front, exposed belly; skids to a stop and splits open."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=221):
    far = 6.2 if pose in ("attack", "special") else 4.0
    S = Sculpt((-3.0, -2.6, -0.05), (far, 2.6, 3.6), 0.02)
    dead = pose == "death"
    B = rot(0, -0.06 if pose != "death" else 0.0, 0.0)
    t = np.array([0, 0, 0.0 if not dead else -0.55])
    bp = lambda v: B @ np.asarray(v, float) + t
    segments(S, [bp((0.55, 0, 1.35)), bp((-0.75, 0, 1.2))], [(1.0, 1.0, 0.78), (1.15, 0.98, 0.78)], "ychitin", seed, R=B, k=0.08)
    for i in range(6):   # fungus plates over the back
        c = bp((-0.2 - 0.3 * i, (hn(i, 1, seed) - 0.5) * 0.8, 1.95 - 0.05 * i))
        S.add(ellipsoid(c, (0.45, 0.38, 0.09), B @ rot(hn(i, 2, seed) * 2, -0.2, 0)), "fungus", 0.05, (0.03, 6, seed + 10 + i))
    head = bp((1.45, 0, 1.0))
    S.add(ellipsoid(head, (0.62, 0.66, 0.55), B), "ychitin", 0.14, (0.03, 5, seed + 2))
    eyes(S, head + B @ np.array([0.35, 0, 0.1]), B @ np.array([1, 0, 0]), 0.06)
    mandibles(S, head + B @ np.array([0.4, 0, -0.25]), B @ np.array([1, 0, -0.4]), 0.35, 0.06, "ychitin")
    horn = bez(bp((1.75, 0, 1.25)), bp((2.5, 0, 1.3)), bp((2.85, 0, 2.3)), bp((2.6, 0, 3.4)), 8)
    S.chain(list(horn), [0.34, 0.3, 0.26, 0.22, 0.18, 0.14, 0.1, 0.06, 0.012], "bone", 0.05, (0.012, 7, seed + 3))
    for k in range(2, 7):
        S.add(rcone(horn[k], horn[k] + np.array([-0.05, 0.0, 0.0]) + np.array([0, 0, 0.18]), 0.06, 0.005), "bone", 0.0)
    S.chain(list(bez(bp((0.9, 0, 2.0)), bp((1.2, 0, 2.3)), bp((1.4, 0, 2.5)), bp((1.45, 0, 2.75)), 4)), [0.18, 0.14, 0.1, 0.06, 0.01], "bone", 0.04)
    if dead:
        S.add(ellipsoid(bp((-0.3, 0, 1.95)), (1.6, 0.18, 0.4)), "flesh_dk", 0.06, None, "c")
        burst(S, bp((-0.3, 0, 2.1)), 1.3, 30, seed + 40)
        fungus_burst(S, bp((-0.3, 0, 1.9)), 10, 0.25, seed + 41)
    for i, (hx, fx) in enumerate(((0.9, 1.4), (0.0, 0.1), (-1.0, -1.4))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.85, 0.9))
            knee = bp((hx + 0.1, s * 1.55, 1.25))
            foot = np.array([fx, s * 1.9, 0.04]) if not dead else np.array([fx, s * 2.2, 0.05])
            if pose == "attack" and i == 2:
                foot = np.array([fx - 0.7, s * 1.8, 0.04])
            leg(S, hip, knee, foot, 0.15, "ychitin", seed + 50 + i * 2 + s)
    for i in range(6):
        stalk(S, bp((-1.6 + 0.3 * i, (hn(i, 5, seed) - 0.5) * 0.8, 1.9)), B @ np.array([-0.5, (i - 2.5) * 0.15, 1.0]),
              0.5 + 0.3 * hn(i, 6, seed), seed, i, "fungus", "spore", 0.06, 0.08, i == 2)
    pores(S, [bp((-1.2 + 0.4 * k, (k % 2 - 0.5) * 1.2, 1.8)) for k in range(6)], 0.04, 0.06, seed)
    if pose == "attack":
        from blight_gore import chunks, soldier, splat, spray
        tip = horn[-2]
        R = rot(0.9, 0.0, -1.35)
        w = soldier(S, tip - R @ np.array([0.0, 0.0, 1.25]), 0.9, "limp", 0.0, -1.35, rifle=False, seed=seed)
        S.chain([horn[-3], tip + np.array([0.05, 0.0, 0.35])], [0.08, 0.01], "bone", 0.01)
        spray(S, tip, (0.4, 0.6, 0.6), 18, 1.8, seed + 60, 0.045)
        S.chain([horn[3], horn[5], horn[7]], [0.04, 0.035, 0.03], "blood", 0.02)
        soldier(S, (2.4, -1.0, 0.0), 0.6, "flat", rifle=False, seed=seed + 1)
        splat(S, (2.6, -0.9, 0.0), 1.0, 0.8, seed + 61)
        chunks(S, (2.7, -0.7, 0.0), 0.9, 10, seed + 62)
    if pose == "special":
        J = rot(0.1, 0.0, 1.1)
        c = np.array([3.6, 0.2, 1.1])
        S.add(rbox(c, (1.1, 0.75, 0.32), 0.08, J), "metal", 0.0)
        S.add(rbox(c + J @ np.array([-0.25, 0, 0.45]), (0.5, 0.62, 0.22), 0.06, J), "metal", 0.02)
        for sx in (-0.75, 0.75):
            for sy in (-0.8, 0.8):
                S.add(ellipsoid(c + J @ np.array([sx, sy, -0.3]), (0.34, 0.14, 0.34), J), "black", 0.0)
        for i in range(22):
            q = np.array([-1.0 - 2.0 * hn(i, 1, seed), (hn(i, 2, seed) - 0.5) * 3.0, 0.2 + 0.8 * hn(i, 3, seed)])
            rr = 0.15 + 0.2 * hn(i, 4, seed)
            from blight_sdf import ellipsoid as el
            S.add(el(q, (rr, rr, rr * 0.8)), "dirt", 0.0)

    def paint(V):
        paint_chitin(V, "mid", seed)

    return S, paint
