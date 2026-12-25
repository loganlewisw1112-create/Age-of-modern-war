"""DANGLER (Flyer, elite, floating spotter) - redesign 2026-12-12: a huge floating squid-like monstrosity. A crusted
mantle with rippling fins, huge glowing eyes, a ring of hooked sucker-lined arms around a toothed beak, two long
feeding tentacles with hooked clubs, a siphon that sprays acid. Sees a huge area (Overwatch); tendrils catch drones."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_flyers import paint
from blight_lashers import tentacle
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot


def arm(S, base, d, ln, r0, seed, end=None, hooks=True):
    pts = tentacle(S, base, d, ln, r0, seed, 0.9, None, 11, "black", end)
    for i in range(2, 10):   # sucker rings and hooks on the underside
        p = pts[i]
        t = pts[min(i + 1, 10)] - pts[i - 1]
        t /= np.linalg.norm(t)
        side = np.cross(t, [0, 0, 1.0])
        side = side / max(np.linalg.norm(side), 1e-3)
        r = r0 * (1 - i / 12)
        S.add(ellipsoid(p - np.cross(t, side) * r * 0.9, (r * 0.45, r * 0.45, r * 0.45)), "flesh", 0.0)
        if hooks and i % 2 == 0:
            q = p - np.cross(t, side) * r
            S.add(rcone(q, q - np.cross(t, side) * r * 1.2 + t * r * 0.5, r * 0.22, 0.004), "bone", 0.0)
    return pts


def build(pose="idle", seed=541):
    dead = pose == "death"
    S = Sculpt((-5.2, -5.2, -0.05), (6.4 if pose != "idle" else 5.2, 5.2, 11.0), 0.03)
    from blight_gore import soldier, splat, spray
    if dead:
        R = rot(0.3, 1.35, 0.0)
        c = np.array([-1.0, 0.0, 1.3])
    elif pose == "drop":
        R = rot(0.0, -0.12, 0.0)
        c = np.array([-0.3, 0.0, 4.0])
    else:
        R = rot(0.0, -0.32, 0.0)
        c = np.array([-0.4, 0.0, 7.0])
    up = R @ np.array([0, 0, 1.0])
    mantle = c
    S.add(ellipsoid(mantle, (1.35, 1.35, 3.0), R), "black", 0.0, (0.1, 1.2, seed))
    S.add(rcone(mantle + up * 2.2, mantle + up * 5.0, 1.0, 0.04), "black", 0.3, (0.05, 2.0, seed + 1))
    for s in (-1, 1):   # long arrowhead fins swept along the mantle tip, ragged edges
        f = mantle + up * 2.0 + R @ np.array([0, s * 1.45, 0])
        S.add(ellipsoid(f, (0.1, 1.55, 1.15), R @ rot(0, 0.0, s * 0.12)), "black_hi", 0.2, (0.07, 4.0, seed + 2 + s))
        for k in range(4):
            q = f + up * (0.7 - 0.45 * k) + R @ np.array([0, s * (1.3 + 0.12 * (k % 2)), 0])
            S.add(rcone(q, q + R @ np.array([0, s * 0.45, -0.25]), 0.08, 0.005), "black_hi", 0.0)
    head = mantle - up * 3.4
    S.add(ellipsoid(head, (1.35, 1.35, 1.0), R), "black", 0.4, (0.06, 2.0, seed + 4))
    glow = pose != "death"
    for s in (-1, 1):   # huge eyes, molten-ringed
        e = head + R @ np.array([0.65, s * 1.05, 0.15])
        S.add(ellipsoid(e, (0.5, 0.5, 0.5)), "gun", 0.05)
        for k in range(10):
            a = 6.28 * k / 10
            S.add(ellipsoid(e + R @ np.array([np.cos(a) * 0.12, s * 0.42, np.sin(a) * 0.42]), (0.07, 0.07, 0.07)), "glow" if glow else "flesh_dk", 0.0)
    siphon = head + R @ np.array([-0.9, 0.6, -0.2])
    S.add(rcone(siphon, siphon + R @ np.array([-0.5, 0.2, -0.4]), 0.32, 0.22), "black_hi", 0.1)
    for i in range(5):
        stalk(S, mantle + up * (0.6 + 0.5 * i) + R @ np.array([-1.1, (i - 2) * 0.3, 0]), R @ np.array([-1.0, (i - 2) * 0.3, 0.3]), 1.0, seed, i,
              "black_hi", "ychitin", 0.13, 0.15)
    pores(S, [mantle + up * (1.6 - 0.8 * k) + R @ np.array([1.25, (k % 2 - 0.5) * 0.8, 0]) for k in range(6)], 0.08, 0.13, seed)
    beak = head - up * 1.05
    for e in (-1, 1):
        S.add(rcone(beak + R @ np.array([e * 0.2, 0, 0.2]), beak + R @ np.array([e * 0.05, 0, -0.45]), 0.32, 0.03), "black_hi", 0.03)
    for k in range(14):
        a = 6.28 * k / 14
        q = beak + R @ np.array([np.cos(a) * 0.55, np.sin(a) * 0.55, 0.15])
        S.add(rcone(q, q + R @ np.array([-np.cos(a) * 0.3, -np.sin(a) * 0.3, -0.12]), 0.06, 0.005), "bone", 0.0)
    for k in range(8):   # the ring of hooked arms
        a = 6.28 * k / 8 + 0.2
        b = head + R @ np.array([np.cos(a) * 0.9, np.sin(a) * 0.9, -0.6])
        if dead or pose == "drop":
            end = np.array([b[0] + np.cos(a) * 3.0, b[1] + np.sin(a) * 3.0, 0.15])
        elif pose in ("squeeze", "slap") and k in (0, 1):
            continue
        elif pose == "special":
            end = b + np.array([np.cos(a) * 3.2, np.sin(a) * 3.2, -1.2])
        else:
            end = np.array([b[0] + np.cos(a) * 1.0, b[1] + np.sin(a) * 1.0, 1.0 + 1.6 * hn(k, 5, seed)])
        arm(S, b, end - b, np.linalg.norm(end - b), 0.3, seed + 10 + k, end=end)
    feed_ends = []
    if pose == "drop":   # slammed down onto a squad and a light vehicle
        from blight_gore import chunks
        V = np.array([0.9, -0.9, 0.0])
        S.add(rbox(V + (0, 0, 0.32), (1.15, 0.78, 0.18), 0.06, rot(0.5, 0.08, 0.12)), "metal", 0.0)
        S.add(rbox(V + (-0.2, 0.0, 0.55), (0.55, 0.66, 0.08), 0.04, rot(0.5, 0.2, -0.1)), "metal", 0.0)
        for k in range(4):
            a = 1.2 + 1.3 * k
            soldier(S, (np.cos(a) * 2.2, np.sin(a) * 2.0, 0.0), a, "flat", rifle=False, no_head=k % 2 == 0, seed=seed + 100 + k)
        splat(S, (0.3, 0.0, 0.0), 3.0, 2.6, seed + 120)
        for k in range(6):
            a = 6.28 * k / 6
            spray(S, (np.cos(a) * 1.6, np.sin(a) * 1.4, 0.2), (np.cos(a), np.sin(a), 0.5), 14, 2.4, seed + 130 + k, 0.05)
        chunks(S, (0.6, 0.6, 0.0), 2.4, 20, seed + 140)
        for k in range(18):
            a = 6.28 * hn(k, 1, seed)
            d = 2.8 + 1.4 * hn(k, 2, seed)
            rr = 0.15 + 0.25 * hn(k, 3, seed)
            S.add(ellipsoid((np.cos(a) * d, np.sin(a) * d, rr + 0.8 * hn(k, 4, seed)), (rr, rr, rr * 0.8)), "dirt", 0.0)
    if pose == "squeeze":   # arms coiled around a soldier and a vehicle, crushing until they burst
        tg = np.array([2.6, 0.9, 1.6])
        w = soldier(S, tg - np.array([0, 0, 1.0]), 2.6, "limp", 0.0, 0.0, rifle=False, seed=seed + 100)
        b = head + R @ np.array([0.9, 0.5, -0.8])
        pts = [b + (tg + np.array([0, 0, 0.9]) - b) * t for t in np.linspace(0, 1, 6)]
        for k in range(26):
            t = k / 25
            a = t * 6.28 * 3.2
            pts.append(tg + np.array([np.cos(a) * 0.3, np.sin(a) * 0.3, 0.75 - 1.4 * t]))
        S.chain(pts, list(np.linspace(0.3, 0.11, len(pts))), "black", 0.03)
        for k in range(4):
            spray(S, tg + np.array([0, 0, 0.4 - 0.4 * k]), (np.cos(k * 1.6), np.sin(k * 1.6), 0.4), 12, 1.6, seed + 110 + k, 0.045)
        splat(S, tg * np.array([1, 1, 0]), 1.0, 0.8, seed + 115)
        V = np.array([2.2, -2.0, 0.0])
        S.add(rbox(V + (0, 0, 0.5), (1.1, 0.7, 0.24), 0.06, rot(0.3, 0.0, 0.15)), "metal", 0.0)
        S.add(rbox(V + (-0.2, 0.0, 0.85), (0.45, 0.5, 0.14), 0.04, rot(0.3, 0.1, 0.3)), "metal", 0.0)
        b2 = head + R @ np.array([0.7, -0.6, -0.8])
        pts = [b2 + (V + np.array([0, 0, 1.4]) - b2) * t for t in np.linspace(0, 1, 6)]
        for k in range(22):
            t = k / 21
            a = t * 6.28 * 2.2
            pts.append(V + np.array([np.cos(a) * 1.0, np.sin(a) * 0.75, 1.2 - 0.9 * t]))
        S.chain(pts, list(np.linspace(0.3, 0.12, len(pts))), "black", 0.03)
        soldier(S, V + np.array([1.2, 0.5, 0.0]), 0.6, "supine", rifle=False, seed=seed + 101)
    if pose == "slap":   # an arm sweeping through a squad, bodies flung through the air
        b = head + R @ np.array([0.9, 0.4, -0.8])
        sweep = bez(b, b + np.array([1.0, 1.8, -1.6]), np.array([3.4, 1.0, 0.8]), np.array([3.8, -1.6, 0.6]), 10)
        S.chain(list(sweep), list(np.linspace(0.32, 0.12, 11)), "black", 0.04)
        for k, (p, rl) in enumerate((((4.2, -2.4, 2.2), 1.2), ((3.6, -2.9, 3.2), -0.9), ((4.8, -1.6, 1.4), 2.0))):
            w = soldier(S, p, 0.8 * k, "fall_back", 0.4 * k, rl, drop=(("arm_l",) if k == 1 else ()), seed=seed + 100 + k)
            spray(S, w["chest"], (0.3, -0.8, 0.3), 12, 1.6, seed + 110 + k, 0.04)
        soldier(S, (3.4, -1.0, 0.0), 0.3, "flat", rifle=False, seed=seed + 104)
        splat(S, (3.5, -1.0, 0.0), 1.3, 1.0, seed + 115)
    if pose == "attack":
        targets = [np.array([2.2, 0.3, 3.0]), np.array([3.2, -1.0, 0.25])]
        for j, tg in enumerate(targets):
            b = head + R @ np.array([0.8, (j * 2 - 1) * 0.4, -0.8])
            arm(S, b, tg - b, np.linalg.norm(tg - b), 0.22, seed + 30 + j, end=tg)
            S.add(ellipsoid(tg, (0.38, 0.28, 0.28)), "black", 0.08)
        Rv = R @ rot(0, np.pi, 0)
        w = soldier(S, beak + R @ np.array([0.0, 0.0, -0.05]) - Rv @ np.array([0, 0, 1.2]), 0.0, "fall_back", np.pi - 0.32, 0.0, rifle=False, seed=seed + 100)
        spray(S, beak + R @ np.array([0.3, 0, -0.2]), (0.4, 0.4, -0.6), 18, 1.4, seed + 110, 0.045)
        S.chain([beak - up * 0.3, beak * np.array([1, 1, 0]) + (0, 0, 0.02)], [0.04, 0.06], "blood", 0.0)
        splat(S, beak * np.array([1, 1, 0]), 1.0, 0.8, seed + 112)
        w2 = soldier(S, np.array([3.6, -0.9, 0.0]), 3.0, "prone_reach", rifle=False, seed=seed + 101)
        for k in range(18):   # acid from the siphon
            q = siphon + (np.array([2.4, -1.4, 0.2]) - siphon) * (k / 18) + np.array([0, 0, -0.3 * np.sin(k / 18 * 3.14)])
            S.add(ellipsoid(q, (0.07, 0.07, 0.1)), "slurry", 0.0)
        S.add(ellipsoid((2.4, -1.4, 0.0), (1.2, 0.9, 0.03)), "slurry", 0.0, (0.03, 3, seed + 4))
        soldier(S, (2.3, -1.6, 0.0), 2.2, "head_clutch", rifle=False, seed=seed + 102, skull=True, ribs=True)
        splat(S, (2.4, 0.5, 0.0), 1.0, 0.8, seed + 111)
    elif pose == "special":
        D = np.array([3.8, 1.4, 4.2])
        S.add(rbox(D, (0.45, 0.45, 0.1), 0.03, rot(0.5, 0.6, 0.3)), "metal", 0.0)
        b = head + R @ np.array([0.8, 0.4, -0.8])
        arm(S, b, D - b, np.linalg.norm(D - b), 0.22, seed + 30, end=D)
    elif dead:
        for k in range(3):
            soldier(S, (1.0 + 0.9 * k, -1.2 + 1.1 * k, 0.0), k, "flat", rifle=False, seed=seed + 100 + k)
        S.add(ellipsoid((1.0, 0.0, 0.0), (3.0, 2.4, 0.03)), "slurry_dk", 0.0, (0.03, 2, seed + 5))
    return S, paint(seed, "elite")
