"""Shared Blight sculpt parts: spore stalks (signature 2) with root glow (signature 1), glow pores, pools,
spore bursts, drool. All deterministic."""
import numpy as np

from blight_sdf import bez, ellipsoid, hn, rcone


def dir_rot(d):
    d = np.asarray(d, float)
    d = d / np.linalg.norm(d)
    up = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([0, 1.0, 0])
    y = np.cross(up, d)
    y /= np.linalg.norm(y)
    return np.stack([d, y, np.cross(d, y)], 1)


def stalk(S, base, up, h, seed, i, stalk_mat="fungus", tip_mat="spore", r=0.07, glow=0.08, broken=False):
    """A crooked spore stalk from world point base along direction up, height h, club tip, glowing root."""
    up = np.asarray(up, float) / np.linalg.norm(up)
    side = np.cross(up, [0.3, 1.0, 0.1])
    side /= np.linalg.norm(side)
    if broken:
        h *= 0.4
    pts = [np.asarray(base, float)]
    for k in range(1, 5):
        jit = (np.array([hn(i, 70 + k, seed), hn(i, 80 + k, seed), hn(i, 90 + k, seed)]) - 0.5) * 0.22 * h
        pts.append(pts[0] + up * h * k / 4 + side * 0.18 * h * (k / 4) ** 2 + jit)
    S.chain(pts, [r, r * 0.78, r * 0.66, r * 0.58, r * 0.52], stalk_mat, r * 0.35, (r * 0.18, 18, seed + i))
    if not broken:
        d = pts[-1] - pts[-2]
        S.add(ellipsoid(pts[-1] + d / np.linalg.norm(d) * r * 1.6, (r * 2.2, r, r), dir_rot(d)), tip_mat, r * 0.3,
              (r * 0.18, 26 / max(r * 14, 0.5), seed + 90 + i))
    if glow:
        S.add(ellipsoid(pts[0], (glow, glow, glow * 0.65)), "glow", glow * 0.25)
    return pts


def pores(S, pts, r0, r1, seed):
    for i, p in enumerate(pts):
        rr = r0 + (r1 - r0) * hn(i, 3, seed)
        S.add(ellipsoid(p, (rr, rr, rr)), "glow", rr * 0.3)


def pool(S, c, rx, ry, mat, seed, rim=None):
    c = np.asarray(c, float)
    S.add(ellipsoid(c, (rx, ry, 0.03)), rim or mat, 0.0, (0.03, 2.5, seed))
    if rim:
        S.add(ellipsoid(c + (0, 0, 0.01), (rx * 0.7, ry * 0.7, 0.03)), mat, 0.05, (0.02, 3.0, seed + 1))


def burst(S, c, r, n, seed, mats=("spore", "spore", "bone")):
    c = np.asarray(c, float)
    for i in range(n):
        d = np.array([hn(i, 1, seed) - 0.5, hn(i, 2, seed) - 0.5, hn(i, 3, seed) * 0.9])
        d /= np.linalg.norm(d)
        p = c + d * r * (0.3 + 0.7 * hn(i, 4, seed))
        rr = r * (0.06 + 0.12 * hn(i, 5, seed))
        S.add(ellipsoid(p, (rr, rr, rr * 0.85)), mats[i % len(mats)], 0.0, (rr * 0.25, 4 / max(rr, 0.05), seed + i))


def drool(S, a, ground_x, seed, j, mat="slime", r=0.024):
    a = np.asarray(a, float)
    g = np.array([a[0] + ground_x, a[1] * 0.9, 0.02])
    pts = bez(a, a + np.array([0.08, 0, -0.25]), g + np.array([0, 0, 0.3]), g, 6)
    S.chain(list(pts), [r, r * 0.66, r * 0.5, r * 0.46, r * 0.5, r * 0.75, r * 1.7], mat, r * 0.4)
