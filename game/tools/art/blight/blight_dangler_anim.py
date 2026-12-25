"""DANGLER frame builder for the handoff (derived from the approved concept model blight_dangler.py, squid redesign
2026-12-12). Frame params:
    c (mantle centre), pitch, roll, yaw (mantle tilt), fin (fin ripple, rad), glow (eyes lit),
    arms: "hang" (dangling, swaying with phase) | "trail" (streaming behind) | "spread" (splayed to the ground around it) |
          "up" (raised, ready to slam) | "tuck" (curled up round the head), phase,
    skip [k] arms not drawn in the ring (used by an attack), reach [((x, y, z), r0)] arms thrown to points (club tips),
    coils [((x, y, z), radius, turns, height)] an arm wound round a target, sweep (None | 0..1 an arm sweeping through a
    squad), feed [(x, y, z)] feeding tentacles drawing a target up to the beak, acid (None | (x, y) siphon spray target),
    fx, fxseed, high, far."""
import numpy as np

import blight_animfx
from blight_common import stalk
from blight_dangler import arm
from blight_flyers import paint
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone, rot

DEF = {"c": (-0.4, 0.0, 7.0), "pitch": -0.32, "roll": 0.0, "yaw": 0.0, "fin": 0.0, "glow": True, "arms": "hang", "phase": 0.0, "skip": [],
       "reach": [], "coils": [], "sweep": None, "feed": [], "acid": None, "fx": [], "fxseed": 0, "high": 12.4, "far": 5.4}


def build_frame(P_in, seed=541):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-5.6, -5.4, -0.05), (max(5.4, P["far"]), 5.4, P["high"]), 0.03)
    R = rot(P["yaw"], P["pitch"], P["roll"])
    c = np.array(P["c"], float)
    up = R @ np.array([0, 0, 1.0])
    S.add(ellipsoid(c, (1.35, 1.35, 3.0), R), "black", 0.0, (0.1, 1.2, seed))
    S.add(rcone(c + up * 2.2, c + up * 5.0, 1.0, 0.04), "black", 0.3, (0.05, 2.0, seed + 1))
    for s in (-1, 1):
        f = c + up * 2.0 + R @ np.array([0, s * 1.45, 0])
        Rf = R @ rot(0, 0.0, s * (0.12 + P["fin"]))
        S.add(ellipsoid(f, (0.1, 1.55, 1.15), Rf), "black_hi", 0.2, (0.07, 4.0, seed + 2 + s))
        for k in range(4):
            q = f + up * (0.7 - 0.45 * k) + Rf @ np.array([0, s * (1.3 + 0.12 * (k % 2)), 0])
            S.add(rcone(q, q + Rf @ np.array([0, s * 0.45, -0.25]), 0.08, 0.005), "black_hi", 0.0)
    head = c - up * 3.4
    S.add(ellipsoid(head, (1.35, 1.35, 1.0), R), "black", 0.4, (0.06, 2.0, seed + 4))
    for s in (-1, 1):
        e = head + R @ np.array([0.65, s * 1.05, 0.15])
        S.add(ellipsoid(e, (0.5, 0.5, 0.5)), "gun", 0.05)
        for k in range(10):
            a = 6.28 * k / 10
            S.add(ellipsoid(e + R @ np.array([np.cos(a) * 0.12, s * 0.42, np.sin(a) * 0.42]), (0.08, 0.08, 0.08)), "glow" if P["glow"] else "flesh_dk", 0.0)
    siphon = head + R @ np.array([-0.9, 0.6, -0.2])
    S.add(rcone(siphon, siphon + R @ np.array([-0.5, 0.2, -0.4]), 0.32, 0.22), "black_hi", 0.1)
    for i in range(5):
        stalk(S, c + up * (0.6 + 0.5 * i) + R @ np.array([-1.1, (i - 2) * 0.3, 0]), R @ np.array([-1.0, (i - 2) * 0.3, 0.3]), 1.0, seed, i,
              "black_hi", "ychitin", 0.13, 0.0)
    for k in range(6):   # control-glow pores down the mantle (team mask)
        S.add(ellipsoid(c + up * (1.6 - 0.8 * k) + R @ np.array([1.28, (k % 2 - 0.5) * 0.8, 0]), (0.15, 0.15, 0.12)), "glow" if P["glow"] else "flesh_dk", 0.03)
    beak = head - up * 1.05
    for e in (-1, 1):
        S.add(rcone(beak + R @ np.array([e * 0.2, 0, 0.2]), beak + R @ np.array([e * 0.05, 0, -0.45]), 0.32, 0.03), "black_hi", 0.03)
    for k in range(14):
        a = 6.28 * k / 14
        q = beak + R @ np.array([np.cos(a) * 0.55, np.sin(a) * 0.55, 0.15])
        S.add(rcone(q, q + R @ np.array([-np.cos(a) * 0.3, -np.sin(a) * 0.3, -0.12]), 0.06, 0.005), "bone", 0.0)
    ph = P["phase"] * 6.28
    for k in range(8):
        if k in P["skip"]:
            continue
        a = 6.28 * k / 8 + 0.2
        b = head + R @ np.array([np.cos(a) * 0.9, np.sin(a) * 0.9, -0.6])
        mode = P["arms"]
        if mode == "spread":
            end = np.array([b[0] + np.cos(a) * 3.0, b[1] + np.sin(a) * 3.0, 0.15])
        elif mode == "trail":
            end = np.array([b[0] - 2.6 + 0.3 * np.cos(a), b[1] + np.sin(a) * 1.1 + 0.25 * np.sin(ph + k), max(0.6, b[2] - 1.2 + 0.4 * np.sin(ph + k * 1.3))])
        elif mode == "up":
            end = b + np.array([np.cos(a) * 1.6, np.sin(a) * 1.6, 1.2 + 0.5 * hn(k, 6, seed)])
        elif mode == "tuck":
            end = b + np.array([np.cos(a) * 0.9, np.sin(a) * 0.9, 0.4])
        else:
            end = np.array([b[0] + np.cos(a) * 1.0 + 0.25 * np.sin(ph + k), b[1] + np.sin(a) * 1.0 + 0.2 * np.cos(ph + k * 0.7),
                            max(0.6, b[2] - 2.6 + 1.6 * hn(k, 5, seed) * 0.6 + 0.3 * np.sin(ph + k * 1.3))])
        arm(S, b, end - b, np.linalg.norm(end - b), 0.3, seed + 10 + k, end=end)
    for j, (tg, r0) in enumerate(P["reach"]):
        tg = np.asarray(tg, float)
        b = head + R @ np.array([0.8, (j % 2 * 2 - 1) * 0.4, -0.8])
        arm(S, b, tg - b, np.linalg.norm(tg - b), r0, seed + 30 + j, end=tg)
        S.add(ellipsoid(tg, (0.38, 0.28, 0.28)), "black", 0.08)
    for j, (tg, rad, turns, h) in enumerate(P["coils"]):
        tg = np.asarray(tg, float)
        b = head + R @ np.array([0.9, (0.5 if j == 0 else -0.6), -0.8])
        top = tg + np.array([0, 0, h * 0.5 + 0.15])
        pts = [b + (top - b) * t for t in np.linspace(0, 1, 6)]
        n = max(4, int(8 * turns))
        for k in range(n):
            t = k / (n - 1)
            a = t * 6.28 * turns
            pts.append(tg + np.array([np.cos(a) * rad, np.sin(a) * rad * 0.8, h * 0.5 - h * t]))
        S.chain(pts, list(np.linspace(0.3, 0.11, len(pts))), "black", 0.03)
    if P["sweep"] is not None:
        b = head + R @ np.array([0.9, 0.4, -0.8])
        pts = bez(b, b + np.array([1.0, 1.8, -1.6]), np.array([3.4, 1.0, 0.8]), np.array([3.8, -1.6, 0.6]), 10)
        n = max(3, int(round(10 * P["sweep"])) + 1)
        S.chain(list(pts[:n]), list(np.linspace(0.32, 0.12, 11))[:n], "black", 0.04)
    for j, tg in enumerate(P["feed"]):
        tg = np.asarray(tg, float)
        b = beak + R @ np.array([0.4, (j * 2 - 1) * 0.35, -0.1])
        arm(S, b, tg - b, np.linalg.norm(tg - b), 0.2, seed + 40 + j, end=tg, hooks=True)
        S.add(ellipsoid(tg, (0.3, 0.22, 0.22)), "black", 0.06)
    if P["acid"] is not None:
        ax, ay = P["acid"]
        tgt = np.array([ax, ay, 0.2])
        for k in range(18):
            q = siphon + (tgt - siphon) * (k / 18) + np.array([0, 0, -0.3 * np.sin(k / 18 * 3.14)])
            S.add(ellipsoid(q, (0.08, 0.08, 0.11)), "slurry", 0.0)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])
    return S, paint(seed, "elite")
