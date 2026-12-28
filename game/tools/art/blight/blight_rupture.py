"""RUPTURE (War-bug, weak, suicide bug). A skittering bug swollen with pressurised acid and bone shrapnel, its shell
stretched to splitting; sprints into a squad and bursts, shredding everyone around it; Chain Burst."""
import numpy as np

from blight_bug import cracks, eye_cluster, eyes, fungus_burst, leg, paint_chitin
from blight_common import pool, pores, stalk
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot


def bug(S, c, seed, swell=1.0):
    c = np.asarray(c, float)
    S.add(ellipsoid(c + (0, 0, 0.6), (0.62 * swell, 0.55 * swell, 0.5 * swell)), "ychitin", 0.0, (0.02, 6, seed))
    for k in range(9):   # cracks glowing with acid, bone shards poking through
        a = 6.28 * hn(k, 1, seed)
        b = 0.3 + 1.2 * hn(k, 2, seed)
        q = c + (0, 0, 0.6) + np.array([np.cos(a) * np.sin(b) * 0.6, np.sin(a) * np.sin(b) * 0.55, np.cos(b) * 0.5]) * swell
        n = q - (c + (0, 0, 0.6))
        n /= np.linalg.norm(n)
        S.add(rcone(q - n * 0.05, q + n * (0.12 + 0.1 * hn(k, 3, seed)), 0.035, 0.004), "bone", 0.0)
    cracks(S, c + (0, 0, 0.6), (0.62 * swell, 0.55 * swell, 0.5 * swell), 10, seed + 3)
    S.add(ellipsoid(c + (0.62 * swell, 0, 0.5), (0.18, 0.18, 0.15)), "ychitin", 0.05)
    eye_cluster(S, c + (0.76 * swell, 0, 0.58), (1, 0, 0), 0.035, 8, seed)
    for i, hx in enumerate((0.3, 0.0, -0.3)):
        for s in (-1, 1):
            leg(S, c + (hx, s * 0.42, 0.45), c + (hx + 0.1, s * 0.8, 0.8), c + (hx + 0.2 * (1 - i), s * 1.05, 0.04), 0.05, "ychitin", seed + 10 + i * 2 + s)
    pores(S, [c + (-0.2 + 0.2 * k, 0, 1.08) for k in range(3)], 0.025, 0.04, seed)


def blast(S, c, seed, r=1.6):
    c = np.asarray(c, float)
    for k in range(40):
        a, b = 6.28 * hn(k, 1, seed), 1.4 * hn(k, 2, seed)
        d = np.array([np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), np.cos(b) * 0.7 + 0.2])
        q = c + d * r * (0.3 + 0.7 * hn(k, 3, seed))
        if k % 3 == 0:
            S.add(rbox(q, (0.12, 0.08, 0.02), 0.01, rot(a, b, 0)), "ychitin", 0.0)
        elif k % 3 == 1:
            S.add(rcone(q, q + d * 0.2, 0.03, 0.004), "bone", 0.0)
        else:
            S.add(ellipsoid(q, (0.08, 0.08, 0.08)), "slurry", 0.0)


def build(pose="idle", seed=321):
    S = Sculpt((-2.6, -2.6, -0.05), (2.6, 2.6, 2.6), 0.014)
    if pose == "idle":
        bug(S, (0, 0, 0), seed)
    elif pose == "death":
        for k in range(10):
            a = 6.28 * k / 10
            S.add(rbox((np.cos(a) * 0.5, np.sin(a) * 0.5, 0.06), (0.22, 0.15, 0.03), 0.02, rot(a, 0.2, 0)), "ychitin", 0.0)
        pool(S, (0, 0, 0), 1.2, 1.1, "slurry", seed + 5, rim="slurry_dk")
    else:
        from blight_gore import limb, soldier, splat, spray
        c = np.array([0.3, 0.0, 0.0])
        pool(S, c, 1.5, 1.3, "slurry", seed + 5, rim="slurry_dk")
        blast(S, c + (0, 0, 0.6), seed + 6)
        soldier(S, (1.4, -0.9, 0.35), -0.6, "fall_back", -1.0, 0.3, drop=("arm_r", "leg_l"), seed=seed)
        soldier(S, (1.0, 1.1, 0.0), 0.9, "flat", rifle=False, no_head=True, seed=seed + 1)
        limb(S, (-1.2, 1.4, 0.07), (-1.7, 1.7, 0.06), 0.075, leg=True)
        spray(S, (1.2, -0.8, 1.0), (0.6, -0.5, 0.5), 16, 1.6, seed + 8, 0.04)
        splat(S, (1.2, 0.2, 0.0), 1.3, 1.0, seed + 9)
        if pose == "special":
            bug(S, (-1.6, -1.4, 0.0), seed + 2, 1.12)

    def paint(V):
        paint_chitin(V, "weak", seed)

    return S, paint
