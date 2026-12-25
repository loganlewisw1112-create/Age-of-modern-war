"""QA strip: build selected frames (reusing the handoff mesh cache) and render them @2x at facings 7 and 1 over grass,
with the preview victim composited, so poses can be checked before the full 8-facing run.
    python3 peek_anim.py <unit> <set> [<set> ...]     (every frame of each set)  -> out/peek_<unit>.png
"""
import json
import math
import os
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, "/tmp/bk")
import blight_handoff as H  # noqa: E402
import blight_preview as BP  # noqa: E402

unit = sys.argv[1]
sets = sys.argv[2:]
S = H.shots(unit)
if not sets:
    sets = list(S["sets"])
c1 = S.get("canvas", 200)
W = f"{H.WORK}/{unit}"
os.makedirs(f"{W}/mesh", exist_ok=True)
os.makedirs(f"{W}/peek", exist_ok=True)
jobs = [(st, i) for st in sets for i in range(len(S["sets"][st][3])) if not os.path.exists(f"{W}/mesh/{st}_{i}.bin")]
if jobs:
    inp = "\n".join(f"{unit} {st} {i}" for st, i in jobs)
    subprocess.run(["xargs", "-P", "2", "-L", "1", "sh", "-c",
                    f"timeout 400 python3 /tmp/bk/blight_handoff.py one $0 $1 $2 >> {H.WORK}/{unit}_peek.log 2>&1 || echo FAIL $0 $1 $2 >> {H.WORK}/{unit}_peek.log"],
                   input=inp, text=True)
R = []
for st in sets:
    for i in range(len(S["sets"][st][3])):
        for r in (7, 1):
            R.append({"out": f"{W}/peek/{st}_{i}_r{r}.png", "w": c1 * 2, "h": c1 * 2, "ppm": H.PPM1 * 2, "th": 0.0, "glow": 1,
                      "sprite": True, "mask": False, "msaa": False,
                      "objects": [{"mesh": f"{W}/mesh/{st}_{i}.bin", "pos": [0, 0, 0], "yaw": H.row_yaw(r)}]})
        for r in (7, 1, 3, 5):
            for tag, mk in (("s1", False), ("m1", True)):
                R.append({"out": f"{W}/peek/{st}_{i}_r{r}_{tag}.png", "w": c1, "h": c1, "ppm": H.PPM1, "th": 0.0, "glow": 1,
                          "sprite": True, "mask": mk, "msaa": False,
                          "objects": [{"mesh": f"{W}/mesh/{st}_{i}.bin", "pos": [0, 0, 0], "yaw": H.row_yaw(r)}]})
jf = f"{H.WORK}/{unit}_peekjob.json"
json.dump({"renders": R}, open(jf, "w"))
p = subprocess.run(["xvfb-run", "-a", "godot", "--rendering-driver", "opengl3", "--path", "/tmp/bk", "-s", "blight_render.gd", "--",
                    f"--job={jf}"], capture_output=True, text=True, timeout=1800)
print("render", "OK" if "BLIGHT_RENDER_OK" in p.stdout else p.stdout[-500:] + p.stderr[-500:])
import statistics
import numpy as np
for st in sets:
    rat = []
    for i in range(len(S["sets"][st][3])):
        for r in (7, 1, 3, 5):
            sp = H.clean(Image.open(f"{W}/peek/{st}_{i}_r{r}_s1.png"))
            mk = H.mask_of(sp, Image.open(f"{W}/peek/{st}_{i}_r{r}_m1.png"))
            a = (np.asarray(sp)[:, :, 3] > 0).sum()
            m = (np.asarray(mk)[:, :, 3] > 0).sum()
            rat.append(m / max(a, 1))
    print(f"MASK {st:10s} cells_with_mask={sum(x > 0 for x in rat)}/{len(rat)} median={statistics.median(rat) * 100:.2f}%")
rows = []
f = BP.font(13)
for st in sets:
    nf = len(S["sets"][st][3])
    vic = S.get("victim", {}).get(st)
    for r in (7, 1):
        cells = []
        for i in range(nf):
            im = H.clean(Image.open(f"{W}/peek/{st}_{i}_r{r}.png"))
            bg = Image.new("RGBA", im.size, BP.GROUND + (255,))
            ls = [(0.0, im, (0, 0))]
            if vic:
                e = BP.entry(vic, i)
                if e:
                    name, ddx, ddy, ddz, lay = e
                    a = H.row_yaw(r)
                    x, y = vic["at"][0] + ddx, vic["at"][1] + ddy
                    wx, wy = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
                    sx, sy = BP.screen(wx, wy, ddz)
                    sp, (pvx, pvy) = BP.asset(vic.get("kind", "rifleman")).get(name, (r + 4) % 8)
                    dep = -10 if vic.get("layer") == "behind" else wx + wy + 0.15
                    ls.append((dep, sp, (int(c1 + sx - pvx), int(c1 + sy - pvy))))
            for _, sp, at in sorted(ls, key=lambda t: t[0]):
                bg.alpha_composite(sp, at)
            ImageDraw.Draw(bg).text((6, 4), f"{st} {i} f{r}", font=f, fill=(235, 235, 225))
            cells.append(bg)
        bb = None
        for i, c in enumerate(cells):
            im = H.clean(Image.open(f"{W}/peek/{st}_{i}_r{r}.png")).getbbox()
            if im:
                bb = im if bb is None else (min(bb[0], im[0]), min(bb[1], im[1]), max(bb[2], im[2]), max(bb[3], im[3]))
        m = 50
        bb = (max(0, bb[0] - m), max(0, bb[1] - m - 10), min(c1 * 2, bb[2] + m), min(c1 * 2, bb[3] + m))
        cells = [c.crop(bb).resize(((bb[2] - bb[0]) * 2, (bb[3] - bb[1]) * 2), Image.NEAREST) for c in cells]
        for c, i in zip(cells, range(nf)):
            ImageDraw.Draw(c).text((6, 4), f"{st} {i} f{r}", font=f, fill=(235, 235, 225))
        row = Image.new("RGBA", (sum(c.width for c in cells), cells[0].height))
        x = 0
        for c in cells:
            row.alpha_composite(c, (x, 0))
            x += c.width
        rows.append(row)
out = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows)), BP.GROUND + (255,))
y = 0
for r in rows:
    out.alpha_composite(r, (0, y))
    y += r.height
os.makedirs("/tmp/bk/out", exist_ok=True)
sc = min(1.0, 3000 / out.width)
out = out.resize((int(out.width * sc), int(out.height * sc)), Image.LANCZOS)
out.convert("RGB").save(f"/tmp/bk/out/peek_{unit}.png")
print("wrote", f"/tmp/bk/out/peek_{unit}.png", out.size)
