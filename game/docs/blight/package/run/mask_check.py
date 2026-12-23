#!/usr/bin/env python3
"""ORCH supplementary check (added after review found empty team masks that verify_unit.py did not catch).
    python3 mask_check.py <id> [...]     prints per-set mask coverage; exit 0 only if every listed unit passes.
Rule v2 (thresholds set from the game's own 17 approved g12_machine masks, measured 2026-12-10: all 17 non-empty,
median 2.0%, walkers 0.75-0.9%, Gorilla Brute 0.8%; evidence/orch/mask_baseline.log):
- idle and move sets where the unit stands or travels in the open: at least 90% of cells have team-mask pixels (one
  facing may hide a panel) and the median mask area is at least 0.5% of the sprite area;
- transitional sets (name contains burrow, surface, land) and every other set: at least half the cells have mask pixels;
- sets named tunnel are exempt (the unit is underground)."""
import json, os, statistics, sys
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
G = "/tmp/bk/handoff/game/docs/blight"


def unit(uid):
    d = os.path.join(G, uid)
    m = json.load(open(os.path.join(d, f"{uid}_manifest.json")))
    ok = True
    for s in m["sheets"]:
        st, kind = s["set"], s["kind"]
        cw, ch = s["cell"]
        n = len(s["frames"])
        a = Image.open(os.path.join(d, s["file"])).convert("RGBA").getchannel("A")
        k = Image.open(os.path.join(d, s["mask"])).convert("RGBA").getchannel("A")
        ratios, withmask, cells = [], 0, 0
        for r in range(8):
            for c in range(n):
                box = (c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)
                sp = a.crop(box).point(lambda v: 255 if v > 0 else 0).histogram()[255]
                mk = k.crop(box).point(lambda v: 255 if v > 0 else 0).histogram()[255]
                cells += 1
                if mk > 0:
                    withmask += 1
                ratios.append(mk / sp if sp else 0.0)
        med = statistics.median(ratios) * 100
        frac = withmask / cells
        if st == "tunnel":
            res = "exempt"
        elif kind in ("idle", "move") and not any(w in st for w in ("burrow", "surface", "land")):
            res = "PASS" if frac >= 0.9 and med >= 0.5 else "FAIL"
        else:
            res = "PASS" if frac >= 0.5 else "FAIL"
        if res == "FAIL":
            ok = False
        print(f"  {uid:9s} {st:14s} {kind:9s} cells_with_mask={withmask}/{cells} median_mask={med:.2f}% {res}")
    print(f"MASKCHECK {uid} {'PASS' if ok else 'FAIL'}")
    return ok


if __name__ == "__main__":
    allok = True
    for u in sys.argv[1:]:
        allok = unit(u) and allok
    sys.exit(0 if allok else 1)
