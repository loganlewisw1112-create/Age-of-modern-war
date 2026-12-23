"""Family review files for the owner: a board PNG (every unit's contact sheet stacked) and a kill reel GIF
(every kill GIF of the family played in turn on one canvas, labelled). Usage: python3 family_board.py <family>"""
import sys, glob, os
from PIL import Image, ImageDraw, ImageFont

FAM = {
    "fungal": ["gnasher", "shelfback", "blister", "melter", "broodcap", "howler", "dragger", "mawroot", "strangler", "gnawroot"],
    "warbugs": ["stinghound", "retcher", "rupture", "flenser", "stinger", "mourner", "pitlurker", "sunderer", "weaver",
                "cleaver", "quiller", "gorer", "lobber", "flakmaw", "delver", "crusher", "sower", "brooder"],
    "lashers": ["lasher", "alpha", "thresher", "vaulter", "hatchripper", "hush"],
    "flyers": ["swarmer", "snatcher", "broodwing", "drifter", "dangler"],
    "titans": ["shroudwalker", "behemoth", "maelstrom"],
}
TITLE = {"fungal": "Fungal Horrors", "warbugs": "War-bugs", "lashers": "Lashers", "flyers": "Flyers", "titans": "Titans"}
D = "/tmp/bk/handoff/game/docs/blight"
BG = (96, 110, 76)


def font(n):
    for f in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]:
        if os.path.exists(f):
            return ImageFont.truetype(f, n)
    return ImageFont.load_default()


def wrap(im, maxw=6000):
    """Fold a very wide contact sheet onto several lines (review board only; the handoff file stays one row)."""
    if im.width <= maxw:
        return im
    n = -(-im.width // maxw)
    w = -(-im.width // n)
    out = Image.new("RGB", (w, im.height * n), BG)
    for k in range(n):
        out.paste(im.crop((k * w, 0, min((k + 1) * w, im.width), im.height)), (0, k * im.height))
    return out


def board(fam):
    ims = [wrap(Image.open(f"{D}/{u}/{u}_contact.png").convert("RGB")) for u in FAM[fam]]
    W = max(i.width for i in ims)
    H = 60 + sum(i.height + 8 for i in ims)
    out = Image.new("RGB", (W, H), BG)
    dr = ImageDraw.Draw(out)
    dr.text((16, 14), f"Blight {TITLE[fam]}: {len(ims)} units, every set at facings 1 and 3 (@2x)", fill=(240, 240, 230), font=font(28))
    y = 60
    for i in ims:
        out.paste(i, (0, y))
        y += i.height + 8
    p = f"/tmp/bk/out/family_{fam}_board.png"
    out.save(p, optimize=True)
    return p


def frames(path):
    im = Image.open(path)
    fr, du = [], []
    for k in range(im.n_frames):
        im.seek(k)
        fr.append(im.convert("RGB"))
        du.append(im.info.get("duration", 120))
    return fr, du


def reel(fam, maxw=960, loops=1):
    clips = []
    for u in FAM[fam]:
        for g in sorted(glob.glob(f"{D}/{u}/preview/*_kill.gif") + glob.glob(f"{D}/{u}/preview/*_hit.gif")):
            clips.append((u, os.path.basename(g)[:-4], g))
    if not clips:
        return None
    raw = [(u, s, *frames(g)) for u, s, g in clips]
    W = min(maxw, max(f[0].width for _, _, f, _ in raw))
    sc = [min(1.0, W / f[0].width) for _, _, f, _ in raw]
    H = int(max(f[0].height * s for (_, _, f, _), s in zip(raw, sc))) + 34
    out, dur = [], []
    ft = font(20)
    for n, ((u, s, fr, du), k) in enumerate(zip(raw, sc)):
        bg = fr[0].getpixel((fr[0].width - 2, fr[0].height - 2))
        for _ in range(loops):
            for f, d in zip(fr, du):
                c = Image.new("RGB", (W, H), bg)
                g = f.resize((int(f.width * k), int(f.height * k)), Image.LANCZOS) if k < 1 else f
                c.paste(g, ((W - g.width) // 2, 34 + (H - 34 - g.height) // 2))
                ImageDraw.Draw(c).text((10, 6), f"kill {n + 1} of {len(clips)}", fill=(240, 240, 230), font=ft)
                out.append(c)
                dur.append(d)
        dur[-1] += 900  # hold the end of each kill so it can be read
    p = f"/tmp/bk/out/family_{fam}_kills.gif"
    out[0].save(p, save_all=True, append_images=out[1:], duration=dur, loop=0, optimize=True)
    return p, len(clips)


if __name__ == "__main__":
    fam = sys.argv[1]
    print(board(fam))
    print(reel(fam))
