"""HOWLER (Fungal Horror, mid tier, terror and detection). Spec: horse-sized; a cluster of tall hollow fungal pipes,
like organ pipes flared at the top, with the control glow pulsing deep inside; slow creep on a skirt of
root-tendrils; a shriek that panics infantry, breaks morale and ruins aim (no direct damage); weak, stays back; the
pipes crack and wheeze out; Listen: picks up vibration and spots hidden and cloaked units."""
import numpy as np

from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rcone, rot, veins


def build(pose="idle", seed=81):
    S = Sculpt((-2.6, -2.6, -0.05), (3.8 if pose == "attack" else 3.0, 2.6, 3.8), 0.016)
    dead = pose == "death"
    S.add(ellipsoid((0, 0, 0.42), (0.85, 0.8, 0.5)), "fungus", 0.0, (0.05, 3.0, seed))
    # Skirt of root-tendrils.
    for i in range(16):
        a = 2 * np.pi * i / 16 + (hn(i, 1, seed) - 0.5) * 0.3
        d = np.array([np.cos(a), np.sin(a), 0])
        nrm = np.array([-d[1], d[0], 0])
        ln = 1.0 + 0.6 * hn(i, 2, seed)
        b = d * 0.55 + (0, 0, 0.25)
        pts = [b] + [b + d * ln * k / 5 + nrm * np.sin(k * 1.3 + i) * 0.12 * k / 5 + (0, 0, 0.12 * (1 - k / 5) - 0.2 * k / 5 + 0.02)
                     for k in range(1, 6)]
        pts[-1][2] = 0.03
        S.chain(pts, list(np.linspace(0.16, 0.035, 6)), "root", 0.05, (0.015, 8, seed + 10 + i))
    # The pipes.
    spec = [(0.0, 0.0, 2.9, 0.25), (0.35, 0.3, 2.3, 0.2), (-0.3, 0.38, 2.5, 0.21), (0.32, -0.36, 2.1, 0.19),
            (-0.4, -0.3, 1.8, 0.18), (0.05, 0.5, 1.6, 0.15), (-0.05, -0.55, 1.5, 0.15)]
    mouths = []
    for i, (x, y, h, r) in enumerate(spec):
        base = np.array([x, y, 0.55])
        lean = np.array([x * 0.25, y * 0.25, 1.0])
        if pose == "special":
            lean = np.array([1.2 + x * 0.2, y * 0.4, 0.5])
        if dead:
            h *= 0.45 + 0.3 * hn(i, 3, seed)
            lean = np.array([x * 1.6 + 0.2, y * 1.6, 0.6])
        lean /= np.linalg.norm(lean)
        top = base + lean * h
        if pose == "special":
            top = base + np.array([0.0, 0, h * 0.6]) + np.array([h * 0.55, y * 0.3, -h * 0.05])
        ctrl = base + np.array([0, 0, h * 0.5])
        pts = bez(base, ctrl, ctrl, top, 6)
        dirn = (pts[-1] - pts[-2]) / np.linalg.norm(pts[-1] - pts[-2])
        S.chain(list(pts), list(np.linspace(r * 1.15, r, 7)), "fungus", 0.05, (0.025, 6, seed + 30 + i))
        fl = 1.0 if pose != "attack" else 1.35
        S.add(rcone(top - dirn * 0.12, top + dirn * 0.22, r, r * 1.65 * fl), "fungus", 0.04, (0.015, 10, seed + 40 + i))
        S.add(rcone(top - dirn * h * 0.7, top - dirn * 0.02, r * 0.45, r * 0.62), "flesh_dk", 0.02, None, "c")
        S.add(rcone(top - dirn * 0.02, top + dirn * 0.3, r * 0.62, r * 1.38 * fl), "flesh_dk", 0.02, None, "c")
        S.add(ellipsoid(top - dirn * (0.35 + 0.2 * h), (r * 0.45,) * 3), "glow", 0.03)
        for k in range(12):   # teeth around the inner lip
            a = 2 * np.pi * k / 12
            u = np.cross(dirn, [0, 0, 1.0]) if abs(dirn[2]) < 0.9 else np.array([1.0, 0, 0])
            u /= np.linalg.norm(u)
            v = np.cross(dirn, u)
            rr = r * 1.38 * fl
            b0 = top + dirn * 0.18 + (u * np.cos(a) + v * np.sin(a)) * rr
            tp = top + dirn * 0.05 + (u * np.cos(a) + v * np.sin(a)) * rr * 0.55
            S.chain([b0, tp], [0.03, 0.004], "bone", 0.01)
        mouths.append((top, dirn, r))
        if pose == "attack":
            burst(S, top + dirn * 0.7, 0.45, 8, seed + 50 + i)
    # Stalks and glow pores at the base.
    for i in range(5):
        a = 2 * np.pi * i / 5 + 0.4
        stalk(S, (np.cos(a) * 0.62, np.sin(a) * 0.55, 0.6), (np.cos(a), np.sin(a), 1.2), 0.35 + 0.2 * hn(i, 60, seed),
              seed, i, "fungus", "spore", 0.05, 0.06, i == 1)
    pores(S, [np.array([np.cos(i * 1.3) * 0.7, np.sin(i * 1.3) * 0.62, 0.55 + 0.1 * hn(i, 70, seed)]) for i in range(9)], 0.035, 0.06, seed)
    if dead:
        burst(S, (0.2, 0, 1.0), 1.0, 26, seed + 80)

    if pose == "attack":
        from blight_gore import soldier, splat, spray
        for k, (pos, yaw, ps) in enumerate((((2.15, -0.75, 0.0), -0.6, "head_clutch"), ((2.55, 0.65, 0.0), 0.4, "kneel_choke"),
                                            ((2.95, -0.15, 0.0), 0.2, "supine"))):
            w = soldier(S, pos, yaw, ps, rifle=False, seed=seed + k)
            for e in (-1, 1):
                spray(S, w["head"] + rot(yaw) @ np.array([0, e * 0.1, 0.0]), rot(yaw) @ np.array([0.1, e * 1.0, 0.3]), 8, 0.8, seed + 40 + k * 2 + e, 0.03)
            spray(S, w["head"] + rot(yaw) @ np.array([0.1, 0, -0.05]), rot(yaw) @ np.array([1.0, 0, -0.3]), 10, 1.0, seed + 60 + k, 0.03)
            splat(S, np.array(pos) + rot(yaw) @ np.array([0.35, 0, 0]), 0.4, 0.3, seed + 70 + k)
    def paint(V):
        p = V["p"]
        rings = (np.sin(p[:, 2] * 22 + fbm(p[:, 0], p[:, 1], p[:, 2], 3, 2, seed) * 4) > 0.78) & np.isin(V["mat"], ["fungus"]) & (p[:, 2] > 0.8)
        blend(V, rings * 0.75, "flesh")
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.8, 3, seed + 2) - 0.58) * 4, 0, 1) * (p[:, 2] < 1.3)
        blend(V, crust * np.isin(V["mat"], ["fungus", "root"]) * 0.85, "black")
        veins(V, ["fungus"], 2.4, 0.88, "flesh", seed + 3)

    return S, paint
