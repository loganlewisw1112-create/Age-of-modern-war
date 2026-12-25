"""Review strip from the finished handoff sheets (no extra renders): every frame of every set at facings 7 and 1, @2x,
with the preview victims composited, plus the shadow. -> out/review_<unit>.png
    python3 review.py <unit> [max_width]"""
import json
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, "/tmp/bk")
import blight_handoff as H  # noqa: E402
import blight_preview as BP  # noqa: E402

unit = sys.argv[1]
maxw = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
S = H.shots(unit)
root = f"{H.GAME}/docs/blight/{unit}"
man = json.load(open(f"{root}/{unit}_manifest.json"))
rows = []
f = BP.font(13)
for s in man["sheets"]:
    st, nf = s["set"], len(s["frames"])
    for r in (7, 1):
        ims = BP.compose([BP.layers(unit, st, i, r, S, man, root, blood=True) for i in range(nf)], pad=8)
        row = Image.new("RGBA", (sum(i.width for i in ims), ims[0].height + 18), BP.GROUND + (255,))
        x = 0
        for i, im in enumerate(ims):
            row.alpha_composite(im, (x, 18))
            ImageDraw.Draw(row).text((x + 4, 2), f"{st} {i} f{r}", font=f, fill=(235, 235, 225))
            x += im.width
        rows.append(row)
W = max(r.width for r in rows)
out = Image.new("RGBA", (W, sum(r.height for r in rows)), BP.GROUND + (255,))
y = 0
for r in rows:
    out.alpha_composite(r, (0, y))
    y += r.height
if out.width > maxw:
    sc = maxw / out.width
    out = out.resize((maxw, int(out.height * sc)), Image.LANCZOS)
out.convert("RGB").save(f"/tmp/bk/out/review_{unit}.png")
print("wrote", f"/tmp/bk/out/review_{unit}.png", out.size)
