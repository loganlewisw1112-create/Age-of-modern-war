"""One board with every Blight roster unit as the spec lists them (42 core units, 5 families), idle pose, named."""
import json
import struct
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, "/tmp/bk")
from blight_sheet import ACC, BG, DIM, F_LABEL, F_TITLE, PPM1, TXT, crop, font  # noqa: E402

FAMILIES = [
    ("FUNGAL HORRORS  /  10", [("gnasher", "Gnasher"), ("shelfback", "Shelfback"), ("blister", "Blister"), ("melter", "Melter"),
                               ("broodcap", "Broodcap"), ("howler", "Howler"), ("dragger", "Dragger"), ("mawroot", "Maw Root"),
                               ("strangler", "Strangler"), ("gnawroot", "Gnawroot")]),
    ("WAR-BUGS  /  18", [("cleaver", "Cleaver"), ("quiller", "Quiller"), ("gorer", "Gorer"), ("lobber", "Lobber"), ("flakmaw", "Flakmaw"),
                         ("delver", "Delver"), ("crusher", "Crusher"), ("sower", "Sower"), ("brooder", "Brooder"),
                         ("stinghound", "Stinghound"), ("retcher", "Retcher"), ("rupture", "Rupture"), ("flenser", "Flenser"),
                         ("stinger", "Stinger"), ("mourner", "Mourner"), ("pitlurker", "Pitlurker"), ("sunderer", "Sunderer"),
                         ("weaver", "Weaver")]),
    ("LASHERS  /  6", [("lasher", "Lasher"), ("alpha", "Lasher Alpha"), ("thresher", "Thresher"), ("vaulter", "Vaulter"),
                       ("hatchripper", "Hatchripper"), ("hush", "Hush")]),
    ("FLYERS  /  5", [("swarmer", "Swarmer"), ("snatcher", "Snatcher"), ("broodwing", "Broodwing"), ("drifter", "Drifter"),
                      ("dangler", "Dangler")]),
    ("TITANS  /  3", [("shroudwalker", "Shroudwalker"), ("behemoth", "Behemoth"), ("maelstrom", "Maelstrom")]),
]
CW, CH = 300, 250   # cell size on the board


def extent(path):
    b = open(path, "rb").read(8 + 12 * 200000)
    nv = struct.unpack("<i", b[:4])[0]
    raw = open(path, "rb").read(8 + 12 * nv)[8:]
    p = np.frombuffer(raw, np.float32).reshape(-1, 3)   # stored as Godot (x, up, z)
    return p.min(0), p.max(0)


def main():
    R, meta = [], []
    for fam, units in FAMILIES:
        for key, name in units:
            m = f"/tmp/bk/mesh/{key}_idle.bin"
            lo, hi = extent(m)
            span = float(max(hi[0] - lo[0], hi[2] - lo[2]) * 1.15 + 0.5)
            height = float(hi[1] - lo[1])
            ppm = float(min(560 / (span * 1.0), 470 / (height * 0.9 + span * 0.5 + 0.3)))
            R.append({"out": f"/tmp/bk/out/rb_{key}.png", "w": 640, "h": 540, "ppm": ppm, "th": float((lo[1] + hi[1]) * 0.5), "glow": 1,
                      "objects": [{"mesh": m, "pos": [0, 0, 0], "yaw": 0.35}]})
            meta.append((key, name, ppm / PPM1, float(height)))
    json.dump({"renders": R}, open("/tmp/bk/job_rb.json", "w"))
    r = subprocess.run(["xvfb-run", "-a", "godot", "--rendering-driver", "opengl3", "--path", "/tmp/bk", "-s", "blight_render.gd", "--",
                        "--job=/tmp/bk/job_rb.json"], capture_output=True, text=True, timeout=290)
    if "BLIGHT_RENDER_OK" not in r.stdout:
        raise SystemExit(r.stdout[-1500:] + r.stderr[-1500:])
    scale = {k: (z, h) for k, _, z, h in meta}
    per_row = 6
    blocks = []
    for fam, units in FAMILIES:
        rows = [units[i:i + per_row] for i in range(0, len(units), per_row)]
        blocks.append((fam, rows))
    H = 200 + sum(60 + len(rows) * (CH + 56) for _, rows in blocks) + 20
    W = 40 + per_row * (CW + 16)
    out = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(out)
    d.text((24, 14), "BLIGHT  /  FULL ROSTER", font=font(F_TITLE, 88), fill=TXT)
    d.text((28, 112), "EVERY UNIT IN THE SPEC'S ROSTER  /  42 CORE UNITS IN 5 FAMILIES  /  IDLE POSE, APPROVED MODELS",
           font=font(F_LABEL, 20), fill=ACC)
    d.text((28, 142), "Each unit is framed to fit its cell (not one scale): the height under each name is the unit's real height.",
           font=font(F_LABEL, 17), fill=DIM)
    y = 190
    n = 0
    for fam, rows in blocks:
        d.rectangle((14, y, W - 14, y + 1), fill=(56, 60, 52))
        d.text((20, y + 12), fam, font=font(F_LABEL, 24), fill=TXT)
        y += 56
        for rw in rows:
            x = 20
            for key, name in rw:
                n += 1
                im = crop(f"/tmp/bk/out/rb_{key}.png", 10)
                sc = min(CW / im.width, CH / im.height)
                im = im.resize((max(1, int(im.width * sc)), max(1, int(im.height * sc))))
                cell = Image.new("RGB", (CW, CH), tuple(int(c) for c in Image.open(f"/tmp/bk/out/rb_{key}.png").convert("RGB").getpixel((3, 3))))
                cell.paste(im, ((CW - im.width) // 2, CH - im.height))
                out.paste(cell, (x, y))
                d.text((x + 4, y + CH + 6), f"{n}. {name}", font=font(F_LABEL, 20), fill=TXT)
                d.text((x + 4, y + CH + 30), f"{scale[key][1]:.1f} m tall", font=font(F_LABEL, 15), fill=DIM)
                x += CW + 16
            y += CH + 56
    out.save("/tmp/bk/out/blight_full_roster.png")
    print("board", out.size, "units", n)


if __name__ == "__main__":
    main()
