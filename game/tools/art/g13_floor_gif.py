"""G13 air-wing floors: turn a floor's rendered loop frames into the looping preview GIF.

  python tools/art/g13_floor_gif.py <out dir> <file stem> [--ms 140] [--scale 1.0]

Reads <out dir>/frames/<stem>_fNN.png (as written by tools/art/g13_air_floors.gd), crops each to the sheet's view
(20, 30, 1760 x 920), maps them all to one shared 255-colour palette (so nothing flickers between frames) and writes
<out dir>/<stem>_loop.gif. Frames that are missing are reported and skipped.
"""
import glob
import os
import sys

from PIL import Image


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) < 2:
        print(__doc__)
        return 2
    out_dir, stem = args[0], args[1]
    ms = 140
    scale = 1.0
    argv = sys.argv[1:]
    for i, a in enumerate(argv):
        if a == "--ms":
            ms = int(argv[i + 1])
        if a == "--scale":
            scale = float(argv[i + 1])
    paths = sorted(glob.glob(os.path.join(out_dir, "frames", f"{stem}_f[0-9][0-9].png")))
    if not paths:
        print(f"no frames for {stem} in {out_dir}/frames")
        return 1
    frames = []
    for p in paths:
        im = Image.open(p).convert("RGB").crop((20, 30, Image.open(p).width - 20, 30 + 920))
        if scale != 1.0:
            im = im.resize((int(im.width * scale), int(im.height * scale)), Image.NEAREST)
        frames.append(im)
    # one palette for the whole loop, taken from a strip of every 4th frame
    pick = frames[::4] or frames
    strip = Image.new("RGB", (pick[0].width, pick[0].height * len(pick)))
    for i, im in enumerate(pick):
        strip.paste(im, (0, i * im.height))
    pal = strip.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [im.quantize(palette=pal, dither=Image.Dither.NONE) for im in frames]
    dst = os.path.join(out_dir, f"{stem}_loop.gif")
    q[0].save(dst, save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=True, disposal=1)   # optimize: only changed pixels per frame (Pillow 13 no longer does it with optimize=False)
    print(f"G13_FLOOR gif {dst} frames={len(q)} {os.path.getsize(dst) // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
