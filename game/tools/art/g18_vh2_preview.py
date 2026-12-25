#!/usr/bin/env python3
"""G18 Vhessar v2 (copy of g18_vh_preview.py, pointed at docs/g19/vhessar_v2): GIF previews and contact sheet for one unit (Pillow only).
    python3 tools/art/g18_vh_preview.py <id> [--game <game dir>] [--refs <dir with g18_vh_refs.gd renders>]
From docs/g19/vhessar/<id>/ (made by tools/art/g18_vh_sheet.gd) writes:
  preview/<set>.gif          every set at game speed, facings 1 and 5 side by side over grass, team-tinted, with a
                             Human A trooper for scale, looping forever
  preview/turn_8_facings.gif idle frame 0 turning through all 8 facings
  preview/showcase.gif       every set in order at facing 1
  <id>_contact.png           the middle frame of every set at facings 1 and 3, beside the Machine Gorilla Brute and
                             Vault Spider and the Human A trooper at the same scale (style / scale check)
and adds them to <id>_manifest.json."""
import json, os, sys
from PIL import Image, ImageDraw
GRASS = (92, 104, 70, 255)
TEAM = (79, 125, 176)
args = sys.argv[1:]
uid = args[0]
game = args[args.index("--game") + 1] if "--game" in args else os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
refs = args[args.index("--refs") + 1] if "--refs" in args else "/home/claude/vh18/ref"
D = os.path.join(game, "docs/g19/vhessar_v2", uid)
m = json.load(open(os.path.join(D, f"{uid}_manifest.json")))
os.makedirs(os.path.join(D, "preview"), exist_ok=True)


def tint(c, mk):
    c = c.copy(); px = c.load(); pm = mk.load()
    for y in range(c.size[1]):
        for x in range(c.size[0]):
            if pm[x, y] > 0:
                r, g, b, a = px[x, y]; k = 0.45 + r / 255 * 0.9
                px[x, y] = (min(255, int(TEAM[0] * k)), min(255, int(TEAM[1] * k)), min(255, int(TEAM[2] * k)), a)
    return c


cache = {}
def frames(s):
    if s["set"] in cache:
        return cache[s["set"]]
    im = Image.open(os.path.join(D, s["hd"])).convert("RGBA"); mk = Image.open(os.path.join(D, s["hd_mask"])).convert("L")
    cw, ch = s["cell"][0] * 2, s["cell"][1] * 2
    out = [[tint(im.crop((j * cw, r * ch, (j + 1) * cw, (r + 1) * ch)), mk.crop((j * cw, r * ch, (j + 1) * cw, (r + 1) * ch)))
            for j in range(len(s["frames"]))] for r in range(8)]
    cache[s["set"]] = out
    return out


soldier = Image.open(os.path.join(refs, "soldier_k1.png")).convert("RGBA")
soldier = soldier.resize((soldier.size[0] * 2, soldier.size[1] * 2), Image.NEAREST)
spiv = json.load(open(os.path.join(refs, "refs.json")))["soldier_k1"]


def union_bbox(cells):
    bb = None
    for c in cells:
        b = c.getchannel("A").getbbox()
        if b:
            bb = b if bb is None else (min(bb[0], b[0]), min(bb[1], b[1]), max(bb[2], b[2]), max(bb[3], b[3]))
    return bb


def compose(cells_per_slot, piv, bb, label=""):
    """cells_per_slot: list of cells (one per slot, same frame). Returns one GIF frame."""
    W, H = bb[2] - bb[0] + 8, bb[3] - bb[1] + 8
    sw = soldier.size[0] + 8
    img = Image.new("RGBA", (sw + W * len(cells_per_slot), max(H, soldier.size[1] + 8) + 14), GRASS)
    # soldier stands on the same ground line as the unit pivot
    gy = piv[1] * 2 - bb[1] + 4 + 14
    img.alpha_composite(soldier, (4, int(gy - spiv[1] * 2)))
    for i, c in enumerate(cells_per_slot):
        img.alpha_composite(c.crop((bb[0] - 4, bb[1] - 4, bb[2] + 4, bb[3] + 4)), (sw + i * W, 14))
    ImageDraw.Draw(img).text((4, 2), label, fill=(235, 230, 210, 255))
    return img


def save_gif(frames_, path, fps):
    fr = [f.convert("RGB").convert("P", palette=Image.ADAPTIVE, colors=255) for f in frames_]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=int(1000 / max(1, fps)), loop=0, disposal=2)


previews = []
for s in m["sheets"]:
    fs = frames(s)
    bb = union_bbox([fs[r][j] for r in (1, 5) for j in range(len(s["frames"]))])
    out = [compose([fs[1][j], fs[5][j]], s["pivot"], bb, f"{m['name'].upper()}  {s['set'].upper()}  ({s['kind']})") for j in range(len(s["frames"]))]
    if not s.get("loop", True):
        out += [out[-1]] * 4   # hold the last frame of one-shot sets
    p = f"preview/{s['set']}.gif"
    save_gif(out, os.path.join(D, p), s.get("fps", 10))
    previews.append({"file": p, "sets": [s["set"]], "rows": [1, 5]})
s0 = m["sheets"][0]; fs = frames(s0)
bb = union_bbox([fs[r][0] for r in range(8)])
save_gif([compose([fs[r][0]], s0["pivot"], bb, f"{m['name'].upper()}  FACING {r}") for r in range(8)], os.path.join(D, "preview/turn_8_facings.gif"), 3)
previews.append({"file": "preview/turn_8_facings.gif", "sets": [s0["set"]], "rows": list(range(8))})
allc = [frames(s)[1][j] for s in m["sheets"] for j in range(len(s["frames"]))]
bb = union_bbox(allc)
show = []
for s in m["sheets"]:
    fs = frames(s)
    reps = 1 if not s.get("loop", True) else (2 if len(s["frames"]) < 6 else 1)
    for _ in range(reps):
        for j in range(len(s["frames"])):
            show.append(compose([fs[1][j]], s["pivot"], bb, f"{m['name'].upper()}  {s['set'].upper()}"))
save_gif(show, os.path.join(D, "preview/showcase.gif"), 10)
previews.append({"file": "preview/showcase.gif", "sets": [s["set"] for s in m["sheets"]], "rows": [1]})

# contact sheet: middle frame of each set at facings 1 and 3, then the references at the same scale
tiles = []
for s in m["sheets"]:
    fs = frames(s); j = len(s["frames"]) // 2
    for r in (1, 3):
        c = fs[r][j]; b = c.getchannel("A").getbbox() or (0, 0, 1, 1)
        tiles.append((c.crop((b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2)), f"{s['set']} r{r}", c.size[1] - b[1]))
ref_tiles = []
for nm in ["brute", "vault_spider"]:
    for r in (1, 3):
        p = os.path.join(refs, f"{nm}_r{r}_k2.png")
        if os.path.isfile(p):
            c = Image.open(p).convert("RGBA"); b = c.getchannel("A").getbbox()
            ref_tiles.append((c.crop((b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2)), f"MACHINE {nm} r{r}"))
ref_tiles.append((soldier, "HUMAN A trooper"))
cols = 6
tw = max(t[0].size[0] for t in tiles + ref_tiles) + 10
th = max(t[0].size[1] for t in tiles + ref_tiles) + 22
rows = (len(tiles) + cols - 1) // cols + (len(ref_tiles) + cols - 1) // cols
sheet = Image.new("RGBA", (tw * cols, th * rows + 30), (30, 34, 30, 255))
dr = ImageDraw.Draw(sheet)
dr.text((6, 8), f"{m['name'].upper()}  ({uid})  contact sheet @2x: middle frame of every set, facings 1 and 3; bottom row: existing Machine + Human A at the same scale", fill=(230, 230, 220, 255))
for i, t in enumerate(tiles + [(a, b, 0) for a, b in ref_tiles]):
    x = (i % cols) * tw if i < len(tiles) else ((i - len(tiles)) % cols) * tw
    yrow = i // cols if i < len(tiles) else (len(tiles) + cols - 1) // cols + (i - len(tiles)) // cols
    y = 30 + yrow * th
    cell = Image.new("RGBA", (tw - 4, th - 4), GRASS)
    cell.alpha_composite(t[0], ((tw - 4 - t[0].size[0]) // 2, th - 22 - t[0].size[1]))
    sheet.alpha_composite(cell, (x + 2, y + 2))
    dr.text((x + 6, y + th - 18), t[1], fill=(230, 230, 220, 255))
sheet.save(os.path.join(D, f"{uid}_contact.png"))
m["previews"] = previews
m["contact"] = f"{uid}_contact.png"
json.dump(m, open(os.path.join(D, f"{uid}_manifest.json"), "w"), indent=2)
print(f"G18_VH2_PREVIEW unit={uid} gifs={len(previews)} contact={uid}_contact.png")
