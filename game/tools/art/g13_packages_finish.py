"""G13 slice 7: last step on the kit pictures of g13_packages.gd, run after every drawing.
  py -3.13 tools/art/g13_packages_finish.py <dir of the kits> [--tone] [--pack]
--tone  brings the brightest steel down: no channel of a kit picture over 200 (soft from 150 on, hue kept). A kit that is under the limit in
        both sizes stays as it is, so a second run changes nothing.
        Armour plates are then darkened as a whole with a touch of the hull's grey-green (brightest channel 165), so they do not
        stand white on the hull; a plates kit already under that is left as it is.
--pack  writes each picture as small as it goes without loss (palette where 256 colours or fewer) and compares every pixel afterwards."""
import glob
import io
import os
import sys

import numpy as np
from PIL import Image

LIMIT = 200
KNEE = 150
PLATES_LIMIT = 165
PLATES_TINT = np.array([0.96, 1.0, 0.91])


def tone(a):
    m = a[..., :3].max(axis=2).astype(float)
    k = np.ones_like(m)
    hot = m > KNEE
    k[hot] = (KNEE + (LIMIT - KNEE) * (1 - np.exp(-(m[hot] - KNEE) / (LIMIT - KNEE)))) / m[hot]
    o = a.copy()
    o[..., :3] = np.rint(a[..., :3] * k[..., None])
    return o


def hull_shade(a, top):
    o = a.copy()
    o[..., :3] = np.rint(a[..., :3] * PLATES_TINT * PLATES_LIMIT / top)
    return o


def read(f):
    a = np.array(Image.open(f).convert("RGBA"))
    a[a[..., 3] == 0] = 0      # a clear pixel has no colour
    return a


def packed(a):
    """The smallest of several ways to write the same pixels as PNG."""
    out = []
    flat = a.reshape(-1, 4)
    col, idx = np.unique(flat, axis=0, return_inverse=True)
    ims = [Image.fromarray(a, "RGBA")]
    if len(col) <= 256:
        order = np.argsort(col[:, 3], kind="stable")      # clear and half-clear colours first: the table of transparency stays short
        back = np.empty(len(col), int)
        back[order] = np.arange(len(col))
        p = Image.fromarray(back[idx].reshape(a.shape[:2]).astype(np.uint8), "P")
        p.putpalette(col[order][:, :3].astype(np.uint8).tobytes(), "RGB")
        p.info["transparency"] = bytes(col[order][:, 3].astype(np.uint8))
        ims.append(p)
    for im in ims:
        b = io.BytesIO()
        kw = {"transparency": im.info["transparency"]} if im.mode == "P" else {}
        im.save(b, "PNG", optimize=True, **kw)
        out.append(b.getvalue())
    return min(out, key=len), len(col)


def main():
    d = sys.argv[1]
    toned = 0
    pal = 0
    size = [0, 0]
    for f1 in sorted(x for x in glob.glob(d + "/*.png") if not x.endswith("_2x.png")):
        pair = [f1, f1[:-4] + "_2x.png"]
        pics = [read(f) for f in pair]
        size[0] += sum(os.path.getsize(f) for f in pair)
        if "--tone" in sys.argv and max(int(a[..., :3].max()) for a in pics) > LIMIT:
            pics = [tone(a) for a in pics]
            toned += 1
            for f, a in zip(pair, pics):
                Image.fromarray(a, "RGBA").save(f)
        if "--tone" in sys.argv and "_plates" in os.path.basename(f1) and max(int(a[..., :3].max()) for a in pics) > PLATES_LIMIT:
            top = max((a[..., :3] * PLATES_TINT).max() for a in pics)
            pics = [hull_shade(a, top) for a in pics]
            for f, a in zip(pair, pics):
                Image.fromarray(a, "RGBA").save(f)
        if "--pack" in sys.argv:
            for f, a in zip(pair, pics):
                b, n = packed(a)
                pal += n <= 256
                if len(b) < os.path.getsize(f):
                    with open(f, "wb") as h:
                        h.write(b)
                if not np.array_equal(read(f), a):
                    sys.exit("PACKS_FINISH_FAIL %s: pixels changed" % f)
        size[1] += sum(os.path.getsize(f) for f in pair)
    print("PACKS_FINISH toned %d kit pictures (both sizes), %d of 256 colours or fewer, %d -> %d bytes" % (toned, pal, size[0], size[1]))


main()
