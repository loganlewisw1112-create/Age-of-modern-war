"""Puts newly drawn firing columns into the sheets the game has, every other column keeps its pixels (G13 slice 7: the flash of seven units
sat beside their weapon).
  1. cut_units13.gd -- --sheets=<now> <ids>             the game's sheets out of the .cut files
  2. up14_run.gd -- --ids=<ids> --out=<new>             all columns drawn again
  3. up14_run.gd -- --near --ids=<helicopters> --out=<near>   their other pod fires (upg_work14.gd other_side)
  4. py up14_flash.py <now> <new> <near> <out folder>   = assets/art/g14_upgrade/units, then cut_units13.gd -- <ids>
Prints every changed column; stops when a new picture is larger than the cell of the game."""
import json, os, sys
from PIL import Image, ImageChops
Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
NEAR_ROWS = (1, 2, 3, 4)      # headings in which the body hides the pod on the +y side


def cell(im, v, i, r, k, d=(0, 0), size=None):
    w, h = int(v['fw']) * k, int(v['fh']) * k
    sw, sh = size or (w, h)
    x, y = i * w + d[0], r * h + d[1]
    return im.crop((x, y, x + sw, y + sh))


def solid(im):
    return sum(im.convert('RGBA').split()[3].histogram()[1:])


def main(now, new, near, out):
    game = json.load(open(os.path.join(HERE, '../../../assets/art/g14_upgrade/manifest.json'), encoding='utf-8'))['vehicles']
    man = {d: json.load(open(os.path.join(d, 'manifest.json'), encoding='utf-8'))['vehicles'] for d in (new, near)}
    for u, x0 in man[new].items():
        y = game[u]
        for f, k in ((y['file'], 1), (y['mask'], 1), (y['hd']['file'], 2), (y['hd']['mask'], 2)):
            n = os.path.basename(f)
            old = Image.open(os.path.join(now, n))
            sheet, done = old.copy(), {}
            src = {d: Image.open(os.path.join(d, 'units', n)) for d in (new, near) if u in man[d]}
            size = (int(y['fw']) * k, int(y['fh']) * k)
            for i, fr in enumerate(y['frames']):
                if not (fr in ('fire', 'recoil') or fr.startswith('fire12_')):
                    continue
                for r in range(8):
                    d = near if near in src and r in NEAR_ROWS else new
                    x = man[d][u]
                    assert x['frames'] == y['frames'] and src[d].mode == old.mode, (u, n)
                    off = tuple(int((x['pivot'][q] - y['pivot'][q]) * k) for q in (0, 1))
                    c = cell(src[d], x, i, r, k, off, size)
                    assert solid(c) == solid(cell(src[d], x, i, r, k)), ('cut off', n, fr, r)
                    sheet.paste(c, (i * size[0], r * size[1]))
                    df = ImageChops.difference(c.convert('RGBA'), cell(old, y, i, r, k).convert('RGBA')).split()
                    m = ImageChops.lighter(ImageChops.lighter(df[0], df[1]), ImageChops.lighter(df[2], df[3]))
                    done[fr] = done.get(fr, 0) + sum(m.histogram()[1:])
            sheet.save(os.path.join(out, n))
            print(n, done)


main(*sys.argv[1:5])
