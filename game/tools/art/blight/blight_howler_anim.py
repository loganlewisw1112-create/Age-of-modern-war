"""HOWLER frame builder for the handoff (derived from the approved concept model blight_howler.py).
Frame params: z, dx (body), lean (lx, ly) extra lean of every pipe, sway (amplitude) and phase (per-pipe sway phase),
flare (mouth flare), bend (0..1 Listen: pipes bend down to the ground), huddle (0..1 pipes pull together and shorten),
crack (0..1 death: pipes crack, shorten and topple outward), ripple (skirt tendril wave phase), reach (skirt reach
forward, m), shriek (0..1 sound-burst rings at the mouths), fx (blight_animfx effects)."""
import numpy as np

import blight_animfx
from blight_common import burst, stalk
from blight_sdf import Sculpt, bez, blend, ellipsoid, fbm, hn, rcone, rot, veins

DEF = {"z": 0.0, "dx": 0.0, "lean": (0.0, 0.0), "sway": 0.0, "phase": 0.0, "flare": 1.0, "bend": 0.0, "huddle": 0.0,
       "crack": 0.0, "ripple": 0.0, "reach": 0.0, "shriek": 0.0, "fx": [], "fxseed": 0}
SPEC = [(0.0, 0.0, 2.9, 0.25), (0.35, 0.3, 2.3, 0.2), (-0.3, 0.38, 2.5, 0.21), (0.32, -0.36, 2.1, 0.19),
        (-0.4, -0.3, 1.8, 0.18), (0.05, 0.5, 1.6, 0.15), (-0.05, -0.55, 1.5, 0.15)]


def _unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def build_frame(P_in, seed=81):
    P = dict(DEF)
    P.update(P_in)
    S = Sculpt((-2.8 + min(P["dx"], 0), -2.8, -0.05), (4.4, 2.8, 4.0), 0.016)
    t = np.array([P["dx"], 0.0, P["z"]])
    cr = P["crack"]
    S.add(ellipsoid(t + (0, 0, 0.42), (0.85, 0.8, 0.5 - 0.1 * cr)), "fungus", 0.0, (0.05, 3.0, seed))
    # Skirt of root-tendrils (ripples with P["ripple"] when creeping).
    for i in range(16):
        a = 2 * np.pi * i / 16 + (hn(i, 1, seed) - 0.5) * 0.3
        d = np.array([np.cos(a), np.sin(a), 0])
        nrm = np.array([-d[1], d[0], 0])
        ln = 1.0 + 0.6 * hn(i, 2, seed) + P["reach"] * max(0.0, np.cos(a))
        b = t + d * 0.55 + (0, 0, 0.25)
        pts = [b]
        for k in range(1, 6):
            wv = np.sin(k * 1.3 + i + P["ripple"] * 2 * np.pi) * 0.12 * k / 5
            lift = 0.1 * max(0.0, np.sin(P["ripple"] * 2 * np.pi + a * 2 + k * 0.9)) * (P["ripple"] != 0.0)
            pts.append(b + d * ln * k / 5 + nrm * wv + (0, 0, 0.12 * (1 - k / 5) - 0.2 * k / 5 + 0.02 + lift))
        pts[-1][2] = 0.03
        pts[0][2] = max(pts[0][2], 0.05)
        S.chain(pts, list(np.linspace(0.16, 0.035, 6)), "root", 0.05, (0.015, 8, seed + 10 + i))
    # Glow pores on the base mound (signature 1 / team mask), placed before the pipes cover it.
    xy = [(t[0] + np.cos(2.4 * i + 0.3) * (0.55 + 0.25 * hn(i, 70, seed)), np.sin(2.4 * i + 0.3) * (0.5 + 0.25 * hn(i, 71, seed))) for i in range(12)]
    blight_animfx.surface_glow(S, xy, 0.06, 0.085, seed + 5, zmin=0.2)
    # The pipes.
    hud = P["huddle"]
    for i, (x, y, h, r) in enumerate(SPEC):
        x2, y2 = x * (1 - 0.35 * hud), y * (1 - 0.35 * hud)
        base = t + np.array([x2, y2, 0.55 - 0.1 * cr])
        sw = P["sway"] * np.array([np.sin(P["phase"] * 2 * np.pi + i * 1.7), np.cos(P["phase"] * 2 * np.pi + i * 2.3) * 0.6, 0])
        hh = h * (1 - 0.15 * hud) * (1 - cr * (0.55 - 0.3 * hn(i, 3, seed)))
        lean_n = _unit(np.array([x2 * 0.25 * (1 - hud) - x * 0.1 * hud + P["lean"][0], y2 * 0.25 * (1 - hud) - y * 0.1 * hud + P["lean"][1], 1.0]) + sw)
        top_n = base + lean_n * hh
        top_l = base + np.array([hh * 0.55, y2 * 0.3, hh * 0.55])
        top_d = base + _unit(np.array([x * 1.6 + 0.2, y * 1.6, 0.6])) * hh
        top = top_n * (1 - P["bend"]) + top_l * P["bend"]
        top = top * (1 - cr) + top_d * cr
        ctrl = base + np.array([0, 0, hh * 0.5])
        pts = bez(base, ctrl, ctrl, top, 6)
        dirn = _unit(pts[-1] - pts[-2])
        S.chain(list(pts), list(np.linspace(r * 1.15, r, 7)), "fungus", 0.05, (0.025, 6, seed + 30 + i))
        fl = P["flare"] * (1 - 0.4 * cr)
        S.add(rcone(top - dirn * 0.12, top + dirn * 0.22, r, r * 1.65 * fl), "fungus", 0.04, (0.015, 10, seed + 40 + i))
        S.add(rcone(top - dirn * hh * 0.7, top - dirn * 0.02, r * 0.45, r * 0.62), "flesh_dk", 0.02, None, "c")
        S.add(rcone(top - dirn * 0.02, top + dirn * 0.3, r * 0.62, r * 1.38 * fl), "flesh_dk", 0.02, None, "c")
        S.add(ellipsoid(top - dirn * (0.35 + 0.2 * hh), (r * 0.45,) * 3), "glow", 0.03)
        u = np.cross(dirn, [0, 0, 1.0]) if abs(dirn[2]) < 0.9 else np.array([1.0, 0, 0])
        u = _unit(u)
        v = np.cross(dirn, u)
        for k in range(12):   # teeth around the inner lip
            a = 2 * np.pi * k / 12
            rr = r * 1.38 * fl
            b0 = top + dirn * 0.18 + (u * np.cos(a) + v * np.sin(a)) * rr
            tp = top + dirn * 0.05 + (u * np.cos(a) + v * np.sin(a)) * rr * 0.55
            S.chain([b0, tp], [0.03, 0.004], "bone", 0.01)
        if cr < 0.5:
            for k in range(6):   # the glow pulsing in the throat, seen as a ring just inside the lip
                a = 2 * np.pi * k / 6 + i
                S.add(ellipsoid(top - dirn * 0.06 + (u * np.cos(a) + v * np.sin(a)) * r * 0.62, (0.045,) * 3), "glow", 0.01)
        if cr > 0:
            for k in range(2):   # cracks split the pipe walls
                q = base + (top - base) * (0.35 + 0.3 * k)
                S.add(ellipsoid(q + u * r * 0.9, (0.05, 0.05, 0.22 * cr), rot(0, 0.0, 0.2 * k)), "flesh_dk", 0.01, None, "c")
        if P["shriek"] > 0:
            o = top + dirn * (0.4 + 0.5 * P["shriek"])
            for k in range(10):   # the shriek: a ring of spore-dust thrown off the mouth
                a = 2 * np.pi * k / 10 + i * 0.5
                rr = r * (1.6 + 2.2 * P["shriek"])
                S.add(ellipsoid(o + (u * np.cos(a) + v * np.sin(a)) * rr, (0.05 + 0.02 * hn(k, i, seed),) * 3), "spore", 0.0)
    for i in range(5):
        a = 2 * np.pi * i / 5 + 0.4
        stalk(S, t + (np.cos(a) * 0.62, np.sin(a) * 0.55, 0.6 - 0.1 * cr), (np.cos(a), np.sin(a), 1.2), 0.35 + 0.2 * hn(i, 60, seed),
              seed, i, "fungus", "spore", 0.05, 0.06, i == 1)
    blight_animfx.apply(S, P["fx"], seed + P["fxseed"])

    def paint(V):
        p = V["p"]
        rings = (np.sin(p[:, 2] * 22 + fbm(p[:, 0], p[:, 1], p[:, 2], 3, 2, seed) * 4) > 0.78) & np.isin(V["mat"], ["fungus"]) & (p[:, 2] > 0.8)
        blend(V, rings * 0.75, "flesh")
        crust = np.clip((fbm(p[:, 0], p[:, 1], p[:, 2], 1.8, 3, seed + 2) - 0.58) * 4, 0, 1) * (p[:, 2] < 1.3)
        blend(V, crust * np.isin(V["mat"], ["fungus", "root"]) * 0.85, "black")
        veins(V, ["fungus"], 2.4, 0.88, "flesh", seed + 3)

    return S, paint
