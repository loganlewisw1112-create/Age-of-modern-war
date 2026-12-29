"""End of G13: makes a packed air wing floor picture taller at the top (gryphon_lift, gryphon_turn and wyvern_full cut the hangar's back corner off flat).
The old pack is taken apart and every pixel of it goes into the new one; only the rows above it are new. They come from the same models through
  godot --headless --path . -s tools/art/g13_air_floor_layers.gd -- --view=<view> --out=<dir>/<view> --rows=-64:64
The rows below 0 of that strip are drawn a second time on purpose: they are compared with the old pack.

  py -3.13 tools/art/g13_air_floor_raise.py --lay=<dir of the strips> --old=<folder with the old packs and manifest.json> view ...
"""
import json, os, struct, sys
import numpy as np
import g13_air_floor_pack as pk


def old_layers(path, d):
    """Every frame of a pack as its layers, as the game puts them together."""
    blob = open(path, "rb").read()
    W, H = d["size"]
    s = blob[d["still"][0]:d["still"][0] + d["still"][1]]
    p, still = 4 + 20 * pk.LAYERS, []
    for l in range(pk.LAYERS):
        x, y, w, h, size = struct.unpack_from("<5i", s, 4 + 20 * l)
        a = np.zeros((H + -H % pk.T, W + -W % pk.T), "<u4")
        if size:
            a[y:y + h, x:x + w] = pk.unwebp(s[p:p + size])
        still.append(a)
        p += size
    chunk, at = None, -1

    def frame(k):
        nonlocal chunk, at
        if k // pk.SEG != at:
            at = k // pk.SEG
            o, size = d["segs"][at]
            c = blob[o:o + size]
            ints = struct.unpack_from("<I", c, 8)[0]
            chunk = (c, np.frombuffer(c, "<i4", ints, 16).tolist(), pk.unwebp(c[16 + 4 * ints:]))
        return [pk.lay(chunk, still, k % pk.SEG, l, (H, W)) for l in range(pk.LAYERS)]
    return frame


def split(layers):
    hall, own = np.zeros_like(layers[0]), np.zeros(layers[0].shape, np.uint8)
    for i in range(1, pk.LAYERS):
        hall |= layers[i]
        own = np.where(layers[i] != 0, i, own).astype(np.uint8)
    return layers[0], hall, own


def raise_view(view, lay, old):
    d = json.load(open(os.path.join(old, "manifest.json")))["views"][view]
    get = old_layers(os.path.join(old, d["file"]), d)
    strip = pk.frame
    d0 = os.path.join(lay, view)
    up = json.load(open(os.path.join(d0, "view_0.json")))["origin"][1] - d["origin"][1]
    up = int(round(up))
    low = {"px": 0, "bad": 0, "own": 0, "new": 0}

    def frame(_dir, k):
        g, h, o = split(get(k))
        tg, th, to = strip(d0, k)
        n = tg.shape[0] - up
        low["px"] = n * tg.shape[1]
        low["bad"] = max(low["bad"], int((tg[up:] != g[:n]).sum() + (th[up:] != h[:n]).sum()))
        low["own"] = max(low["own"], int((to[up:] != o[:n]).sum()))
        low["new"] = max(low["new"], int((tg[:up] != tg[0, 0]).sum() + (th[:up] != 0).sum()))
        low["edge"] = max(low.get("edge", 0), int((tg[0] != tg[0, 0]).sum() + (th[0] != 0).sum()))
        return np.vstack([tg[:up], g]), np.vstack([th[:up], h]), np.vstack([to[:up], o])

    v = {"view": view, "file": d["file"][:-8], "frames": d["frames"], "key": d["key"], "canvas": d["canvas"], "hall": d["hall"], "depth_per_tile": 1.0,
         "crop": [d["crop"][0], d["crop"][1] - up, d["crop"][2], d["crop"][3] + up], "origin": [d["origin"][0], d["origin"][1] + up],
         "bands": [{"depth": l["depth_tiles"]} for l in d["layers"][2:]]}
    work = os.path.join(lay, "raise", view)
    os.makedirs(work, exist_ok=True)
    with open(os.path.join(work, "view_0.json"), "w") as f:
        json.dump(v, f)
    for k in range(d["frames"]):
        open("%s/f%03d_band.png" % (work, k), "wb").close()      # the packer only asks whether every frame is there
    pk.frame = frame
    try:
        bad = pk.run(view, os.path.join(lay, "raise"), os.path.join(lay, "none"))
    finally:
        pk.frame = strip
    man_path = os.path.join(pk.OUT, "manifest.json")
    man = json.load(open(man_path))
    new = man["views"][view]
    new["up"] = up
    with open(man_path, "w", newline="\n") as f:
        json.dump(man, f, separators=(",", ":"), sort_keys=True)
    now = old_layers(os.path.join(pk.OUT, new["file"]), new)
    differ = 0
    for k in range(d["frames"]):
        for a, b in zip(get(k), now(k)):
            differ += int((a != b[up:]).sum())
    print("RAISED %s up=%d new_px=%d top_row_px=%d strip_px_differ=%d of %d strip_owner_differ=%d old_px_differ_in_all_frames=%d" % (
        view, up, low["new"], low["edge"], low["bad"], low["px"], low["own"], differ), flush=True)
    return bad + differ + low["edge"]


if __name__ == "__main__":
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    r = 0
    for name in [a for a in sys.argv[1:] if not a.startswith("--")]:
        r += raise_view(name, opt["lay"], opt["old"])
    sys.exit(1 if r else 0)
