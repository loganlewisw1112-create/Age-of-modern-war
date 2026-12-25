"""LOBBER (War-bug, mid tier, artillery). Spec: car-sized; a swollen abdomen raised like a mortar tube, braced on
four thick legs, sacs ripening visibly under stretched chitin; lobs acid-and-spore sacs in high arcs at long range,
the splash burns and infects; weak up close; its abdomen bursts and sprays acid when it dies; Barrage."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import pool, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rcone, rot


def build(pose="idle", seed=231):
    far = 6.8 if pose == "attack" else 3.4
    S = Sculpt((-3.2, -2.4, -0.05), (far, 2.4, 6.6 if pose == "special" else 4.2), 0.02)
    dead = pose == "death"
    segments(S, [np.array([0.7, 0, 1.0]), np.array([0.0, 0, 1.15])], [(0.62, 0.55, 0.45), (0.6, 0.62, 0.55)], "ychitin", seed, k=0.08)
    head = np.array([1.35, 0, 0.9])
    S.add(ellipsoid(head, (0.3, 0.3, 0.26)), "ychitin", 0.08, (0.02, 8, seed + 1))
    eyes(S, head + np.array([0.22, 0, 0.08]), (1, 0, 0), 0.045)
    mandibles(S, head + np.array([0.22, 0, -0.1]), (1, 0, -0.3), 0.28, 0.05, "ychitin")
    R = rot(0, 0.85 if not dead else 0.2, 0)
    ab = np.array([-0.75, 0, 2.0]) if not dead else np.array([-1.0, 0, 0.9])
    S.add(ellipsoid(ab, (1.45, 0.82, 0.82), R), "ychitin", 0.25, (0.04, 3.5, seed + 2))
    mouth = ab + R @ np.array([1.35, 0, 0])
    if not dead:
        S.add(ellipsoid(mouth, (0.25, 0.42, 0.42), R), "flesh_dk", 0.06, None, "c")
        for k in range(12):
            a = 2 * np.pi * k / 12
            S.add(ellipsoid(mouth + R @ np.array([-0.02, np.cos(a) * 0.45, np.sin(a) * 0.45]), (0.07, 0.07, 0.07)), "flesh", 0.03)
        S.add(ellipsoid(mouth - R @ np.array([0.3, 0, 0]), (0.18, 0.2, 0.2)), "glow", 0.04)
        for k in range(7):   # sacs ripening under the stretched chitin
            th = 0.6 + 1.6 * hn(k, 1, seed)
            ph = 6.28 * hn(k, 2, seed)
            q = ab + R @ (np.array([-1.45 * np.cos(th), 0.82 * np.sin(th) * np.cos(ph), 0.82 * np.sin(th) * np.sin(ph)]) * 0.92)
            rr = 0.2 + 0.1 * hn(k, 3, seed)
            S.add(ellipsoid(q, (rr, rr, rr)), "membrane", 0.1, (0.02, 8, seed + 10 + k))
    else:
        S.add(ellipsoid(ab + np.array([0.3, -0.5, 0.25]), (0.7, 0.4, 0.35)), "slurry", 0.08, None, "c")
        pool(S, (-0.4, -1.4, 0.0), 1.8, 1.4, "slurry", seed + 20, rim="slurry_dk")
    for i, (hx, fx) in enumerate(((0.6, 1.3), (-0.5, -1.4))):
        for s in (-1, 1):
            leg(S, (hx, s * 0.5, 0.95), (hx + 0.1 * (1 - 2 * i), s * 1.3, 1.35), (fx, s * 1.75, 0.04), 0.16, "ychitin", seed + 30 + i * 2 + s)
    for i in range(5):
        th = 0.9 + 0.3 * i
        q = ab + R @ (np.array([-1.45 * np.cos(th), 0.0, 0.82 * np.sin(th)]) * 0.95)
        stalk(S, q, (-0.3, (i - 2) * 0.3, 1.0), 0.45 + 0.2 * hn(i, 4, seed), seed, i, "fungus", "spore", 0.055, 0.07, i == 1)
    pores(S, [np.array([0.0 + 0.2 * k, (k - 2) * 0.25, 1.62]) for k in range(5)], 0.035, 0.05, seed)
    if pose in ("attack", "special"):
        shots = [(0.0, 1.0)] if pose == "attack" else [(0.0, 1.0), (0.35, 0.75), (0.6, 0.5)]
        for j, (off, frac) in enumerate(shots):
            arc = bez(mouth, mouth + np.array([1.2, off, 1.4]), np.array([4.5, off * 2, 4.5]), np.array([6.0, off * 3, 0.1]), 12)
            n = int(12 * frac)
            S.add(ellipsoid(arc[n], (0.3, 0.3, 0.3)), "membrane", 0.0, (0.03, 8, seed + 40 + j))
            for k in range(max(n - 4, 0), n):
                S.add(ellipsoid(arc[k] + np.array([0, 0, -0.05]), (0.06, 0.06, 0.06)), "slurry", 0.0)
    if pose == "attack":
        from blight_gore import soldier, spray
        pool(S, (6.0, 0.0, 0.0), 1.4, 1.1, "slurry", seed + 50, rim="slurry_dk")
        for k in range(16):
            a = 6.28 * hn(k, 1, seed + 5)
            d = 0.3 + 1.2 * hn(k, 2, seed + 5)
            S.add(ellipsoid((6.0 + np.cos(a) * d, np.sin(a) * d, 0.2 + 0.9 * hn(k, 3, seed + 5)), (0.08,) * 3), "slurry", 0.0)
        soldier(S, (5.6, 0.3, 0.0), 2.2, "kneel_choke", rifle=False, seed=seed, skull=True, ribs=True)
        soldier(S, (6.4, -0.6, 0.0), 0.6, "supine", rifle=False, legs=False, seed=seed + 1, skull=True)
        spray(S, (5.75, 0.3, 1.0), (0.3, 0.6, 0.5), 10, 1.0, seed + 60, 0.035)

    def paint(V):
        paint_chitin(V, "mid", seed)
        veins(V, ["membrane"], 3.0, 0.86, "slurry_dk", seed + 9)

    from blight_sdf import veins
    return S, paint
