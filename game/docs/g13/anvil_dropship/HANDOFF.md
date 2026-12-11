# Anvil Dropship family — handoff package (G13, 2026-12-09)

Human A heavy forward-deploy dropship, its home facility, and the support units, designed in chat and rendered by the
game's own art pipeline. Drop the `game/` folder onto the repo root (it only adds files).

## What is in here

| Path | What it is |
|---|---|
| `game/tools/art/g13_anvil_dropship_model.gd` | All models: Anvil Dropship, fuel robot, Repair Mite, Service Gantry, fuel station, apron, launch pad, the three square building modules and the one-piece facility |
| `game/tools/art/g13_anvil_sprites.gd` | Game sprite generator (same calls as `g12_roster.gd`): writes the new art group `assets/art/g13_anvil/` |
| `game/tools/art/g13_anvil_verify.gd` | Checks the group: facings, sheet / mask / @2x sizes, 24–256 px frame limit, wrecks, icons, shadows, every building rotation and state, every one-piece facility state |
| `game/tools/art/g13_anvil_dropship_designs.gd` | Design review sheets (writes `docs/g13/anvil_dropship/`) |
| `game/assets/art/g13_anvil/` | Generated sprites: 216 files + `manifest.json` |
| `game/docs/g13/anvil_dropship/*.png` | The 17 approved design sheets, plus `anvil_drop_facility_onepiece.png` (the approved one-piece facility) |
| `game/docs/g13/anvil_dropship/contact/*.png` | Contact sheets of every generated game sheet, for the owner's eye check |

## Game sprites (art group `g13_anvil`)

| Id | Kind | Cell | Frames x facings |
|---|---|---|---|
| `a_anvil_dropship` | air unit (Anvil 1 markings) | 254 x 230 | 46 x 8 (see Anvil frames below); @2x, wreck, shadows, icon |
| `a_anvil_dropship_2` | air unit (Anvil 2 markings) | 254 x 230 | same set |
| `a_anvil_fuel_robot` | ground unit | 90 x 84 | 7 x 8 (fire = hose arm up); @2x, wreck, icon |
| `a_anvil_repair_mite` | ground unit | 36 x 32 | 7 x 8 (fire = welding); @2x, wreck, icon |
| `a_anvil_launch_pad` | building 8 x 8 | 536 x 357 | 4 rotations x built / damaged / build_0..2 |
| `a_anvil_fuel_station` | building 5 x 5 | 336 x 207 | same |
| `a_anvil_vehicle_apron` | building 7 x 7 | 510 x 320 | same |
| `a_anvil_drop_facility` | one-piece facility 16 x 11 (manifest `composites`) | 908 x 554 | 4 rotations x 4 pad variants (both home / Anvil 1 away / Anvil 2 away / both away) x built / damaged; masks, icon |

## Anvil frames (every view, phase and function)

All 46 frames exist for all 8 facings, normal and @2x, with team masks.

| Group | Frames | Shows |
|---|---|---|
| Flight | idle, move, idle_b, move_b, bank_l, bank_r | Hover and cruise; `_b` = burner thrust |
| Animation cycles (`anim61`) | idle12 (3), move12 (4), fire12 (5), reload12 (2) | Plume flicker, cruise pitch, rear turrets / nose ball firing with recoil and flash, reload |
| Landing gear | landed, parked, gear12 (4) | Gear down, parked with engines off, gear folding into the clamshell bays step by step |
| Roof missile bay | bay12 (4) | Bay rises 0..2, fires on 3, retracts by playing back 1..0 |
| Fire | fire | Forward missile pods, turrets, nose ball |
| Carry | carry_tank, carry_mech | Spine / belly clamps closed on the load (the vehicle itself is drawn by the game) |
| Drop | drop12 (4, tank), dropm12 (4, mech) | Low hover, clamps open, release, rotor-wash dust on the last frame |
| Smoke | smoke | Smoke dischargers firing (short muzzle puffs; the cloud is runtime) |
| Recovery | recovery | Recovery chains, shackles and amber strobes under the hull |
| Damage | dmg1, damaged, critical | Light (bullet holes and scorch both sides, light smoke), damaged, critical (fire) |
| Night | lights | Belly floodlights and nav lights |

The manifest `anvil13` block maps each function to its frames: `carry`, `drop`, `gear`, `bay`, `smoke`, `recovery`,
`damage`, `night`, plus `carry.offset_m` (tank -2.5 m, mech -5.95 m below the spine). Timings (reload, gear, bay) are code rules.

## Design decisions to know

- **One-piece facility, owner approved 2026-12-09.** `a_anvil_drop_facility` is the whole 16 x 11 tile facility in one
  sprite: both pads, maintenance bays with parked Service Gantries, blast wall, lane, apron and twin fuel station.
  **The player buys and builds it and it comes with both Anvil Dropships** landed on their pads (Anvil 1 on pad 1, Anvil 2
  on pad 2); the manifest entry lists them under `comes_with`. Pad variants show a pad empty while its ship is away:
  state `rot_<r><variant>[_damaged]`, variants `""` (both home), `_away1`, `_away2`, `_empty`. It lives in a new
  `composites` manifest section because the existing building loader expects square footprints. It has no construction
  stages yet (build_0..2), only built and damaged.
- **The three square modules are kept** (launch pad, twin fuel station, vehicle apron) as an alternative way to place the
  facility with the existing square-building loader.
- **Carried vehicles are their own units.** The Anvil sheet shows the clamps; the manifest's `anvil13.carry.offset_m`
  says how far below the spine to draw the carried tank (-2.5 m) or mech (-5.95 m); `drop12` / `dropm12` show the release.
- **Effects are runtime, not baked:** flares, the smoke screen cloud, the fast-roping squad, long missile trails and light
  pools are kept short or left out so the Anvil cell stays inside the 256 px frame limit (`tests/test_art_g3b`).
- **The working Service Gantry and working Repair Mites are design-only for now.** The pad sprite shows the gantry parked;
  the roll-out-and-repair state would be an animated prop in a later slice.
- **Two Anvil ids** carry the two marking sets (shark mouth / chequer nose). One unit with a variant field is the alternative.

## Verified (this package)

- `g13_anvil_verify.gd` prints `G13_VERIFY PASS`.
- Regenerated from a clean clone of `MAIN-g12-current` at 434e88f1 (2026-12-09): same 216 files + manifest, byte-identical.
  The Anvil sheets grew from 15 to 46 frames (same files, wider sheets); the support units, buildings and facility are unchanged.
- `git status` after copying shows only new files; no existing file is changed.

## Not done (next stage, needs owner approval)

1. Register the group: add `"g13_anvil"` to `G5_GROUPS` in `presentation/art/art_catalog.gd` (one existing file changes),
   and teach the loader to read the new `composites` section (16 x 11 footprint, pad variants).
2. Unit and building definitions (stats, costs, tech, build times) for the eight ids, including: building the Anvil Drop
   Facility spawns both Anvils on their pads, and the pad variant follows which ships are home.
3. Gameplay rules: carry and low-hover drop, gear retraction on lift-off, roof missile bay reload timer, smoke and floodlights,
   recovery mode, refuelling, 5-vehicle apron cap (a mech takes two bays), Service Gantry repair cycle, no exhaust damage to
   friendly units under the Anvil.
4. First in-game load: the real proof the new manifest reads correctly.

Rendered with Godot 4.7.1 headless (project targets 4.7).
