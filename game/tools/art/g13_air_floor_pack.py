"""G13 slice 5 (s5-imp1): packs the approved air wing floors for the game, from the pieces tools/art/g13_air_floor_layers.gd wrote. No pixel is changed.

Layers of a view, back to front: ground (rock, rooms, tubes, hall), flat (shadows, painted marks, what lies level with the floor), band 0..4 (what stands, by
depth). Every pixel of the hall scene is in exactly one of flat and the bands, so together they are the kit's picture; a vehicle of the match goes between two bands.
A layer is a still picture (pixels that are the same in every frame of the loop) and 32 px tiles of the rest; equal tiles are kept once in a chunk of 16 frames.
Result: assets/art/g13_air/floors/<view>.airpack + manifest.json, read by presentation/art/air_art13.gd (floor_rects). Bytes, little endian:
  still chunk   u32 layers, per layer 5 x i32 (x y w h, bytes), then the WebP pictures
  loop chunk    u32 layers, tiles in a row of the atlas, count of ints, WebP bytes; the ints; the atlas. Ints: for each frame x layer where its runs begin (and one
                more: the end), then two a run: atlas tile << 8 | tiles, row << 16 | column

  py -3.13 tools/art/g13_air_floor_pack.py --lay=<dir of the pieces> [--still=<dir>] view ...
After most floors were approved the kit's rock grew by one row of tiles at the right edge (commit 8cb7f6646, for the Seraph tube), so the kit draws a strip there that is not in
the approved pictures. Where the picture stands still and the approved key picture differs, the approved pixel is taken (`rim` in the output counts them).
Every frame is read back from the pack and compared with the pieces, whole kit frames and the approved key picture (docs/g13/contact/floors).
"""
import glob, io, json, os, struct, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(GAME, "assets", "art", "g13_air", "floors")
SEG, T, LAYERS = 16, 32, 7
NAMES = ["ground", "flat", "band_0", "band_1", "band_2", "band_3", "band_4"]
ORDER = ["air_basilisk", "air_seraph", "air_hospital", "air_gryphon", "air_wyvern", "air_furies", "air_stores"]   # the owner's bunker order, shallow to deep
TYPES = {"air_basilisk": ["basilisk_full"], "air_seraph": ["seraph_rooms", "seraph_module"], "air_hospital": ["hospital_rooms"], "air_gryphon": ["gryphon_lift", "gryphon_turn"],
         "air_wyvern": ["wyvern_full", "wyvern_turn"], "air_furies": ["furies_lift"], "air_stores": ["stores_lift"]}
MS = 140          # the approved loops' frame time (tools/art/g13_floor_gif.py)


def pic(path):
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] == 0] = 0
    return a.view("<u4")[..., 0]


def webp(a):
    b = io.BytesIO()
    Image.fromarray(np.ascontiguousarray(a).view(np.uint8).reshape(a.shape + (4,)), "RGBA").save(b, "WEBP", lossless=True, quality=100, method=6, exact=True)
    return b.getvalue()


def unwebp(b):
    a = np.array(Image.open(io.BytesIO(b)).convert("RGBA"))
    return a.view("<u4")[..., 0]


def owner(hall, band):
    """Layer of each hall pixel, 0 where the hall draws nothing. The renderer names no owner for shadows, marks on the floor and light: flat. An outline belongs to what it goes round."""
    own = band.copy()
    solid = (hall >> 24) >= 153
    b = np.where(band >= 2, band, 0)
    near = np.zeros_like(b)
    near[1:] = np.maximum(near[1:], b[:-1])
    near[:-1] = np.maximum(near[:-1], b[1:])
    near[:, 1:] = np.maximum(near[:, 1:], b[:, :-1])
    near[:, :-1] = np.maximum(near[:, :-1], b[:, 1:])
    own = np.where((band == 0) & solid & (near > 0), near, own)
    own = np.where(own == 0, 1, own)
    return np.where((hall >> 24) == 0, 0, own).astype(np.uint8)


def frame(d, k):
    g = pic("%s/f%03d_ground.png" % (d, k))
    h = pic("%s/f%03d_hall.png" % (d, k))
    return g, h, owner(h, np.array(Image.open("%s/f%03d_band.png" % (d, k)).convert("L")))


def over(g, h):
    """Godot's Image.blend_rect of an RGBA8 picture on an opaque one."""
    s = np.ascontiguousarray(h).view(np.uint8).reshape(h.shape + (4,)).astype(np.float32) / np.float32(255)
    d = np.ascontiguousarray(g).view(np.uint8).reshape(g.shape + (4,)).astype(np.float32) / np.float32(255)
    inv = np.float32(1) - s[..., 3:]
    a = d[..., 3:] * inv + s[..., 3:]
    c = (d[..., :3] * d[..., 3:] * inv + s[..., :3] * s[..., 3:]) / np.where(a == 0, 1, a)
    r = np.clip(np.concatenate([c, a], 2) * np.float32(255), 0, 255).astype(np.uint8).view("<u4")[..., 0]
    return np.where((h >> 24) == 0, g, r)


def approved(path, crop, shape):
    """The owner's key picture, cut as the pieces are; None without one."""
    if not os.path.exists(path):
        return None
    a = pic(path)
    if a.shape != shape:
        a = a[crop[1]:crop[1] + crop[3], crop[0]:crop[0] + crop[2]]
    return a if a.shape == shape else None


def still_chunk(pics):
    head, body, px = b"", b"", 0
    for a in pics:
        ys, xs = np.flatnonzero(a.any(1)), np.flatnonzero(a.any(0))
        if not len(ys):
            head += struct.pack("<5i", 0, 0, 0, 0, 0)
            continue
        y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
        w = webp(a[y0:y1, x0:x1])
        px += int((y1 - y0) * (x1 - x0))
        head += struct.pack("<5i", x0, y0, x1 - x0, y1 - y0, len(w))
        body += w
    return struct.pack("<I", len(pics)) + head + body, px


def loop_chunk(frames):
    """frames: per frame a list of layers, each the padded picture of its moving pixels."""
    seen, tiles, starts, runs = {}, [], [], []
    lists = []
    for layers in frames:
        for a in layers:
            h, w = a.shape
            q = a.reshape(h // T, T, w // T, T).swapaxes(1, 2)
            ty, tx = np.nonzero(q.any((2, 3)))
            l = []
            for y, x in zip(ty.tolist(), tx.tolist()):
                b = q[y, x].tobytes()
                if b not in seen:
                    seen[b] = len(tiles)
                    tiles.append(q[y, x])
                l.append((seen[b], y, x))
            lists.append(l)
    cols = max(1, min(128, int(np.ceil(np.sqrt(max(1, len(tiles)))))))
    rows = max(1, -(-len(tiles) // cols))
    at = np.zeros((rows * T, cols * T), "<u4")
    for i, t in enumerate(tiles):
        at[i // cols * T:i // cols * T + T, i % cols * T:i % cols * T + T] = t
    first = len(lists) + 1
    for l in lists:
        starts.append(first + len(runs))
        i = 0
        while i < len(l):
            n = 1
            while i + n < len(l) and n < 255 and l[i + n] == (l[i][0] + n, l[i][1], l[i][2] + n) and (l[i][0] + n) % cols:
                n += 1
            runs += [l[i][0] << 8 | n, l[i][1] << 16 | l[i][2]]
            i += n
    starts.append(first + len(runs))
    ints = np.array(starts + runs, "<i4").tobytes()
    w = webp(at)
    return struct.pack("<4I", LAYERS, cols, len(ints) // 4, len(w)) + ints + w, at.size, max(len(l) for l in lists)


def lay(chunk, still, k, l, shape):
    """What the game draws for one layer of one frame."""
    a = still[l].copy()
    n, cols, ints, _ = struct.unpack_from("<4I", chunk[0])
    tab, at = chunk[1], chunk[2]
    for i in range(tab[k * n + l], tab[k * n + l + 1], 2):
        idx, cnt, y, x = tab[i] >> 8, tab[i] & 255, tab[i + 1] >> 16, tab[i + 1] & 65535
        src = at[idx // cols * T:idx // cols * T + T, idx % cols * T:(idx % cols + cnt) * T]
        dst = a[y * T:y * T + T, x * T:(x + cnt) * T]
        np.copyto(dst, src, where=src != 0)
    return a[:shape[0], :shape[1]]


def run(view, lay_dir, still_dir):
    d = os.path.join(lay_dir, view)
    parts = [json.load(open(p)) for p in glob.glob(d + "/view_*.json")]
    v = parts[0]
    n = v["frames"]
    missing = [k for k in range(n) if not os.path.exists("%s/f%03d_band.png" % (d, k))]
    if missing:
        raise SystemExit("%s: frames %s are not rendered" % (view, missing[:8]))
    g0, h0, o0 = frame(d, 0)
    sg, sh = np.ones(g0.shape, bool), np.ones(g0.shape, bool)
    for k in range(1, n):
        g, h, o = frame(d, k)
        sg &= g == g0
        sh &= (h == h0) & (o == o0)
    H, W = g0.shape
    key, fix = v["key"], np.zeros(g0.shape, bool)
    appr = approved(os.path.join(still_dir, v["file"] + ".png"), v["crop"], g0.shape)
    if appr is not None:
        g, h, _ = frame(d, key)
        fix = (over(g, h) != appr) & sg & sh
        g0 = np.where(fix, appr, g0).astype("<u4")
        h0 = np.where(fix, 0, h0).astype("<u4")
    pad = lambda a: np.pad(a, ((0, -H % T), (0, -W % T)))
    # under a moving pixel of the ground the still picture keeps frame 0's pixel: the tile on top covers it (the ground has no clear pixel)
    if int((g0 >> 24).min()) != 255:
        raise SystemExit(view + ": the ground is not opaque")
    pics = [g0] + [np.where(sh & (o0 == i), h0, 0).astype("<u4") for i in range(1, LAYERS)]
    blob, still_px = still_chunk(pics)
    rec = {"file": view + ".airpack", "still": [0, len(blob)], "segs": []}
    tile_px, most = [], 0
    for a in range(0, n, SEG):
        fr = []
        for k in range(a, min(n, a + SEG)):
            g, h, o = frame(d, k)
            g, h = np.where(fix, g0, g), np.where(fix, 0, h)
            fr.append([pad(np.where(g != g0, g, 0).astype("<u4"))] + [pad(np.where(~sh & (o == i), h, 0).astype("<u4")) for i in range(1, LAYERS)])
        c, px, m = loop_chunk(fr)
        rec["segs"].append([len(blob), len(c)])
        blob += c
        tile_px.append(px)
        most = max(most, m)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, rec["file"]), "wb") as f:
        f.write(blob)
    # read back from the file and compare
    blob = open(os.path.join(OUT, rec["file"]), "rb").read()
    s = blob[:rec["still"][1]]
    p, still = 4 + 20 * LAYERS, []
    for l in range(LAYERS):
        x, y, w, h, size = struct.unpack_from("<5i", s, 4 + 20 * l)
        a = np.zeros((H + -H % T, W + -W % T), "<u4")
        if size:
            a[y:y + h, x:x + w] = unwebp(s[p:p + size])
        still.append(a)
        p += size
    bad = whole = bad_whole = 0
    key_diff = None
    chunk = None
    for k in range(n):
        if k % SEG == 0:
            o, size = rec["segs"][k // SEG]
            c = blob[o:o + size]
            ints = struct.unpack_from("<I", c, 8)[0]
            chunk = (c, np.frombuffer(c, "<i4", ints, 16).tolist(), unwebp(c[16 + 4 * ints:]))
        g, h, _ = frame(d, k)
        g, h = np.where(fix, g0, g), np.where(fix, 0, h)
        L = [lay(chunk, still, k % SEG, l, (H, W)) for l in range(LAYERS)]
        hall = np.zeros((H, W), "<u4")
        for a in L[1:]:
            bad += int(((hall != 0) & (a != 0)).sum())      # two layers with one pixel
            hall |= a
        bad += int((L[0] != g).sum()) + int((hall != h).sum())
        fp = "%s/f%03d_full.png" % (d, k)
        if os.path.exists(fp):
            whole += 1
            full = pic(fp)
            mine = over(L[0], hall)
            bad_whole += int(((mine != full) & ~fix).sum())
            if k == key and appr is not None:
                key_diff = int((appr != mine).sum())
    keys = [max(p["bands"][i]["depth"] for p in parts) for i in range(5)]
    rec.update({"bytes": len(blob), "frames": n, "key": v["key"], "size": [W, H], "canvas": v["canvas"], "crop": v["crop"], "origin": v["origin"], "hall": v["hall"], "source": "tools/art/g13_floor_%s.gd" % view,
                "layers": [{"name": NAMES[0]}, {"name": NAMES[1]}] + [{"name": NAMES[i + 2], "depth_tiles": round(keys[i] / v["depth_per_tile"], 2)} for i in range(5)]})
    man_path = os.path.join(OUT, "manifest.json")
    man = json.load(open(man_path)) if os.path.exists(man_path) else {"views": {}}
    man["views"][view] = rec
    man.update({"version": 1, "ms": MS, "tile": [64, 32], "wall_height": 72, "order": ORDER, "types": {t: [x for x in TYPES[t] if x in man["views"]] for t in ORDER}})
    with open(man_path, "w", newline="\n") as f:
        json.dump(man, f, separators=(",", ":"), sort_keys=True)
    print("AIR_FLOOR %s frames=%d px_differ_from_pieces=%d whole_frames=%d px_differ_from_kit=%d rim=%d approved_key_px_differ=%s disk=%.2f MB still=%.1f MB loop chunk=%.1f..%.1f MB runs<=%d" % (
        view, n, bad, whole, bad_whole, int(fix.sum()), key_diff, len(blob) / 1e6, still_px * 4 / 1e6, min(tile_px) * 4 / 1e6, max(tile_px) * 4 / 1e6, most), flush=True)
    return bad + bad_whole


if __name__ == "__main__":
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    r = 0
    for name in [a for a in sys.argv[1:] if not a.startswith("--")]:
        r += run(name, opt["lay"], opt.get("still", os.path.join(GAME, "docs", "g13", "contact", "floors")))
    sys.exit(1 if r else 0)
