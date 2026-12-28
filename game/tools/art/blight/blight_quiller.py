"""QUILLER (War-bug, weak, ranged anti-infantry). Spec: bear-sized; a squat bug with a fan of hollow spines on its
back and fungus packed between them; plants its legs to fire volleys of barbed spines that pin soldiers and carry
spores; fires one last wild volley when it dies; Pin Down: its volleys suppress infantry in cover."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin
from blight_common import pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot


def _spine(S, base, d, ln, r=0.05, mat="ychitin"):
    d = np.asarray(d, float) / np.linalg.norm(d)
    S.add(rcone(base, base + d * ln, r, r * 0.15), mat, 0.01)
    S.add(rcone(base + d * ln * 0.85, base + d * ln * 0.75 + np.cross(d, [0, 0, 1.0]) * 0.05, r * 0.25, 0.004), "bone", 0.0)


def build(pose="idle", seed=211):
    far = 5.2 if pose in ("attack", "special") else 2.2
    S = Sculpt((-2.2, -2.2, -0.05), (far, 2.2, 2.4), 0.014)
    dead = pose == "death"
    R = rot(0, 0, np.pi * 0.95) if dead else np.eye(3)
    zc = 0.65 if not dead else 0.55
    body = np.array([0, 0, zc])
    S.add(ellipsoid(body, (0.82, 0.68, 0.46), R), "ychitin", 0.0, (0.03, 4, seed))
    head = body + R @ np.array([0.78, 0, -0.05])
    S.add(ellipsoid(head, (0.24, 0.22, 0.2), R), "ychitin", 0.08, (0.015, 9, seed + 1))
    mandibles(S, head + R @ np.array([0.18, 0, -0.08]), R @ np.array([1, 0, -0.2]), 0.25, 0.04, "ychitin")
    eyes(S, head + R @ np.array([0.15, 0, 0.07]), R @ np.array([1, 0, 0.1]), 0.04)
    fired = pose in ("attack", "special")
    for i in range(24):
        a = (i / 23 - 0.5) * 2.6
        el = 0.6 + 0.45 * hn(i, 1, seed)
        d = R @ np.array([-np.sin(el) * 0.6, np.sin(a) * np.cos(el), np.cos(a) * np.cos(el) + 0.4])
        base = body + R @ np.array([-0.15, np.sin(a) * 0.45, 0.3 * np.cos(a)])
        if fired and i % 3 == 0:
            continue
        _spine(S, base, d, 0.7 + 0.35 * hn(i, 2, seed))
        fungus_burst(S, base + d * 0.12, 2, 0.08, seed + 40 + i)
    for i in range(6):
        a = (i % 3 - 1) * 0.75
        s = -1 if i < 3 else 1
        hip = body + R @ np.array([0.35 - (i % 3) * 0.35, s * 0.55, -0.15])
        knee = hip + R @ np.array([0.0, s * 0.45, 0.25])
        foot = np.array([hip[0] + 0.1 * (1 - i % 3), hip[1] + s * 0.75, 0.04]) if not dead else hip + R @ np.array([0, s * 0.3, 0.55])
        leg(S, hip, knee, foot, 0.06, "ychitin", seed + 60 + i)
    stalk(S, body + R @ np.array([-0.55, 0.1, 0.35]), R @ np.array([-1, 0.2, 0.8]), 0.35, seed, 0, "fungus", "spore", 0.045, 0.06)
    stalk(S, body + R @ np.array([-0.55, -0.15, 0.3]), R @ np.array([-1, -0.3, 0.8]), 0.3, seed, 1, "fungus", "spore", 0.04, 0.05)
    pores(S, [body + R @ np.array([-0.3 + 0.15 * k, (k - 2) * 0.15, 0.42]) for k in range(5)], 0.03, 0.045, seed)
    if dead:
        for i in range(14):
            q = np.array([-1.6 + 3.2 * hn(i, 1, seed), -1.8 + 3.6 * hn(i, 2, seed), 0.06])
            a = 6.28 * hn(i, 3, seed)
            _spine(S, q, (np.cos(a), np.sin(a), 0.05), 0.7)
    if fired:
        from blight_gore import soldier, splat, spray
        for i in range(9):   # spines in flight
            p = np.array([1.2 + 0.4 * i, (hn(i, 4, seed) - 0.5) * 1.2, 1.0 - 0.06 * i])
            _spine(S, p, (1.0, (hn(i, 5, seed) - 0.5) * 0.3, -0.12), 0.7)
        if pose == "attack":
            w = soldier(S, (3.6, -0.2, 0.0), 0.3, "supine", rifle=False, seed=seed)
            for k, key in enumerate(("chest", "pelvis", "kn_l", "el_r")):
                _spine(S, w[key] + np.array([0, 0, 0.75]), (0.1, 0.05 * k, -1.0), 0.95)
                spray(S, w[key] + np.array([0, 0, 0.1]), (0.3, 0.3 * (k - 1.5), 0.8), 8, 0.9, seed + 80 + k, 0.03)
            splat(S, (3.95, -0.2, 0.0), 0.8, 0.5, seed + 90)
            w2 = soldier(S, (4.4, 0.9, 0.0), 2.7, "kneel_choke", rifle=False, seed=seed + 1)
            for k in range(3):
                _spine(S, w2["chest"] + np.array([0.35, 0.05 * k, 0.15 - 0.1 * k]), (-1.0, 0.0, -0.1), 0.75)
            spray(S, w2["chest"], (-0.6, 0.4, 0.4), 12, 1.2, seed + 95, 0.035)
        else:
            for k in range(6):
                S.add(rbox((4.0, -1.5 + 0.6 * k, 0.22), (0.2, 0.28, 0.2), 0.08), "dirt", 0.03)
                S.add(rbox((4.0, -1.2 + 0.6 * k, 0.6), (0.2, 0.28, 0.18), 0.08), "dirt", 0.03)
                _spine(S, np.array([3.4, -1.5 + 0.6 * k, 0.9 - 0.08 * k]), (1.0, 0.05, -0.25), 0.75)
            w = soldier(S, (4.7, 0.3, 0.0), np.pi, "head_clutch", rifle=False, seed=seed + 2)
            _spine(S, w["head"] + np.array([-0.5, 0.0, 0.1]), (1.0, 0.0, -0.15), 0.65)
            spray(S, w["head"], (0.6, 0.3, 0.5), 12, 1.1, seed + 97, 0.035)

    def paint(V):
        paint_chitin(V, "weak", seed)

    return S, paint
