"""Shared War-bug parts: segmented chitin bodies with fungus bursting through the seams, jointed spiny legs with
claws, mandibles, glossy eyes, and the chitin paint (white fungus cracks; black patches for mid tier; molten
veins for elite)."""
import numpy as np

from blight_sdf import blend, ellipsoid, fbm, hn, rcone, ridged, veins


def fungus_burst(S, p, n, r, seed, rim=True):
    p = np.asarray(p, float)
    if rim:
        S.add(ellipsoid(p, (r * 1.05, r * 1.05, r * 0.7)), "flesh", r * 0.3, (r * 0.2, 6 / max(r, 0.05), seed + 99))
    for i in range(n):
        o = (np.array([hn(i, 1, seed), hn(i, 2, seed), hn(i, 3, seed) * 0.8 + 0.1]) - 0.5) * r * 1.6
        rr = r * (0.35 + 0.45 * hn(i, 4, seed))
        S.add(ellipsoid(p + o, (rr, rr, rr * 0.85)), "fungus", rr * 0.4, (rr * 0.2, 6 / max(rr, 0.05), seed + i))


def segments(S, centers, radii, mat, seed, burst=True, k=0.05, R=None):
    for i, (c, r) in enumerate(zip(centers, radii)):
        S.add(ellipsoid(c, r, R), mat, k, (min(r) * 0.06, 3.0 / max(min(r), 0.1), seed + i))
    if burst:
        for i, (c, r) in enumerate(zip(centers, radii)):
            for j in range(4):
                th = 0.6 + 1.9 * hn(i, j, seed + 7)
                ph = 0.4 + 2.3 * hn(i, j + 10, seed + 7)
                q = np.asarray(c) + np.array([-r[0] * np.cos(th), r[1] * np.sin(th) * np.cos(ph), r[2] * np.sin(th) * np.sin(ph)]) * 0.95
                fungus_burst(S, q, 4, min(r) * (0.16 + 0.1 * hn(i, j + 20, seed)), seed + 200 + i * 7 + j)
        for i in range(len(centers) - 1):
            m = (np.asarray(centers[i]) + np.asarray(centers[i + 1])) / 2
            rr = min(min(radii[i]), min(radii[i + 1]))
            for e in (-1, 0, 1):
                fungus_burst(S, m + np.array([0, e * rr * 0.75, rr * (0.85 if e == 0 else 0.5)]), 4, rr * 0.28, seed + 30 + i * 3 + e)


def leg(S, hip, knee, foot, r, mat, seed, spines=True, claw="root_dk"):
    hip, knee, foot = (np.asarray(v, float) for v in (hip, knee, foot))
    S.add(rcone(hip, knee, r, r * 0.8), mat, 0.03, (r * 0.12, 8, seed))
    S.add(ellipsoid(knee, (r * 0.95,) * 3), mat, 0.02)
    S.add(rcone(knee, foot, r * 0.78, r * 0.38), mat, 0.02, (r * 0.1, 9, seed + 1))
    d = foot - knee
    d /= np.linalg.norm(d)
    h = np.array([d[0], d[1], 0.0])
    h = h / max(np.linalg.norm(h), 1e-3)
    S.add(rcone(foot, foot + h * r * 2.4 + np.array([0, 0, -r * 0.4]), r * 0.38, r * 0.06), claw, 0.0)
    if spines:
        side = np.cross(d, [0, 0, 1.0])
        side = side / max(np.linalg.norm(side), 1e-3)
        for k in range(3):
            p = knee + (foot - knee) * (0.2 + 0.25 * k)
            s = side if k % 2 else -side
            S.add(rcone(p, p + s * r * 1.5 + np.array([0, 0, r * 0.5]), r * 0.2, r * 0.02), claw, 0.0)


def mandibles(S, base, fwd, length, r, mat, open_=0.3):
    base, fwd = np.asarray(base, float), np.asarray(fwd, float)
    fwd = fwd / np.linalg.norm(fwd)
    side = np.cross([0, 0, 1.0], fwd)
    side /= np.linalg.norm(side)
    for e in (-1, 1):
        b = base + side * e * r * 2.2
        m = b + fwd * length * 0.55 + side * e * length * (0.25 + open_ * 0.3)
        t = b + fwd * length + side * e * length * (0.02 + open_ * 0.35) - side * e * length * 0.15
        S.chain([b, m, t], [r, r * 0.7, r * 0.08], mat, r * 0.3)
        for k in range(3):
            p = b + (m - b) * (0.5 + 0.25 * k) if k < 2 else m + (t - m) * 0.4
            S.add(rcone(p, p - side * e * r * 1.6 + fwd * r * 0.3, r * 0.28, r * 0.03), "bone", 0.0)


def eyes(S, c, fwd, r, n=3, mat="gun"):
    c, fwd = np.asarray(c, float), np.asarray(fwd, float) / np.linalg.norm(fwd)
    side = np.cross([0, 0, 1.0], fwd)
    side /= np.linalg.norm(side)
    for e in (-1, 1):
        for k in range(n):
            p = c + side * e * (r * 2.2 + k * r * 0.9) + np.array([0, 0, r * (0.5 - k * 0.6)])
            S.add(ellipsoid(p, (r * (1.0 - 0.2 * k),) * 3), mat, 0.01)


def paint_chitin(V, tier, seed, base="ychitin"):
    p = V["p"]
    if tier == "elite":
        veins(V, ["black", "black_hi"], 1.5, 0.9, "molten", seed + 1, glow=True)
        veins(V, ["black"], 3.6, 0.94, "molten_hot", seed + 2, glow=True)
        veins(V, ["black"], 2.3, 0.95, "fungus", seed + 5)
        return
    grooves = ridged(p[:, 0], p[:, 1], p[:, 2], 3.2, seed + 6)
    blend(V, np.clip((grooves - 0.86) * 7, 0, 1) * np.isin(V["mat"], [base]) * 0.8, "root_dk")
    mot = fbm(p[:, 0], p[:, 1], p[:, 2], 2.4, 3, seed + 7)
    blend(V, np.clip((mot - 0.55) * 3, 0, 1) * np.isin(V["mat"], [base]) * 0.55, "root")
    veins(V, [base], 2.0, 0.85, "fungus", seed + 1)
    veins(V, [base], 4.4, 0.92, "flesh", seed + 2)
    if tier == "mid":
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.4, 3, seed + 3) - 0.58) * 4, 0, 1)
        blend(V, crust * np.isin(V["mat"], [base]) * 0.85, "black")


def _frame(n):
    n = np.asarray(n, float) / np.linalg.norm(n)
    u = np.cross(n, [0, 0, 1.0])
    if np.linalg.norm(u) < 0.2:
        u = np.cross(n, [1.0, 0, 0])
    u /= np.linalg.norm(u)
    return n, u, np.cross(n, u)


def face(S, c, n, r, scream=0.6, glow=False):
    """A human face fused into chitin: sunken eye sockets, nose, mouth stretched open."""
    from blight_sdf import ellipsoid as el
    c = np.asarray(c, float)
    n, u, v = _frame(n)
    S.add(el(c, (r, r, r)), "deadskin", r * 0.4)
    for e in (-1, 1):
        S.add(el(c + n * r * 0.85 + u * e * r * 0.38 + v * r * 0.25, (r * 0.2,) * 3), "flesh_dk", r * 0.05, None, "c")
    S.add(el(c + n * r * 0.95 + v * r * 0.02, (r * 0.12, r * 0.12, r * 0.12)), "deadskin", r * 0.05)
    mo = c + n * r * 0.85 - v * r * (0.4 + 0.1 * scream)
    S.add(el(mo, (r * 0.25, r * 0.18, r * (0.15 + 0.2 * scream))), "flesh_dk", r * 0.05, None, "c")
    if glow:
        S.add(el(mo - n * r * 0.1, (r * 0.12,) * 3), "glow", 0.0)


def hand(S, wrist, d, r):
    """A human hand used as a foot: palm down, fingers splayed and clawing the ground."""
    from blight_sdf import ellipsoid as el, rcone as rc
    wrist = np.asarray(wrist, float)
    d = np.asarray(d, float)
    d[2] = 0
    d /= np.linalg.norm(d)
    side = np.cross([0, 0, 1.0], d)
    palm = wrist + d * r * 1.2 + np.array([0, 0, -r * 0.3])
    S.add(el(palm, (r * 1.3, r * 1.1, r * 0.45)), "deadskin", r * 0.3)
    for k in range(4):
        b = palm + d * r * 1.1 + side * (k - 1.5) * r * 0.55
        m = b + d * r * 0.9 + np.array([0, 0, r * 0.3])
        tp = m + d * r * 0.8 + np.array([0, 0, -r * 0.6])
        S.chain([b, m, tp], [r * 0.22, r * 0.2, r * 0.15], "deadskin", r * 0.05)
        S.add(rc(tp, tp + d * r * 0.3 + np.array([0, 0, -r * 0.2]), r * 0.12, r * 0.02), "root_dk", 0.0)
    th = palm + side * r * 1.1
    S.chain([th, th + side * r * 0.6 + d * r * 0.5, th + side * r * 0.7 + d * r * 1.0 + np.array([0, 0, -r * 0.3])], [r * 0.22, r * 0.2, r * 0.15], "deadskin", r * 0.05)


def ribcage(S, c, fwd, up, r, n=5):
    """A human ribcage fused into a body, arcs of bone opening forward."""
    from blight_sdf import rcone as rc
    c, fwd, up = (np.asarray(x, float) for x in (c, fwd, up))
    fwd /= np.linalg.norm(fwd)
    up /= np.linalg.norm(up)
    side = np.cross(up, fwd)
    for k in range(n):
        z = c + up * (k - n / 2) * r * 0.32
        for e in (-1, 1):
            p0 = z - fwd * r * 0.3
            p1 = z + side * e * r * 0.75
            p2 = z + side * e * r * 0.55 + fwd * r * 0.6 - up * r * 0.1
            S.add(rc(p0, p1, r * 0.07, r * 0.06), "bone", 0.0)
            S.add(rc(p1, p2, r * 0.06, r * 0.04), "bone", 0.0)
    S.add(rc(c - up * r * 0.9 - fwd * r * 0.3, c + up * r * 0.9 - fwd * r * 0.3, r * 0.08, r * 0.08), "bone", 0.0)


def strand(S, a, b, sag=0.3, r=0.025):
    a, b = np.asarray(a, float), np.asarray(b, float)
    from blight_sdf import bez as bz
    m = (a + b) / 2 + np.array([0, 0, -sag])
    S.chain(list(bz(a, (a + m) / 2, (m + b) / 2, b, 5)), [r] * 6, "web", r * 0.3)


def cocoon(S, c, R, ln=1.0):
    from blight_sdf import ellipsoid as el
    c = np.asarray(c, float)
    S.add(el(c, (ln * 0.5, 0.26, 0.24), R), "web", 0.0, (0.03, 9, int(abs(c[0]) * 100) % 97))


def eye_cluster(S, c, fwd, r, n=8, seed=0):
    """A tight cluster of small glossy spider eyes: reads predatory, not cute."""
    from blight_sdf import ellipsoid as el
    c, fwd = np.asarray(c, float), np.asarray(fwd, float) / np.linalg.norm(fwd)
    side = np.cross([0, 0, 1.0], fwd)
    side /= np.linalg.norm(side)
    up = np.cross(fwd, side)
    for k in range(n):
        a = 2.4 * k
        q = c + side * np.cos(a) * r * (1.2 + 0.4 * (k % 3)) + up * np.sin(a) * r * 0.8
        S.add(el(q, (r * (0.35 + 0.25 * hn(k, 1, seed)),) * 3), "gun", 0.0)


def cracks(S, c, rad, n, seed, mat="slurry"):
    """Jagged glowing cracks over an ellipsoid surface (chains, not rings)."""
    from blight_sdf import rcone as rc
    c, rad = np.asarray(c, float), np.asarray(rad, float)
    for k in range(n):
        th = 0.4 + 2.3 * hn(k, 1, seed)
        ph = 6.28 * hn(k, 2, seed)
        prev = None
        for j in range(6):
            th2 = th + (hn(k, 10 + j, seed) - 0.5) * 0.5
            ph2 = ph + 0.25 * j
            d = np.array([-np.cos(th2), np.sin(th2) * np.cos(ph2), np.sin(th2) * np.sin(ph2)])
            q = c + d * rad * 1.0
            if prev is not None:
                S.add(rc(prev, q, 0.035, 0.03), mat, 0.0)
            prev = q
