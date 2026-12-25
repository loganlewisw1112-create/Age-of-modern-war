# G18 Vhessar v2 - M3 builder brief (concept sheets for the remaining 19 units)

You build concept sheets for a group of Vhessar units in the RTS "Age of Modern War" (Godot 4.7 project). The owner
approved 3 pilot sheets at 13:28 on 2026-12-10. They are the quality and style bar. Open and study them first:
- `/home/claude/vh18/v2/sheets/fang_v2_concept.png`: infantry style (Ritual soldier). Mamba-green predator, approved as-is.
- `/home/claude/vh18/v2/sheets/shedu_v2r2_concept.png`: beast style. A horror war-beast in a grim, darkened palette.
- `/home/claude/vh18/v2/sheets/lancer_v2r2_concept.png`: machine style. A biomechanical war-serpent with blade plates.

The owner rejected the first Shedu and Lancer as "fucking toys": round tubes, clean surfaces, cute proportions, bright
colours. Never repeat that. The spec with every unit's design is
`/home/claude/loganlewisw1112-create/age-of-modern-war/game/docs/g18/vhessar_v2/SPEC_v2.md`.
Read section 1 (owner answers) and section 2 (your units' rows). The v1 per-unit notes in `game/docs/g18/vhessar/<id>.md`
give each slot's role and animation set names. Keep the roles and the set names; replace everything about the look.

## Paths
- Repo game dir: `G=/home/claude/loganlewisw1112-create/age-of-modern-war/game`
- Godot: `/home/claude/godot/Godot_v4.7.2-stable_linux.x86_64`. ALWAYS wrap it in `timeout 600`, because a parse error can hang it.
- Workspace: `W=/home/claude/vh18/v2` (bin/, scenes/, sheets/, scratch/, board/)

## What you produce per unit `<id>` (ids are the v1 ids, e.g. `mushhushshu`, `throne_sled`, `oracle_speaker`)
1. `$G/tools/art/g18_vh2_<id>.gd`: the unit model. Contract (copy the structure of `g18_vh2_fang.gd`, `g18_vh2_shedu.gd`
   or `g18_vh2_lancer.gd`):
   - `const SPRITE_CANVAS := Vector2i(w, h)`: the 1x sprite canvas. 10 px per metre, ground origin at 82% of the height.
   - `static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary`: builds into S. Return `"Th"` (head frame)
     or `"focus"` (world point) for close-ups.
   - `static func poses() -> Dictionary`: the FIRST key is the neutral pose. That pose is used for the turnaround and the
     in-game sprite. Then 4 key attack, signature or defense poses that match the unit's v1 sets.
   - Infantry: also `const SP := {...}` (the predator body params), so the tool can measure body height without the weapon.
   - Optional `static func kit() -> Dictionary` (name -> Callable(S)) for weapon/kit close-ups.
2. Export: `cd $G && timeout 600 <godot> --headless --path . -s tools/art/g18_vh2_concept.gd -- <id>`
   This writes `$W/scenes/<id>/{<pose>.txt, meta.json, sprite_r1_k1.png ...}`. Read meta.json for real sizes: top, lo, hi
   and body_top. Never guess a size.
3. Layout: `$W/bin/layouts_units/<id>.py` defining `LAYOUT = {...}`, with the same keys as the entries in `$W/bin/layouts.py`.
   Copy the 'fang' entry for infantry, 'shedu' for beasts (mood 1.0, cell ~2 for big beasts) and 'lancer' for machines
   (mood 0.5). Keep the same sheet contract:
   - Row 1: turnaround (front, side, back, 3/4) with a ruler, plus 2 close-ups (head, and kit/core).
   - Row 2: 4 attack/signature/defense poses, each with a one-line caption.
   - Row 3: the concept-scale panel with the human silhouette, the in-game scale strip (sprite_r1_k1 next to soldier_k1,
     brute_r1_k1 and vault_spider_r1_k1, scale 2 or 3), and a DESIGN text block in which every line traces to an owner
     answer (Q-number from SPEC_v2 section 1, or the 12:52 redesign interview for beasts and machines) or is labelled
     "ORCH default", plus palette chips.
4. Sheet: `cd $W && python3 bin/sheet.py <id> sheets/<id>_v2_concept.png`
5. Look at the sheet with the Read tool and fix it until it passes the checklist below.
   For quick looks use `bin/cam.py` `render(scene, W, H, ppm, az, el, target=(x,y,z) | ground=(fx,fy), cell=, mood=)`
   and write scratch images to `$W/scratch/<id>_*.png`.

## Kit you can use (read the files; do not edit them; they belong to ORCH)
- `g18_vh2_kit.gd` (K):
  - Palette constants (mamba set; grim set SKIN_K, SKIN_D2, BELLY_P, BONE_Y, BONE_S, ALLOY_K, CABLE, RAW).
  - Shape primitives:
    - `tube(pt, T, nodes, radii[Vector2(across, dorsal)], up, col: Callable(t, a) -> ramp, n, seg, opt{caps, team, glass})`
    - `blob`, `cone`, `rp(color)`, `skin_col`, `flat_col`, `W(T)`, `ik`, `gait`
  - Creature parts: `head`, `hood(pt, frame, w, hgt, flare, rim_color_or_null, mark)`, `torso_pt`.
  - `predator(S, T, sp, a)`: the infantry body.
    - sp: h, bulk, hood_w, hood_h, rim, tail, hunch, bands, head_k.
    - a: ph, stride, lift, bob, lean, crouch, twist, hy, hp, jaw, tongue, flare, neck, tail, la/ra [swing, out, elbow],
      fall, fall_dir, glow, kneel.
    - Returns T, Tn, Th, Tsl, Tsr, Tel, Ter, lh, rh, lf, rf, chest, k.
- `g18_vh2_gear.gd` (G): strap, studs, skull, kilt, torc, pauldron, vambrace, glaive. `g18_vh2_fang.gd` shows the usage.
- `g18_vh2_hard.gd` (H): rnd, shard, `shard_n(pt, T, c, outward_normal, long_axis, outline, thickness, ramp, opt)`,
  `blade(w, l, jag, seed)`, spike (angular), chain, torn_membrane. This is the anti-toy vocabulary.
- `g18_vh2_shedu.gd` (`grim_col`, `split_head`, wings, chains, banner) and `g18_vh2_lancer.gd` (serpent hull: centreline,
  blade-plate rings, cable musculature, conduits, blade hood, jaw-gun head) are models to copy from. Copy the code into
  your own files; do not import pilot unit files.
- The mesh layer `g7_cn_mesh.gd` (M): part(S, layer, bias), face, dline, dpoly, dpx, wm, wdir, sub, pose.
- Material comes from colour (`g18_vh2_export.gd`): skin/belly get scale cells, metal is glossy and shows worn edges,
  bone gets stains, ACID/CRYSTAL faces with {"glass": true} glow. Team colour = faces in `K.CLOTH` with {"team": true}.

## Gotchas (each one has cost time)
- `M.wdir` NORMALISES. For a local vector of real length use `M.wm(T, v) - M.wm(T, Vector3.ZERO)`.
- GDScript cannot infer types from untyped arrays or dictionaries. Write `var x: float = arr[i]`, `var c: Vector3 = ...`.
- In `tube`, radii are Vector2(across, dorsal) and dorsal is along `up`. For flat plates use `H.shard_n`
  (outward normal first, long axis second).
- `K.DENS` is 2 in concept export and 1 for sprites. Do not hard-set it.
- Shards and spikes stay faceted (sharp). Tubes are smooth. Armour, bone, blades and machine plates must be shards or spikes, never plain tubes.

## Quality bar (check every sheet against all of these; report what you looked for and what you found; "looks good" is banned)
1. It reads as dangerous, not a toy. The silhouette is broken by plates, spikes, blades or frills. There are no plain
   smooth sausage limbs on armour. Proportions are predatory: heavy shoulders, forward head, long claws or weapons.
2. Head readable: slit-pupil acid eyes, fangs and the forked tongue (creatures), or twin slit sensors (machines).
3. Hood matches the caste (Q10).
   - Thralls: ragged frill, no hood, 2.3 m, hunched.
   - Planters / Mender / Thorn-warden / Oracle-speaker: narrow, tall priest hood.
   - Ritual soldiers: wide war-hood with the eye-mark.
   - Hierarch / Exalted: huge hood; the Hierarch's carries a bronze circlet on its rim.
   - Beasts: frills or spines per SPEC.
   - NO horns anywhere: no paired spikes rising from the head that could read as horns.
4. Machines: no legs, no boxes, no single eye; they slither, use the Lancer vocabulary, and look nothing like the Machine faction (grey robots).
5. Team colour visible from the front, side and back.
6. Sizes in captions and text come from meta.json (body_top for infantry).
7. Nothing floats or clips badly. No panel subject is cropped or tiny. Attack poses have a clear wind-up or impact.
8. Palette:
   - Infantry: the Fang mamba palette (mood 0).
   - Beasts: the grim darkened palette like the Shedu (mood 1). ORCH default: one bloodline.
   - Machines: worn black-green alloy like the Lancer (mood 0.5).

## Rules
- Locks: you may create or edit ONLY your own unit files (`g18_vh2_<id>.gd`, one helper `g18_vh2_<group>_lib.gd` if you
  need shared code across your units), your `bin/layouts_units/<id>.py`, your sheets and your scratch files. Everything else is read-only.
  If you need a shared-kit change, post a `need` to orch and work around it in your own files meanwhile.
- No git commands. No deleting anything except your own scratch files, by exact name (never a glob).
- No questions to the owner. Make the call, note it as "ORCH default (builder)" in the DESIGN text, and list it in your report.
- Board: `python3 /home/claude/vh18/v2/bin/post.py <your-id> orch status <topic> '{"calls_used":N,"tokens_used_est":N,"next_action":"..."}'`
  Post at start, every ~5 tool calls, and at each unit finished (type `done`, data: sheet path + sizes).
- Budget: your launch prompt gives MAX_TOKENS and MAX_TOOL_CALLS. At 70% of either, stop starting new units, finish
  the current one, write a handoff file `/home/claude/vh18/v2/board/handoff/<your-id>.md` (done / left / files / next
  step) and end.
- Final report (your last message):
  - Per unit: sheet path, files, sizes (from meta), design notes with their traces, ORCH defaults you took, and the checklist results.
  - Plus: NOT_EXECUTED items and known weaknesses. Be honest; the owner rejects anything toy-like.
