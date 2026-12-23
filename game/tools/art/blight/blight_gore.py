"""Victims and gore for Blight attack poses: a posable soldier in Human A-style kit (helmet, plate carrier,
olive uniform, rifle), severed limbs with bone stumps, ballistic blood sprays, gore chunks and pools.
Soldier local frame: x forward, y right, z up, feet at the origin, 1.8 m tall."""
import numpy as np

from blight_common import dir_rot
from blight_sdf import ellipsoid, hn, rbox, rcone, rot

STAND = {"pelvis": (0, 0, 1.0), "chest": (0, 0, 1.38), "head": (0.02, 0, 1.66),
         "sh_l": (0, -0.2, 1.47), "sh_r": (0, 0.2, 1.47), "el_l": (0.28, -0.2, 1.3), "el_r": (0.25, 0.24, 1.3),
         "ha_l": (0.55, -0.03, 1.4), "ha_r": (0.42, 0.1, 1.36),
         "hip_l": (0, -0.1, 0.98), "hip_r": (0, 0.1, 0.98), "kn_l": (0.05, -0.11, 0.55), "kn_r": (-0.02, 0.12, 0.55),
         "ft_l": (0.05, -0.13, 0.06), "ft_r": (-0.08, 0.14, 0.06)}


def _pose(over):
    d = dict(STAND)
    d.update(over)
    return {k: np.array(v, float) for k, v in d.items()}


POSES = {
    "stand_aim": _pose({}),
    "fall_back": _pose({"pelvis": (-0.05, 0, 0.95), "chest": (-0.18, 0, 1.3), "head": (-0.3, 0, 1.52), "sh_l": (-0.16, -0.2, 1.42),
                        "sh_r": (-0.16, 0.2, 1.42), "el_l": (-0.1, -0.42, 1.68), "el_r": (-0.05, 0.4, 1.7), "ha_l": (0.0, -0.5, 1.95),
                        "ha_r": (0.1, 0.42, 1.98), "kn_l": (0.2, -0.12, 0.58), "kn_r": (0.12, 0.14, 0.55), "ft_l": (0.32, -0.15, 0.06),
                        "ft_r": (0.36, 0.17, 0.25)}),
    "kneel_choke": _pose({"pelvis": (0, 0, 0.55), "chest": (0.14, 0, 0.9), "head": (0.26, 0, 1.12), "sh_l": (0.12, -0.2, 0.98),
                          "sh_r": (0.12, 0.2, 0.98), "el_l": (0.2, -0.3, 0.84), "el_r": (0.2, 0.3, 0.84), "ha_l": (0.3, -0.06, 1.02),
                          "ha_r": (0.3, 0.06, 1.02), "hip_l": (0, -0.1, 0.53), "hip_r": (0, 0.1, 0.53), "kn_l": (0.32, -0.12, 0.12),
                          "kn_r": (0.32, 0.12, 0.12), "ft_l": (-0.22, -0.13, 0.06), "ft_r": (-0.22, 0.13, 0.06)}),
    "head_clutch": _pose({"pelvis": (0, 0, 0.55), "chest": (0.16, 0, 0.88), "head": (0.3, 0, 1.08), "sh_l": (0.14, -0.2, 0.97),
                          "sh_r": (0.14, 0.2, 0.97), "el_l": (0.3, -0.32, 1.1), "el_r": (0.3, 0.32, 1.1), "ha_l": (0.3, -0.12, 1.16),
                          "ha_r": (0.3, 0.12, 1.16), "hip_l": (0, -0.1, 0.53), "hip_r": (0, 0.1, 0.53), "kn_l": (0.32, -0.12, 0.12),
                          "kn_r": (0.32, 0.12, 0.12), "ft_l": (-0.22, -0.13, 0.06), "ft_r": (-0.22, 0.13, 0.06)}),
    "prone_reach": _pose({"pelvis": (0, 0, 0.16), "chest": (0.42, 0, 0.2), "head": (0.7, 0, 0.3), "sh_l": (0.4, -0.2, 0.22),
                          "sh_r": (0.4, 0.2, 0.22), "el_l": (0.55, -0.38, 0.14), "el_r": (0.72, 0.26, 0.16), "ha_l": (0.66, -0.5, 0.08),
                          "ha_r": (1.02, 0.2, 0.1), "hip_l": (-0.02, -0.1, 0.15), "hip_r": (-0.02, 0.1, 0.15), "kn_l": (-0.46, -0.14, 0.12),
                          "kn_r": (-0.46, 0.15, 0.12), "ft_l": (-0.9, -0.16, 0.12), "ft_r": (-0.9, 0.18, 0.12)}),
    "supine": _pose({"pelvis": (0, 0, 0.16), "chest": (0.4, 0, 0.18), "head": (0.68, 0, 0.22), "sh_l": (0.38, -0.2, 0.2),
                     "sh_r": (0.38, 0.2, 0.2), "el_l": (0.46, -0.28, 0.55), "el_r": (0.46, 0.28, 0.55), "ha_l": (0.62, -0.16, 0.86),
                     "ha_r": (0.62, 0.16, 0.86), "hip_l": (-0.02, -0.1, 0.15), "hip_r": (-0.02, 0.1, 0.15), "kn_l": (-0.3, -0.18, 0.46),
                     "kn_r": (-0.32, 0.2, 0.42), "ft_l": (-0.56, -0.2, 0.08), "ft_r": (-0.6, 0.24, 0.08)}),
    "flat": _pose({"pelvis": (0, 0, 0.08), "chest": (0.4, 0, 0.08), "head": (0.68, 0.05, 0.08), "sh_l": (0.38, -0.22, 0.08),
                   "sh_r": (0.38, 0.22, 0.08), "el_l": (0.5, -0.5, 0.07), "el_r": (0.3, 0.52, 0.07), "ha_l": (0.72, -0.62, 0.06),
                   "ha_r": (0.12, 0.72, 0.06), "hip_l": (-0.02, -0.12, 0.08), "hip_r": (-0.02, 0.12, 0.08), "kn_l": (-0.42, -0.3, 0.07),
                   "kn_r": (-0.44, 0.26, 0.07), "ft_l": (-0.86, -0.42, 0.07), "ft_r": (-0.88, 0.36, 0.07)}),
    "limp": _pose({"pelvis": (0, 0, 1.0), "chest": (0.04, 0, 1.38), "head": (0.16, 0, 1.55), "el_l": (0.05, -0.28, 1.12),
                   "el_r": (0.05, 0.28, 1.12), "ha_l": (0.12, -0.26, 0.84), "ha_r": (0.12, 0.26, 0.84), "kn_l": (0.12, -0.12, 0.56),
                   "kn_r": (0.02, 0.12, 0.56), "ft_l": (0.0, -0.14, 0.12), "ft_r": (-0.1, 0.14, 0.12)}),
}
LIMBS = {"arm_l": ("sh_l", "el_l", "ha_l"), "arm_r": ("sh_r", "el_r", "ha_r"), "leg_l": ("hip_l", "kn_l", "ft_l"),
         "leg_r": ("hip_r", "kn_r", "ft_r")}


def soldier(S, pos, yaw=0.0, pose="stand_aim", pitch=0.0, roll=0.0, drop=(), rifle=True, no_head=False, legs=True, seed=0,
            skull=False, ribs=False):
    """A Human A-style soldier. drop: limbs torn off (stumps with bone and spray). Returns world joints."""
    J = POSES[pose]
    R = rot(yaw, pitch, roll)
    pos = np.asarray(pos, float)
    w = {k: R @ v + pos for k, v in J.items()}
    S.add(rcone(w["pelvis"], w["chest"], 0.15, 0.17), "uniform", 0.02)
    ax = w["chest"] - w["pelvis"]
    Rt = dir_rot(ax)
    S.add(rbox(w["pelvis"] + ax * 0.62, (0.17, 0.19, 0.14), 0.04, Rt @ rot(0, 0, 0)), "plate", 0.01)
    if not no_head:
        S.add(rcone(w["chest"], w["head"], 0.06, 0.06), "skin", 0.01)
        S.add(ellipsoid(w["head"], (0.105, 0.1, 0.11)), "bone" if skull else "skin", 0.01)
        if skull:
            for e in (-1, 1):
                S.add(ellipsoid(w["head"] + R @ np.array([0.09, e * 0.04, 0.01]), (0.025, 0.025, 0.025)), "flesh_dk", 0.0, None, "c")
        else:
            S.add(ellipsoid(w["head"] + R @ np.array([-0.01, 0, 0.045]), (0.135, 0.13, 0.095)), "helmet", 0.005)
    else:
        S.add(ellipsoid(w["chest"] + ax / np.linalg.norm(ax) * 0.1, (0.08, 0.08, 0.05)), "flesh", 0.02)
        S.add(rcone(w["chest"], w["chest"] + ax / np.linalg.norm(ax) * 0.16, 0.025, 0.02), "bone", 0.0)
    if ribs:
        for k in range(4):
            c0 = w["pelvis"] + ax * (0.45 + 0.13 * k)
            fw = R @ np.array([1.0, 0, 0])
            for e in (-1, 1):
                sd = R @ np.array([0, e * 1.0, 0])
                S.add(rcone(c0 + fw * 0.12, c0 + fw * 0.18 + sd * 0.14, 0.018, 0.016), "bone", 0.0)
                S.add(rcone(c0 + fw * 0.18 + sd * 0.14, c0 + sd * 0.2, 0.016, 0.014), "bone", 0.0)
        S.add(ellipsoid(w["pelvis"] + ax * 0.55 + R @ np.array([0.1, 0, 0]), (0.08, 0.12, 0.14)), "flesh", 0.02)
    for name, (a, b, c) in LIMBS.items():
        if name.startswith("leg") and not legs:
            continue
        r0, r1 = (0.06, 0.05) if name.startswith("arm") else (0.085, 0.065)
        if name in drop:
            stump(S, w[a], w[a] + (w[b] - w[a]) * 0.25, r0)
            continue
        S.add(rcone(w[a], w[b], r0, r0 * 0.9), "uniform", 0.01)
        S.add(rcone(w[b], w[c], r0 * 0.9, r1), "uniform", 0.01)
        if name.startswith("arm"):
            S.add(ellipsoid(w[c], (0.05, 0.045, 0.05)), "skin", 0.01)
        else:
            d = R @ np.array([1.0, 0, 0])
            S.add(ellipsoid(w[c] + d * 0.05, (0.13, 0.065, 0.065), dir_rot(d)), "gun", 0.01)
    if rifle and "arm_r" not in drop:
        d = w["ha_r"] - w["sh_r"]
        d[2] = 0.0
        d = d / max(np.linalg.norm(d), 1e-3)
        S.add(rbox(w["ha_r"] + d * 0.25, (0.45, 0.03, 0.06), 0.01, dir_rot(d)), "gun", 0.0)
    return w


def stump(S, a, b, r):
    """A torn-off limb's stump: ragged flesh end and a bone stub."""
    S.add(rcone(a, b, r, r * 1.1), "uniform", 0.01)
    S.add(ellipsoid(b, (r * 1.15, r * 1.15, r * 1.15)), "flesh", 0.02, (r * 0.3, 30, 7))
    d = b - a
    d = d / np.linalg.norm(d)
    S.add(rcone(b, b + d * 0.09, r * 0.35, r * 0.25), "bone", 0.0)


def limb(S, a, b, r, leg=False):
    """A severed limb lying somewhere: boot or hand at b, torn bloody end at a."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    S.add(rcone(a, b, r, r * 0.8), "uniform", 0.01)
    S.add(ellipsoid(a, (r * 1.15,) * 3), "flesh", 0.02, (r * 0.3, 30, 9))
    d = a - b
    d /= np.linalg.norm(d)
    S.add(rcone(a, a + d * 0.1, r * 0.35, r * 0.25), "bone", 0.0)
    if leg:
        S.add(ellipsoid(b, (0.13, 0.07, 0.07), dir_rot(b - a)), "gun", 0.01)
    else:
        S.add(ellipsoid(b, (0.05, 0.045, 0.05)), "skin", 0.01)


def spray(S, origin, d, n=18, power=1.0, seed=0, r=0.04):
    """A ballistic blood spray from origin along d: a jet plus scattered droplets falling under gravity."""
    o = np.asarray(origin, float)
    d = np.asarray(d, float)
    d = d / np.linalg.norm(d)
    for i in range(n):
        v = d + (np.array([hn(i, 1, seed), hn(i, 2, seed), hn(i, 3, seed)]) - 0.5) * 0.7
        v = v / np.linalg.norm(v) * power * (0.6 + 0.8 * hn(i, 4, seed))
        prev = o
        for k in range(1, 5):
            t = k * 0.12
            p = o + v * t + np.array([0, 0, -1.6 * t * t])
            if p[2] < 0.02:
                p[2] = 0.02
            rr = r * (1.0 - 0.15 * k) * (0.6 + 0.6 * hn(i, 5 + k, seed))
            if k == 1:
                S.add(rcone(prev, p, rr * 1.1, rr), "blood", 0.0)
            S.add(ellipsoid(p, (rr, rr, rr)), "blood", 0.0)
            prev = p


def chunks(S, c, rad, n, seed):
    c = np.asarray(c, float)
    for i in range(n):
        a = 2 * np.pi * hn(i, 1, seed)
        dd = rad * hn(i, 2, seed)
        rr = 0.04 + 0.06 * hn(i, 3, seed)
        S.add(ellipsoid(c + (np.cos(a) * dd, np.sin(a) * dd, rr * 0.6), (rr * 1.3, rr, rr * 0.7)), "flesh" if i % 3 else "flesh_dk",
              0.01, (rr * 0.25, 25, seed + i))


def splat(S, c, rx, ry, seed):
    S.add(ellipsoid(np.asarray(c, float), (rx, ry, 0.025)), "blood", 0.0, (0.03, 3.0, seed))


def lower_body(S, pos, yaw=0.0, seed=0):
    """A soldier's legs and hips still standing, cut through at the waist."""
    R = rot(yaw)
    pos = np.asarray(pos, float)
    pel = pos + np.array([0, 0, 0.98])
    for e in (-1, 1):
        hip = pel + R @ np.array([0, e * 0.1, 0])
        kn = pos + R @ np.array([0.03 * e, e * 0.12, 0.55])
        ft = pos + R @ np.array([0.0, e * 0.14, 0.06])
        S.add(rcone(hip, kn, 0.085, 0.075), "uniform", 0.01)
        S.add(rcone(kn, ft, 0.075, 0.065), "uniform", 0.01)
        S.add(ellipsoid(ft + R @ np.array([0.05, 0, 0]), (0.13, 0.065, 0.065), R), "gun", 0.01)
    S.add(ellipsoid(pel, (0.15, 0.17, 0.12)), "uniform", 0.02)
    S.add(ellipsoid(pel + np.array([0, 0, 0.1]), (0.13, 0.15, 0.05)), "flesh", 0.02, (0.02, 30, seed))
    S.add(rcone(pel + np.array([0, 0, 0.08]), pel + np.array([0, 0, 0.2]), 0.025, 0.02), "bone", 0.0)
    return pel + np.array([0, 0, 0.12])


def entrails(S, a, b, seed=0):
    """A loop of guts hanging from a to b."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    pts = [a + (b - a) * t + np.array([np.sin(t * 9 + seed) * 0.08, np.cos(t * 7 + seed) * 0.08, -0.25 * np.sin(t * np.pi)])
           for t in np.linspace(0, 1, 9)]
    S.chain(pts, [0.05] * 9, "flesh", 0.03)
