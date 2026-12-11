# Juggernaut + Juggernaut R&D Hangar (+ Anvil Dropship v2): handoff package (G13, 2026-12-10)

The Human A hexapod siege walker that replaces the Heavy Battle Mech, its one and only research / assembly / repair
facility, and the Anvil Dropship updated to carry it. Everything was designed in chat, approved by the owner, and
rendered by the game's own art pipeline. Drop the `game/` folder onto the repo root: it only adds files. The Anvil
files have the same paths as in the earlier Anvil package, and this package replaces them.

## What is in here

| Path | What it is |
|---|---|
| `game/tools/art/g13_juggernaut_model.gd` | The Juggernaut model: six crab legs (hip / knee / ankle joints, rams, hoses, wiring), carapace, head pod, twin-cannon turret, CIWS, 2 turret-side launchers, flank pods, leg MGs, smoke, reactive armour, rear hatch with airstair, assembly stages |
| `game/tools/art/g13_juggernaut_sprites.gd` / `_verify.gd` | Juggernaut game sprites (art group `g13_juggernaut`) and their check |
| `game/tools/art/g13_juggernaut_hangar_model.gd` | The R&D Hangar model (one piece, 12 x 9 tiles) |
| `game/tools/art/g13_juggernaut_hangar_sprites.gd` / `_verify.gd` | Hangar game sprites (art group `g13_juggernaut_hangar`) and their check |
| `game/tools/art/g13_juggernaut_designs.gd`, `g13_juggernaut_hangar_designs.gd` | Design review sheets (write `docs/g13/juggernaut/`) |
| `game/tools/art/g13_juggernaut_showcase.gd` | Frames for the research-to-pickup animation |
| `game/tools/art/g13_anvil_*.gd` | Anvil Dropship family tools, v2 (the mech clamps now hug the Juggernaut) |
| `game/assets/art/g13_juggernaut/` | Juggernaut sprites: 7 files |
| `game/assets/art/g13_juggernaut_hangar/` | Hangar sprites: 410 files |
| `game/assets/art/g13_anvil/` | Anvil family sprites v2: 217 files |
| `game/docs/g13/juggernaut/` | Approved design sheets, the carry-fit check, `juggernaut_development_to_pickup.gif` |
| `game/docs/g13/anvil_dropship/` | Anvil design sheets, regenerated (they now show the Juggernaut as the heavy load) |

## Juggernaut (`a_juggernaut`, replaces `a_g71_heavy_mech`)

Hexapod siege walker, same footprint as the Heavy Battle Mech (cell 162 x 128 vs 170 x 128), 2 crew in the head pod,
fully detailed legs. 8 facings, normal + @2x, team masks, wreck, icon. 81 frames:

| Group | Frames |
|---|---|
| Base | idle, walk_a, walk_b, fire, walk_0..5, recoil, damaged (G7Anim), dmg1, critical, lights |
| Modes | brace, brace_fire, crouch, board_half, board, stomp_up, stomp_down |
| Weapons | ml_fire, ml_reload (turret launchers), ciws, pods_up, pods_fire, mg, smoke, era |
| `anim61` sets | idle12 (3), move12 (12-phase alternating tripod), fire12 (4), reload12 (2), brace12, crouch12, board12, ml12, mlr12, pods12, stomp12 (4 each), ciws12 (3) |

Manifest block `juggernaut13` maps every function to its frames, notes the 6-leg tripod gait, and the Anvil carry fit
(crouch puts the belly at the clamp line; the radar mast telescopes down for transport). brace12 / crouch12 / board12 /
pods12 play forward to enter and back to leave. Launcher refresh time, brace bonus and crush are code rules.

## Juggernaut R&D Hangar (`a_juggernaut_hangar`, manifest `composites`)

One-piece facility, 12 x 9 tiles at rot_0 / rot_2 (9 x 12 at rot_1 / rot_3), cell 740x550, fully automated, no weapons:
sawtooth-roofed assembly hall (roof opens with a cutaway view), blast doors with the hex-leg emblem, assembly cradle +
4 robot arms, ground-rail goliath crane spanning the hall and the rack depot, automated rack depot with stacker crane,
rack-to-cradle transfer crane through a high door, armour foundry with twin stacks, rear delivery dock, power plant
and cooling towers, control tower with the research dome, and a 20 m apron with the Anvil pickup pad (crosswise hover
outline, keep-clear zone, approach lighting, wind sock).

| Strips | Count |
|---|---|
| States | idle, research, asm1, asm2, asm3, doors, repair |
| Per rotation x state x tier | a day strip (8 frames) + a night strip (4 frames), each with a team mask |
| Damaged | per rotation x tier, day (8) + night (4) |
| Construction | build_0..2 per rotation |
| Tiers | t1 base; t2 + second cooling-tower pair, bigger research dome; t3 + goliath rails over the apron, armour skirt, second radar |

State name: `rot_<r>_<state>_t<tier>[_night]`, damaged `rot_<r>_damaged_t<tier>[_night]`, construction `rot_<r>_build_<n>`.
The manifest entry also gives the pad centre, the Anvil's crosswise yaw, the keep-clear size and the door lane, in
metres from the pivot.

## Anvil Dropship v2

Only the heavy-carry geometry changed (owner: the Anvil hugs the Juggernaut as close to its hull as possible): clamp
plate just clear of the folded turret, one jack pad on the turret roof, grip arms between the leg hips hooking under the
belly; `carry_mech` and `dropm12` redrawn to match (10 unit files differ from the earlier package; everything else is
byte-identical).

## Verified (this package)

- `g13_anvil_verify.gd` prints `G13_VERIFY PASS`, `g13_juggernaut_verify.gd` prints `G13_JVERIFY PASS`,
  `g13_juggernaut_hangar_verify.gd` prints `G13_HVERIFY PASS` (192 day / night state strips, build stages, icon).
- Regenerated from a clean clone of `MAIN-g12-current` at 49afd73d (2026-12-10): all three art groups byte-identical to
  this package (217 + 7 + 410 files). Between 434e88f1 and 49afd73d only `game/docs/G13_SCOPE.md` changed, no code.
- `git status` after copying shows only new files; no existing repo file is changed.
- Hangar memory: the generator streams strips to disk and peaks around 300 MB.
- Looked at by eye: Juggernaut key frames, hangar strips across rotations / tiers / night / damaged / build
  (`docs/g13/juggernaut/contact/`), the carry fit at 3x, and every frame of the GIF stage by stage.

## Not done (next stage, needs owner approval)

1. Register the art groups (`g13_juggernaut`, `g13_juggernaut_hangar`, `g13_anvil`) in `presentation/art/art_catalog.gd`
   and teach the loader the `composites` section with animated strips (day / night / tiers).
2. Switch `a_g71_heavy_mech` over to the Juggernaut (production at the hangar only; stats; 6-leg walker movement).
3. Hangar rules: unique building; builds / repairs / rearms the Juggernaut and researches its 3 upgrade tiers; the
   finished Juggernaut walks out to the pad; Anvil pickup from the pad; the hangar state follows what it is doing.
4. Juggernaut rules: siege brace, crush, launcher refresh, smoke, reactive armour, boarding.
5. First in-game load: the real proof the manifests read correctly.

Rendered with Godot 4.7.1 headless (project targets 4.7).
