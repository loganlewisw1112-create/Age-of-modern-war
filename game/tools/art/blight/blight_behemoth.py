import numpy as np
from blight_titans import building, paint, rain, squad, tank
from blight_bug import eye_cluster, fungus_burst, leg, segments
from blight_common import burst, pores, stalk
from blight_lashers import core, tentacle
from blight_gore import spray
from blight_sdf import Sculpt, bez, ellipsoid, hn, rbox, rcone, rot

GORE = None


def build(pose="idle", seed=611):
    global GORE
    from blight_sdf import GoreSet
    GORE = GoreSet()
    G = GORE
    big = pose in ("attack", "special", "barrage", "trample")
    S = Sculpt((-9.0, -6.5, -0.05), (14.0 if big else 9.5, 6.5, 13.0 if pose == "barrage" else 9.5), 0.07)
    dead = pose == "death"
    z = -1.5 if dead else 0.0
    C = [np.array([3.2, 0, 3.6 + z]), np.array([0.0, 0, 4.4 + z]), np.array([-3.6, 0, 4.0 + z])]
    segments(S, C, [(2.4, 3.4, 2.4), (2.8, 3.8, 3.0), (2.8, 3.4, 2.6)], "black", seed, k=0.4)
    head = np.array([6.0, 0, 3.0 + z])
    S.add(ellipsoid(head, (1.8, 2.4, 1.7)), "black", 0.5, (0.15, 1.5, seed + 1))
    eye_cluster(S, head + (1.5, 0, 0.6), (1, 0, 0.2), 0.22, 10, seed)
    for s in (-1, 1):   # tusks
        b = head + np.array([1.2, s * 1.2, -0.6])
        tip = b + np.array([2.8, s * 0.6, 1.0]) if pose != "attack" else b + np.array([2.6, s * 0.4, 2.2])
        S.chain(list(bez(b, b + np.array([1.2, s * 0.5, -0.6]), tip - np.array([0.6, 0, 0.6]), tip, 5)), [0.6, 0.5, 0.4, 0.28, 0.15, 0.03], "bone", 0.1)
    for k in range(8):   # fungus forests in the shell cracks
        q = np.array([-4.0 + 1.2 * k, (hn(k, 1, seed) - 0.5) * 4.0, 7.0 + z - abs(-4.0 + 1.2 * k) * 0.15])
        fungus_burst(S, q, 6, 0.45, seed + 30 + k)
        stalk(S, q, (0.0, 0.2, 1.0), 1.4 + hn(k, 2, seed), seed, k, "fungus", "spore", 0.18, 0.2)
    mouths = []
    for k in range(4):   # living mortar-mouths on its back
        m = np.array([-2.6 + 1.6 * k, (k % 2 - 0.5) * 2.4, 7.0 + z])
        S.add(rcone(m - (0, 0, 0.6), m + (0, 0, 0.9), 0.75, 0.6), "black_hi", 0.15)
        S.add(rcone(m, m + (0, 0, 1.2), 0.38, 0.44), "flesh_dk", 0.06, None, "c")
        S.add(ellipsoid(m + (0, 0, 0.3), (0.3, 0.3, 0.3)), "glow", 0.04)
        mouths.append(m + (0, 0, 0.9))
    for i, hx in enumerate((3.8, 0.4, -3.2)):
        for s in (-1, 1):
            hip = np.array([hx, s * 3.0, 3.0 + z])
            kn = np.array([hx + 0.4, s * 5.2, 5.0 + z])
            ft = np.array([hx + 0.8, s * 6.0, 0.1]) if not dead else np.array([hx + 0.6, s * 6.2, 0.4])
            leg(S, hip, kn, ft, 0.7, "black", seed + 50 + i * 2 + s, claw="black_hi")
    pores(S, [np.array([-3.0 + 1.5 * k, (k % 2 - 0.5) * 3.0, 6.6 + z]) for k in range(5)], 0.15, 0.25, seed)
    if pose == "attack":   # tusks lift and gore a tank; the squad around it trampled
        tank(S, head + np.array([3.6, 0.6, 1.0]), 0.3, crush=0.4, tilt=(-0.7, 0.3))
        squad(G, (10.6, -1.4, 0.0), 5, seed + 100)
    if pose == "barrage":
        for j, m in enumerate(mouths[:3]):
            arc = bez(m, m + np.array([2.0, 0.0, 3.0]), np.array([10.0, -1.0 + j, 9.0]), np.array([13.0, -1.0 + j, 6.0]), 10)
            S.add(ellipsoid(arc[6 + j], (0.6, 0.6, 0.6)), "membrane", 0.05)
            for k in range(6 + j):
                S.add(ellipsoid(arc[k], (0.12, 0.12, 0.12)), "slurry", 0.0)
    if pose == "barrage":   # acid sacs land on a squad
        squad(G, (13.0, 0.0, 0.0), 4, seed + 160, ("kneel_choke", "head_clutch", "prone_reach", "flat"), 2.0, skull=True)
        for k in range(3):
            S.add(ellipsoid((12.4 + 1.2 * k, -1.0 + 1.0 * k, 0.0), (1.4, 1.1, 0.04)), "slurry", 0.0, (0.03, 3, seed + 170 + k))
    if pose == "special":   # Quake: the ground cracks, a bunker entrance caves in, men thrown down
        for k in range(14):
            a = 6.28 * k / 14
            S.add(rbox(np.array([6.0 + np.cos(a) * 3.5, np.sin(a) * 3.5, 0.02]), (2.4, 0.15, 0.03), 0.01, rot(a)), "black", 0.0)
        S.add(rbox((10.5, 1.5, 0.8), (1.5, 2.0, 0.8), 0.05, rot(0.2, 0.25, 0.1)), "concrete", 0.0)
        for k in range(14):
            q = np.array([9.5 + 2.4 * hn(k, 1, seed), -0.5 + 4.0 * hn(k, 2, seed), 0.4 + 1.6 * hn(k, 3, seed)])
            sz = 0.25 + 0.3 * hn(k, 4, seed)
            S.add(rbox(q, (sz, sz * 0.8, sz * 0.6), 0.03, rot(hn(k, 5, seed) * 6, hn(k, 6, seed) * 2, 0)), "concrete", 0.0)
        squad(G, (11.0, -2.6, 0.0), 4, seed + 100, ("prone_reach", "supine", "head_clutch"))
    if pose == "trample":
        squad(G, (7.6, 4.2, 0.0), 6, seed + 100, ("flat",), 1.4)
        tank(S, (7.2, -4.6, 0.0), 1.2, crush=1.0)
    return S, paint(seed, "bug")
