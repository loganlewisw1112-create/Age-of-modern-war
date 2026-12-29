"""G13 slice 7: lays the pictures of g13_packages_look.gd out as design sheets and contact sheets (docs/g13/packages).
  py -3.13 g13_packages_sheet.py design <dir of pictures> <out.png> <kit> <vehicle,vehicle,vehicle> "<title>" "<what is seen>" [row,row,row]
  py -3.13 g13_packages_sheet.py contact <dir of pictures> <out.png> <vehicle,...> <kit,...> <row,...> <zoom> [columns]"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

GROUND = (122, 118, 92)
PAPER = (238, 236, 228)
NAMES = {"mbt": "Main Battle Tank", "a_apc": "APC", "a_sp_howitzer": "SP Howitzer", "g71_hunter_tank": "Hunter Tank", "logistics_truck": "Supply Truck",
         "a_recon_car": "Recon Car", "a_spaag": "Flak Tank", "a_mlrs": "Rocket Launcher"}


def font(size, bold=False):
    return ImageFont.truetype("arialbd.ttf" if bold else "arial.ttf", size)


def pic(d, i, k, r, one):
    f = f"{d}/{i}_{k}_{r}{'_1x' if one else ''}.png"
    return Image.open(f).convert("RGBA") if os.path.exists(f) else None


def box(ims):
    b = [m.getbbox() for m in ims if m]
    return (min(x[0] for x in b), min(x[1] for x in b), max(x[2] for x in b), max(x[3] for x in b))


def design(d, out, kit, ids, title, words, rows):
    parts = []
    for i in ids:
        big = []
        for r in rows:
            m = pic(d, i, kit, r, False)
            b = box([m])
            big.append(m.crop(b).resize(((b[2] - b[0]) * 2, (b[3] - b[1]) * 2), 0))
        small = []
        for k in ("none", kit):
            for r in rows:
                m = pic(d, i, k, r, True)
                small.append(m.crop(box([m])))
        w = max(sum(m.width + 12 for m in big), sum(m.width + 14 for m in small) + 20)
        h1, h2 = max(m.height for m in big), max(m.height for m in small)
        c = Image.new("RGB", (w + 12, h1 + h2 + 34), GROUND)
        x = 12
        for m in big:
            c.paste(m, (x, 10 + h1 - m.height), m)
            x += m.width + 12
        x = 12
        for n, m in enumerate(small):
            c.paste(m, (x, h1 + 22 + h2 - m.height), m)
            x += m.width + (34 if n == len(rows) - 1 else 14)
        parts.append((NAMES.get(i, i), c))
    w = max(c.width for _, c in parts) + 40
    im = Image.new("RGB", (w, 86 + sum(c.height + 44 for _, c in parts)), PAPER)
    t = ImageDraw.Draw(im)
    t.text((20, 12), title, fill=(24, 26, 24), font=font(26, True))
    t.text((20, 48), words, fill=(60, 62, 58), font=font(15))
    y = 82
    for n, c in parts:
        t.text((20, y), n + ": enlarged; below it at the game's normal size, without and with the kit", fill=(24, 26, 24), font=font(14, True))
        im.paste(c, (20, y + 22))
        y += c.height + 44
    im.save(out)
    print(out, im.size)


def contact(d, out, ids, kits, rows, zoom, cols):
    cells = []
    for i in ids:
        for k in kits:
            ims = [pic(d, i, k, r, False) for r in rows]
            if ims[0] is None:
                continue
            ims = [m.crop(m.getbbox()) for m in ims]
            if zoom < 0:     # the game's normal size, enlarged so that every pixel is seen
                ims = [pic(d, i, k, r, True) for r in rows]
                ims = [m.crop(m.getbbox()) for m in ims]
            z = abs(zoom)
            ims = [m.resize((m.width * z, m.height * z), 0) for m in ims]
            c = Image.new("RGB", (sum(m.width + 6 for m in ims) + 4, max(m.height for m in ims) + 18), GROUND)
            x = 4
            for m in ims:
                c.paste(m, (x, 16), m)
                x += m.width + 6
            ImageDraw.Draw(c).text((3, 1), f"{i} {k}", fill=(255, 255, 255), font=font(12, True))
            cells.append(c)
    lines = [cells[n:n + cols] for n in range(0, len(cells), cols)]
    im = Image.new("RGB", (max(sum(c.width + 4 for c in ln) for ln in lines), sum(max(c.height for c in ln) + 4 for ln in lines)), PAPER)
    y = 0
    for ln in lines:
        x = 0
        for c in ln:
            im.paste(c, (x, y))
            x += c.width + 4
        y += max(c.height for c in ln) + 4
    im.save(out)
    print(out, im.size)


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "design":
        design(a[2], a[3], a[4], a[5].split(","), a[6], a[7], (a[8] if len(a) > 8 else "1,3,6").split(","))
    else:
        contact(a[2], a[3], a[4].split(","), a[5].split(","), a[6].split(","), int(a[7]), int(a[8]) if len(a) > 8 else 4)
