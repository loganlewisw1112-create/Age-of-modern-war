import numpy as np
from blight_titans import building, paint, rain, squad, tank
from blight_bug import eye_cluster, fungus_burst, leg, segments
from blight_common import burst, pores, stalk
from blight_lashers import core, tentacle
from blight_gore import spray
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

GORE = None


def build(pose="idle", seed=621):
    global GORE
    from blight_sdf import GoreSet
    GORE = GoreSet()
    G = GORE
    big = pose in ("attack", "special", "lift", "tear")
    S = Sculpt((-9.0, -9.0, -0.05), (14.0 if big else 9.0, 9.0, 15.0), 0.07)
    dead = pose == "death"
    c = np.array([0, 0, 6.0]) if not dead else np.array([0, 0, 2.0])
    core(S, c, (2.4, 2.2, 2.2), seed, pits=16, glow=not dead)
    n = 46
    for k in range(n):   # a towering whirlwind of tentacles
        a = 6.28 * k / n
        if dead:
            end = c + np.array([np.cos(a) * 7.0, np.sin(a) * 7.0, -1.9])
            tentacle(S, c, end - c, 7.0, 0.4, seed + k, 0.8, None, 9, end=end)
            continue
        if k < 10:
            end = np.array([np.cos(a) * 6.0, np.sin(a) * 6.0, 0.1])
            tentacle(S, c, end - c, np.linalg.norm(end - c), 0.5, seed + k, 0.5, None, 9, end=end)
        else:
            el = -0.2 + 1.2 * hn(k, 1, seed)
            sw = a + 1.0 * hn(k, 2, seed)
            d = np.array([np.cos(sw) * np.cos(el), np.sin(sw) * np.cos(el), np.sin(el)])
            tentacle(S, c, d, 5.0 + 4.0 * hn(k, 3, seed), 0.35, seed + k, 1.4, "hook" if k % 3 == 0 else None, 11)
    if pose == "attack":   # tentacles sweep up a whole squad
        from blight_gore import soldier, spray
        for j in range(5):
            p = np.array([6.0 + 0.8 * j, -2.0 + 1.0 * j, 2.0 + 1.4 * (j % 3)])
            w = soldier(G, p, 0.9 * j, "fall_back", 0.6 * j, 0.5, drop=(("arm_r",) if j % 2 else ()), seed=seed + 100 + j)
            tentacle(S, c + (1.5, 0, -1.0), w["chest"] - c, np.linalg.norm(w["chest"] - c), 0.3, seed + 200 + j, 0.3, None, 9, end=w["chest"])
            spray(G, w["chest"], (0.4, 0.4 - 0.2 * j, -0.3), 12, 1.6, seed + 210 + j, 0.05)
        squad(G, (8.0, 0.5, 0.0), 3, seed + 150, ("flat",))
    if pose == "lift":
        T = np.array([8.6, -5.4, 7.6])
        tank(G, T - (0, 0, 0.6), 0.8, crush=0.3, tilt=(0.5, 0.6))
        pts = []
        for k in range(18):
            t = k / 17
            pts.append(T + np.array([np.cos(t * 12) * 1.8, np.sin(t * 12) * 1.3, -0.4 + 0.8 * t]))
        tentacle(S, c + (1.0, 0.5, 1.0), T - c, np.linalg.norm(T - c), 0.6, seed + 300, 0.2, None, 9, end=pts[0])
        G.chain(pts, [0.42] * 18, "black", 0.1)
        squad(G, (9.0, -2.0, 0.0), 4, seed + 150)
    if pose == "tear":
        building(S, (8.5, 0.0, 0.0), torn=True, seed=seed + 5)
        for j in range(4):
            end = np.array([10.5, -1.0 + 0.7 * j, 2.5 + 1.2 * j])
            tentacle(S, c, end - c, np.linalg.norm(end - c), 0.4, seed + 400 + j, 0.3, "hook", 9, end=end)
        squad(G, (12.0, 2.5, 0.0), 3, seed + 150)
    if pose == "special":   # Frenzy: a line of wreckage and bodies
        for k in range(20):
            q = np.array([4.0 + 9.0 * hn(k, 1, seed), -2.0 + 4.0 * hn(k, 2, seed), 0.3 + 2.5 * hn(k, 3, seed)])
            sz = 0.2 + 0.4 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz, sz * 0.6), 0.03, rot(hn(k, 5, seed) * 6, hn(k, 6, seed) * 2, 0)), "concrete" if k % 2 else "metal", 0.0)
        squad(G, (9.0, 0.0, 0.0), 6, seed + 150, ("flat", "supine", "fall_back"), 3.0)
    return S, paint(seed, "bug")
