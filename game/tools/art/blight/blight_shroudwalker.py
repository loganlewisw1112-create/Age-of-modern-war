"""SHROUDWALKER (fungal Titan, elite) - replaces the Blightmother, 12 Dec 2026. Inspired by The Mist, original in its
details: the tallest thing on the field, a vast ribbed body hidden in a permanent spore fog on six impossibly long
stilt-legs; hundreds of sticky tendrils sweep the ground; parasite swarms cling to its legs and drop off. Tendrils
snatch soldiers up into the fog; a stilt-leg spears tanks; parasites rain on squads. Special: Shroud."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_lashers import tentacle
from blight_titans import paint, squad, tank
from blight_gore import soldier, splat, spray
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone, rot


FOGS = []


def fog(S, c, r, n, seed, flat=False):
    """Fog puffs are not sculpted: they are exported as soft transparent ellipsoids for the fog shader."""
    c = np.asarray(c, float)
    for k in range(n):
        a = 6.28 * hn(k, 1, seed)
        d = r * np.sqrt(hn(k, 2, seed))
        z = (hn(k, 3, seed) - 0.5) * (r * 0.3 if flat else r * 0.7)
        rr = 1.6 + 2.2 * hn(k, 4, seed)
        q = c + np.array([np.cos(a) * d, np.sin(a) * d, z])
        g = 1.0 if flat else 1.55
        FOGS.append([float(q[0]), float(q[1]), float(max(q[2], rr * 0.25)), rr * 1.3 * g, rr * 1.3 * g, rr * (0.55 if flat else 0.85) * g,
                     0.5 if flat else 0.95])


def build(pose="idle", seed=631):
    global GORE
    FOGS.clear()
    from blight_sdf import GoreSet
    GORE = GoreSet()
    G = GORE
    big = pose != "idle"
    if pose in ("devour", "skewer", "rip", "pdrop"):
        big = True
    S = Sculpt((-18.0, -18.0, -0.05), (20.0 if big else 18.0, 18.0, 38.0 if pose != "death" else 12.0), 0.15)
    if pose == "death":
        S.add(ellipsoid((0, 0, 3.0), (7.0, 6.0, 3.2)), "black", 0.0, (0.5, 0.35, seed))
        for i in range(6):
            a = 6.28 * i / 6 + 0.3
            S.chain([np.array([np.cos(a) * 5, np.sin(a) * 4.5, 3.0]), np.array([np.cos(a) * 10, np.sin(a) * 9, 6.0]),
                     np.array([np.cos(a + 0.4) * 15, np.sin(a + 0.4) * 14, 0.5])], [0.9, 0.7, 0.5], "black_hi", 0.3)
        fog(S, (0, 0, 2.0), 12.0, 40, seed + 5, flat=True)
        squad(S, (9.0, 0.0, 0.0), 4, seed + 100, ("flat",), 3.0)
        return S, paint(seed, "fungal")
    c = np.array([0.0, 0.0, 28.0])
    S.add(ellipsoid(c, (6.2, 5.2, 3.4)), "black", 0.0, (0.45, 0.35, seed))
    for k in range(10):   # ribbed swellings
        x = -5.0 + k * 1.1
        S.add(ellipsoid(c + np.array([x, 0, 2.4 - abs(x) * 0.25]), (0.5, 4.2, 0.6)), "black_hi", 0.6, (0.15, 1.0, seed + 10 + k))
    for k in range(14):
        a = 6.28 * hn(k, 5, seed)
        q = c + np.array([np.cos(a) * 4.0, np.sin(a) * 3.4, -2.6])
        S.add(ellipsoid(q, (0.7, 0.7, 0.5)), "flesh_dk", 0.2, None, "c")
    feet = []
    for i in range(6):   # impossibly long stilt-legs
        a = 6.28 * i / 6 + 0.3
        hip = c + np.array([np.cos(a) * 4.0, np.sin(a) * 3.5, -0.5])
        kn = np.array([np.cos(a) * 10.5, np.sin(a) * 9.5, 34.0])
        ft = np.array([np.cos(a) * 15.5, np.sin(a) * 14.5, 0.2])
        if pose == "attack" and i == 0:
            ft = np.array([15.6, 2.6, 0.6])
        S.chain([hip, kn], [1.0, 0.75], "black", 0.3, (0.12, 1.2, seed + 30 + i))
        S.add(ellipsoid(kn, (0.95, 0.95, 0.95)), "black_hi", 0.3)
        if pose == "skewer" and i == 0:   # the lower leg becomes a thin bone spike
            top = ft + np.array([-0.9, -0.3, 6.0])
            S.chain([kn, top], [0.7, 0.45], "black", 0.25, (0.1, 1.4, seed + 40 + i))
            S.add(rcone(top, ft, 0.3, 0.03), "bone", 0.15)
        else:
            S.chain([kn, kn + (ft - kn) * 0.5, ft], [0.7, 0.55, 0.3], "black", 0.25, (0.1, 1.4, seed + 40 + i))
        for k in range(5 if not (pose == "skewer" and i == 0) else 2):   # parasites clinging to the legs
            q = kn + (ft - kn) * (0.25 + 0.15 * k) + np.array([0.4, 0.3, 0.0])
            S.add(ellipsoid(q, (0.45, 0.35, 0.35)), "ychitin", 0.2, (0.08, 3, seed + 50 + i * 5 + k))
        feet.append(ft)
    tips = []
    for k in range(40):   # sticky tendrils sweeping the ground
        a = 6.28 * hn(k, 6, seed)
        r = 4.5 * np.sqrt(hn(k, 7, seed))
        b = c + np.array([np.cos(a) * r, np.sin(a) * r * 0.85, -2.8])
        e = np.array([b[0] + np.cos(a) * 3.0, b[1] + np.sin(a) * 3.0, 0.3 + 10.0 * hn(k, 8, seed)])
        S.chain(list(bez(b, b + np.array([0.5, 0.3, -8.0]), e + np.array([0.0, 0.4, 6.0]), e, 6)), [0.25, 0.22, 0.2, 0.18, 0.16, 0.14, 0.12], "black", 0.08)
        tips.append(e)
    for i in range(6):
        stalk(S, c + np.array([-3.0 + 1.2 * i, (i % 2 - 0.5) * 3.0, 3.0]), (-0.3, (i % 2 - 0.5), 1.0), 3.0, seed, i, "black_hi", "ychitin", 0.45, 0.5)
    pores(S, [c + np.array([np.cos(k) * 5.0, np.sin(k) * 4.2, 1.2]) for k in range(10)], 0.25, 0.4, seed)
    fog(S, c + np.array([0, 0, -0.5]), 8.0, 95, seed + 5)
    if pose == "attack":   # tendrils haul soldiers up into the fog; a leg spears a tank
        tank(S, (15.6, 2.6, 0.0), 0.4, crush=0.5)
        for j in range(4):
            p = np.array([11.0 + 1.2 * j, -3.0 + 1.5 * j, 3.0 + 3.0 * j])
            w = soldier(G, p, 0.7 * j, "fall_back", -0.6, 0.5 * (j % 2), drop=(("leg_l",) if j == 1 else ()), seed=seed + 100 + j)
            S.chain([w["chest"], w["chest"] + np.array([-3.0, 1.0, 12.0])], [0.18, 0.15], "black", 0.05)
            spray(G, w["chest"], (0.3, 0.3, -1.0), 10, 1.2, seed + 110 + j, 0.06)
        squad(G, (12.5, -2.0, 0.0), 4, seed + 150, ("flat", "supine", "prone_reach"), 2.4)
    if pose == "devour":   # hauled up into the fog; chewed remains rain back down
        from blight_gore import chunks, entrails, limb
        for j in range(3):
            p = np.array([9.0 + 1.6 * j, -3.0 + 2.0 * j, 6.0 + 5.0 * j])
            w = soldier(G, p, 0.9 * j, "fall_back", -0.8 + 0.3 * j, 0.6, drop=(("leg_r",) if j == 2 else ()), seed=seed + 100 + j)
            S.chain([w["ft_l"], w["ft_l"] + np.array([-3.0, 1.5, 14.0])], [0.2, 0.17], "black", 0.05)
            spray(G, w["pelvis"], (0.2, 0.2, -1.0), 10, 1.4, seed + 110 + j, 0.06)
        for k in range(10):   # remains falling out of the fog
            q = np.array([10.0 + 4.0 * hn(k, 1, seed), -4.0 + 6.0 * hn(k, 2, seed), 3.0 + 16.0 * hn(k, 3, seed)])
            if k % 3 == 0:
                limb(G, q, q + np.array([0.4, 0.2, -0.5]), 0.07, leg=k % 2 == 0)
            elif k % 3 == 1:
                G.add(ellipsoid(q, (0.11, 0.1, 0.12)), "bone", 0.0)
            else:
                chunks(G, q - np.array([0, 0, 0.3]), 0.4, 3, seed + 120 + k)
            G.chain([q + np.array([0, 0, 0.4]), q + np.array([0, 0, 1.6])], [0.05, 0.02], "blood", 0.0)
        pile = np.array([12.0, -1.0, 0.0])
        splat(G, pile, 3.0, 2.4, seed + 130)
        for k in range(16):
            a = 6.28 * hn(k, 4, seed)
            d = 1.8 * hn(k, 5, seed)
            q = pile + np.array([np.cos(a) * d, np.sin(a) * d, 0.12])
            if k % 4 == 0:
                G.add(ellipsoid(q, (0.11, 0.1, 0.11)), "bone", 0.0)
            elif k % 4 == 1:
                limb(G, q, q + np.array([np.cos(a) * 0.5, np.sin(a) * 0.5, 0.0]), 0.07, leg=True)
            else:
                G.add(rcone(q, q + np.array([np.cos(a + 1) * 0.45, np.sin(a + 1) * 0.45, 0.02]), 0.04, 0.03), "bone", 0.0)
        soldier(G, pile + np.array([0.6, 0.4, 0.0]), 0.5, "supine", rifle=False, legs=False, seed=seed + 140, skull=True, ribs=True)
    if pose == "skewer":   # a stilt-leg stabbed down through three men, stacked like a skewer
        ft = feet[0]
        top = ft + np.array([-0.9, -0.3, 6.0])
        for j in range(3):
            z = 1.0 + 1.5 * j
            q = ft + (top - ft) * (z / 6.0)
            soldier(G, q - np.array([0.0, 0.0, 1.25]), 1.2 * j, "limp", 0.25 * (j - 1), 1.2 if j % 2 else -1.2, rifle=False, seed=seed + 100 + j)
            spray(G, q, (np.cos(j * 2.0), np.sin(j * 2.0), 0.3), 12, 1.6, seed + 110 + j, 0.05)
        G.chain([top, ft + np.array([0.05, 0.05, 0.3])], [0.08, 0.1], "blood", 0.0)
        splat(G, ft, 1.8, 1.5, seed + 120)
        tank(S, feet[1] + np.array([0.3, 0.2, 0.0]), 1.2, crush=0.6, tilt=(0.15, 0.1))
    if pose == "rip":   # two tendrils tear a man in half in mid-air
        from blight_gore import entrails
        mid = np.array([11.0, -3.5, 5.0])
        w = soldier(G, mid + np.array([0.9, 0.0, -1.0]), 0.3, "fall_back", -1.3, 0.0, legs=False, seed=seed + 100)
        lo = mid + np.array([-0.8, -0.3, -0.6])
        for e in (-1, 1):
            hip = lo + np.array([0, e * 0.1, 0])
            G.add(rcone(hip, hip + np.array([-0.4, e * 0.15, -0.8]), 0.085, 0.07), "uniform", 0.01)
            G.add(rcone(hip + np.array([-0.4, e * 0.15, -0.8]), hip + np.array([-0.5, e * 0.2, -1.6]), 0.07, 0.06), "uniform", 0.01)
        G.add(ellipsoid(lo, (0.16, 0.18, 0.13)), "uniform", 0.02)
        G.add(ellipsoid(lo + np.array([0.12, 0, 0.05]), (0.12, 0.15, 0.06)), "flesh", 0.02)
        entrails(G, lo + np.array([0.1, 0, 0.05]), w["pelvis"], seed)
        S.chain([w["chest"], w["chest"] + np.array([3.0, 2.0, 16.0])], [0.2, 0.17], "black", 0.05)
        S.chain([lo, lo + np.array([-4.0, 3.0, 16.0])], [0.2, 0.17], "black", 0.05)
        spray(G, w["pelvis"], (0.8, 0.2, 0.2), 18, 2.0, seed + 110, 0.06)
        spray(G, lo, (-0.6, -0.4, 0.2), 18, 2.0, seed + 111, 0.06)
        splat(G, mid * np.array([1, 1, 0]), 2.2, 1.6, seed + 120)
        squad(G, mid * np.array([1, 1, 0]) + np.array([1.5, 1.8, 0.0]), 3, seed + 150, ("head_clutch", "prone_reach", "supine"), 1.4)
    if pose == "pdrop":   # parasites drop onto a squad and pile on, tearing at each other for the meat
        squad(G, (12.0, -6.0, 0.0), 5, seed + 150, ("flat", "supine", "prone_reach"), 1.8)
    if pose == "special":   # Shroud: a huge spore fog at ground level; soldiers choking inside it
        fog(S, (8.0, 0.0, 1.5), 12.0, 70, seed + 9, flat=True)
        squad(G, (12.0, -1.0, 0.0), 5, seed + 150, ("kneel_choke", "head_clutch", "prone_reach"), 2.6)
    return S, paint(seed, "fungal")
