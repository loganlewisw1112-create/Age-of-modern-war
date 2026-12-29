"""G13 slice 7: lays the pictures of g13_branches.gd (--look or --lay) out as design sheets and contact sheets (docs/g13/branches).
  py -3.13 g13_branches_sheet.py design <dir> <out.png> <borer> "<title>" "<line of words>" [row,row,row]
  py -3.13 g13_branches_sheet.py contact <dir> <out.png> <borer,...> <middle name,...> <row,...> <zoom, minus = the 1x picture enlarged> <columns>"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

GROUND = (122, 118, 92)
PAPER = (238, 236, 228)


def font(size, bold=False):
    return ImageFont.truetype("arialbd.ttf" if bold else "arial.ttf", size)


def pic(d, i, k, r, one):
    f = f"{d}/{i}_{k}_{r}{'_1x' if one else ''}.png"
    if not os.path.exists(f):
        return None
    m = Image.open(f).convert("RGBA")
    return m.crop(m.getbbox())


def row(ims, gap):
    c = Image.new("RGB", (sum(m.width + gap for m in ims) + gap, max(m.height for m in ims) + 2 * gap), GROUND)
    x = gap
    for m in ims:
        c.paste(m, (x, c.height - gap - m.height), m)
        x += m.width + gap
    return c


def soldier(h):
    """A plain figure of 1.8 m (h pixels) for the scale."""
    m = Image.new("RGBA", (max(5, h // 3), h), (0, 0, 0, 0))
    t = ImageDraw.Draw(m)
    w = m.width
    t.ellipse((w // 2 - h // 12, 0, w // 2 + h // 12, h // 6), fill=(40, 42, 40, 255))
    t.rectangle((w // 5, h // 6, w - w // 5 - 1, h * 3 // 5), fill=(40, 42, 40, 255))
    t.rectangle((w // 5, h * 3 // 5, w // 2 - 1, h - 1), fill=(40, 42, 40, 255))
    t.rectangle((w // 2 + 1, h * 3 // 5, w - w // 5 - 1, h - 1), fill=(40, 42, 40, 255))
    return m


def design(d, out, borer, title, words, rows):
    big = [pic(d, borer, "branch", r, False) for r in rows]
    big = [m.resize((m.width * 2, m.height * 2), 0) for m in big]
    small = [soldier(18)] + [pic(d, borer, "branch", r, True) for r in rows]
    a, b = row(big, 14), row(small, 12)
    lines, ln = [], ""
    f = font(16)
    w = max(a.width, b.width, 900)
    for x in words.split():
        if f.getlength(ln + " " + x) > w - 20:
            lines.append(ln)
            ln = x
        else:
            ln = (ln + " " + x).strip()
    lines.append(ln)
    im = Image.new("RGB", (w + 40, 66 + 22 * len(lines) + a.height + b.height + 40), PAPER)
    t = ImageDraw.Draw(im)
    t.text((20, 12), title, fill=(24, 26, 24), font=font(26, True))
    y = 48
    for s in lines:
        t.text((20, y), s, fill=(60, 62, 58), font=f)
        y += 22
    im.paste(a, (20, y + 8))
    t.text((20, y + a.height + 12), "Normal size in the game, soldier 18 pixels", fill=(24, 26, 24), font=font(14, True))
    im.paste(b, (20, y + a.height + 32))
    im.save(out)
    print(out, im.size)


def contact(d, out, ids, mids, rows, zoom, cols):
    cells = []
    for i in ids:
        for k in mids:
            ims = [m for m in (pic(d, i, k, r, zoom < 0) for r in rows) if m]
            if ims:
                z = abs(zoom)
                c = row([m.resize((m.width * z, m.height * z), 0) for m in ims], 5)
                ImageDraw.Draw(c).text((3, 1), f"{i[5:]} {k}", fill=(255, 255, 255), font=font(12, True))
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
        design(a[2], a[3], a[4], a[5], a[6], (a[7] if len(a) > 7 else "0,3,5").split(","))
    else:
        contact(a[2], a[3], a[4].split(","), a[5].split(","), a[6].split(","), int(a[7]), int(a[8]))
