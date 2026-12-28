#!/usr/bin/env python3
"""G13 UGV contact sheets + animated viewer (Done-when 3: judge the art by eye without Godot).

    python3 tools/art/g13_ugv_contact.py --units <dir> --buildings <dir> --out <dir> [--mbt assets/generated/units/mbt.png]

Writes <out>/contact_fleet.png (all 9 drones + the game's MBT for scale), <out>/contact_<id>.png (every state of
one drone, facing row 1), <out>/contact_buildings.png, and <out>/ugv_viewer.html (self-contained: every 1x sheet
embedded, plays each animation at its manifest fps, any facing, team-colour tint, tier-3 kit overlays).
"""
import argparse
import base64
import io
import json
import os

from PIL import Image, ImageDraw

IDS = ["a_ugv_l_picket", "a_ugv_m_picket", "a_ugv_h_picket", "a_ugv_l_skyward", "a_ugv_m_skyward",
       "a_ugv_h_skyward", "a_ugv_l_breaker", "a_ugv_m_breaker", "a_ugv_h_breaker"]
BG = (92, 104, 70, 255)
PANEL = (30, 34, 30, 255)
TXT = (230, 230, 220)
TEAM = (79, 125, 176)


def tint(img, mask):
    """Team tint as the game does it: greyscale pixels under the mask take the team colour."""
    img = img.convert("RGBA")
    m = mask.convert("RGBA").getchannel("A")
    out = img.copy()
    px = out.load()
    mp = m.load()
    for y in range(out.height):
        for x in range(out.width):
            if mp[x, y] > 128 and px[x, y][3] > 0:
                r, g, b, a = px[x, y]
                l = (r + g + b) / 3 / 255
                px[x, y] = (int(TEAM[0] * l * 1.6), int(TEAM[1] * l * 1.6), int(TEAM[2] * l * 1.6), a)
    return out


def frame(path, cw, ch, c, r):
    return Image.open(path).convert("RGBA").crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))


def label_cell(img, text, zoom, sub=""):
    w, h = img.width * zoom, img.height * zoom
    cell = Image.new("RGBA", (max(w, 8 * len(text) + 8), h + 30), PANEL)
    bg = Image.new("RGBA", (w, h), BG)
    bg.alpha_composite(img.resize((w, h), Image.NEAREST))
    cell.paste(bg, ((cell.width - w) // 2, 0))
    d = ImageDraw.Draw(cell)
    d.text((4, h + 3), text, fill=TXT)
    if sub:
        d.text((4, h + 16), sub, fill=(160, 168, 150))
    return cell


def grid(cells, cols, title):
    cw = max(c.width for c in cells) + 6
    rows = (len(cells) + cols - 1) // cols
    rh = [max(c.height for c in cells[r * cols:(r + 1) * cols]) + 6 for r in range(rows)]
    out = Image.new("RGBA", (cw * cols + 6, sum(rh) + 36), PANEL)
    ImageDraw.Draw(out).text((8, 10), title, fill=TXT)
    y = 30
    for r in range(rows):
        for i, c in enumerate(cells[r * cols:(r + 1) * cols]):
            out.paste(c, (6 + i * cw, y))
        y += rh[r]
    return out


def widest_blob_box(im, thr=128):
    from collections import deque
    w, h = im.size
    a = im.getchannel("A").load()
    seen = bytearray(w * h)
    best = (0, None)
    for y in range(h):
        for x in range(w):
            if seen[y * w + x] or a[x, y] < thr:
                continue
            q = deque([(x, y)])
            seen[y * w + x] = 1
            box = [x, y, x, y]
            while q:
                cx, cy = q.popleft()
                box = [min(box[0], cx), min(box[1], cy), max(box[2], cx), max(box[3], cy)]
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and a[nx, ny] >= thr:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if box[2] - box[0] > best[0]:
                best = (box[2] - box[0], box)
    b = best[1]
    return (max(0, b[0] - 4), max(0, b[1] - 4), min(w, b[2] + 5), min(h, b[3] + 5))


def b64(path):
    with open(path, "rb") as f:
        return "data:image/png;base64," + base64.b64encode(f.read()).decode()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--units", required=True)
    ap.add_argument("--buildings", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--mbt", default="")
    ap.add_argument("--fx", default="")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    mans = {u: json.load(open(os.path.join(a.units, u, u + "_manifest.json"))) for u in IDS}

    # ---- fleet overview (row 1 idle frame 0, true scale) + the game's MBT for size
    cells = []
    for u in IDS:
        e = mans[u]["states"]["idle"]
        im = frame(os.path.join(a.units, u, u + "_idle.png"), *e["cell"], 0, 1)
        mk = frame(os.path.join(a.units, u, u + "_idle_mask.png"), *e["cell"], 0, 1)
        cells.append(label_cell(tint(im, mk), mans[u]["name"], 4, "%s / %s hull" % (mans[u]["role"], mans[u]["hull"])))
    if a.mbt and os.path.isfile(a.mbt):
        m = Image.open(a.mbt).convert("RGBA")
        sub = m.crop(widest_blob_box(m))          # exactly one drawn MBT facing (no neighbouring cells)
        cells.append(label_cell(sub, "Human A MBT (scale)", 4, "existing game sprite"))
    grid(cells, 5, "G13 UGV FLEET - TRUE SCALE (4x), facing row 1, team colour applied").save(os.path.join(a.out, "contact_fleet.png"))

    # ---- one sheet per drone: every state, row 1 (repair row 0)
    for u in IDS:
        cells = []
        for st, e in mans[u]["states"].items():
            rr = 0 if st == "repair" else 1
            p = os.path.join(a.units, u, "%s_%s.png" % (u, st))
            pm = os.path.join(a.units, u, "%s_%s_mask.png" % (u, st))
            for c in range(e["frames"]):
                cells.append(label_cell(tint(frame(p, *e["cell"], c, rr), frame(pm, *e["cell"], c, rr)), "%s %d" % (st, c), 3))
            for kk in ("ow", "oa"):
                if "overlays" in e and st == "idle":
                    base = tint(frame(p, *e["cell"], 0, rr), frame(pm, *e["cell"], 0, rr))
                    base.alpha_composite(frame(os.path.join(a.units, u, "%s_%s_%s.png" % (u, st, kk)), *e["cell"], 0, rr))
                    cells.append(label_cell(base, "idle+%s" % kk, 3, "tier-3 kit"))
        grid(cells, 6, "%s (%s) - every state, facing row 1" % (mans[u]["name"], u)).save(os.path.join(a.out, "contact_%s.png" % u))

    # ---- buildings
    bm = {k: json.load(open(os.path.join(a.buildings, "ugv_%s_manifest.json" % k))) for k in ("works", "bay")}
    cells = []
    picks = [("works", "idle_l1", 0), ("works", "idle_l2", 0), ("works", "idle_l3", 0), ("works", "construct", 3),
             ("works", "up_l2_l3", 5), ("works", "burning_l2", 2), ("works", "ruin_l3", 0),
             ("bay", "idle_l1", 0), ("bay", "idle_l2", 0), ("bay", "construct", 4), ("bay", "doors_l1", 5),
             ("bay", "ramp_l2", 5), ("bay", "hatch_l2", 5), ("bay", "lift_l2", 3), ("bay", "burning_l1", 1), ("bay", "ruin_l2", 0)]
    for kind, nm, c in picks:
        e = bm[kind]["anims"][nm]
        p = os.path.join(a.buildings, "ugv_%s_%s.png" % (kind, nm))
        im = frame(p, *e["cell"], c, 0)
        mk = frame(os.path.join(a.buildings, "ugv_%s_%s_mask.png" % (kind, nm)), *e["cell"], c, 0)
        cells.append(label_cell(tint(im, mk), "%s %s f%d" % (kind, nm, c), 1))
    for ln, lv in ((1, "idle_l1"), (2, "idle_l3")):
        for role in ("picket", "skyward", "breaker"):
            nm = "line%d_%s" % (ln, role)
            e = bm["works"]["anims"][nm]
            be = bm["works"]["anims"][lv]
            base = tint(frame(os.path.join(a.buildings, "ugv_works_%s.png" % lv), *be["cell"], 0, 0),
                        frame(os.path.join(a.buildings, "ugv_works_%s_mask.png" % lv), *be["cell"], 0, 0))
            ov = frame(os.path.join(a.buildings, "ugv_works_%s.png" % nm), *e["cell"], 5, 0)
            off = (int(be["pivot"][0] - e["pivot"][0]), int(be["pivot"][1] - e["pivot"][1]))
            base.alpha_composite(ov, off)
            cells.append(label_cell(base, "works %s f5 (over %s)" % (nm, lv), 1))
    grid(cells, 3, "G13 UGV WORKS (8x5) + UGV BAY (4x5) - key frames, 1x").save(os.path.join(a.out, "contact_buildings.png"))

    # ---- effects (spec 5d)
    fxm = None
    if a.fx:
        fxm = json.load(open(os.path.join(a.fx, "ugv_fx_manifest.json")))
        cells = []
        for nm, e in fxm["fx"].items():
            im = Image.open(os.path.join(a.fx, "ugv_fx_%s@2x.png" % nm)).convert("RGBA")
            cells.append(label_cell(im, "%s (%d frames, @2x)" % (nm, e["frames"]), 1))
        grid(cells, 1, "G13 UGV EFFECTS (spec 5d) - every frame, @2x").save(os.path.join(a.out, "contact_fx.png"))

    # ---- animated viewer
    data = {"units": {}, "buildings": {}}
    for u in IDS:
        st = {}
        for s, e in mans[u]["states"].items():
            ent = {"frames": e["frames"], "fps": e["fps"], "loop": e["loop"], "rows": e["rows"], "cell": e["cell"], "pivot": e["pivot"],
                   "img": b64(os.path.join(a.units, u, "%s_%s.png" % (u, s))), "mask": b64(os.path.join(a.units, u, "%s_%s_mask.png" % (u, s)))}
            if "overlays" in e:
                ent["ow"] = b64(os.path.join(a.units, u, "%s_%s_ow.png" % (u, s)))
                ent["oa"] = b64(os.path.join(a.units, u, "%s_%s_oa.png" % (u, s)))
            st[s] = ent
        data["units"][u] = {"name": mans[u]["name"], "states": st}
    for k in ("works", "bay"):
        an = {}
        for nm, e in bm[k]["anims"].items():
            an[nm] = {"frames": e["frames"], "fps": e["fps"], "loop": e["loop"], "cell": e["cell"], "pivot": e["pivot"], "overlay": e.get("overlay", False),
                      "img": b64(os.path.join(a.buildings, "ugv_%s_%s.png" % (k, nm))), "mask": b64(os.path.join(a.buildings, "ugv_%s_%s_mask.png" % (k, nm)))}
        data["buildings"][k] = an
    if fxm:
        an = {}
        for nm, e in fxm["fx"].items():
            an[nm] = {"frames": e["frames"], "fps": e["fps"], "loop": e["loop"], "cell": e["cell"], "pivot": e["pivot"], "overlay": False,
                      "img": b64(os.path.join(a.fx, "ugv_fx_%s.png" % nm)), "mask": b64(os.path.join(a.fx, "ugv_fx_%s_mask.png" % nm))}
        data["buildings"]["fx"] = an
    tpl = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "g13_ugv_viewer.html")).read()
    with open(os.path.join(a.out, "ugv_viewer.html"), "w") as f:
        f.write(tpl.replace("/*DATA*/null", json.dumps(data)))
    print("G13_UGV_CONTACT wrote", sorted(os.listdir(a.out)))


if __name__ == "__main__":
    main()
