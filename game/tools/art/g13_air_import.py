"""G13 slice 5 (s5-imp1): brings an approved aircraft sheet set into the game without changing a pixel.

Source: a manifest of the G13 air wing format (docs/g13/anim/<name>/<name>_manifest.json; G14 AWG-01 uses the same): sheets of facing rows x frames, a
@2x sheet, a _shadow sheet and, for team colours, a _mask sheet beside each, sequences, effects. Any manifest of that format works, not only these.
Result: assets/art/g13_air/<name>/manifest.json + <name>_1x.airpack + <name>_2x.airpack, read by presentation/art/air_art13.gd.

A pack is a row of chunks. One chunk = one sequence, one facing row, one density: what the game loads and drops as a whole. Chunk bytes (little endian):
  u32 frames, atlas w, atlas h, shadow atlas w, shadow atlas h, colour bytes, shadow bytes, team bytes
  per frame 12 x i32: colour x y w h in its atlas, left and top of it from the ground point; the same six for the shadow
  colour WebP (lossless, RGBA), shadow WebP (white where the shadow is), team pixels (u32 index in the colour atlas each)
Frames are trimmed to what is drawn. The shadow of a set has one colour, which stands in the manifest (`shadow_color`).

  py -3.13 tools/art/g13_air_import.py [name ...]                       the five approved sets
  py -3.13 tools/art/g13_air_import.py --manifest=<file> --name=<name>  any other set
Every chunk is read back and each frame laid into an empty cell and compared with the source cell: colour, shadow and team mask, both densities.
"""
import io, json, os, struct, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
SETS = ["wyvern", "gryphon", "basilisk", "seraph", "furies"]
GAP = 2           # clear pixels between frames in an atlas (the @2x art is drawn with a smooth filter)
JOBS = 3


def rgba(path):
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    a[a[..., 3] == 0] = 0        # the colour under a fully clear pixel is never seen
    return a


def groups(sheet, man):
    """The frames of a sheet cut where a sequence begins or ends: what is played together is loaded together."""
    names = man["sheets"][sheet]["frames"]
    cut = {0, len(names)}
    for q in man["sequences"].values():
        if q["sheet"] == sheet:
            i = names.index(q["first"])
            cut |= {i, i + int(q["n"])}
    c = sorted(x for x in cut if x <= len(names))
    return [names[a:b] for a, b in zip(c, c[1:])]


def trim(cell):
    al = cell[..., 3] > 0
    ys, xs = np.flatnonzero(al.any(1)), np.flatnonzero(al.any(0))
    if not len(ys):
        return 0, 0, 0, 0
    return int(xs[0]), int(ys[0]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)


def shelves(boxes, wide):
    """Boxes on shelves of one width, the tallest first, each on the first shelf with room. Returns the places and the height."""
    rows, out, y = [], [], 0
    for w, h in boxes:
        r = next((r for r in rows if r[1] + w <= wide), None)
        if r is None:
            r = [y, 0]
            rows.append(r)
            y += h + GAP
        out.append((r[1], r[0]))
        r[1] += w + GAP
    return out, max(y - GAP, 4)


def atlas(cells, pivot):
    """Trimmed cells on shelves; equal pictures share a place. Returns the atlas and x y w h left top of each cell. Of every width that ends a shelf the one with the
    smallest atlas is taken: it stays in memory as it is."""
    t = [trim(c) for c in cells]
    key = [cells[i][u:u + h, l:l + w].tobytes() + struct.pack("II", w, h) if w else None for i, (l, u, w, h) in enumerate(t)]
    first = {}
    for i, q in enumerate(key):
        if q is not None:
            first.setdefault(q, i)
    order = sorted(first.values(), key=lambda i: (-t[i][3], -t[i][2], i))
    boxes = [t[i][2:] for i in order]
    most = max([w for w, _ in boxes] + [4])
    widths = {most}
    for a in range(min(len(boxes), 24)):
        w = -GAP
        for b in boxes[a:]:
            w += b[0] + GAP
            if most <= w <= 8192:
                widths.add(w)
    best = None
    for wide in sorted(widths):
        places, high = shelves(boxes, wide)
        if high <= 8192 and (best is None or wide * high < best[0]):
            best = (wide * high, wide, high, places)
    _, wide, high, places = best
    place = {key[i]: p for i, p in zip(order, places)}
    img = np.zeros((high, wide, 4), np.uint8)
    rec = []
    for i, (l, u, w, h) in enumerate(t):
        px, py = place.get(key[i], (0, 0))
        img[py:py + h, px:px + w] = cells[i][u:u + h, l:l + w]
        rec.append((px, py, w, h, l - pivot[0], u - pivot[1]))
    return img, rec


def webp(a):
    b = io.BytesIO()
    Image.fromarray(a, "RGBA").save(b, "WEBP", lossless=True, quality=100, method=6, exact=True)
    return b.getvalue()


def chunk(col, sh, mk, pivot):
    a, ra = atlas(col, pivot)
    if sh is None:
        s, rs, sb = np.zeros((0, 0, 4), np.uint8), [(0, 0, 0, 0, 0, 0)] * len(col), b""
    else:
        flat = []
        for c in sh:
            w = np.zeros_like(c)
            w[c[..., 3] > 0] = 255
            flat.append(w)
        s, rs = atlas(flat, pivot)
        sb = webp(s)
    team = b""
    if mk is not None:
        m = np.zeros(a.shape[:2], bool)
        for c, (x, y, w, h, l, u) in zip(mk, ra):
            l, u = l + pivot[0], u + pivot[1]
            m[y:y + h, x:x + w] |= c[u:u + h, l:l + w, 3] > 0
        team = np.flatnonzero(m).astype("<u4").tobytes()
    cb = webp(a)
    head = struct.pack("<8I", len(col), a.shape[1], a.shape[0], s.shape[1], s.shape[0], len(cb), len(sb), len(team))
    tab = b"".join(struct.pack("<12i", *ra[i], *rs[i]) for i in range(len(col)))
    return head + tab + cb + sb + team, a.shape[0] * a.shape[1], s.shape[0] * s.shape[1]


def unpack(b):
    n, aw, ah, sw, sh, cl, sl, tl = struct.unpack_from("<8I", b)
    tab = [struct.unpack_from("<12i", b, 32 + 48 * i) for i in range(n)]
    p = 32 + 48 * n
    a = np.array(Image.open(io.BytesIO(b[p:p + cl])).convert("RGBA"))
    s = np.array(Image.open(io.BytesIO(b[p + cl:p + cl + sl])).convert("RGBA")) if sl else None
    return tab, a, s, np.frombuffer(b, "<u4", tl // 4, p + cl + sl)


def compare(b, col, sh, mk, pivot, shade):
    """Pixels of the source cells that the chunk does not give back exactly."""
    tab, a, s, team = unpack(b)
    m = np.zeros(a.shape[0] * a.shape[1], bool)
    m[team] = True
    m = m.reshape(a.shape[:2])
    bad = 0
    for i, t in enumerate(tab):
        x, y, w, h, l, u = t[:6]
        back = np.zeros_like(col[i])
        back[u + pivot[1]:u + pivot[1] + h, l + pivot[0]:l + pivot[0] + w] = a[y:y + h, x:x + w]
        bad += int((back != col[i]).any(2).sum())
        if sh is not None:
            x, y, w, h, l2, u2 = t[6:]
            on = np.zeros(sh[i].shape[:2], bool)
            on[u2 + pivot[1]:u2 + pivot[1] + h, l2 + pivot[0]:l2 + pivot[0] + w] = s[y:y + h, x:x + w, 3] > 0
            back = np.zeros_like(sh[i])
            back[on] = shade
            bad += int((back != sh[i]).any(2).sum())
        if mk is not None:
            x, y, w, h, l, u = t[:6]
            on = np.zeros(mk[i].shape[:2], bool)
            on[u + pivot[1]:u + pivot[1] + h, l + pivot[0]:l + pivot[0] + w] = m[y:y + h, x:x + w]
            bad += int((on != (mk[i][..., 3] > 0)).sum())
    return bad


def one_sheet(job):
    """All chunks of one sheet at one density."""
    base, files, k, fw, fh, pivot, rows, names, parts = job
    pics = [rgba(os.path.join(base, f)) if f else None for f in files]
    fw, fh, pivot = fw * k, fh * k, (pivot[0] * k, pivot[1] * k)
    for f, p in zip(files, pics):
        if p is not None and p.shape[:2] != (fh * rows, fw * len(names)):
            raise SystemExit("%s is %dx%d, the manifest says %dx%d" % (f, p.shape[1], p.shape[0], fw * len(names), fh * rows))
    shade = None
    if pics[1] is not None:
        c = np.unique(pics[1][pics[1][..., 3] > 0], axis=0)
        if len(c) > 1:
            raise SystemExit("%s: a shadow of more than one colour (%d)" % (files[1], len(c)))
        shade = c[0] if len(c) else None
    out, bad, seen = [], 0, 0
    for part in parts:
        for r in range(rows):
            cells = []
            for p in pics:
                cells.append(None if p is None else [p[r * fh:(r + 1) * fh, names.index(n) * fw:(names.index(n) + 1) * fw] for n in part])
            b, px, spx = chunk(cells[0], cells[1], cells[2], pivot)
            bad += compare(b, *cells, pivot, shade)
            seen += len(part)
            out.append((part[0], r, b, px, spx))
    return out, bad, seen, None if shade is None else [int(v) for v in shade]


def run(src, name, out):
    man = json.load(open(src, encoding="utf-8"))
    base = os.path.dirname(src)
    os.makedirs(out, exist_ok=True)
    new = {"name": name, "version": 1, "source": os.path.relpath(src, GAME).replace("\\", "/")}
    new.update({k: man[k] for k in ["unit", "facings", "row_yaw_deg", "scale", "note", "variants"] if k in man})
    new["sheets"], new["sequences"], new["fx"], new["packs"] = {}, man["sequences"], {}, {}
    jobs, bad, seen, total = [], 0, 0, 0
    for s, d in man["sheets"].items():
        g = groups(s, man)
        new["sheets"][s] = {"fw": d["fw"], "fh": d["fh"], "pivot": d["pivot"], "rows": d["rows"], "frames": d["frames"], "alt_m": d["alt_m"],
                            "team": bool(d.get("mask")), "groups": [[p[0], len(p)] for p in g]}
        for k in (1, 2):
            f = [d["file"], d.get("shadow"), d.get("mask")] if k == 1 else [d["hd"]["file"], d.get("shadow_hd"), d["hd"].get("mask")]
            jobs.append((k, s, (base, f, k, d["fw"], d["fh"], d["pivot"], d["rows"], d["frames"], g)))
    for s, d in man.get("fx", {}).items():
        rows = d.get("rows") or [""]
        names = ["%d" % i for i in range(d["n"])]
        new["fx"][s] = {"fw": d["fw"], "fh": d["fh"], "pivot": d["pivot"], "n": d["n"], "rows": rows, "fps": d["fps"], "note": d.get("note", ""), "loop": "loop" in d.get("note", "") or s == "wash"}
        for k in (1, 2):
            jobs.append((k, "fx/" + s, (base, [d["file"] if k == 1 else d["hd"], None, None], k, d["fw"], d["fh"], d["pivot"], len(rows), names, [names])))
    blobs = {1: [], 2: []}
    with ProcessPoolExecutor(JOBS) as ex:
        for (k, s, _), (chunks, b, n, shade) in zip(jobs, ex.map(one_sheet, [j[2] for j in jobs])):
            bad += b
            seen += n
            if shade is not None:
                if new.setdefault("shadow_color", shade) != shade:
                    raise SystemExit("%s: the shadow has another colour than the sheets before it" % s)
            for c in chunks:
                blobs[k].append((s,) + c)
    for k in (1, 2):
        fn, index, at, px = "%s_%dx.airpack" % (name, k), {}, 0, {}
        with open(os.path.join(out, fn), "wb") as f:
            for s, first, r, b, p, sp in blobs[k]:
                index.setdefault(s, {}).setdefault(first, []).append([at, len(b)])
                px.setdefault(s, {}).setdefault(first, []).append(p * 4 + sp * 2)
                f.write(b)
                at += len(b)
        total += at
        new["packs"][str(k)] = {"file": fn, "bytes": at, "index": index}
        flat = [(v, s, g) for s, q in px.items() for g, l in q.items() for v in l]
        big = max(flat)
        print("AIR_PACK %s %dx %.1f MB on disk, %d chunks, %.0f MB if all were loaded, largest chunk %.1f MB (%s %s)" % (name, k, at / 1e6, len(flat), sum(v[0] for v in flat) / 1e6, big[0] / 1e6, big[1], big[2]))
    with open(os.path.join(out, "manifest.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(new, f, separators=(",", ":"))
    print("AIR_IMPORT %s frames_compared=%d px_differ=%d bytes=%d" % (name, seen, bad, total), flush=True)
    return bad


def main():
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or SETS
    dest = opt.get("out", os.path.join(GAME, "assets", "art", "g13_air"))
    if "manifest" in opt:
        return 1 if run(os.path.abspath(opt["manifest"]), opt["name"], os.path.join(dest, opt["name"])) else 0
    bad = 0
    for n in names:
        bad += run(os.path.join(GAME, "docs", "g13", "anim", n, n + "_manifest.json"), n, os.path.join(dest, n))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
