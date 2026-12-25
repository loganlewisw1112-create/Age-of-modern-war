#!/usr/bin/env python3
"""G18 Vhessar v2: faction lineup, caste readability strip and palette check (Done-when 3 and 4). Pillow only.
    python3 tools/art/g18_vh2_lineup.py [--refs /home/claude/vh18/ref]
Reads every unit in docs/g19/vhessar_v2/shotlists.json that has a manifest and writes into docs/g19/vhessar_v2/:
  lineup_1x.png       game zoom: idle frame 0 of every unit, facing 1, standing on one ground line at true scale,
                      beside the Machine Gorilla Brute, Vault Spider, Mega Siege Walker and the Human A trooper
  lineup_2x.png       the same from the @2x sheets
  castes_1x.png       the infantry at game zoom grouped by caste (hood rank 3 / 2 / 1 / 0 / Viper 4, stored in the shotlist "horns" field), facings 1, 3, 5, 7,
                      plus a 4x blow-up, for the "castes tell apart by hood shape alone (no horns)" check
  contact_all.png     one contact page with every unit (idle + signature middle frame, facing 1, @2x)
  palette_check.txt   pixels in any Vhessar sheet within RGB distance 12 of a Machine key colour
                      (hull 64,68,80 / dark 38,40,48 / plate 104,108,120 / mid 84,88,100 / eye 255,96,60):
                      prints PALETTE PASS when there are none."""
import json, os, sys
from PIL import Image, ImageDraw
Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(HERE, "docs/g19/vhessar_v2")
args = sys.argv[1:]
REFS = args[args.index("--refs") + 1] if "--refs" in args else "/home/claude/vh18/ref"
GRASS = (92, 104, 70, 255)
TEAM = (79, 125, 176)
MACHINE = {"machine hull MH": (64, 68, 80), "machine dark MD": (38, 40, 48), "machine plate MP": (104, 108, 120),
           "machine mid MX": (84, 88, 100), "machine eye EYE": (255, 96, 60)}
shot = json.load(open(os.path.join(D, "shotlists.json")))
def complete(k):
    mp = os.path.join(D, k, f"{k}_manifest.json")
    if not os.path.isfile(mp):
        return False
    m = json.load(open(mp))
    return all(os.path.isfile(os.path.join(D, k, s[t])) for s in m["sheets"] for t in ("file", "hd", "mask", "hd_mask"))


units = [k for k in shot if not k.startswith("_") and complete(k)]


def tint(c, mk):
    c = c.copy(); px = c.load(); pm = mk.load()
    for y in range(c.size[1]):
        for x in range(c.size[0]):
            if pm[x, y] > 0:
                r, g, b, a = px[x, y]; k = 0.45 + r / 255 * 0.9
                px[x, y] = (min(255, int(TEAM[0] * k)), min(255, int(TEAM[1] * k)), min(255, int(TEAM[2] * k)), a)
    return c


def cell(uid, st_index, frame, row, k):
    m = json.load(open(os.path.join(D, uid, f"{uid}_manifest.json")))
    if isinstance(st_index, int):
        s = m["sheets"][st_index]
    else:
        c_ = [x for x in m["sheets"] if x["kind"] == st_index] or [x for x in m["sheets"] if x["kind"] == "attack"]
        s = c_[0]
    cw, ch = s["cell"][0] * k, s["cell"][1] * k
    f = s["file"] if k == 1 else s["hd"]; mf = s["mask"] if k == 1 else s["hd_mask"]
    j = frame if frame >= 0 else len(s["frames"]) // 2
    im = Image.open(os.path.join(D, uid, f)).convert("RGBA").crop((j * cw, row * ch, (j + 1) * cw, (row + 1) * ch))
    mk = Image.open(os.path.join(D, uid, mf)).convert("L").crop((j * cw, row * ch, (j + 1) * cw, (row + 1) * ch))
    return tint(im, mk), (s["pivot"][0] * k, s["pivot"][1] * k), m["name"]


def ground_line(items, k, title, label_k=1):
    """items: [(img, pivot, label)] -> one image with every pivot on one ground line."""
    crops = []
    for img, piv, lab in items:
        b = img.getchannel("A").getbbox() or (0, 0, 1, 1)
        crops.append((img.crop((b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2)), (int(piv[0]) - b[0] + 2, int(piv[1]) - b[1] + 2), lab))
    up = max(c[1][1] for c in crops); down = max(c[0].size[1] - c[1][1] for c in crops)
    W = sum(c[0].size[0] + 6 * k for c in crops) + 10
    lab_h = 12 * label_k
    H = up + down + 26 + lab_h * 2
    out = Image.new("RGBA", (W, H), GRASS)
    dr = ImageDraw.Draw(out)
    dr.text((4, 2), title, fill=(240, 235, 215, 255))
    x = 6; gy = 20 + up
    for i, (im, piv, lab) in enumerate(crops):
        out.alpha_composite(im, (x, gy - piv[1]))
        dr.text((x, gy + down + 4 + (lab_h if i % 2 else 0)), lab, fill=(240, 235, 215, 255))
        x += im.size[0] + 6 * k
    return out


def refs(k):
    rj = json.load(open(os.path.join(REFS, "refs.json")))
    out = []
    for nm, lab in [("brute", "MACHINE Brute"), ("vault_spider", "MACHINE Vault Spider"), ("mega_walker", "MACHINE Mega Walker")]:
        im = Image.open(os.path.join(REFS, f"{nm}_r1_k{k}.png")).convert("RGBA")
        out.append((im, tuple(rj[f"{nm}_r1_k{k}"]), lab))
    s = Image.open(os.path.join(REFS, "soldier_k1.png")).convert("RGBA"); sp = rj["soldier_k1"]
    if k == 2:
        s = s.resize((s.size[0] * 2, s.size[1] * 2), Image.NEAREST); sp = [sp[0] * 2, sp[1] * 2]
    out.insert(0, (s, tuple(sp), "HUMAN A trooper"))
    return out


order = [g for g in ("infantry", "beast", "vehicle")]
by_group = {g: [u for u in units if shot[u]["group"] == g] for g in order}
for k in (1, 2):
    items = refs(k) + [cell(u, 0, 0, 1, k) for g in order for u in by_group[g]]
    ground_line(items, k, f"VHESSAR GROUND ARMY v2 - lineup at {'game zoom (1x)' if k == 1 else '@2x'}, idle frame 0, facing 1, true scale; left: existing Human A and Machine at the same scale").save(os.path.join(D, f"lineup_{k}x.png"))

# caste strip
castes = [("Hierarch caste - huge hood, bronze circlet", 3), ("Ritual soldier caste - wide war-hood, eye-mark", 2), ("Planter caste - narrow tall priest hood", 1), ("Thrall caste - ragged frill, no hood", 0), ("Viper special forces - armoured blade-hood, power armour", 4)]
rows = []
for name, hn in castes:
    us = [u for u in by_group["infantry"] if shot[u].get("horns") == hn]
    items = []
    for u in us:
        for r in (1, 3, 5, 7):
            img, piv, nm = cell(u, 0, 0, r, 1)
            items.append((img, piv, f"{nm} f{r}"))
    if items:
        rows.append(ground_line(items, 1, name))
if rows:
    W = max(r.size[0] for r in rows); H = sum(r.size[1] for r in rows)
    strip = Image.new("RGBA", (W, H), GRASS); y = 0
    for r in rows:
        strip.alpha_composite(r, (0, y)); y += r.size[1]
    strip.save(os.path.join(D, "castes_1x.png"))
    strip.resize((W * 4, H * 4), Image.NEAREST).save(os.path.join(D, "castes_1x_zoom4.png"))

# contact page with every unit
tiles = []
for g in order:
    for u in by_group[g]:
        for kind in ("idle", "signature"):
            img, piv, nm = cell(u, kind, -1 if kind == "signature" else 0, 1, 2)
            b = img.getchannel("A").getbbox()
            tiles.append((img.crop((b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2)), f"{nm} - {kind}"))
cols = 6
tw = min(420, max(t[0].size[0] for t in tiles) + 8); th = min(320, max(t[0].size[1] for t in tiles)) + 20
page = Image.new("RGBA", (tw * cols, th * ((len(tiles) + cols - 1) // cols) + 26), (30, 34, 30, 255))
dr = ImageDraw.Draw(page)
dr.text((6, 6), f"VHESSAR GROUND ARMY - all {len(units)} units @2x, facing 1: idle and the middle frame of the signature move (per-unit contact sheets and GIFs in each unit folder)", fill=(230, 230, 220, 255))
for i, (im, lab) in enumerate(tiles):
    x, y = (i % cols) * tw, 26 + (i // cols) * th
    c = Image.new("RGBA", (tw - 4, th - 4), GRASS)
    if im.size[0] > tw - 8 or im.size[1] > th - 26:
        s = min((tw - 8) / im.size[0], (th - 26) / im.size[1]); im = im.resize((int(im.size[0] * s), int(im.size[1] * s)), Image.NEAREST)
    c.alpha_composite(im, ((tw - 4 - im.size[0]) // 2, th - 22 - im.size[1]))
    page.alpha_composite(c, (x + 2, y + 2))
    dr.text((x + 6, y + th - 18), lab, fill=(230, 230, 220, 255))
page.save(os.path.join(D, "contact_all.png"))

# palette check over every sheet (1x and @2x, not masks)
hits = {}
total = 0
for u in units:
    for f in sorted(os.listdir(os.path.join(D, u))):
        if not f.endswith(".png") or "_mask" in f or f.endswith("_contact.png") or f.endswith("_icon.png"):
            continue
        im = Image.open(os.path.join(D, u, f)).convert("RGBA")
        # team-cloth pixels are stored grey and tinted to the player colour in game: they are not faction palette
        mf = os.path.join(D, u, f[:-4] + "_mask.png")
        if os.path.isfile(mf):
            mk = Image.open(mf).convert("L")
            if mk.size == im.size:
                clear = Image.new("RGBA", im.size, (0, 0, 0, 0))
                im = Image.composite(clear, im, mk.point(lambda v: 255 if v > 0 else 0))
        cols_ = im.getcolors(maxcolors=1 << 24) or []
        for cnt, (r, g, b, a) in cols_:
            if a < 128:
                continue
            total += cnt
            for nm, (R, G, B) in MACHINE.items():
                if (r - R) ** 2 + (g - G) ** 2 + (b - B) ** 2 <= 144:
                    hits.setdefault((u, nm), 0)
                    hits[(u, nm)] += cnt
with open(os.path.join(D, "palette_check.txt"), "w") as f:
    f.write(f"units scanned: {len(units)} ({', '.join(units)})\nopaque pixels scanned (team-mask pixels excluded, they are tinted in game): {total}\nthreshold: RGB distance <= 12 from a Machine key colour\n")
    for (u, nm), c in sorted(hits.items()):
        f.write(f"HIT {u} {nm} pixels={c}\n")
    f.write("PALETTE PASS\n" if not hits else f"PALETTE FAIL hits={len(hits)}\n")

# material palette check: every Color8 constant in the kit and the unit models, expanded to the house 5-tone ramp
# (tools/art/g7_cn_lib.gd ramp: deep/shade lean toward COLD hue 0.62, lit/glint toward WARM 0.13), must keep
# RGB distance > 12 from every Machine key colour. This is the faction palette; the pixel scan above also counts
# pixels the shared renderer makes at material borders and outlines.
import colorsys, glob, re
def tone(rgb, v, toward, t, ds):
    h, sat, val = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
    if sat > 0.04:
        d = ((toward - h + 0.5) % 1.0) - 0.5
        h = (h + d * t) % 1.0
    r, g, b = colorsys.hsv_to_rgb(h, min(1, max(0, sat + ds)), min(1, max(0, val * v)))
    return (round(r * 255), round(g * 255), round(b * 255))
def ramp(rgb):
    return [tone(rgb, 0.5, 0.62, 0.10, 0.06), tone(rgb, 0.72, 0.62, 0.05, 0.03), rgb, tone(rgb, 1.17, 0.13, 0.04, -0.04), tone(rgb, 1.42, 0.13, 0.08, -0.12)]
mat_hits = []
nconst = 0
GDS = sorted(glob.glob(os.path.join(HERE, "tools/art/g18_vh2_*.gd")))
for gd in GDS:
    for name, r, g, b in re.findall(r"(?:const|var) (\w+)\s*:?=\s*Color8\((\d+),\s*(\d+),\s*(\d+)", open(gd).read()):
        nconst += 1
        for i, c in enumerate(ramp((int(r), int(g), int(b)))):
            for nm, (R, G, B) in MACHINE.items():
                if (c[0] - R) ** 2 + (c[1] - G) ** 2 + (c[2] - B) ** 2 <= 144:
                    mat_hits.append(f"{os.path.basename(gd)} {name} tone{i} {c} ~ {nm}")
with open(os.path.join(D, "palette_check.txt"), "a") as f:
    f.write(f"\nMATERIAL palette: {nconst} Color8 constants (all g18_vh2_*.gd: kit, libs, unit models) x 5 ramp tones\n")
    for h in mat_hits:
        f.write(f"MAT HIT {h}\n")
    f.write("MATERIAL PALETTE PASS\n" if not mat_hits else f"MATERIAL PALETTE FAIL hits={len(mat_hits)}\n")
lines = open(os.path.join(D, "palette_check.txt")).read().splitlines()
print([l for l in lines if l.startswith("PALETTE")][-1], lines[-1], f"units={len(units)}")
