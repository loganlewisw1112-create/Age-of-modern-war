"""SUNDERER (War-bug, elite, anti-vehicle). A stag beetle with huge serrated saw mandibles, black chitin and molten
veins; slow and heavy; clamps a vehicle and saws it in half, crew included; Shear: cuts through a wall or gate."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, paint_chitin, segments
from blight_common import pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot


def build(pose="idle", seed=371):
    S = Sculpt((-3.0, -2.6, -0.05), (5.4 if pose in ("attack", "special") else 3.8, 2.6, 3.0), 0.022)
    dead = pose == "death"
    t = np.array([0, 0, -0.4 if dead else 0.0])
    segments(S, [np.array([0.4, 0, 1.15]) + t, np.array([-0.9, 0, 1.1]) + t], [(0.75, 0.95, 0.6), (1.1, 1.05, 0.72)], "black", seed, k=0.08)
    head = np.array([1.35, 0, 1.05]) + t
    S.add(ellipsoid(head, (0.55, 0.75, 0.45)), "black", 0.12, (0.04, 5, seed + 1))
    eyes(S, head + np.array([0.3, 0, 0.25]), (1, 0, 0), 0.06, 2, "gun")
    gap = 0.75 if pose == "idle" else (0.45 if pose == "attack" else (0.3 if pose == "special" else 0.05))
    for s in (-1, 1):   # serrated saw mandibles
        b = head + np.array([0.4, s * 0.45, 0.05])
        m = b + np.array([0.9, s * (0.55 + gap * 0.3), 0.25])
        tp = b + np.array([1.9, s * gap * 0.4, 0.15])
        pts = bez(b, m, m + np.array([0.4, -s * 0.2, 0.0]), tp, 6)
        S.chain(list(pts), [0.2, 0.18, 0.16, 0.13, 0.1, 0.07, 0.02], "black_hi", 0.03, (0.01, 9, seed + 3 + s))
        for k in range(1, 6):
            d = pts[k + 1] - pts[k - 1]
            d /= np.linalg.norm(d)
            inw = np.cross([0, 0, 1.0], d) * -s
            S.add(rcone(pts[k], pts[k] + inw * 0.18 + d * 0.05, 0.05, 0.005), "bone", 0.0)
    for i, (hx, fx) in enumerate(((0.6, 1.1), (-0.3, -0.3), (-1.2, -1.6))):
        for s in (-1, 1):
            foot = np.array([fx, s * 1.75, 0.04]) if not dead else np.array([fx, s * 2.0, 0.05])
            leg(S, np.array([hx, s * 0.75, 0.85]) + t, np.array([hx + 0.1, s * 1.35, 1.35]) + t, foot, 0.14, "black", seed + 10 + i * 2 + s, claw="black_hi")
    for i in range(4):
        stalk(S, np.array([-1.3 + 0.45 * i, 0.2 * (i - 1.5), 1.75]) + t, (-0.4, 0.3 * (i - 1.5), 1.0), 0.5, seed, i, "black_hi", "ychitin", 0.07, 0.09)
    pores(S, [np.array([-1.2 + 0.5 * k, 0, 1.78]) + t for k in range(4)], 0.04, 0.07, seed)
    if pose == "attack":   # a light vehicle sawn in half, crew with it
        from blight_gore import lower_body, soldier, spray, splat
        V = np.array([3.6, 0.0, 0.0])
        for e in (-1, 1):
            J = rot(0.0, 0.0, e * 0.25)
            c = V + np.array([0, e * 0.85, 0.6 + 0.12])
            S.add(rbox(c, (1.15, 0.36, 0.32), 0.06, J), "metal", 0.0)
            S.add(rbox(c + np.array([-0.25, -e * 0.02, 0.45]), (0.5, 0.3, 0.22), 0.05, J), "metal", 0.0)
            for sx in (-0.75, 0.75):
                S.add(ellipsoid(V + np.array([sx, e * 1.05, 0.34]), (0.34, 0.14, 0.34)), "black", 0.0)
        for k in range(14):
            q = V + np.array([(hn(k, 1, seed) - 0.5) * 2.2, (hn(k, 2, seed) - 0.5) * 0.4, 0.8 + 0.8 * hn(k, 3, seed)])
            S.add(ellipsoid(q, (0.04, 0.04, 0.04)), "molten_hot", 0.0)
        w = soldier(S, V + np.array([-0.2, 0.7, 0.75]), 1.2, "limp", 0.6, -0.3, legs=False, seed=seed)
        cut = lower_body(S, V + np.array([0.0, -0.55, 0.32]), 0.0, seed + 1)
        spray(S, cut, (0.3, -0.5, 0.8), 14, 1.4, seed + 30, 0.04)
        spray(S, w["pelvis"], (0.3, 0.6, 0.5), 14, 1.4, seed + 31, 0.04)
        splat(S, V, 1.2, 1.0, seed + 32)
    if pose == "special":
        for y in (-1.8, 1.8):
            S.add(rbox((4.0, y, 1.3), (0.3, 1.1, 1.3), 0.03), "concrete", 0.0)
        S.add(rbox((4.0, 0.0, 1.3), (0.06, 0.02, 1.3), 0.0), "black", 0.0, None, "c")
        for k in range(10):
            q = np.array([3.8 + 0.6 * hn(k, 1, seed), (hn(k, 2, seed) - 0.5) * 1.5, 0.2 + 1.8 * hn(k, 3, seed)])
            S.add(ellipsoid(q, (0.05,) * 3), "molten_hot", 0.0)

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
