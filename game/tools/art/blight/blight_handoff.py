"""Blight handoff pipeline: game-format sprite sheets, @2x, team masks, manifest, icon, GIFs, contact sheet, unit doc.
Format = the approved G14 Machine handoff contract (one PNG per set, rows = 8 facings by V7.row_yaw, columns = frames,
@2x rendered from the model at twice the size, mask per sheet, manifest, 10 px/m nominal (8 px/m x-y, 9.8 px/m height)).

    python3 blight_handoff.py frames <unit>     # sculpt every frame (2 in parallel)
    python3 blight_handoff.py render <unit>     # Godot: every frame x 8 facings x (1x, @2x, mask, mask @2x)
    python3 blight_handoff.py sheets <unit>     # cells, pivots, outline, sheets, masks, manifest, icon
    python3 blight_handoff.py previews <unit>   # GIFs (kills on the game's own rifleman), turn, showcase, contact
    python3 blight_handoff.py doc <unit>        # unit doc
"""
import importlib
import json
import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, "/tmp/bk")
import blight_shots  # noqa: E402

ROOT = "/tmp/bk/handoff"
GAME = f"{ROOT}/game"
WORK = "/tmp/bk/hwork"
PPM1 = 8.0 * math.sqrt(2.0)          # px per metre across the screen at 1x (game: 32 px per 4 m tile on the diagonal)
HEAD_TWIST = 0.36
GROUND = (92, 104, 70)               # g12_lib GROUND
OUTLINE = (26, 28, 23, 255)          # pix.gd OUTLINE (0.10, 0.11, 0.09)
SHADOW_A = 107                       # g7_cn_mesh SHADOW alpha 0.42
REF = "/tmp/aomw/game/assets/generated/units"


def row_yaw(r):
    return r * math.pi / 4 + (HEAD_TWIST if r in (1, 5) else 0.0)


def shots(unit):
    return blight_shots.UNITS[unit]()


def frames_list(unit):
    S = shots(unit)
    out = []
    for st, (kind, fps, loop, fr) in S["sets"].items():
        for i in range(len(fr)):
            out.append((st, i))
    return out


# ------------------------------------------------------------------ 1. frames
def build_one(unit, st, i):
    from blight_sdf import export
    mod = importlib.import_module(f"blight_{unit}_anim")
    P = shots(unit)["sets"][st][3][i]
    S, paint = mod.build_frame(P)
    V = S.mesh(paint)
    os.makedirs(f"{WORK}/{unit}/mesh", exist_ok=True)
    stt = export(f"{WORK}/{unit}/mesh/{st}_{i}.bin", V)
    fogs = getattr(mod, "FOGS", None)
    if fogs:
        json.dump(fogs, open(f"{WORK}/{unit}/mesh/{st}_{i}_fog.json", "w"))
    print(json.dumps({"frame": f"{st}_{i}", **stt}))


def frames(unit):
    todo = [(st, i) for st, i in frames_list(unit) if not os.path.exists(f"{WORK}/{unit}/mesh/{st}_{i}.bin")]
    jobs = "\n".join(f"{unit} {st} {i}" for st, i in todo)
    r = subprocess.run(["xargs", "-P", "2", "-L", "1", "sh", "-c",
                        f"timeout 280 python3 {__file__} one $0 $1 $2 >> {WORK}/{unit}_frames.log 2>&1 || echo FAIL $0 $1 $2 >> {WORK}/{unit}_frames.log"],
                       input=jobs, text=True)
    have = sum(os.path.exists(f"{WORK}/{unit}/mesh/{st}_{i}.bin") for st, i in frames_list(unit))
    print("frames built:", len(todo), "meshes present:", have, "of", len(frames_list(unit)))
    if have < len(frames_list(unit)):
        sys.exit(1)


# ------------------------------------------------------------------ 2. render
def render(unit, only=None):
    """Godot: per frame, 4 renders (1x, @2x, mask 1x, mask @2x), each holding all 8 facings side by side (copy k at
    (s*k, -s*k), s = canvas/16 m, so each copy's origin lands exactly on its own canvas centre), then split per facing."""
    S = shots(unit)
    c1 = S.get("canvas", 200)
    sp = c1 / 16.0
    lift = float(S.get("lift", 0.0))   # metres: the camera looks this far up, so tall units fit (origin sits lift*9.8 px below centre)
    os.makedirs(f"{WORK}/{unit}/png", exist_ok=True)
    for st in S["sets"]:
        if only and st not in only:
            continue
        R = []
        nf = len(S["sets"][st][3])
        if not only and all(os.path.exists(f"{WORK}/{unit}/png/{st}_{i}_r7_m2.png") for i in range(nf)) and \
                all(os.path.getmtime(f"{WORK}/{unit}/png/{st}_{i}_r7_m2.png") > os.path.getmtime(f"{WORK}/{unit}/mesh/{st}_{i}.bin") for i in range(nf)):
            print(st, "already rendered (newer than its meshes), skipped")
            continue
        for i in range(nf):
            mesh = f"{WORK}/{unit}/mesh/{st}_{i}.bin"
            objs = [{"mesh": mesh, "pos": [sp * r, -sp * r, 0], "yaw": row_yaw(r)} for r in range(8)]
            for k, (scale, mask) in enumerate(((1, False), (2, False), (1, True), (2, True))):
                tag = ("1x", "2x", "m1", "m2")[k]
                R.append({"out": f"{WORK}/{unit}/png/{st}_{i}_all_{tag}.png", "w": c1 * scale * 8, "h": c1 * scale,
                          "ppm": PPM1 * scale, "th": 0.0, "target": [sp * 3.5, -sp * 3.5, lift], "glow": 1, "sprite": True,
                          "mask": mask, "msaa": False, "objects": objs})
            fj = f"{WORK}/{unit}/mesh/{st}_{i}_fog.json"
            if os.path.exists(fj):
                fobjs = [{"fog": fj, "pos": [sp * r, -sp * r, 0], "yaw": row_yaw(r)} for r in range(8)]
                for tag, scale in (("g1", 1), ("g2", 2)):
                    R.append({"out": f"{WORK}/{unit}/png/{st}_{i}_all_{tag}.png", "w": c1 * scale * 8, "h": c1 * scale,
                              "ppm": PPM1 * scale, "th": 0.0, "target": [sp * 3.5, -sp * 3.5, lift], "glow": 1, "sprite": True,
                              "mask": False, "msaa": True, "objects": fobjs})
        jf = f"{WORK}/{unit}_job_{st}.json"
        json.dump({"renders": R}, open(jf, "w"))
        p = subprocess.run(["xvfb-run", "-a", "godot", "--rendering-driver", "opengl3", "--path", "/tmp/bk", "-s",
                            "blight_render.gd", "--", f"--job={jf}"], capture_output=True, text=True, timeout=1800)
        ok = "BLIGHT_RENDER_OK" in p.stdout
        if ok:
            for i in range(nf):
                for tag, scale in (("1x", 1), ("2x", 2), ("m1", 1), ("m2", 2), ("g1", 1), ("g2", 2)):
                    f = f"{WORK}/{unit}/png/{st}_{i}_all_{tag}.png"
                    if not os.path.exists(f):
                        continue
                    im = Image.open(f)
                    w = c1 * scale
                    for r in range(8):
                        im.crop((r * w, 0, (r + 1) * w, w)).save(f"{WORK}/{unit}/png/{st}_{i}_r{r}_{tag}.png")
                    os.remove(f)
        print(st, "renders", len(R), "x8 facings", "OK" if ok else "FAIL " + p.stdout[-400:] + p.stderr[-400:])
        if not ok:
            sys.exit(1)


# ------------------------------------------------------------------ 3. sheets
def clean(im):
    """Hard alpha like the game's pixel sprites: body opaque, shadow at the game's flat shadow alpha, 1 px dark outline."""
    a = np.asarray(im.convert("RGBA")).copy()
    al = a[:, :, 3].astype(int)
    body = al >= 200
    shadow = (al >= 18) & ~body
    a[shadow] = [8, 10, 8, SHADOW_A]
    a[~body & ~shadow] = 0
    edge = np.zeros_like(body)
    edge[1:, :] |= body[:-1, :]
    edge[:-1, :] |= body[1:, :]
    edge[:, 1:] |= body[:, :-1]
    edge[:, :-1] |= body[:, 1:]
    edge &= ~body
    a[edge] = OUTLINE
    return Image.fromarray(a, "RGBA")


L_SUN = np.array([-0.5, 0.35, 0.79]) / np.linalg.norm([-0.5, 0.35, 0.79])   # blight_render.gd ldir, kit axes


def load_verts(path):
    """Kit-space vertices of an exported .bin mesh (export() writes Godot X, Y(up), Z = kit x, z, y)."""
    import struct
    with open(path, "rb") as fh:
        nv, _ = struct.unpack("<ii", fh.read(8))
        gp = np.frombuffer(fh.read(nv * 12), np.float32).reshape(-1, 3)
    return np.stack([gp[:, 0], gp[:, 2], gp[:, 1]], 1).astype(np.float64)


def shadow_of(verts, yaw, scale, size, lift=0.0):
    """The unit's cast shadow on flat ground, as the game's sprites bake it: every vertex projected along the sun onto
    z = 0, then into the game projection (pix.proj) around the canvas centre, splatted and closed into a solid shape."""
    from scipy import ndimage
    c, s_ = math.cos(yaw), math.sin(yaw)
    x = verts[:, 0] * c - verts[:, 1] * s_
    y = verts[:, 0] * s_ + verts[:, 1] * c
    z = np.maximum(verts[:, 2], 0.0)
    gx = x - L_SUN[0] * z / L_SUN[2]
    gy = y - L_SUN[1] * z / L_SUN[2]
    px = np.floor(size / 2 + 8 * (gx - gy) * scale).astype(int)
    py = np.floor(size / 2 + 9.8 * lift * scale + 4 * (gx + gy) * scale).astype(int)
    ok = (px >= 0) & (px < size) & (py >= 0) & (py < size)
    m = np.zeros((size, size), bool)
    m[py[ok], px[ok]] = True
    m = ndimage.binary_closing(m, iterations=scale, border_value=0)
    return ndimage.binary_fill_holes(m)


def add_shadow(im, sh):
    a = np.asarray(im).copy()
    free = (a[:, :, 3] == 0) & sh
    a[free] = [8, 10, 8, SHADOW_A]
    return Image.fromarray(a, "RGBA")


def mask_of(sprite, mrender, grow=1):
    """Team mask = the control glow, grown by `grow` px inside the sprite so the team colour reads as a glow halo."""
    from scipy import ndimage
    s = np.asarray(sprite.convert("RGBA"))[:, :, 3] >= 200
    m = np.asarray(mrender.convert("RGBA")).astype(int)
    on = (m[:, :, 0] > 110) & s
    if grow:
        on = ndimage.binary_dilation(on, iterations=grow) & s
    out = np.zeros(m.shape, np.uint8)
    out[on] = [255, 255, 255, 255]
    return Image.fromarray(out, "RGBA")


CLEAR_RGB = np.array([80.0, 90.0, 62.0])   # blight_render.gd env.background_color: the transparent viewport keeps it in RGB


def unmix_fog(im):
    """The fog pass blends see-through puffs over a clear colour of (80, 90, 62, alpha 0), so its RGB comes out as
    tint*a + clear*(1-a). Recover the puffs' own colour (straight alpha) so the layer looks right over any ground."""
    a = np.array(im.convert("RGBA")).astype(np.float64)
    al = a[..., 3:4] / 255.0
    rgb = np.where(al > 0.004, (a[..., :3] - CLEAR_RGB * (1.0 - al)) / np.maximum(al, 0.004), 0.0)
    out = np.concatenate([np.clip(rgb, 0, 255), a[..., 3:4]], axis=2)
    return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def sheets(unit):
    S = shots(unit)
    c1 = S.get("canvas", 200)
    d = f"{GAME}/docs/blight/{unit}"
    os.makedirs(d, exist_ok=True)
    png = f"{WORK}/{unit}/png"
    man = {"unit": unit, "name": S["name"], "facings": 8, "px_per_m": 10, "sheets": []}
    lift = float(S.get("lift", 0.0))
    ly = int(round(9.8 * lift))
    for st, (kind, fps, loop, fr) in S["sets"].items():
        nf = len(fr)
        I1, I2 = {}, {}
        for i in range(nf):
            vv = load_verts(f"{WORK}/{unit}/mesh/{st}_{i}.bin")
            for r in range(8):
                I1[i, r] = add_shadow(clean(Image.open(f"{png}/{st}_{i}_r{r}_1x.png")), shadow_of(vv, row_yaw(r), 1, c1, lift))
                I2[i, r] = add_shadow(clean(Image.open(f"{png}/{st}_{i}_r{r}_2x.png")), shadow_of(vv, row_yaw(r), 2, c1 * 2, lift))
        M1 = {(i, r): mask_of(I1[i, r], Image.open(f"{png}/{st}_{i}_r{r}_m1.png")) for i in range(nf) for r in range(8)}
        M2 = {(i, r): mask_of(I2[i, r], Image.open(f"{png}/{st}_{i}_r{r}_m2.png"), 2) for i in range(nf) for r in range(8)}
        fog = os.path.exists(f"{png}/{st}_0_r0_g1.png")
        F1 = {(i, r): unmix_fog(Image.open(f"{png}/{st}_{i}_r{r}_g1.png")) for i in range(nf) for r in range(8)} if fog else {}
        F2 = {(i, r): unmix_fog(Image.open(f"{png}/{st}_{i}_r{r}_g2.png")) for i in range(nf) for r in range(8)} if fog else {}
        boxes = [im.getbbox() for im in I1.values() if im.getbbox()]
        for im in F1.values():
            a = im.getchannel("A").point(lambda v: 255 if v > 10 else 0)
            if a.getbbox():
                boxes.append(a.getbbox())
        x0 = max(min(b[0] for b in boxes) - 1, 0)
        y0 = max(min(b[1] for b in boxes) - 1, 0)
        x1 = min(max(b[2] for b in boxes) + 1, c1)
        y1 = min(max(b[3] for b in boxes) + 1, c1)
        cw, ch = x1 - x0, y1 - y0
        sh1 = Image.new("RGBA", (cw * nf, ch * 8))
        sh2 = Image.new("RGBA", (cw * nf * 2, ch * 16))
        sm1 = Image.new("RGBA", (cw * nf, ch * 8))
        sm2 = Image.new("RGBA", (cw * nf * 2, ch * 16))
        for i in range(nf):
            for r in range(8):
                sh1.paste(I1[i, r].crop((x0, y0, x1, y1)), (i * cw, r * ch))
                sm1.paste(M1[i, r].crop((x0, y0, x1, y1)), (i * cw, r * ch))
                sh2.paste(I2[i, r].crop((2 * x0, 2 * y0, 2 * x1, 2 * y1)), (i * cw * 2, r * ch * 2))
                sm2.paste(M2[i, r].crop((2 * x0, 2 * y0, 2 * x1, 2 * y1)), (i * cw * 2, r * ch * 2))
        base = f"{unit}_{st}"
        if fog:
            fg1 = Image.new("RGBA", (cw * nf, ch * 8))
            fg2 = Image.new("RGBA", (cw * nf * 2, ch * 16))
            for i in range(nf):
                for r in range(8):
                    fg1.paste(F1[i, r].crop((x0, y0, x1, y1)), (i * cw, r * ch))
                    fg2.paste(F2[i, r].crop((2 * x0, 2 * y0, 2 * x1, 2 * y1)), (i * cw * 2, r * ch * 2))
            fg1.save(f"{d}/{base}_fog.png")
            fg2.save(f"{d}/{base}_fog@2x.png")
        sh1.save(f"{d}/{base}.png")
        sh2.save(f"{d}/{base}@2x.png")
        sm1.save(f"{d}/{base}_mask.png")
        sm2.save(f"{d}/{base}_mask@2x.png")
        man["sheets"].append({"set": st, "kind": kind, "file": f"{base}.png", "hd": f"{base}@2x.png", "mask": f"{base}_mask.png",
                              "mask_hd": f"{base}_mask@2x.png", "frames": [f"{st}_{i}" for i in range(nf)], "cell": [cw, ch],
                              "pivot": [c1 // 2 - x0, c1 // 2 + ly - y0], "fps": fps, "loop": loop})
        if fog:
            man["sheets"][-1]["fog"] = f"{base}_fog.png"
            man["sheets"][-1]["fog_hd"] = f"{base}_fog@2x.png"
        print(st, "cell", (cw, ch), "pivot", (c1 // 2 - x0, c1 // 2 + ly - y0), "frames", nf)
    # icon: idle frame 0, facing 1, from @2x, fitted into 32x32
    idle = man["sheets"][0]
    s2 = Image.open(f"{d}/{idle['hd']}")
    cw, ch = idle["cell"]
    cell = s2.crop((0, 2 * ch, 2 * cw, 4 * ch))
    cell = cell.crop(cell.getbbox())
    sc = 30 / max(cell.size)
    cell = cell.resize((max(1, int(cell.width * sc)), max(1, int(cell.height * sc))), Image.LANCZOS)
    ic = Image.new("RGBA", (32, 32))
    ic.paste(cell, ((32 - cell.width) // 2, (32 - cell.height) // 2), cell)
    ic.save(f"{d}/{unit}_icon.png")
    man["icon"] = f"{unit}_icon.png"
    man["contact"] = f"{unit}_contact.png"
    man["previews"] = [{"file": f"preview/{s['set']}.gif", "sets": [s["set"]], "rows": [1, 5]} for s in man["sheets"]]
    man["previews"] += [{"file": "preview/turn_8_facings.gif", "sets": [man["sheets"][0]["set"]], "rows": list(range(8))},
                        {"file": "preview/showcase.gif", "sets": [s["set"] for s in man["sheets"]], "rows": [1]}]
    man["concept_sheet"] = f"{unit}_concept.png"
    soldier(unit, d, man)
    json.dump(man, open(f"{d}/{unit}_manifest.json", "w"), indent=2)
    print("manifest written")


def soldier(unit, d, man):
    """The Machine manifest's `soldier` key: a true-scale soldier at 1x (the game's own rifleman, idle, facing 1) and the
    pixel where his feet touch the ground."""
    import blight_preview as bp_
    im, pv = bp_.asset("rifleman").get("idle", 1, scale=1)
    bb = im.getbbox()
    im = im.crop(bb)
    im.save(f"{d}/{unit}_soldier.png")
    man["soldier"] = {"file": f"{unit}_soldier.png", "foot": [pv[0] - bb[0], pv[1] - bb[1]]}


# ------------------------------------------------------------------ 4. previews
def previews(unit):
    import blight_preview
    blight_preview.previews(unit, shots(unit), f"{GAME}/docs/blight/{unit}")
    print("previews written")


# ------------------------------------------------------------------ 5. doc
def doc(unit):
    """Unit doc in the G14 Machine doc's layout: intro, Files, Format, Sets, Mechanisms modelled, previews, Known limits, Build."""
    import importlib
    import blight_preview as bp_
    S = shots(unit)
    d = f"{GAME}/docs/blight"
    man = json.load(open(f"{d}/{unit}/{unit}_manifest.json"))
    vics = S.get("victim", {})
    notes = S.get("notes", {})
    default = {"idle": "idle loop", "move": "movement cycle", "defense": "defensive stance", "death": "dies",
               "attack": "attack", "signature": "signature ability"}

    def happens(s):
        st = s["set"]
        bits = []
        if st in vics:
            v = vics[st]
            what = bp_.asset(v.get("kind", "rifleman")).src.split(" + ")[0].replace("assets/generated/", "")
            bits.append(f"on the game's {what}: {v.get('note', '')}".rstrip(": "))
        if st in notes:
            bits.append(notes[st])
        return "; ".join(bits) if bits else default.get(s["kind"], s["kind"])

    rows = "\n".join(f"| `{s['set']}` | {s['kind']} | {len(s['frames'])} | {s['fps']} | {'yes' if s['loop'] else 'no'} | "
                     f"{s['cell'][0]}x{s['cell'][1]} | {s['pivot'][0]},{s['pivot'][1]} | {happens(s)} |" for s in man["sheets"])
    kills, hits = [], []
    for p in man["previews"]:
        if "victim" not in p:
            continue
        st = p["sets"][0]
        v = vics.get(st, {})
        line = f"- `{p['file']}`: the game's own `{p['victim']}` at {v.get('at', ('?',))[0]} m in front" + (f": {v['note']}" if v.get("note") else "")
        (kills if p.get("lethal", True) else hits).append(line)
    prev = ""
    if kills:
        prev += "Kills (the target dies, is wrecked, levelled or taken):\n\n" + "\n".join(kills) + "\n\n"
    if hits:
        prev += "Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):\n\n" + "\n".join(hits) + "\n\n"
    if not prev:
        prev = "None. " + {"flakmaw": "The Flakmaw only fires at aircraft and no game aircraft sprite was available for the preview; "
                                      "the flak bursts sit 5 m up where an aircraft or drone would be.",
                           "sower": "The Sower's pods leave the frame upward and the game flies them as projectiles; the pod "
                                    "impact and the Nest it grows into belong to the parked structures and pods handoff."}.get(unit, "This unit's attacks have no on-target preview.") + "\n\n"
    try:
        mech = (importlib.import_module(f"blight_{unit}_anim").__doc__ or "").strip()
    except Exception:
        mech = ""
    mech = " ".join(mech.split()) or "See the frame builder."
    fog = [s["set"] for s in man["sheets"] if s.get("fog")]
    limits = "".join(f"- `{k}`: {v}\n" for k, v in notes.items())
    if fog:
        limits += (f"- See-through layer: `{unit}_<set>_fog.png` (and `@2x`) for {', '.join(f'`{x}`' for x in fog)}; draw it over the "
                   "unit sprite (and anything under it), same cell and pivot, straight alpha.\n")
    if not vics:
        limits += "- No on-target preview (see above).\n"
    limits = limits or "- None known.\n"
    txt = f"""# {S['name']} (`{unit}`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. {S['brief']}

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_{unit}_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/{unit}/` |
| GIF previews | `docs/blight/{unit}/preview/` |

## Format

- True scale 10 px per metre in the game's projection (8 px per metre along x and y, 9.8 px per metre of height); the
  game's 1.8 m rifleman is 18 px. 8 facings, row r = `V7.row_yaw(r)`; frames are columns.
- Each set's cell is cropped to the union of its own frames (sizes and pivots in the manifest; the pivot is the ground
  point under the unit, lifted for flyers and Titans).
- `@2x` sheets are rendered from the model at twice the size, not enlarged. Team masks per set (`_mask.png`,
  `_mask@2x.png`): the control glow (the Blight's signature), grown 1 px (2 px at @2x).
- The cast shadow is computed from the model along the game's sun direction and baked in at the game's shadow alpha (107),
  like the game's own sprites. Effects (blood, spray, chunks, dust, debris, spores) are drawn in the cell.
- The sheets carry no victims, so they are game-ready; victims appear only in the preview GIFs.

## Sets

| Set | Kind | Frames | fps | Loop | Cell (1x) | Pivot | What happens |
|---|---|---|---|---|---|---|---|
{rows}

## Mechanisms modelled

{mech}

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

{prev}## Known limits

{limits}
## Build

```
python3 tools/art/blight/blight_handoff.py frames {unit}
python3 tools/art/blight/blight_handoff.py render {unit}
python3 tools/art/blight/blight_handoff.py sheets {unit}
python3 tools/art/blight/blight_handoff.py previews {unit}
python3 tools/art/blight/blight_handoff.py doc {unit}
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
"""
    open(f"{d}/{unit}.md", "w").write(txt)
    print("doc written")


def shotlist(unit):
    """Add/refresh this unit in run/shotlists.json (sets -> [min frames, kind], the G14 Machine schema)."""
    f = f"{ROOT}/run/shotlists.json"
    sl = json.load(open(f))
    S = shots(unit)
    sl[unit] = {"name": S["name"], "size_m": S["size_m"], "brief": S["brief"],
                "sets": {st: [len(v[3]), v[0]] for st, v in S["sets"].items()}}
    json.dump(sl, open(f, "w"), indent=1)
    print("shotlist", unit, len(sl[unit]["sets"]), "sets")


if __name__ == "__main__":
    cmd, unit = sys.argv[1], sys.argv[2]
    if cmd == "one":
        build_one(unit, sys.argv[3], int(sys.argv[4]))
    elif cmd == "render" and len(sys.argv) > 3:
        render(unit, sys.argv[3:])
    else:
        globals()[cmd](unit)
