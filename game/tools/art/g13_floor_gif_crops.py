"""G13: area loops cut from a panning floor's rendered frames (the full floor is too big for one readable GIF).

  python tools/art/g13_floor_gif_crops.py <out dir> <file stem> <name>:<x>,<y>,<w>,<h> [...] [--full-scale 0.5] [--ms 140]

Reads <out dir>/frames/<stem>_fNN.png, writes <out dir>/<stem>_<name>_loop.gif for each crop (full size) and
<out dir>/<stem>_loop.gif for the whole floor at --full-scale. One shared palette per GIF, optimize=True (only the
pixels that change are stored per frame).
"""
import glob
import os
import sys

from PIL import Image


def write(frames, dst, ms):
    pick = frames[::4] or frames
    strip = Image.new("RGB", (pick[0].width, pick[0].height * len(pick)))
    for i, im in enumerate(pick):
        strip.paste(im, (0, i * im.height))
    pal = strip.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [im.quantize(palette=pal, dither=Image.Dither.NONE) for im in frames]
    q[0].save(dst, save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=True, disposal=1)
    print(f"G13_FLOOR gif {dst} frames={len(q)} {os.path.getsize(dst) // 1024} KB")


def main() -> int:
    args = sys.argv[1:]
    ms, full = 140, 0.5
    if "--ms" in args:
        ms = int(args[args.index("--ms") + 1])
    if "--full-scale" in args:
        full = float(args[args.index("--full-scale") + 1])
    pos = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or not args[i - 1].startswith("--"))]
    out_dir, stem, crops = pos[0], pos[1], pos[2:]
    paths = sorted(glob.glob(os.path.join(out_dir, "frames", f"{stem}_f[0-9][0-9].png")))
    if not paths:
        print("no frames")
        return 1
    imgs = [Image.open(p).convert("RGB") for p in paths]
    for c in crops:
        name, box = c.split(":")
        x, y, w, h = (int(v) for v in box.split(","))
        write([im.crop((x, y, x + w, y + h)) for im in imgs], os.path.join(out_dir, f"{stem}_{name}_loop.gif"), ms)
    if full > 0:
        w0, h0 = imgs[0].size
        write([im.crop((20, 30, w0 - 20, h0 - 10)).resize((int((w0 - 40) * full), int((h0 - 40) * full)), Image.LANCZOS) for im in imgs],
              os.path.join(out_dir, f"{stem}_loop.gif"), ms)
    return 0


if __name__ == "__main__":
    sys.exit(main())
