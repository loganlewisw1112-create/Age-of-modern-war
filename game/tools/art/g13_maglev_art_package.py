"""G13 LOG-05: package every maglev art piece into docs/g13/maglev/art/ as the binding reference for the game build.

Owner 2026-12-12: "make sure every final art piece/animation/etc for maglev system is provided in full in addition to
g13 - so when we build g13 - it uses our art as exactly what i want to see in game".

    python3 tools/art/g13_maglev_art_package.py <render root>

<render root> holds what the art scripts wrote (commands in RUNS below):
    designs/                      tools/art/g13_maglev_designs.gd -- --out=<root>/designs
    anim_frames/<clip>/*.png      tools/art/g13_maglev_anim.gd -- --tmp=<root>/anim_frames
    anim/<clip>.gif               tools/art/g13_maglev_gif.py <root>/anim_frames <root>/anim
    floor_<view>/frames/*.png     tools/art/g13_air_floors.gd -- --floor=<view> --frames=0-47 --out=<root>/floor_<view>
Writes docs/g13/maglev/art/:
    sheets/*.png                  the car and train design sheets, as drawn
    clips/<clip>.gif              the captioned clip previews (12 fps)
    clips/<clip>.webp             every clip frame, full size, LOSSLESS (pixel-exact)
    floors/floor_<view>.webp      all 48 frames of each floor view, full size, LOSSLESS (pixel-exact)
    MANIFEST.json                 every file: status (final / superseded), source script, command, size, frames, file
                                  sha256 and a sha256 of every frame's RGBA pixels (so a re-render can be proved identical)
The packer decodes every WebP it writes and compares each frame with its source PNG (every visible pixel and every\nalpha value; a run of identical frames is stored as one longer frame); it stops on any difference.
"""
import glob, hashlib, json, os, sys
import numpy as np
from PIL import Image

ROOT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mgart"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "art"))
REL = lambda p: os.path.relpath(p, os.path.normpath(os.path.join(HERE, "..", "..")))
GD = "godot --headless --path . -s "
RUNS = {
    "designs": GD + "tools/art/g13_maglev_designs.gd -- --out=<dir>",
    "anim": GD + "tools/art/g13_maglev_anim.gd -- --tmp=<dir> --clips=<clip>",
    "gif": "python3 tools/art/g13_maglev_gif.py <frames dir> <out dir>",
    "floor": GD + "tools/art/g13_air_floors.gd -- --floor=<view> --frames=0-47 --out=<dir>",
}
FLOORS = {
    "maglev": "the 192 x 116 m platform hall (pans); main view of the approved v7.1 layout",
    "maglev_rooms": "the module band behind the north wall, laid open (walls cut at 2.4 m)",
    "maglev_heavy": "the unlockable heavy strip (Serpent Line troughs, 28 m gantry, SPMT, heavy lift, big launch tube)",
    "maglev_throat": "the 200 m west link throat with switches S1 and S2",
}
# Clip status. Final: still part of the approved v7.1 design. Superseded: an earlier floor round (v4/v5) that v7.1
# replaced; kept as the design record, NOT a reference for the game. (Classification Inferred 2026-12-12; owner to confirm.)
CLIP_STATUS = {
    "liftoff": ("final", "the train's signature: settled on its skids, lifts, trough floods red, clamps fold, departs"),
    "switch": ("final", "bending-beam switch throw and run-through (the throats' S1 / S2)"),
    "transfer": ("final", "transfer table moving a car across (the v7.1 floor's T1 / T2)"),
    "gallery": ("final", "the shared Leviathan link: trough lane beside the road lane"),
    "troopload": ("final", "troop bay: plug doors, screen doors, gap fillers"),
    "supplyload": ("final", "supply bay: pallet rows off the roller floor onto the dock conveyor"),
    "bulkload": ("final", "bulk bay: bottom gates into the trough-floor grates and pit conveyor"),
    "fuelload": ("final", "fuel / water bay: top-loading rack"),
    "vehicleload": ("final", "vehicle bay: side-transfer trays (CargoBeamer)"),
    "airload": ("final", "airframe car at the bay: Wyvern wings off, cradle out"),
    "moveup": ("superseded", "long train moving up at the v4 80 m platform; v7.1 has six car slots per track"),
    "terminal": ("superseded", "terminal floor v5 (100 m); replaced by the v7.1 floor"),
    "liftcore": ("superseded", "v4/v5 lift core beside the main lift; v7.1 has its own 16 x 24 m terminal lift"),
    "weaponslift": ("superseded", "v5 weapons lift room at the floor's end; v7.1 has the room behind the north wall"),
}


def canon(im):
    """RGBA pixels with the colour under fully transparent pixels set to 0: what can be seen, nothing else."""
    a = np.array(im.convert("RGBA"))
    a[a[..., 3] == 0] = 0
    return a


def pix_hash(im):
    return hashlib.sha256(np.ascontiguousarray(canon(im)).tobytes()).hexdigest()


def file_hash(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()


def lossless_anim(frames, dst, fps):
    ims = [Image.open(f).convert("RGBA") for f in frames]
    ims[0].save(dst, save_all=True, append_images=ims[1:], lossless=True, exact=True, quality=100, method=4,
                duration=[int(round(1000 / fps))] * len(ims), loop=0)
    # read it back: the encoder stores a run of identical frames as one longer frame, so expand by duration
    w = Image.open(dst)
    step = 1000.0 / fps
    decoded = []
    for k in range(getattr(w, "n_frames", 1)):
        w.seek(k)
        px = canon(w)   # decodes the frame; its duration is known only after that
        n = max(1, int(round(w.info.get("duration", step) / step)))
        decoded += [px] * n
    if len(decoded) != len(ims):
        sys.exit("FRAME COUNT: %s decodes to %d frames, source %d" % (dst, len(decoded), len(ims)))
    hashes = []
    for i, src in enumerate(ims):
        if not np.array_equal(decoded[i], canon(src)):
            sys.exit("NOT PIXEL-EXACT: %s frame %d" % (dst, i))
        hashes.append(pix_hash(src))
    return ims[0].size, hashes


def main():
    for sub in ("sheets", "clips", "floors"):
        os.makedirs(os.path.join(OUT, sub), exist_ok=True)
    items = []
    # 1 design sheets
    sheets = sorted(glob.glob(os.path.join(ROOT, "designs", "*.png")))
    if not sheets:
        sys.exit("no design sheets under %s/designs" % ROOT)
    for p in sheets:
        dst = os.path.join(OUT, "sheets", os.path.basename(p))
        Image.open(p).save(dst)
        items.append({"file": REL(dst), "kind": "sheet", "status": "final", "source": "tools/art/g13_maglev_designs.gd",
                      "command": RUNS["designs"], "size": list(Image.open(dst).size), "frames": 1,
                      "sha256": file_hash(dst), "frame_rgba_sha256": [pix_hash(Image.open(dst))]})
    # 2 clips: captioned GIF preview + lossless full frames
    for clip, (status, what) in CLIP_STATUS.items():
        fr = sorted(glob.glob(os.path.join(ROOT, "anim_frames", clip, "*.png")))
        gif = os.path.join(ROOT, "anim", "maglev_" + clip + ".gif")
        if not fr or not os.path.exists(gif):
            sys.exit("clip %s missing (frames %d, gif %s)" % (clip, len(fr), os.path.exists(gif)))
        dst_g = os.path.join(OUT, "clips", clip + ".gif")
        open(dst_g, "wb").write(open(gif, "rb").read())
        dst_w = os.path.join(OUT, "clips", clip + ".webp")
        size, hashes = lossless_anim(fr, dst_w, 12)
        items.append({"file": REL(dst_w), "kind": "clip (lossless frames)", "status": status, "what": what,
                      "source": "tools/art/g13_maglev_anim.gd", "command": RUNS["anim"].replace("<clip>", clip), "fps": 12,
                      "size": list(size), "frames": len(hashes), "sha256": file_hash(dst_w), "frame_rgba_sha256": hashes})
        items.append({"file": REL(dst_g), "kind": "clip (captioned GIF preview, 255 colours)", "status": status, "what": what,
                      "source": "tools/art/g13_maglev_gif.py", "command": RUNS["gif"], "sha256": file_hash(dst_g)})
    # 3 floor views: all 48 frames, lossless
    for view, what in FLOORS.items():
        fr = sorted(glob.glob(os.path.join(ROOT, "floor_" + view, "frames", "floor_%s_f*.png" % view)))
        if len(fr) != 48:
            sys.exit("floor %s: %d frames, need 48" % (view, len(fr)))
        dst = os.path.join(OUT, "floors", "floor_%s.webp" % view)
        size, hashes = lossless_anim(fr, dst, 12)
        items.append({"file": REL(dst), "kind": "floor view loop (lossless, every frame)", "status": "final", "what": what,
                      "source": "tools/art/g13_floor_%s.gd" % view, "command": RUNS["floor"].replace("<view>", view), "fps": 12,
                      "size": list(size), "frames": len(hashes), "sha256": file_hash(dst), "frame_rgba_sha256": hashes})
    man = {"_about": "G13 LOG-05 maglev: the binding art reference for the game build (owner 2026-12-12). Every in-game "
                     "maglev sprite, animation and floor must match the 'final' items here; any difference needs the owner's "
                     "approval. 'superseded' items are the design record only. Written by tools/art/g13_maglev_art_package.py.",
           "rule": "final = binding; superseded = history; frame_rgba_sha256 = sha256 of each frame's RGBA pixels, colour under fully transparent pixels set to 0 (invisible)",
           "also_binding": ["docs/g13/contact/floors/floor_maglev*_sheet.png (labelled sheets and close-ups)",
                            "docs/g13/maglev/layout_v7.json (positions and sizes)"],
           "depends_on_local_files": {"floors/floor_maglev_heavy.webp": ["tools/art/g13_anvil_dropship_model.gd",
                                      "tools/art/g13_juggernaut_model.gd"],
                                      "note": "the owner's local Anvil and Juggernaut models, not in the repo; without them the "
                                              "heavy view re-renders with same-size stand-in blocks. The committed WebP is the "
                                              "reference either way."},
           "items": items}
    json.dump(man, open(os.path.join(OUT, "MANIFEST.json"), "w"), indent=1)
    total = sum(os.path.getsize(os.path.join(HERE, "..", "..", i["file"])) for i in items)
    print("G13_MAGLEV_ART items=%d final=%d superseded=%d total=%.1f MB" % (
        len(items), sum(i["status"] == "final" for i in items), sum(i["status"] == "superseded" for i in items), total / 1e6))


if __name__ == "__main__":
    main()
