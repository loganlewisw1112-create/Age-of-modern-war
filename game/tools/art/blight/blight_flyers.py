"""FLYERS: fast winged bugs (Swarmer, Snatcher, Broodwing) and slow floating gas-bags (Drifter, Dangler)."""
import numpy as np

from blight_bug import eye_cluster, fungus_burst, mandibles, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, hn, rbox, rcone, rot, veins


def wing(S, root, d, ln, w, mat="membrane", lift=0.25):
    """A long insect wing: span along d (tilted up by lift), chord fore-aft, thin membrane with veins inside."""
    root, d = np.asarray(root, float), np.asarray(d, float) / np.linalg.norm(d)
    span = d + np.array([0, 0, lift])
    span /= np.linalg.norm(span)
    chord = np.cross(np.array([0, 0, 1.0]), span)
    chord /= np.linalg.norm(chord)
    normal = np.cross(span, chord)
    R = np.stack([span, chord, normal], 1)
    S.add(ellipsoid(root + span * ln * 0.5 - chord * w * 0.25, (ln * 0.5, w, 0.012), R), mat, 0.0)
    for k in range(4):
        f = (k - 1.5) / 1.5
        tip = root + span * ln * (0.92 - 0.2 * abs(f)) - chord * w * 0.25 + chord * w * f * 0.7
        mid = root + (tip - root) * 0.5 + chord * w * f * 0.1
        S.chain([root, mid, tip], [0.022, 0.016, 0.006], "fungus", 0.0)


def bugbody(S, c, ln, r, seed, tier="weak", hook=False):
    c = np.asarray(c, float)
    mat = "black" if tier == "elite" else "ychitin"
    segments(S, [c + (ln * 0.35, 0, 0), c, c - (ln * 0.4, 0, 0)], [(ln * 0.22, r, r), (ln * 0.25, r * 1.1, r * 1.05), (ln * 0.3, r * 0.95, r * 0.9)], mat, seed, k=0.05)
    head = c + (ln * 0.62, 0, 0.02)
    S.add(ellipsoid(head, (r * 0.75, r * 0.75, r * 0.7)), mat, 0.04)
    eye_cluster(S, head + (r * 0.55, 0, r * 0.25), (1, 0, 0.2), r * 0.18, 8, seed)
    mandibles(S, head + (r * 0.6, 0, -r * 0.2), (1, 0, -0.4), r * 1.2, r * 0.18, mat, 0.5)
    return head


def paint(seed, tier):
    def f(V):
        paint_chitin(V, tier, seed)
        veins(V, ["membrane"], 3.0, 0.86, "fungus", seed + 5)
        veins(V, ["membrane"], 5.0, 0.9, "flesh", seed + 6)
    return f
