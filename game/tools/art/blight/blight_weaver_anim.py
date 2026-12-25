"""WEAVER frame builder for the handoff (derived from the approved concept model blight_weaver.py).
Rig params (blight_bugrig; four leg pairs) plus: tilt (abdomen raise, rad: aims the spinneret), front (0..1 front leg pair
raised in a threat display), lines [((x, y, z), sag)] web lines shot from the spinneret to points, cocoons [(x, y, z, yaw,
pitch)], field (x, y, r) a web field spreading on the ground, webs (bool: the web strung between its legs),
dead (0..1 collapse into its own web)."""
import numpy as np

import blight_animfx
import blight_bugrig as rig
from blight_bug import cocoon, eyes, leg, paint_chitin, strand
from blight_common import stalk
from blight_sdf import Sculpt, ellipsoid, rot


def build_frame(P_in, seed=381):
    P = rig.params(P_in, {"tilt": 0.0, "front": 0.0, "lines": [], "cocoons": [], "field": None, "webs": True, "dead": 0.0})
    S = Sculpt((-5.8, -5.6, -0.05), (max(5.8, P.get("far", 5.8)), 5.6, 6.8), 0.032)
    dd = P["dead"]
    P2 = dict(P)
    P2["z"] = P["z"] - 1.6 * dd
    B, bp = rig.body(P2, (0.0, 0.0, 2.6))
    ceph = bp((1.1, 0, 2.6))
    Ra = B @ rot(0, 0.25 - P["tilt"], 0)
    abd = bp((-0.2, 0, 2.75)) + Ra @ np.array([-1.3, 0, 0.35])
    S.add(ellipsoid(ceph, (1.15, 1.05, 0.8), B), "black", 0.0, (0.06, 2.5, seed))
    S.add(ellipsoid(abd, (1.9, 1.7, 1.55), Ra), "black", 0.3, (0.08, 1.8, seed + 1))
    eyes(S, ceph + B @ np.array([1.0, 0, 0.35]), B @ np.array([1, 0, 0.2]), 0.1, 4, "gun")
    for e in (-1, 1):
        b = ceph + B @ np.array([1.0, e * 0.3, -0.35])
        S.chain([b, b + B @ np.array([0.35, 0, -0.3]), b + B @ np.array([0.2, -e * 0.1, -0.9])], [0.16, 0.12, 0.01], "black_hi", 0.02)
    feet = []
    for i in range(4):
        for s in (-1, 1):
            a = 1.05 - 0.62 * i
            hip = ceph + B @ np.array([-0.2 - 0.3 * i, s * 0.7, -0.2])
            kn = np.array([1.0 + np.cos(a) * 2.6 + P["dx"], s * (2.6 + 0.5 * np.sin(a)), 4.4 + P2["z"]])
            ft = rig.foot(P, i, s, (1.0 + np.cos(a) * 4.4, s * 4.4, 0.05))
            if i == 0 and P["front"] > 0:
                f = P["front"]
                kn = kn * (1 - f) + (hip + np.array([1.2, s * 1.2, 2.2])) * f
                ft = ft * (1 - f) + (hip + np.array([2.6, s * 1.3, 1.6])) * f
            if dd > 0:
                kn = kn * (1 - dd) + (hip + np.array([np.cos(a) * 0.9, s * 1.0, 0.6])) * dd
                ft = ft * (1 - dd) + (hip + np.array([np.cos(a) * 0.4, s * 0.6, 0.3])) * dd
            kn, ft = rig.fold(P, hip, kn, ft, s, 0.8, 0.8)
            leg(S, hip, kn, ft, 0.22, "black", seed + 10 + i * 2 + s, claw="black_hi")
            feet.append(ft)
    for i in range(5):
        stalk(S, abd + Ra @ np.array([-0.6 + 0.4 * i, 0.3 * (i - 2), 1.4]), Ra @ np.array([-0.3, 0.3 * (i - 2), 1.0]), 0.9, seed, i, "black_hi", "ychitin", 0.12, 0.16)
    for k in range(7):   # control-glow pores (team mask)
        S.add(ellipsoid(abd + Ra @ np.array([-1.2 + 0.4 * k, 0.55 * ((k % 2) * 2 - 1), 1.35 - 0.05 * abs(k - 3)]), (0.14, 0.14, 0.11)), "glow", 0.03)
    spin = abd + Ra @ np.array([-1.8, 0, -0.4])
    S.add(ellipsoid(spin, (0.25, 0.3, 0.25)), "flesh_dk", 0.08)
    S.add(ellipsoid(spin + Ra @ np.array([-0.15, 0, 0]), (0.12, 0.14, 0.12)), "glow", 0.02)
    if P["webs"] and dd < 0.5:
        for k in range(8):
            a, b = feet[k] + np.array([0, 0, 0.1]), feet[(k + 2) % 8] + np.array([0, 0, 0.1])
            strand(S, a + (np.array([0, 0, 2.5]) if k % 2 else 0), b, 0.4, 0.03)
            strand(S, spin, feet[k] * np.array([0.7, 0.7, 0]) + np.array([0, 0, 0.1]), 0.6, 0.025)
    if dd > 0.3:
        for k in range(10):
            a = 6.28 * k / 10
            strand(S, np.array([np.cos(a) * 1.5, np.sin(a) * 1.5, 0.1]), np.array([np.cos(a + 0.6) * 3.2, np.sin(a + 0.6) * 3.2, 0.1]), 0.05, 0.03)
    for (tx, ty, tz), sag in P["lines"]:
        strand(S, spin, np.array([tx, ty, tz]), sag, 0.035)
    for (cx, cy, cz, cyaw, cp) in P["cocoons"]:
        cocoon(S, np.array([cx, cy, cz]), rot(cyaw, cp, 0), 1.6)
    if P["field"] is not None:
        fx_, fy_, fr = P["field"]
        c = np.array([fx_, fy_, 0.1])
        for k in range(12):
            a = 6.28 * k / 12
            strand(S, c + np.array([np.cos(a), np.sin(a), 0]) * 0.3, c + np.array([np.cos(a), np.sin(a), 0]) * fr, 0.0, 0.03)
        for ring in (0.45, 0.75):
            for k in range(12):
                a, b = 6.28 * k / 12, 6.28 * (k + 1) / 12
                strand(S, c + np.array([np.cos(a), np.sin(a), 0]) * fr * ring, c + np.array([np.cos(b), np.sin(b), 0]) * fr * ring, 0.0, 0.025)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        paint_chitin(V, "elite", seed)

    return S, paint
