"""In-cell effects for Blight handoff frames (no victims; world coordinates in metres, unit frame, ground z = 0).
    ("blood", x, y, z, power)            two ballistic sprays from a point
    ("spray", x, y, z, dx, dy, dz, n, power[, mat])
    ("chunks", x, y, n[, rad])           torn flesh on the ground
    ("dust", x, y[, n, rad])             dirt clods thrown up
    ("burst", x, y, z, rad, n[, mats])   spore puffs (opaque clumps, as in the approved concepts)
    ("pool", x, y, rx, ry[, mat])        a sunk pool (blood, slurry, slime)
    ("debris", x, y, n, rad[, mat])      broken concrete / bone plates on the ground
    ("plates", x, y, z, n, rad)          shelf-fungus plates flying off
"""
import numpy as np

from blight_sdf import ellipsoid, hn, rbox, rot


def apply(S, fx, seed):
    from blight_gore import chunks, spray
    for e in fx:
        k = e[0]
        if k == "blood":
            _, x, y, z, pw = e
            spray(S, (x, y, z), (0.6, 0.35, 0.8), 16, pw, seed + 7, 0.045)
            spray(S, (x, y, z), (0.5, -0.45, 0.7), 12, pw * 0.85, seed + 8, 0.04)
        elif k == "spray":
            x, y, z, dx, dy, dz, n, pw = e[1:9]
            mat = e[9] if len(e) > 9 else "blood"
            if mat == "blood":
                spray(S, (x, y, z), (dx, dy, dz), n, pw, seed + 11, 0.045)
            else:
                d = np.array([dx, dy, dz], float)
                d /= np.linalg.norm(d)
                o = np.array([x, y, z], float)
                for i in range(n):
                    v = d + (np.array([hn(i, 1, seed), hn(i, 2, seed), hn(i, 3, seed)]) - 0.5) * 0.6
                    v = v / np.linalg.norm(v) * pw * (0.6 + 0.8 * hn(i, 4, seed))
                    for j in range(1, 5):
                        t = j * 0.12
                        p = o + v * t + np.array([0, 0, -1.6 * t * t])
                        p[2] = max(p[2], 0.02)
                        rr = 0.05 * (1.0 - 0.12 * j) * (0.6 + 0.6 * hn(i, 5 + j, seed))
                        S.add(ellipsoid(p, (rr, rr, rr)), mat, 0.0)
        elif k == "chunks":
            x, y, n = e[1:4]
            rad = e[4] if len(e) > 4 else 0.8
            chunks(S, np.array([x, y, 0.0]), rad, n, seed + 9)
        elif k == "dust":
            x, y = e[1:3]
            n = e[3] if len(e) > 3 else 14
            rad = e[4] if len(e) > 4 else 1.0
            for i in range(n):
                a = 6.28 * hn(i, 1, seed)
                r = rad * (0.4 + 0.9 * hn(i, 2, seed))
                q = np.array([x + np.cos(a) * r, y + np.sin(a) * r * 0.8, 0.08 + 0.55 * rad * hn(i, 3, seed)])
                rr = 0.07 + 0.08 * hn(i, 4, seed)
                S.add(ellipsoid(q, (rr, rr, rr)), "dirt", 0.0)
        elif k == "burst":
            x, y, z, rad, n = e[1:6]
            mats = e[6] if len(e) > 6 else ("spore", "spore", "spore", "flesh_dk")
            c = np.array([x, y, z], float)
            for i in range(n):
                d = np.array([hn(i, 1, seed) - 0.5, hn(i, 2, seed) - 0.5, hn(i, 3, seed) * 0.9 - 0.2])
                d /= np.linalg.norm(d)
                p = c + d * rad * (0.35 + 0.65 * hn(i, 4, seed))
                p[2] = max(p[2], 0.05)
                rr = 0.06 + 0.12 * hn(i, 5, seed) * min(1.6, 0.6 + rad * 0.4)
                S.add(ellipsoid(p, (rr, rr, rr * 0.85)), mats[i % len(mats)], 0.0, (0.02, 18, seed + i))
        elif k == "pool":
            x, y, rx, ry = e[1:5]
            mat = e[5] if len(e) > 5 else "blood"
            S.add(ellipsoid((x, y, -0.015), (rx, ry, 0.06)), mat, 0.0, (0.008, 4, seed + 99))
        elif k == "debris":
            x, y, n, rad = e[1:5]
            mat = e[5] if len(e) > 5 else "concrete"
            for i in range(n):
                a = 6.28 * hn(i, 11, seed)
                r = rad * hn(i, 12, seed)
                sz = 0.06 + 0.14 * hn(i, 13, seed)
                q = np.array([x + np.cos(a) * r, y + np.sin(a) * r, sz * 0.5])
                S.add(rbox(q, (sz, sz * 0.8, sz * 0.55), 0.02, rot(hn(i, 14, seed) * 3, hn(i, 15, seed), 0)), mat, 0.0)
        elif k == "plates":
            x, y, z, n, rad = e[1:6]
            for i in range(n):
                d = np.array([hn(i, 21, seed) - 0.5, hn(i, 22, seed) - 0.5, hn(i, 23, seed) * 0.8 - 0.3])
                d /= np.linalg.norm(d)
                q = np.array([x, y, z]) + d * rad * (0.4 + 0.6 * hn(i, 24, seed))
                q[2] = max(q[2], 0.06)
                S.add(ellipsoid(q, (0.26, 0.2, 0.045), rot(hn(i, 25, seed) * 6, hn(i, 26, seed) * 2 - 1, hn(i, 27, seed) * 2 - 1)),
                      "bone", 0.0, (0.015, 8, seed + 40 + i))


def surface_glow(S, xy, r0, r1, seed, sink=0.35, zmin=0.3):
    """Control-glow pores (signature 1 / team mask) dropped onto whatever surface is already sculpted at each world (x, y):
    the highest point of the current field in that column. Sized to read at game scale."""
    pts = []
    for i, (x, y) in enumerate(xy):
        ix = int(round((x - S.lo[0]) / S.vox))
        iy = int(round((y - S.lo[1]) / S.vox))
        if not (0 <= ix < S.n[0] and 0 <= iy < S.n[1]):
            continue
        col = S.field[ix, iy, :]
        inside = np.nonzero(col < 0)[0]
        if len(inside) == 0:
            continue
        z = S.lo[2] + inside[-1] * S.vox
        if z < zmin:
            continue
        rr = r0 + (r1 - r0) * hn(i, 3, seed)
        S.add(ellipsoid((x, y, z - rr * sink), (rr, rr, rr * 0.8)), "glow", rr * 0.3)
        pts.append((x, y, z))
    return pts
