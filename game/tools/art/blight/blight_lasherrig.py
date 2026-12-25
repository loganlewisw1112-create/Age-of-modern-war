"""Shared rig for the Lasher frame builders (handoff), from the approved Lasher kit (blight_lashers.py): a hard core in a
writhing knot of black tentacle-limbs. Frame params:
    c (x, y, z) core centre, r core radii, phase (writhe phase, 0..1 per loop), curl (writhe amount),
    walk (None | gait phase 0..1: the leg tentacles step), spread (leg reach), legs (leg tentacle count),
    reach [(x, y, z)] tentacles thrown from the core to points (strikes, grabs), splay (0..1 dead: tentacles fall flat),
    glow (core pits lit), fx (blight_animfx effects), fxseed."""
import numpy as np

from blight_common import stalk
from blight_sdf import ellipsoid, hn, rcone
from blight_lashers import _rot_to


def tentacle(S, base, d, ln, r0, seed, curl=0.6, tip=None, n=9, mat="black", end=None, ph_off=0.0):
    base, d = np.asarray(base, float), np.asarray(d, float) / np.linalg.norm(d)
    u = np.cross(d, [0, 0, 1.0])
    if np.linalg.norm(u) < 0.2:
        u = np.cross(d, [1.0, 0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    ph = 6.28 * hn(seed, 1, 7) + ph_off * 6.28
    pts = []
    for i in range(n):
        t = i / (n - 1)
        w = np.sin(t * 4.4 + ph) * curl * t * ln * 0.33
        w2 = np.cos(t * 3.1 + ph * 1.7) * curl * t * ln * 0.24
        p = base + d * ln * t + u * w + v * w2
        if end is not None:
            p = p * (1 - t ** 2) + np.asarray(end, float) * t ** 2
        p[2] = max(p[2], 0.04)
        pts.append(p)
    S.chain(pts, list(np.linspace(r0, r0 * 0.18, n)), mat, r0 * 0.4)
    e = pts[-1]
    dd = pts[-1] - pts[-2]
    dd /= max(np.linalg.norm(dd), 1e-6)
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


def core(S, c, r, seed, pits=6, glow=True):
    c = np.asarray(c, float)
    S.add(ellipsoid(c, r), "black", 0.0, (min(r) * 0.08, 3.0 / min(r), seed))
    for k in range(pits):
        a, b = 6.28 * hn(k, 1, seed), 0.4 + 1.6 * hn(k, 2, seed)
        q = c + np.array([np.cos(a) * np.sin(b) * r[0], np.sin(a) * np.sin(b) * r[1], np.cos(b) * r[2]]) * 0.98
        S.add(ellipsoid(q, (max(min(r) * 0.11, 0.065),) * 3), "glow" if glow else "flesh_dk", 0.0, None if glow else None, "u" if glow else "c")
    for k in range(3):
        stalk(S, c + np.array([-r[0] * 0.8, (k - 1) * r[1] * 0.4, r[2] * 0.6]), (-1.0, (k - 1) * 0.4, 0.8), min(r) * 1.1, seed, k,
              "black_hi", "ychitin", min(r) * 0.12, 0.0)


def knot(S, c, ln, r0, n, seed, tip=None, legs=6, curl=0.7, spread=1.0, phase=0.0, walk=None, splay=0.0):
    """The core's tentacles: legs reaching the ground (stepping when walk is set), the rest writhing outward."""
    c = np.asarray(c, float)
    r0, n, curl = r0 * 0.7, int(n * 1.5), curl * 1.5
    for k in range(n):
        a = 6.28 * k / n + hn(k, 3, seed) * 0.4
        if splay > 0:
            end = c + np.array([np.cos(a) * ln * (0.9 + 0.3 * hn(k, 5, seed)), np.sin(a) * ln * (0.9 + 0.3 * hn(k, 5, seed)), 0.0])
            end[2] = 0.05
            d = np.array([np.cos(a), np.sin(a), -0.2])
            tentacle(S, c, d, ln, r0 * (0.8 + 0.4 * hn(k, 6, seed)), seed + 50 + k, curl * (1 - splay) * 0.6 + 0.2, tip if splay < 0.5 else None, 9,
                     end=end if splay >= 0.5 else None, ph_off=phase)
            continue
        if k < legs:
            d = np.array([np.cos(a) * spread, np.sin(a) * spread, -0.9])
            end = c + np.array([np.cos(a) * ln * 0.8 * spread, np.sin(a) * ln * 0.8 * spread, 0.0])
            end[2] = 0.04
            if walk is not None:
                th = 6.28 * (walk + (k % 2) * 0.5)
                end = end + np.array([-0.3 * np.cos(th), 0.0, 0.3 * max(0.0, np.sin(th))])
            tentacle(S, c, d, ln, r0 * 1.2, seed + k, curl * 0.5, None, 8, end=end, ph_off=phase)
        else:
            el = 0.9 * hn(k, 4, seed) - 0.2
            d = np.array([np.cos(a) * np.cos(el), np.sin(a) * np.cos(el), np.sin(el) + 0.2])
            tentacle(S, c, d, ln * (0.7 + 0.6 * hn(k, 5, seed)), r0 * (0.7 + 0.6 * hn(k, 6, seed)), seed + 50 + k,
                     curl * (0.6 + 0.8 * hn(k, 7, seed)), tip, 11, ph_off=phase)


def reach(S, c, targets, r0, seed, tip=None, phase=0.0):
    """Tentacles thrown from the core straight to target points (a strike or a grab)."""
    c = np.asarray(c, float)
    for k, t in enumerate(targets):
        t = np.asarray(t, float)
        d = t - c
        tentacle(S, c, d, np.linalg.norm(d), r0, seed + 300 + k, 0.15, tip, 10, end=t, ph_off=phase)
