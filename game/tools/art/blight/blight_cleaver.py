"""CLEAVER (War-bug, weak, main battle line). Spec: horse-sized; a six-legged bug with two huge scythe forelimbs
and spore stalks along its spine; white fungus splits its chitin at the seams; fast skittering run that climbs
walls and rubble; scythes cut soldiers in half and pry open light vehicles; legs can be shot off; legs curl and
fungus erupts from the cracked shell when it dies; Endless: the bulk of Surge waves."""
import numpy as np

from blight_bug import eyes, fungus_burst, leg, mandibles, paint_chitin, segments
from blight_common import burst, pores, stalk
from blight_sdf import Sculpt, bez, ellipsoid, hn, rcone, rot


def build(pose="idle", seed=201):
    S = Sculpt((-2.4, -2.3, -0.05), (3.6 if pose == "attack" else 2.6, 2.3, 2.6), 0.015)
    dead = pose == "death"
    B = rot(0, 0.0 if not dead else 0.1, 0.0 if not dead else 1.2)
    t = np.array([0, 0, 0.0 if not dead else -0.35])
    bp = lambda v: B @ np.asarray(v, float) + t
    C = [bp(c) for c in ((0.3, 0, 1.05), (-0.3, 0, 1.0), (-0.8, 0, 0.95), (-1.22, 0, 0.88))]
    segments(S, C, [(0.5, 0.38, 0.34), (0.45, 0.42, 0.38), (0.42, 0.38, 0.34), (0.3, 0.26, 0.24)], "ychitin", seed, R=B)
    head = bp((0.88, 0, 1.15))
    S.add(ellipsoid(head, (0.27, 0.24, 0.22), B), "ychitin", 0.06, (0.015, 9, seed + 9))
    mandibles(S, head + B @ np.array([0.2, 0, -0.08]), B @ np.array([1, 0, -0.3]), 0.32, 0.05, "ychitin", 0.4 if pose == "attack" else 0.2)
    eyes(S, head + B @ np.array([0.18, 0, 0.08]), B @ np.array([1, 0, 0.1]), 0.045)
    fungus_burst(S, head + B @ np.array([-0.05, 0.12, 0.2]), 5, 0.1, seed + 11)
    # Scythe forelimbs with serrated inner edges.
    for s in (-1, 1):
        sh = bp((0.55, s * 0.3, 1.1))
        el = bp((0.8, s * 0.5, 1.8))
        tip = bp((1.4, s * 0.38, 0.85))
        if pose == "attack":
            el = bp((1.0, s * 0.45, 1.85)) if s < 0 else bp((1.15, s * 0.4, 1.35))
            tip = bp((1.95, s * 0.3, 1.6)) if s < 0 else bp((2.05, s * 0.2, 0.25))
        if dead:
            el, tip = bp((0.7, s * 0.6, 1.4)), bp((0.9, s * 0.3, 1.2))
        S.add(rcone(sh, el, 0.1, 0.08), "ychitin", 0.03)
        S.add(ellipsoid(el, (0.1, 0.1, 0.1)), "ychitin", 0.02)
        blade = bez(el, el + (tip - el) * 0.4 + np.array([0.15, 0, 0.12]), tip - (tip - el) * 0.15 + np.array([0.08, 0, 0]), tip, 6)
        S.chain(list(blade), [0.085, 0.08, 0.07, 0.055, 0.04, 0.022, 0.006], "bone", 0.02)
        for k in range(1, 6):
            p = blade[k]
            d = blade[k + 1] - blade[k - 1]
            d /= np.linalg.norm(d)
            inward = np.cross(d, np.array([0, s * 1.0, 0]))
            inward = inward / max(np.linalg.norm(inward), 1e-3)
            S.add(rcone(p, p - inward * 0.11 + d * 0.04, 0.025, 0.003), "bone", 0.0)
    # Four walking legs.
    for i, (hx, kx, fx) in enumerate(((0.15, 0.3, 0.55), (-0.35, -0.35, -0.45))):
        for s in (-1, 1):
            hip = bp((hx, s * 0.36, 0.95))
            knee = bp((kx, s * 1.0, 1.45))
            foot = np.array([fx, s * 1.35, 0.04]) if not dead else bp((kx * 0.5, s * 0.45, 0.45))
            if pose == "attack" and i == 1:
                foot = np.array([fx - 0.3, s * 1.3, 0.04])
            leg(S, hip, knee, foot, 0.07, "ychitin", seed + 20 + i * 2 + s)
    for i in range(5):
        x = -1.1 + i * 0.35
        stalk(S, bp((x, (hn(i, 1, seed) - 0.5) * 0.3, 1.35 - abs(x + 0.3) * 0.12)), B @ np.array([-0.3, (i - 2) * 0.15, 1.0]),
              0.35 + 0.25 * hn(i, 2, seed), seed, i, "fungus", "spore", 0.045, 0.06, i == 3)
    pores(S, [bp((-0.55 + 0.45 * k, (k % 2 - 0.5) * 0.6, 1.25)) for k in range(5)], 0.03, 0.05, seed)
    if dead:
        burst(S, bp((-0.5, 0, 1.2)), 1.0, 26, seed + 50)
    if pose == "attack":
        from blight_gore import chunks, entrails, lower_body, soldier, splat, spray
        cut = lower_body(S, (2.15, 0.45, 0.0), 0.4, seed)
        spray(S, cut, (0.7, 0.6, 0.6), 14, 1.5, seed + 60, 0.04)
        spray(S, cut, (0.6, -0.5, 0.5), 10, 1.3, seed + 64, 0.035)
        w = soldier(S, (3.0, -0.45, 0.0), 0.9, "supine", legs=False, seed=seed + 1)
        entrails(S, w["pelvis"] + np.array([-0.05, 0, 0.05]), w["pelvis"] + np.array([-0.55, 0.35, 0.02]), seed)
        spray(S, w["pelvis"], (0.8, -0.2, 0.3), 16, 1.6, seed + 61, 0.04)
        splat(S, (2.5, 0.25, 0.0), 1.1, 0.8, seed + 62)
        chunks(S, (2.5, 0.25, 0.0), 0.9, 12, seed + 63)

    def paint(V):
        paint_chitin(V, "weak", seed)
        if pose == "attack":
            from blight_sdf import blood
            blood(V, bp((2.0, 0.2, 0.3)), 0.9, seed + 70, strength=0.9)

    return S, paint
