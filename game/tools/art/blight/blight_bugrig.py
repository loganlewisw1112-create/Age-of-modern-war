"""Shared rig for the War-bug frame builders (handoff). Every builder takes the same body params:
    pitch, roll, yaw (body rotation about the pivot), z, dx, dy (body offset, m),
    legs {(i, s): (dx, dy, lift)}  foot offsets (i = leg pair from the front, s = -1 left / +1 right),
    fold (0..1)  legs curl up under the body (death),
    fx [...]     in-cell effects (blight_animfx), fxseed.
plus unit-specific keys documented in each builder."""
import numpy as np

from blight_sdf import rot

BASE = {"pitch": 0.0, "roll": 0.0, "yaw": 0.0, "z": 0.0, "dx": 0.0, "dy": 0.0, "legs": {}, "fold": 0.0, "fx": [], "fxseed": 0}


def params(P_in, extra):
    P = dict(BASE)
    P.update(extra)
    P.update(P_in)
    return P


def body(P, piv=(0.0, 0.0, 0.8)):
    """Body transform: B (rotation) and bp(v) (body point -> world), rotating about piv."""
    B = rot(P["yaw"], P["pitch"], P["roll"])
    piv = np.asarray(piv, float)
    t = np.array([P["dx"], P["dy"], P["z"]])

    def bp(v):
        return B @ (np.asarray(v, float) - piv) + piv + t
    return B, bp


def foot(P, i, s, f0, ground=True):
    """World foot: the planted default f0 (body-independent), moved by the body's dx/dy and the frame's leg offset."""
    off = P["legs"].get((i, s), (0.0, 0.0, 0.0))
    f = np.asarray(f0, float) + np.array([P["dx"] + off[0], P["dy"] + off[1], off[2]])
    if ground:
        f[2] = max(f[2], 0.04)
    return f


def fold(P, hip, knee, ft, s, up=0.45, inward=0.35):
    """Curl a leg toward the body as P['fold'] -> 1 (dead bug: legs drawn up)."""
    k = P["fold"]
    if k <= 0:
        return knee, ft
    hip = np.asarray(hip, float)
    kn2 = hip + np.array([0.05, s * inward * 1.4, up])
    ft2 = hip + np.array([0.15, s * inward, up * 0.9])
    return np.asarray(knee) * (1 - k) + kn2 * k, np.asarray(ft) * (1 - k) + ft2 * k


def tri(t, pairs=3, stride=0.3, lift=0.25):
    """Alternating tripod gait offsets for `pairs` leg pairs: {(i, s): (dx, 0, lift)}."""
    import math
    legs = {}
    for i in range(pairs):
        for s in (-1, 1):
            grp = (i + (0 if s < 0 else 1)) % 2
            th = 2 * math.pi * (t + 0.5 * grp)
            legs[(i, s)] = (-stride * math.cos(th), 0.0, lift * max(0.0, math.sin(th)))
    return legs
