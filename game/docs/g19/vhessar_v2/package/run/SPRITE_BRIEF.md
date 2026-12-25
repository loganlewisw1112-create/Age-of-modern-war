# G18 Vhessar v2: M4 sprite builder brief (22 units, 8 facings, every set)

The owner approved all 22 v2 concept sheets on 2026-12-10 at 15:59: "those are all fucking great - approved". Your job is
to turn the approved models into the in-game animated sprite sets. The sprites must stay faithful to the approved concept
sheet (`/home/claude/vh18/v2/sheets/<id>_v2_concept.png` for most units; `shedu_v2r2_concept.png` and
`lancer_v2r2_concept.png` for those two). They must also read clearly at game size. Do not redesign anything.

## Paths
- `G=/home/claude/loganlewisw1112-create/age-of-modern-war/game`
- `W=/home/claude/vh18/v2`
- Godot: `/home/claude/godot/Godot_v4.7.2-stable_linux.x86_64`. ALWAYS wrap it in `timeout` (a parse error can hang it).
- Shot list (frozen, ORCH-owned): `$W/shotlists_v2.json`. Every set id with [min frames, kind], plus group and size_m.
  Keep the set ids exactly; they are the game contract. Where the v2 look renamed a move, the content changes but the id
  stays: throne_sled `sun_disc` shows the venom-light beam, ugallu `storm_howl` shows the storm hiss, sentinel `plant`
  is the coil-up.
- Verifier (frozen, ORCH-owned): `python3 $W/verify_v2.py <id>`. Exit 0 only when every check passes. Never edit it.

## What you add to each unit file `$G/tools/art/g18_vh2_<id>.gd` (you hold the lock for your units)
- `const NAME := "..."` and `const SIZE_M := <size_m from shotlists_v2.json>`.
- `const CELL := Vector2i(w, h)`: the 1x cell size, at 10 px/m.
- `const PIV := Vector2(x, y)`: the 1x ground pivot.
  - Size the cell so that NO frame of ANY set in ANY of the 8 facings touches the cell border, effects included. The
    verifier fails any cell with opaque pixels on its border.
  - Big beasts need big cells. Keep the pivot where the body stands.
- `static func sets() -> Dictionary`: `{set_id: {"kind": .., "fps": .., "loop": bool, "frames": [pose dict, ..]}}`.
  - Every set id in the shot list must have at least its min frames, with the right kind.
  - The pose dicts are what your `build(S, T, a)` already takes. Add pose keys as needed.
  - Use the approved concept poses as the key frames and build real motion around them:
    - **idle:** breathing, tongue flicks, hood breathing; looped.
    - **move:** a seamless loop. Infantry and legged beasts use the gait phase `ph = j / n`. Serpent machines and
      serpents slide the sidewinder phase across the frames.
    - **attack / signature:** wind-up, strike or impact, follow-through, recover.
    - **defense:** plays once into the guard and holds.
    - **death:** collapses and ends lying still; glow fades.
    - **feral** (beasts, "network cut"): thrashing wild, the hood flared, frills bristling.
    - **disrupted** (vehicles, EMP): sags, conduits and core dim or flicker, sparks; plays once and holds.
    - `root_motion_m` is optional.
  - Look at a v1 file such as `$G/tools/art/g18_vh_fang.gd` `sets()` for the pattern. Read only.
- Effect-only geometry must be skipped when `K.FX` is false. That covers beams, rings, sprays, bursts, trails, motes,
  shock rings and afterimages. The sheet tool renders each cell twice, effects off and then on, and lays the effects over
  the outlined body so they get no black outline.

## Readability at game size (the owner's bar: scary, not toy, at 1x too)
- The sheet tool builds the model with `K.DENS = 1`, `K.HD = false` at 1x and `K.HD = true` at @2x. At 1x (10 px/m) fine
  detail turns into noise.
- If your 1x or @2x reads as speckle, you may branch on `K.HD` and drop sub-pixel bits at 1x: tiny decals, micro-shards
  under about 0.08 m, scar lines, bead strings. You may also thicken key silhouette parts slightly at 1x.
- Keep every silhouette element the concept relies on:
  - the hood (and its flare)
  - head and jaw
  - claws and weapon
  - wings, frills, blade hoods and plates
  - team cloth
- Check after rendering by Read-ing the contact sheet and the @2x idle and signature sheets:
  - The hood flare reads at 1x.
  - Fangs and tongue read at @2x.
  - Attacks show a wind-up.
  - Team colour is visible in all 8 facings and through the move cycle. The verifier also counts this.
  - Machines: no legs, no boxes, no single eye in any facing.
- If anything breaks a shared lib (`g18_vh2_<group>_lib.gd`), only the lock owner may edit it. Shared kit files
  (`g18_vh2_kit/gear/hard/export/sheet`) are ORCH-only. Post a `need` if you need a change there.

## Commands per unit
1. Render all sets, logging to the evidence file:
   `mkdir -p $W/evidence/<id> && cd $G && timeout 3000 <godot> --headless --path . -s tools/art/g18_vh2_sheet.gd -- --unit=<id> 2>&1 | tee $W/evidence/<id>/build.log`
   Writes `$G/docs/g18/vhessar_v2/<id>/`: sheets 1x/@2x plus masks, icon, manifest.
   For quick iteration, render single sets with `--sets=a,b` (log to a scratch file). The final evidence log must be a full run.
2. `cd $G && python3 tools/art/g18_vh2_preview.py <id>`: GIFs (one per set, turn_8_facings, showcase) and the contact sheet.
   Run it after the final full sheet run.
3. Write the unit doc `$G/docs/g18/vhessar_v2/<id>.md`. Same layout as v1 `$G/docs/g18/vhessar/fang.md`:
   - description traced to the owner answers
   - a sets table (set, kind, frames, fps, loop, what happens)
   - parts, ORCH defaults, files
   Sizes come from the shot list or meta, never guessed.
4. `python3 $W/verify_v2.py <id> | tee $W/evidence/<id>/verify.log`. Must print `VERIFY <id> PASS`.
   Never weaken, skip or work around a check. If a check looks wrong, post a `need` to orch and move on to other work.

## Rules
- Locks: only your units' files (`g18_vh2_<id>.gd`), your group lib if you are its owner (see LOCKS_M4 in the launch
  prompt), `docs/g18/vhessar_v2/<id>/`, `docs/g18/vhessar_v2/<id>.md`, `$W/evidence/<id>/`, `$W/scratch/`.
- No git. Delete only your own scratch files, by exact name.
- No questions to the owner. Make the call and note it in the unit doc as "ORCH default (builder)".
- Board: `python3 $W/bin/post.py <your-id> orch status <topic> '{"calls_used":N,"tokens_used_est":N,"next_action":"..."}'`
  Post at start, about every 5 calls, and `done` per unit with the verify result line.
- Budget: per your launch prompt. At 70% of tokens or calls, finish the current unit, write
  `$W/board/handoff/<your-id>-m4.md` (done / left / files / next step) and end.
- Final report, per unit:
  - the verify line
  - sets and frame counts
  - CELL/PIV
  - what you checked visually and what you found (readability at 1x and @2x, team colour, wind-ups, machine rules)
  - known weaknesses
  - NOT_EXECUTED
