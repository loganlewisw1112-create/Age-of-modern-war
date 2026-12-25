import numpy as np
from blight_lashers import core, knot, paint, soldier_kill, tentacle, _rot_to
from blight_sdf import Sculpt, ellipsoid, hn, rbox, rcone, rot

def build(pose="idle", seed=421):
    S = Sculpt((-2.8, -2.8, -0.05), (3.6 if pose == "attack" else 2.8, 2.8, 3.0), 0.014)
    c = np.array([0, 0, 1.1]) if pose != "death" else np.array([0, 0, 0.4])
    core(S, c, (0.5, 0.45, 0.42), seed, glow=pose != "death")
    spin = pose in ("attack", "special")
    for k in range(10):
        a = 6.28 * k / 10
        pts = []
        for i in range(10):
            t = i / 9
            ang = a + t * (1.4 if spin else 0.5)
            rr = 0.4 + 1.6 * t
            z = c[2] + (np.sin(t * 3 + k) * 0.3 if not spin else 0.15 * np.sin(k)) - (0.9 * t if pose == "death" else 0)
            pts.append(np.array([np.cos(ang) * rr, np.sin(ang) * rr, max(z, 0.08)]))
        S.chain(pts, list(np.linspace(0.08, 0.03, 10)), "black", 0.03)
        for i in range(2, 10, 2):
            d = pts[min(i + 1, 9)] - pts[i - 1]
            d /= np.linalg.norm(d)
            S.add(ellipsoid(pts[i], (0.22, 0.09, 0.012), _rot_to(d, np.array([0, 0, 1.0]))), "bone", 0.0)
    knot(S, c, None, 1.2, 0.08, 6, seed + 30, legs=6, curl=0.4)
    if pose == "attack":
        from blight_gore import limb, lower_body, soldier, spray, splat
        for j, (p, y) in enumerate((((2.2, -0.7, 0.0), 0.4), ((2.4, 0.9, 0.0), -0.3))):
            cut = lower_body(S, p, y, seed + 100 + j)
            spray(S, cut, (0.5, (j * 2 - 1) * 0.5, 0.7), 14, 1.6, seed + 110 + j, 0.04)
        soldier(S, (3.2, -0.2, 0.35), 0.6, "fall_back", -1.1, 0.4, legs=False, seed=seed + 120)
        limb(S, (2.9, 1.6, 0.07), (3.3, 1.9, 0.06), 0.06)
        splat(S, (2.6, 0.0, 0.0), 1.4, 1.2, seed + 130)
    return S, paint(seed)
