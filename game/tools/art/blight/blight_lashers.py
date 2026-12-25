"""LASHERS (elite family): writhing knots of black tentacle-limbs around a hard core, too fast to read; black with
molten veins flickering through the tentacles; spore stalks at the back of the core (signature 2) and glowing
pits in the core (signature 1). Six units: lasher, alpha, thresher, vaulter, hatchripper, hush."""
import numpy as np

from blight_bug import paint_chitin
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, blend, ellipsoid, hn, rbox, rcone, rot


def tentacle(S, base, d, ln, r0, seed, curl=0.6, tip=None, n=9, mat="black", end=None):
    base, d = np.asarray(base, float), np.asarray(d, float) / np.linalg.norm(d)
    u = np.cross(d, [0, 0, 1.0])
    if np.linalg.norm(u) < 0.2:
        u = np.cross(d, [1.0, 0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    ph = 6.28 * hn(seed, 1, 7)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        w = np.sin(t * 4.4 + ph) * curl * t * ln * 0.33
        w2 = np.cos(t * 3.1 + ph * 1.7) * curl * t * ln * 0.24
        p = base + d * ln * t + u * w + v * w2
        if end is not None:
            p = p * (1 - t ** 2) + np.asarray(end, float) * t ** 2
        pts.append(p)
    S.chain(pts, list(np.linspace(r0, r0 * 0.18, n)), mat, r0 * 0.4)
    e = pts[-1]
    dd = pts[-1] - pts[-2]
    dd /= np.linalg.norm(dd)
    if tip == "hook":
        S.chain([e, e + dd * r0 * 2.0, e + dd * r0 * 2.6 - np.cross(dd, u) * r0 * 2.2], [r0 * 0.3, r0 * 0.2, 0.004], "bone", 0.0)
    elif tip == "blade":
        S.add(ellipsoid(e + dd * r0 * 2.5, (r0 * 3.2, r0 * 1.4, r0 * 0.12), _rot_to(dd, u)), "bone", 0.0)
    elif tip == "drill":
        S.add(rcone(e, e + dd * r0 * 3.5, r0 * 0.45, 0.004), "black_hi", 0.0)
        for k in range(3):
            q = e + dd * r0 * (0.8 + k)
            S.add(rcone(q, q + u * r0 * 0.5 + dd * r0 * 0.2, r0 * 0.12, 0.003), "bone", 0.0)
    return pts


def _rot_to(d, u):
    d = d / np.linalg.norm(d)
    u = u - d * np.dot(u, d)
    u /= np.linalg.norm(u)
    return np.stack([d, u, np.cross(d, u)], 1)


def core(S, c, r, seed, pits=6, glow=True):
    c = np.asarray(c, float)
    S.add(ellipsoid(c, r), "black", 0.0, (min(r) * 0.08, 3.0 / min(r), seed))
    for k in range(pits):
        a, b = 6.28 * hn(k, 1, seed), 0.4 + 1.6 * hn(k, 2, seed)
        q = c + np.array([np.cos(a) * np.sin(b) * r[0], np.sin(a) * np.sin(b) * r[1], np.cos(b) * r[2]]) * 0.98
        S.add(ellipsoid(q, (min(r) * 0.075,) * 3), "glow" if glow else "flesh_dk", 0.0, None, "c")
    for k in range(3):
        stalk(S, c + np.array([-r[0] * 0.8, (k - 1) * r[1] * 0.4, r[2] * 0.6]), (-1.0, (k - 1) * 0.4, 0.8), min(r) * 1.1, seed, k,
              "black_hi", "ychitin", min(r) * 0.12, 0.0)


def knot(S, c, R, ln, r0, n, seed, tip=None, legs=6, curl=0.7, spread=1.0, ground=True):
    """A core's tentacles: legs reaching the ground, the rest writhing outward."""
    c = np.asarray(c, float)
    r0, n, curl = r0 * 0.7, int(n * 1.5), curl * 1.5
    for k in range(n):
        a = 6.28 * k / n + hn(k, 3, seed) * 0.4
        if k < legs and ground:
            d = np.array([np.cos(a) * spread, np.sin(a) * spread, -0.9])
            end = c + np.array([np.cos(a) * ln * 0.8 * spread, np.sin(a) * ln * 0.8 * spread, 0.0])
            end[2] = 0.04
            tentacle(S, c, d, ln, r0 * 1.2, seed + k, curl * 0.5, None, 8, end=end)
        else:
            el = 0.9 * hn(k, 4, seed) - 0.2
            d = np.array([np.cos(a) * np.cos(el), np.sin(a) * np.cos(el), np.sin(el) + 0.2])
            tentacle(S, c, d, ln * (0.7 + 0.6 * hn(k, 5, seed)), r0 * (0.7 + 0.6 * hn(k, 6, seed)), seed + 50 + k, curl * (0.6 + 0.8 * hn(k, 7, seed)), tip, 11)


def paint(seed):
    def f(V):
        paint_chitin(V, "elite", seed)
    return f


def soldier_kill(S, kind, at, seed):
    from blight_gore import chunks, limb, lower_body, soldier, splat, spray
    at = np.asarray(at, float)
    if kind == "shred":
        w = soldier(S, at, 0.6, "supine", drop=("arm_l",), rifle=False, seed=seed)
        spray(S, w["sh_l"], (0.3, -0.8, 0.6), 16, 1.6, seed + 1, 0.04)
        spray(S, w["chest"], (0.5, 0.4, 0.9), 16, 1.8, seed + 2, 0.045)
        limb(S, at + (0.9, -1.0, 0.07), at + (1.3, -1.3, 0.06), 0.06)
        splat(S, at + (0.3, 0, 0), 1.1, 0.8, seed + 3)
        chunks(S, at + (0.4, 0.2, 0), 0.9, 12, seed + 4)
        return w
    if kind == "cut":
        cut = lower_body(S, at, 0.3, seed)
        spray(S, cut, (0.5, 0.5, 0.8), 14, 1.5, seed + 1, 0.04)
        w = soldier(S, at + (0.9, -0.6, 0.0), 1.0, "supine", legs=False, seed=seed + 1)
        splat(S, at + (0.4, -0.3, 0), 1.0, 0.8, seed + 3)
        return w
    return None
