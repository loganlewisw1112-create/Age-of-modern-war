#!/usr/bin/env python3
"""G18 Vhessar v2: palette guard. Run after g18_vh2_sheet.gd and before g18_vh2_preview.py.
    python3 tools/art/g18_vh2_palette_guard.py <unit> [<unit> ...]

Why: the flat 5-tone renderer blends materials at borders, outlines and shading, and a few of those blended
pixels land within RGB distance 12 of a Machine faction key colour (mostly the Machine near-black 38,40,48).
Done-when 4 says Vhessar sprites carry no Machine key colours, and tools/art/g18_vh2_lineup.py checks it.

What it does: in every sprite sheet of the unit (1x and @2x; not masks, contact sheets or icons), each opaque
pixel that is not team cloth (team-mask pixels are stored grey and tinted in game) and lies within distance 12
of a Machine key colour is pushed straight away from that key colour until it sits at distance 13.
Nothing else is touched. It prints how many pixels moved per file. Running it twice changes nothing."""
import os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(HERE, "docs/g19/vhessar_v2")
MACHINE = [(64, 68, 80), (38, 40, 48), (104, 108, 120), (84, 88, 100), (255, 96, 60)]
LIM2 = 144          # distance <= 12 is a hit (same test as the lineup palette check)
TARGET = 13.0


def push(c):
    r, g, b = c
    for _ in range(4):                      # a push away from one key could land near another: re-test
        hit = None
        for k in MACHINE:
            d2 = (r - k[0]) ** 2 + (g - k[1]) ** 2 + (b - k[2]) ** 2
            if d2 <= LIM2:
                hit = k
                break
        if hit is None:
            return (r, g, b)
        dx, dy, dz = r - hit[0], g - hit[1], b - hit[2]
        n = (dx * dx + dy * dy + dz * dz) ** 0.5
        if n < 1e-6:
            dx, dy, dz, n = -1.0, 1.0, -1.0, 3 ** 0.5   # exact key colour: push toward green, off blue
        s = TARGET / n
        nr, ng, nb = hit[0] + dx * s, hit[1] + dy * s, hit[2] + dz * s
        # round away from the key so the result is at distance >= 13 after integer rounding
        r = int(nr + 0.999) if dx > 0 else int(nr - 0.999) if dx < 0 else int(round(nr))
        g = int(ng + 0.999) if dy > 0 else int(ng - 0.999) if dy < 0 else int(round(ng))
        b = int(nb + 0.999) if dz > 0 else int(nb - 0.999) if dz < 0 else int(round(nb))
        r, g, b = max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b))
    return (r, g, b)


def guard(unit):
    ud = os.path.join(D, unit)
    total = 0
    for f in sorted(os.listdir(ud)):
        if not f.endswith(".png") or "_mask" in f or f.endswith("_contact.png") or f.endswith("_icon.png"):
            continue
        p = os.path.join(ud, f)
        im = Image.open(p).convert("RGBA")
        mf = os.path.join(ud, f[:-4] + "_mask.png")
        mk = Image.open(mf).convert("L") if os.path.isfile(mf) else None
        if mk is not None and mk.size != im.size:
            mk = None
        cols = im.getcolors(maxcolors=1 << 24) or []
        remap = {}
        for _, (r, g, b, a) in cols:
            if a < 128:
                continue
            n = push((r, g, b))
            if n != (r, g, b):
                remap[(r, g, b, a)] = (n[0], n[1], n[2], a)
        if not remap:
            continue
        arr = np.array(im)
        keep = (np.array(mk) == 0) if mk is not None else np.ones(arr.shape[:2], bool)
        packed = arr.view(np.uint32)[..., 0]
        moved = 0
        for c, n in remap.items():
            key = np.array([c], dtype=np.uint8).view(np.uint32)[0]
            hit = (packed == key) & keep
            k = int(hit.sum())
            if k:
                arr[hit] = n
                moved += k
        im = Image.fromarray(arr, "RGBA")
        if moved:
            im.save(p)
            print(f"GUARD {unit} {f} moved={moved}")
            total += moved
    print(f"G18_VH2_PALETTE_GUARD {unit} moved={total}")


if __name__ == "__main__":
    for u in sys.argv[1:]:
        guard(u)
