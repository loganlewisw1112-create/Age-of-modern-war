# Paste-ready prompt for your coding agent (Claude Code): Vhessar ground army v2 art

Copy everything below the line into Claude Code and run it from the repo root of Age of Modern War.

---

Add the G18 Vhessar ground army **v2** art to the repo. This is art only, with no gameplay code.

**Source:** the handoff package `vhessar_ground_army_v2.zip`. Unzip it outside the repo. Its `vhessar_ground_army_v2/game/` folder contains:
- `game/docs/g19/vhessar_v2/**`
- `game/tools/art/g18_vh2_*`
- `game/tools/art/vh2r/vh2r.c`
- `game/tools/art/g18_vh_refs.gd`

**What it is:** 26 redesigned Vhessar units in 8 facings, covering every set in `game/docs/g19/vhessar_v2/shotlists.json`:
- 12 caste infantry
- 5 Viper special-forces infantry (armoured blade-hood caste)
- 5 war-beasts, with a feral state (Ummu was scratched; ignore `scratched/`)
- 4 AI war-machines with a disrupted state: Lattice Trooper (war-android infantry), Ravager, Fang Stalker, Ushumgal War-Titan (id `ai_ziggurat`; 36 m serpent war-mount with 4 Viper riders and a 5-warrior belly garrison; garrison logic is out of scope here)

It replaces the art design of v1 (`game/docs/g19/vhessar/`). Leave v1 in place.

**Per unit, under `game/docs/g19/vhessar_v2/<id>/`:**
- `<id>_<set>.png` (1x), plus `@2x`, `_mask` and `@2x_mask` sheets
- `<id>_icon.png`
- `<id>_manifest.json`: cell, pivot, fps, loop, hold_last and frames per set
- `<id>_contact.png`
- `preview/*.gif`

Sheet layout:
- Rows are facings 0-7 and columns are frames.
- Sheets are at true scale.
- Sheets are untinted. The team mask marks the pixels to tint, the same way as the existing Machine art.

**Steps:**
1. Copy the `game/` files into the repo, keeping their paths. If anything already exists at a target path, stop and report it. Do not overwrite.
2. Install Godot 4.7.x headless. Re-render one unit into a temporary folder to prove the generator works on this machine:
   `godot --headless --path game -s tools/art/g18_vh2_sheet.gd -- --unit=fang --out=res://../.tmp_vh2_check`
   Then run `python3 game/tools/art/g18_vh2_palette_guard.py` on it. Compare the result with the shipped sheets. Report any pixel difference; do not fix it.
3. Report a PASS/FAIL for each step.

**Out of scope:**
- Unit and content JSON
- Stats
- Wiring the sets into the animation player
- Root motion
- Committing or pushing (I'll review first)

**Notes for the later wiring task:**
- Sets of kind `defense` and `disrupted`, and the saboteur's `crouch_hide`, play once and hold their last frame (`hold_last`).
- Beams, sprays and tethers are shortened to fit each cell. Draw them at full length as separate effects.
- Feral and disrupted states are separate sets, not shader effects.

**Stop and report, without patching:** if a preload in `g18_vh2_*` fails against your local `g12_lib.gd`, `g7_cn_mesh.gd` or `pix.gd`.
