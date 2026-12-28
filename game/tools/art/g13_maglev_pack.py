"""G13 slice 9 (s9-art1): puts the approved maglev floors together again from the pieces tools/art/g13_maglev_layers.gd wrote, and packs them. No pixel is changed.

  py -3.13 tools/art/g13_maglev_pack.py --lay=<dir of the .lay files> --pack=1 maglev maglev_rooms             all frames, written and read back
  py -3.13 tools/art/g13_maglev_pack.py --verify=1 maglev maglev_rooms                                          the packs as they lie there
  py -3.13 tools/art/g13_maglev_pack.py --lay=<dir of the .lay files> --trial=<frame> --show=<dir> maglev      one frame: how well the layers fit, with pictures
"""
import glob, hashlib, io, json, os, struct, sys, zlib
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
ART = os.path.join(GAME, "docs", "g13", "maglev", "art")
DECKS = ("lift", "table_t", "turntable", "pulse_", "rest_pulse_", "stk_returns", "wpn_lift", "cradle")     # what others stand on
BIAS = {"tray": 0.25, "train_h1": 2.5}      # a tray lies on the car's floor; the car in siding H1 stands east of all that uses its lane
SHADOW = np.array([[8 << 0 | 10 << 8 | 8 << 16 | 102 << 24]], "<u4")      # what the kit draws for a shadow: g7_cn_mesh.gd SHADOW as 8 bit


def over(g, h):
    """Godot's Image.blend_rect of an RGBA8 picture on an opaque one."""
    s = np.ascontiguousarray(h).view(np.uint8).reshape(h.shape + (4,)).astype(np.float32) / np.float32(255)
    d = np.ascontiguousarray(g).view(np.uint8).reshape(g.shape + (4,)).astype(np.float32) / np.float32(255)
    inv = np.float32(1) - s[..., 3:]
    a = d[..., 3:] * inv + s[..., 3:]
    c = (d[..., :3] * d[..., 3:] * inv + s[..., :3] * s[..., 3:]) / np.where(a == 0, 1, a)
    r = np.clip(np.concatenate([c, a], 2) * np.float32(255), 0, 255).astype(np.uint8).view("<u4")[..., 0]
    return np.where((h >> 24) == 0, g, r)


class Lay:
    """The pieces of a view. Pictures stay compressed until they are asked for."""
    def __init__(self, view, folder):
        self.view, self.acts, self.whole, self.truth, self.raw = view, {}, {}, [], {}
        for path in sorted(glob.glob(os.path.join(folder, view + "_[0-9]*.lay"))):
            f = open(path, "rb")
            while True:
                b = f.read(4)
                if len(b) < 4:
                    break
                h = json.loads(f.read(struct.unpack("<I", b)[0]))
                at = f.tell()
                f.seek(int(h["bytes"]), 1)
                h["at"] = (path, at, int(h["bytes"]))
                k = h["kind"]
                if k == "view":
                    self.head = h
                elif k in ("ground", "bare"):
                    old = self.raw.get(k)
                    z = self.read(h)
                    if old is not None and old != z:
                        raise SystemExit("%s: the empty terminal differs between two runs (%s)" % (view, path))
                    self.raw[k] = z
                elif k == "actor":
                    fr = self.acts.setdefault(h["actor"], {})
                    fr[int(h["frame"])] = fr[int(h["same"])] if "same" in h else h
                elif k == "whole":
                    self.whole[int(h["frame"])] = h["sha256"]
                elif k == "truth":
                    self.truth.append(h)
        W, H = (int(v) for v in self.head["size"])
        self.shape = (H, W)
        self.ground, self.bare = (np.frombuffer(self.raw[k], "<u4").reshape(H, W) for k in ("ground", "bare"))
        self.still, self.seen = self.bare, {}
        self.shaded = over(self.ground, np.broadcast_to(SHADOW, (H, W)))

    @staticmethod
    def read(h):
        with open(h["at"][0], "rb") as f:
            f.seek(h["at"][1])
            return zlib.decompress(f.read(h["at"][2]))

    def piece(self, act, k):
        """(x, y, shadow picture, body picture) of an actor: only what is not the empty terminal. None when it shows nothing."""
        h = self.acts[act].get(k)
        if h is None or h["box"][2] <= 0:
            return None
        if self.seen.get(act, (None,))[0] is h:         # it has not moved since
            return self.seen[act][1]
        x, y, w, hh = (int(v) for v in h["box"])
        raw = self.read(h)
        out = np.frombuffer(raw, "<u4", w * hh).reshape(hh, w)
        op = np.frombuffer(raw, np.uint8, offset=4 * w * hh)[1::2].reshape(hh, w)
        there = out != self.bare[y:y + hh, x:x + w]
        shade = there & (op == SHADOW[0, 0] >> 24) & (out == self.shaded[y:y + hh, x:x + w])
        self.seen[act] = (h, (x, y, np.where(shade, out, 0).astype("<u4"), np.where(there & ~shade, out, 0).astype("<u4")))
        return self.seen[act][1]

    def order(self, act, k):
        """What is drawn first. At one pixel of this view the nearer thing is the one with more r and more z, so the middle of an actor decides; a deck lies under all that stands."""
        r, m = self.acts[act][k]["r"], self.acts[act][k]["mid"]
        if act.startswith(DECKS) and not act.endswith(("_load", "_craft")) and float(m[2]) < 1.0:
            return round(-1000.0 + 1.2248 * (float(r[0]) + float(r[1])) * 0.5, 2)
        return round(1.2248 * (float(r[0]) + float(r[1])) * 0.5 + 0.5 * float(m[2]) + BIAS.get(act.split("_")[0] if act != "train_h1" else act, 0.0), 2)


def approved(view):
    m = json.load(open(os.path.join(ART, "MANIFEST.json"), encoding="utf-8"))
    return [i for i in m["items"] if i["file"].endswith("/floors/floor_%s.webp" % view)][0]


def film(view):
    """The approved frames, one after another."""
    im = Image.open(os.path.join(ART, "floors", "floor_%s.webp" % view))
    for k in range(im.n_frames):
        im.seek(k)
        a = np.array(im.convert("RGBA"))
        a[a[..., 3] == 0] = 0
        yield k, a.view("<u4")[..., 0]


def put(img, x, y, a):
    d = img[y:y + a.shape[0], x:x + a.shape[1]]
    np.copyto(d, a, where=a != 0)


def together(L, k, acts):
    img = L.still.copy()
    ps = [(L.order(a, k), a, L.piece(a, k)) for a in acts if k in L.acts[a]]
    ps = sorted([p for p in ps if p[2] is not None], key=lambda p: (p[0], p[1]))
    for _, _, p in ps:
        put(img, p[0], p[1], p[2])
    for _, _, p in ps:
        put(img, p[0], p[1], p[3])
    return img, ps


def settle(L, view, acts):
    """The kit sorts a scene part by the middle of all its faces, the moving ones too, so a few pixels of the building itself (a kerb before a wall) come out as nobody
    but the kit decides. Where no actor draws, and every such frame of the approved film has the same colour, that colour is the terminal's."""
    first, known, same = L.bare.copy(), np.zeros(L.shape, bool), np.ones(L.shape, bool)
    for k, true in film(view):
        free = np.ones(L.shape, bool)
        for a in acts:
            p = L.piece(a, k) if k in L.acts[a] else None
            if p:
                free[p[1]:p[1] + p[2].shape[0], p[0]:p[0] + p[2].shape[1]] &= (p[2] | p[3]) == 0
        new = free & ~known
        first[new] = true[new]
        same &= ~free | (first == true)
        known |= free
    L.still = np.where(known & same, first, L.bare)
    return int((L.still != L.bare).sum()), int((~same).sum())


def joints(L, want, img, ps):
    """Where the layers on each other are not the approved picture: {actors that meet there: pixels}."""
    ys, xs = np.nonzero(img != want)
    near = np.zeros((len(ys), len(ps)), bool)
    found = np.zeros(len(ys), bool)
    for far in (1, 2, 4, 8, 16, 32):            # who is next to it; an outline can lie a little further off
        for i, (_, _, p) in enumerate(ps):
            g = np.pad((p[2] | p[3]) != 0, far + 1)
            for _ in range(far):
                m, g = g, g.copy()
                g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
            y, x = ys - p[1] + far + 1, xs - p[0] + far + 1
            ok = np.nonzero((y >= 0) & (x >= 0) & (y < g.shape[0]) & (x < g.shape[1]) & ~found)[0]
            near[ok, i] = g[y[ok], x[ok]]
        found = near.any(1)
        if found.all():
            break
    out = {}
    if len(ys):
        rows, inv = np.unique(near, axis=0, return_inverse=True)
        for j, r in enumerate(rows):
            s = inv.ravel() == j
            out[tuple(ps[i][1] for i in np.nonzero(r)[0])] = (ys[s], xs[s])
    return out


def png(a, path):
    Image.fromarray(np.ascontiguousarray(a).view(np.uint8).reshape(a.shape + (4,)), "RGBA").save(path)


def trial(view, folder, k, show):
    L = Lay(view, folder)
    want = next(a for i, a in film(view) if i == k)
    acts = [a for a in L.acts if not a.startswith("rest_")]
    img, ps = together(L, k, acts)
    cover = np.zeros(L.shape, bool)
    for _, _, p in ps:
        cover[p[1]:p[1] + p[2].shape[0], p[0]:p[0] + p[2].shape[1]] |= (p[2] | p[3]) != 0
    j = joints(L, want, img, ps)
    n = sum(len(v[0]) for v in j.values())
    print("MAG_TRIAL %s frame=%d approved=%s actors=%d covered=%d joint=%d (%.3f %% of what the actors cover, %.3f %% of the picture) sets=%d" % (
        view, k, L.whole.get(k) == approved(view)["frame_rgba_sha256"][k], len(ps), cover.sum(), n, 100 * n / cover.sum(), 100 * n / cover.size, len(j)))
    for s, v in sorted(j.items(), key=lambda q: -len(q[1][0]))[:30]:
        print("  %6d  %s" % (len(v[0]), " + ".join(s) if s else "NOBODY"))
    for h in L.truth:
        true = np.frombuffer(L.read(h), "<u4").reshape(L.shape)
        got, _ = together(L, int(h["frame"]), h["actors"])
        print("MAG_TRUTH frame=%d %s differ=%d" % (int(h["frame"]), "+".join(h["actors"]), int((true != got).sum())))
    if show:
        os.makedirs(show, exist_ok=True)
        png(L.bare, show + "/bare.png")
        png(np.where(img != want, 0xffff00ff, img // 2 & 0x7f7f7f7f | 0xff000000).astype("<u4"), show + "/joints.png")


# ================================================================== the packs
FLOORS = os.path.join(GAME, "assets", "art", "g13_maglev", "floors")
FILES = {"maglev": "main.airpack", "maglev_rooms": "rooms.airpack"}
SEG = 16                    # frames in one chunk of a large actor; a small one is one chunk
SMALL = 1 << 20             # bytes of texture
WIDE = 1024                 # px, the widest atlas
BAND = 80                   # rows of the empty terminal in one picture: 1 MB
MAGIC = b"G13 maglev floor"
PX_F, PX_R, PX_Z = 8.0, 4.0, 9.8      # g7_cn_mesh.gd scr_w: a metre along or across the hall is 8 px sideways and 4 px down, a metre up is 9.8 px


def webp(a):
    b = io.BytesIO()
    Image.fromarray(np.ascontiguousarray(a).view(np.uint8).reshape(a.shape + (4,)), "RGBA").save(b, "WEBP", lossless=True, exact=True, quality=100, method=6)
    return b.getvalue()


def unwebp(b):
    return np.array(Image.open(io.BytesIO(b)).convert("RGBA")).view("<u4")[..., 0]


def crop(x, y, a):
    ys, xs = np.nonzero(a)
    if not len(ys):
        return None
    return x + int(xs.min()), y + int(ys.min()), a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def tiles(pics, T, own):
    """pics: {(frame, layer): (x, y, picture)} -> (unique tiles, {(frame, layer): [(x, y, tile)]} row by row)."""
    parts, where = [], []
    for key, (x, y, a) in pics.items():
        dx, dy = (0, 0) if own else (x % T, y % T)
        h, w = a.shape
        ny, nx = (h + dy + T - 1) // T, (w + dx + T - 1) // T
        q = np.zeros((ny * T, nx * T), "<u4")
        q[dy:dy + h, dx:dx + w] = a
        q = q.reshape(ny, T, nx, T).swapaxes(1, 2).reshape(ny * nx, T * T)
        i = np.nonzero(q.any(1))[0]
        parts.append(q[i])
        where.append((key, x - dx + (i % nx) * T, y - dy + (i // nx) * T))
    every = np.ascontiguousarray(np.concatenate(parts))
    _, first, inv = np.unique(every.view(np.dtype((np.void, T * T * 4))).ravel(), return_index=True, return_inverse=True)
    rank = np.argsort(np.argsort(first))
    number = rank[inv.ravel()]
    uniq = every[np.sort(first)]
    out, at = {}, 0
    for key, xs, ys in where:
        out[key] = list(zip(xs.tolist(), ys.tolist(), number[at:at + len(xs)].tolist()))
        at += len(xs)
    return uniq, out


def chunk(pics, frames, layers, T, own):
    """One loop chunk: u32 layers, atlas columns, where the runs begin among the ints, number of ints, bytes of the picture; the ints (per frame and layer where its runs begin, and the end; then two for
    a run: tile << 8 | tiles, y << 16 | x in px of the floor); the atlas as WebP."""
    uniq, where = tiles(pics, T, own) if pics else (np.zeros((0, T * T), "<u4"), {})
    n = len(uniq)
    cols = max(1, min(n, max(int(np.ceil(np.sqrt(n))), min(n, 256 // T)), WIDE // T))
    starts, runs = [], []
    for f in frames:
        for l in range(layers):
            starts.append(len(runs))
            for x, y, t in where.get((f, l), []):
                if len(runs) > starts[-1]:
                    q = runs[-1]
                    if q[1] == y and q[0] + q[3] * T == x and q[2] + q[3] == t and t % cols and q[3] < 255:
                        q[3] += 1
                        continue
                runs.append([x, y, t, 1])
    starts.append(len(runs))
    ints = np.array(starts + [v for x, y, t, c in runs for v in (t << 8 | c, y << 16 | x)], "<i4")
    if n == 0:
        return struct.pack("<5I", layers, 1, len(starts), len(ints), 0) + ints.tobytes(), 0, 0
    rows = (n + cols - 1) // cols
    atlas = np.zeros((rows * cols, T * T), "<u4")
    atlas[:n] = uniq
    atlas = atlas.reshape(rows, cols, T, T).swapaxes(1, 2).reshape(rows * T, cols * T)
    z = webp(atlas)
    return struct.pack("<5I", layers, cols, len(starts), len(ints), len(z)) + ints.tobytes() + z, atlas.size * 4, len(runs)


def best(pics):
    """Tile size and grid that need the least texture (a run counts like 64 px)."""
    top = None
    for T in (16, 32):
        for own in (False, True):
            u, w = tiles(pics, T, own)
            cost = len(u) * T * T + 64 * sum(len(v) for v in w.values()) // 2
            if top is None or cost < top[0]:
                top = (cost, T, own, len(u) * T * T * 4)
    return top[1:]


REST = {   # the machines of the terminal at rest, each at a frame of the film in which it stands parked, decks level with the floor
    "maglev": [["rest_pulse_a1", 0], ["rest_pulse_a2", 0], ["rest_pulse_by", 0], ["rest_doors_a1", 0], ["rest_fuel_a1", 0], ["doors_a2", 0], ["table_t1", 14], ["table_t2", 14], ["lift", 14],
        ["hoist_0", 0], ["hoist_1", 36], ["hoist_2", 24], ["hoist_3", 12], ["crane", 13], ["gates", 0], ["turntable", 0], ["scan_module", 0], ["scan_south", 0],
        ["srv_lifts", 0], ["srv_hose", 0], ["srv_dolly", 0], ["srv_wheel", 0], ["srv_arch", 0], ["srv_panto", 0], ["wpn_lift", 14], ["wpn_dock", 0], ["wpn_robot", 0], ["stk_crane", 0],
        ["stk_returns", 14]],
    "maglev_rooms": [["turntable", 0], ["wpn_lift", 14], ["wpn_dock", 0], ["wpn_robot", 0], ["stk_crane", 0], ["stk_returns", 14], ["hb_crane", 0], ["rewing_crane", 0], ["parts_dock", 20], ["parts_robot", 20]]}
FILMS = {   # one vehicle's way from its first picture to its last: the pictures of these actors one after another. In three frames the approved film shows no vehicle for one
    # picture where it passes from the floor onto a ramp (swap_0 33, arrive_3 35, arrive_4 11), and arrive_0 is up in the shaft from 35 to 45: nothing is drawn there
    "maglev": {"swap": ["swap_0", "swap_1", "swap_2", "swap_3", "swap_4"], "stack_crawler": ["stack_0", "stack_2"], "stack_coach": ["stack_1", "stack_3"],
        "arrive_crawler": ["arrive_0", "arrive_2", "arrive_4"], "arrive_runner": ["arrive_1", "arrive_3", "arrive_5"], "bypass": ["train_by"]},
    "maglev_rooms": {"stack_crawler": ["stack_0", "stack_2"], "stack_coach": ["stack_1"]}}


def spot(head, m):
    """g7_cn_mesh.gd scr_w: metres along the hall, across it and up, in px of the floor picture."""
    f, r, z = (float(v) for v in m)
    z = 0.0 if z < -100 else z          # the terminal lift up in its shaft: the drawing puts its deck a kilometre down, out of the picture
    return [round(float(head["origin"][0]) + (f - r) * PX_F, 1), round(float(head["origin"][1]) + (f + r) * PX_R - z * PX_Z, 1)]


def pack(view, folder):
    L = Lay(view, folder)
    item = approved(view)
    want = item["frame_rgba_sha256"]
    F = int(L.head["frames"])
    names = sorted(L.acts)
    loop = [a for a in names if not a.startswith("rest_")]
    if sorted(L.whole) != list(range(F)) or [L.whole[k] for k in range(F)] != want:
        raise SystemExit(view + ": the kit's own frames are not the approved ones")
    meet = {}                                    # frame -> {actors: (ys, xs, colours)}
    share = []
    moved = settle(L, view, loop)
    for k, true in film(view):
        img, ps = together(L, k, loop)
        n = 0
        for s, (ys, xs) in joints(L, true, img, ps).items():
            if not s:
                raise SystemExit("%s frame %d: %d px differ where nobody is: %s" % (view, k, len(ys), list(zip(xs.tolist(), ys.tolist()))[:40]))
            meet.setdefault(k, {})[s] = (ys, xs, true[ys, xs])
            n += len(ys)
        cover = np.zeros(L.shape, bool)
        for _, _, p in ps:
            cover[p[1]:p[1] + p[2].shape[0], p[0]:p[0] + p[2].shape[1]] |= (p[2] | p[3]) != 0
        share.append((n, int(cover.sum())))
    f = open(os.path.join(FLOORS, FILES[view]), "wb")
    f.write(MAGIC)

    def put_chunk(b, size):
        at = f.tell()
        f.write(b)
        return [at, len(b), size]

    bands = [(y, webp(L.still[y:y + BAND])) for y in range(0, L.shape[0], BAND)]
    still = struct.pack("<I", len(bands)) + b"".join(struct.pack("<5i", 0, y, L.shape[1], min(BAND, L.shape[0] - y), len(z)) for y, z in bands) + b"".join(z for _, z in bands)
    m = {"file": FILES[view], "source": item["file"], "size": [L.shape[1], L.shape[0]], "origin": [float(v) for v in L.head["origin"]], "metre": [PX_F, PX_R, PX_Z], "frames": F, "key": int(L.head["key"]),
        "still": put_chunk(still, L.bare.size * 4), "actors": {}}
    texture, most = L.bare.size * 4, 0
    for a in names:
        fr = L.acts[a]
        pics = {}
        for k in fr:
            p = L.piece(a, k)
            for l in range(2):
                c = crop(p[0], p[1], p[2 + l]) if p else None
                if c:
                    pics[(k, l)] = c
        frames = [0] if a.startswith("rest_") else list(range(F))
        d = {"frames": sorted(fr), "z": [round(100 * L.order(a, k)) for k in sorted(fr)], "at": [spot(L.head, fr[k]["mid"]) for k in sorted(fr)]}
        if pics:
            T, own, size = best(pics)
            d["tile"], d["seg"] = T, len(frames) if size < SMALL else SEG
            d["segs"] = []
            for s in range(0, len(frames), d["seg"]):
                part = frames[s:s + d["seg"]]
                b, size, runs = chunk({q: v for q, v in pics.items() if q[0] in part}, part, 2, T, own)
                d["segs"].append(put_chunk(b, size))
                most = max(most, runs)
                texture += size
        else:
            d["tile"], d["seg"], d["segs"] = 16, F, []       # it is never seen: a wall stands before it
        m["actors"][a] = d
    j = {"tile": 8, "seg": SEG, "segs": [], "sets": []}
    for s in range(0, F, SEG):
        part = list(range(s, min(F, s + SEG)))
        sets = sorted({q for k in part for q in meet.get(k, {})})
        pics = {}
        for k in part:
            for q, (ys, xs, c) in meet.get(k, {}).items():
                a = np.zeros((ys.max() - ys.min() + 1, xs.max() - xs.min() + 1), "<u4")
                a[ys - ys.min(), xs - xs.min()] = c
                pics[(k, sets.index(q))] = (int(xs.min()), int(ys.min()), a)
        b, size, runs = chunk(pics, part, len(sets), 8, False)
        j["segs"].append(put_chunk(b, size))
        j["sets"].append([[names.index(a) for a in q] for q in sets])
        texture += size
    m["joints"] = j
    f.close()
    m["rest"] = REST[view]
    for a, k in m["rest"]:
        assert k in L.acts[a], (a, k)
    m["films"] = {n: [[a, min(L.acts[a]), max(L.acts[a])] for a in q] for n, q in FILMS[view].items()}
    print("MAG_PACK %s %s bytes=%d texture_all=%d actors=%d joints px a frame: %d to %d, %.3f to %.3f %% of the picture, %.2f %% of what the actors cover" % (view, FILES[view], os.path.getsize(f.name), texture, len(names),
        min(s[0] for s in share), max(s[0] for s in share), 100 * min(s[0] for s in share) / L.bare.size, 100 * max(s[0] for s in share) / L.bare.size, 100 * sum(s[0] for s in share) / sum(s[1] for s in share)))
    print("  px of the terminal taken from the approved film: %d; px of the building that change by themselves: %d" % moved)
    never = [a for a in names if not m["actors"][a]["segs"]]
    print("  never seen: %s; most runs in a chunk %d; largest actors: %s" % (never, most, ", ".join("%s %.1f MB" % (a, sum(s[2] for s in m["actors"][a]["segs"]) / 1e6) for a in sorted(names, key=lambda a: -sum(s[2] for s in m["actors"][a]["segs"]))[:12])))
    return m


# ================================================================== read back
class Pack:
    def __init__(self, man, view):
        self.m = man["views"][view]
        self.b = open(os.path.join(FLOORS, self.m["file"]), "rb").read()
        self.names = sorted(self.m["actors"])
        self.cache = {}
        at, n, _ = self.m["still"]
        b = self.b[at:at + n]
        W, H = self.m["size"]
        self.bare = np.zeros((H, W), "<u4")
        c = struct.unpack_from("<I", b)[0]
        p = 4 + 20 * c
        for i in range(c):
            x, y, w, h, size = struct.unpack_from("<5i", b, 4 + 20 * i)
            self.bare[y:y + h, x:x + w] = unwebp(b[p:p + size])
            p += size

    def layer(self, img, d, T, seg, k, l):
        if not d:
            return
        key = tuple(d[k // seg])
        if key not in self.cache:
            b = self.b[key[0]:key[0] + key[1]]
            n, cols, base, ints, size = struct.unpack_from("<5I", b)
            self.cache[key] = (n, cols, base, np.frombuffer(b, "<i4", ints, 20), unwebp(b[20 + 4 * ints:]) if size else None)
        n, cols, base, ints, atlas = self.cache[key]
        i = k % seg * n + l
        H, W = img.shape
        for r in range(ints[i], ints[i + 1]):
            t, c = int(ints[base + 2 * r]) >> 8, int(ints[base + 2 * r]) & 255
            x, y = int(ints[base + 2 * r + 1]) & 65535, int(ints[base + 2 * r + 1]) >> 16
            a = atlas[t // cols * T:t // cols * T + T, t % cols * T:(t % cols + c) * T]
            put(img, x, y, a[:H - y, :W - x])

    def show(self, on):
        """on: {actor: frame}"""
        img = self.bare.copy()
        todo = []
        for a, k in on.items():
            d = self.m["actors"][a]
            if k in d["frames"]:
                todo.append((d["z"][d["frames"].index(k)], self.names.index(a), d, k))
        todo.sort(key=lambda q: q[:2])
        for l in range(2):
            for _, _, d, k in todo:
                self.layer(img, d["segs"], d["tile"], d["seg"], k, l)
        j = self.m["joints"]
        for k in sorted(set(on.values())):
            now = {self.names.index(a) for a, f in on.items() if f == k}
            for l, s in enumerate(j["sets"][k // j["seg"]]):
                if now.issuperset(s):
                    self.layer(img, j["segs"], j["tile"], j["seg"], k, l)
        return img


def sha(a):
    return hashlib.sha256(np.ascontiguousarray(a).tobytes()).hexdigest()


def verify(man, view, folder=None):
    P = Pack(man, view)
    want = approved(view)["frame_rgba_sha256"]
    bad = [k for k in range(P.m["frames"]) if sha(P.show({a: k for a in P.names if not a.startswith("rest_")})) != want[k]]
    print("MAG_VERIFY %s: %d of %d frames read back from the pack are the approved ones%s" % (view, len(want) - len(bad), len(want), " BAD " + str(bad) if bad else ""))
    if folder:
        L = Lay(view, folder)
        for h in L.truth:
            true = np.frombuffer(L.read(h), "<u4").reshape(L.shape)
            print("MAG_TRUTH %s frame=%d %s: %d px of %d differ from the kit's own picture of only these" % (view, int(h["frame"]), "+".join(h["actors"]), int((true != P.show({a: int(h["frame"]) for a in h["actors"]})).sum()), int((true != L.bare).sum())))
    return not bad


if __name__ == "__main__":
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "trial" in opt:
        for v in names:
            trial(v, opt["lay"], int(opt["trial"]), opt.get("show"))
    if "pack" in opt:
        os.makedirs(FLOORS, exist_ok=True)
        path = os.path.join(FLOORS, "manifest.json")
        man = {"format": "g13 maglev floor 1", "made_by": "tools/art/g13_maglev_layers.gd, tools/art/g13_maglev_pack.py", "fps": 12, "views": {}}
        if os.path.exists(path):
            man["views"] = json.load(open(path, encoding="utf-8"))["views"]
        for v in names:
            man["fps"] = approved(v)["fps"]
            man["views"][v] = pack(v, opt["lay"])
            open(path, "w", encoding="utf-8", newline="\n").write(json.dumps(man, separators=(",", ":")) + "\n")
    if "pack" in opt or "verify" in opt:
        man = json.load(open(os.path.join(FLOORS, "manifest.json"), encoding="utf-8"))
        sys.exit(0 if all([verify(man, v, opt.get("lay")) for v in names]) else 1)
