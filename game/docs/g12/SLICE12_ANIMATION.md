# G12 slice 12: unit animation, hi-def sheets and effects

Date: 2026-12-03. Branch `MAIN-g12-current`.

Owner notes this slice answers:

- "all the units/vehicles in g12 need wayyy better more realistic animations for their movements, shooting,
  agility, standing still, etc, reloading, everything"
- "animations for this slice need to be AAA studio quality hi-def animations and realistic vividness for our game"
- Owner decision on density: "2x plus effects".
- "the mechs need to all move like a real mech would (as a quad legged mech would using realistic physics and true
  walking animation + all propellors need to spin + all borers need to spin (the bore part) speeds uup when digging
  in ground + wheels need to actually spin/ground vehicles more realistic movement animations + all unit more
  realistic recoil/handling" (third wave)

Contracts: `ANIM12_CONTRACT.md` (frame sets), `HD12_CONTRACT.md` (hi-def sheets, runtime, effects),
`MOTION12_CONTRACT.md` (third wave: gaits, wheels and tracks, spinning parts, recoil, handling).
Per-lane notes: `anim12/*.md`. Acceptance check: `tools/art/anim12_check.gd`.

## What was built

### Wave 1: articulated frame sets

Every G12 vehicle gained idle, move, fire, reload and turn frames drawn as new poses (legs, tracks, wheels, arms,
turrets and barrels move as parts), added after the existing columns. Cell, pivot and the approved idle frame are
unchanged. Foot soldiers kept their frame names and counts; their walk, run, fire, reload, throw and crawl poses
were redrawn from a jointed figure.

| Group | Vehicles | Unarmed | Foot soldiers | How |
|---|---|---|---|---|
| g12_roster | 18 | 7 | 13 | re-posed models, jointed figure |
| g12_catalog | 26 | 6 | - | re-posed models |
| g12_machine | 17 | 5 | - | re-posed models |
| g12_borers | 12 | 10 | - | re-posed models |
| g12_cnb | - | - | 18 | jointed figure |
| g12_fit | 12 | 3 | 19 | picture parts moved separately (older pictures, no model) |
| g12_anim | 24 | 1 | - | picture parts moved separately (older pictures, no model) |

109 vehicles and 50 foot soldiers. 32 vehicles are flagged unarmed and have no fire or reload set; a cross-check
against the unit definitions found no vehicle with a weapon or payload and no firing frames, and none the other
way round.

### Wave 2: hi-def sheets

A second sheet per unit, `units/<id>@2x.png` with its mask, at twice the pixel density, drawn by the game at half
size so the unit is the same size in the world and sharper at every zoom.

| Group | Sheets | Size | Kind |
|---|---|---|---|
| g12_catalog | 26 | 29.7 MB | rendered from the model at 2x, with added surface detail |
| g12_roster | 31 | 24.6 MB | rendered from the model at 2x, with added surface detail |
| g12_borers | 12 | 19.7 MB | rendered from the model at 2x, with added surface detail |
| g12_machine | 17 | 17.2 MB | rendered from the model at 2x, with added surface detail |
| g12_cnb | 24 | 7.4 MB | redrawn from the figure and APC models at 2x, with added detail |
| g12_fit | 31 | 11.8 MB | **enlarged and edge-smoothed, not hi-def** (17 have their modelled fitting at real 2x) |
| g12_anim | 24 | 3.2 MB | **enlarged and edge-smoothed, not hi-def** |

- Real hi-def: 106 unit sheets (plus 4 APC weapon sheets).
- Enlarged only: 55 units, marked `"upscaled": true`. They are owner-approved older pictures with no model behind
  them, including the five weapon crews. Making them hi-def means rebuilding them as models, which would replace
  approved art; that is an owner decision and was not started.
- Of those 55, the 37 Shadow Coalition units on four-facing sheets do **not** use their `@2x` file at runtime (see
  "Decisions and open items").

### Wave 3: real motion (MOTION12)

Every one of the 111 G12 vehicles now names what it is (`anim61.motion12.kinds`) and carries the numbers its frames
were drawn from. Per-lane notes: `anim12/m_roster.md`, `m_catalog.md`, `m_machine.md`, `m_borers.md`, `m_fit.md`,
`m_rt.md`.

| Group | Units | Walkers | Wheeled | Tracked | Spin layers | Armed |
|---|---|---|---|---|---|---|
| g12_roster | 18 | 5 | 4 | 2 | 6 | 11 |
| g12_catalog | 26 | 7 | 5 | 1 | 8 | 20 |
| g12_machine | 17 | 5 | 4 | 6 | 2 | 12 |
| g12_borers | 12 | - | - | 12 | 12 | 2 |
| g12_fit | 12 | 1 | 1 | 6 | 4 | 9 |
| g12_anim | 24 | 1 | 10 | 2 | 5 | 23 |
| g12_cnb (APCs) | 2 | - | 2 | - | - | 2 |
| Total | 111 | 19 | 26 | 29 | 37 | 79 |

- **Walkers.** One gait function per group both poses the legs and writes the gait data, so the two cannot
  disagree. A walk cycle is 8 frames (12 for the heavy mech). A planted foot stays where it is on the ground while
  the body travels over it, then lifts, swings and plants. Four-legged machines use a lateral-sequence walk with
  each foot down for 70 to 75 % of the cycle, so three feet carry the machine at every moment; the spiders use an
  alternating tripod, the Brute a knuckle-walk, the two-legged machines never have both feet off the ground. The
  body sinks onto the loaded leg, rolls and pitches with each footfall, and guns and aerials lag it. `move12_tile`
  is set from the stride, so the walk does not slide in the game. Each walker also steps round on the spot
  (`turnstep12_l` / `turnstep12_r`, 4 frames each way). Three first-wave gaits were wrong and are fixed: the exo
  mule and the Repair Bot trotted (two feet down), the Mauler and Panthera used a diagonal sequence, and the
  Paladin hopped.
- **Wheels and tracks.** 6 or 8 move frames. Wheels carry marks that turn (bolts, lugs, tread blocks) and turn by
  the distance travelled, with a cycle that closes. Track links advance a whole number of links per cycle, with
  sprockets and road wheels turning; borer and Machine tracks sag and ripple on the upper run. The hull rides its
  suspension.
- **Spinning parts.** 37 units have a spin layer, `units/<id>_spin.png` (and `_spin@2x.png`): rotors, propellers
  and fans as blurred blade streaks over a faint disc, and every borer's cutter head, drill string or auger with
  teeth, discs and muck openings turning. The layer holds only what the part changes, so what the body hides stays
  hidden. Cutter heads turn slowly at rest, faster driving and fastest boring, and spool up over `ramp_s`
  (Leviathan 0.64 / 1.6 / 3.2 phases a second over 4 s; Needle 2 / 6 / 24 over 0.8 s). Borers also gained six
  more bore frames (thrust shove, shudder, cuttings thrown off the rim, muck heap).
- **Recoil.** Every armed vehicle has 4 or 5 fire frames (the shot, the mount at its furthest, the return with a
  small overshoot, settled) and `anim61.kick12`, from 0.01 m for jets to 0.35 m for the Mega Walker. Gun travel is
  sized to the weapon (the heavy mech's cannon runs back 0.31 m, a tank gun about a third of a metre).
- **Runtime** (`veh_anim61.gd`, `motion.gd`, `batch_art.gd`, `entity_layer.gd`, `art_catalog.gd`,
  `under_floor_view.gd`, `overlay_layer.gd`): the spin layer is drawn over the body, untinted, on the normal or the
  hi-def atlas, at a phase that advances at the speed for the unit's state and eases between speeds; borers under
  the floor and breaking through the surface run at boring speed; each shot knocks the sprite back `kick12` metres
  along the line of fire on a damped spring (soldiers also get a small muzzle climb); walkers play their step-turn
  while turning without travelling; ground vehicles give one damped bob of at most a pixel when they stop and
  start. All of it is draw-only: `tests/test_motion12.gd` runs a battle with it on and off and compares the state
  hash.
- Debug: `--autoshot-seq=N --autoshot-step=<s>` saves N frames before the final screenshot, for motion evidence.

### Runtime

- `presentation/view/veh_anim61.gd` picks the ANIM12 frame (fire, reload, turn or bank, move by distance
  travelled, idle); `presentation/view/batch_art.gd` resolves the new keys, packs wide sheets across several atlas
  images, and loads the hi-def sheet into a separate atlas whose pages draw at half size with linear filtering and
  mipmaps. `ART_HD=0` in the environment turns hi-def off.
- Shadow Coalition soldiers play their new walk, run, idle and fire columns (`a12` sets in `batch_art.gd`).
- `presentation/view/fx12.gd`: effects layer on top of the existing one. Flash shape per weapon, hull bloom,
  tracer heads, rifle cases and belt links, dust ring under heavy guns, backblast dust, track and wheel dust,
  footfalls, exhaust, rotor wash, jet flame. Deterministic; never writes to the simulation. `FX12_OFF=1` turns it
  off.
- Debug scene: `--debug-select=anim12`, with `--anim12-defs=a,b,c` to choose the units and `--anim12-gap=<tiles>`
  to space large ones.

## Verification (orchestrator's own runs)

- Full regenerate of all seven groups in dependency order (roster, catalog, machine, fit, borers, cnb, anim):
  no script errors, and all 2,428 art files byte-identical before and after.
- Checks after that regenerate, all `fail=0`:
  - `ANIM12_CHECK`: roster 18, catalog 26, machine 17, borers 12, fit 12, anim 24.
  - `ANIM12_CHECK_INF`: roster 13, cnb 18, fit 19.
  - `HD12_CHECK`: roster 31, catalog 26, machine 17, borers 12, cnb 20, fit 31 (31 upscaled), anim 24 (24 upscaled).
- `assets/art/muzzle7.json` regenerated; the entries that changed are the redrawn foot soldiers.
- Tests at the end of wave 2: 212 of 212 across 27 files.
- In the running game (own windowed runs, screenshots in `docs/g12/contact/anim12/`): hi-def borers, mechs and
  soldiers at zoom 2.5 and 1.0 sit at the same place and size as with hi-def off and show the added detail; muzzle
  flash, glow and tracers show; Shadow Coalition vehicles draw on the normal path. At zoom 0.5 the game draws its
  far-view markers, so hi-def does not apply there.
- Memory, twelve large unit types on screen (headless run): unit atlas 100.7 MB with hi-def off; 16.8 MB normal
  plus 249.0 MB hi-def with it on. Frame rate unchanged (about 142 fps, CPU only; no graphics card in a headless
  run).

### Third wave (orchestrator's own runs, 2026-12-04)

- Full regenerate of all seven groups in dependency order after every lane finished: no script errors, and all
  2,502 art files byte-identical before and after (74 more files than after wave 2: the spin layer sheets).
- Checks after that regenerate, all `fail=0`:
  - `MOTION12_CHECK`: roster 18, catalog 26, machine 17, borers 12, fit 12, anim 24, cnb 2 (the APCs).
  - `ANIM12_CHECK`, `ANIM12_CHECK_INF` and `HD12_CHECK`: the same unit counts as above, unchanged.
- `assets/art/muzzle7.json` regenerated: no entry changed (the frames it reads are the older columns, which the
  wave left in place).
- Tests: 222 of 222 pass across 28 files (the 27 of wave 2 plus `tests/test_motion12.gd`, 10 tests).
- In the running game (own windowed runs at zoom 2, ten or six consecutive frames each, in
  `docs/g12/contact/anim12/`): the heavy mech, Goliath and Mega Walker step through their walk with legs lifting,
  bending and planting, and step round when they turn; rotor discs and blades turn over the medevac helicopter,
  QRF VTOL, Stinger and transport gunship; the cutter heads of the Badger, Titan, Striker and Wraith turn while
  standing and driving, registered on the body.
- Foot soldier and crew sheets: byte-identical to before the wave (hashed by the two lanes that share their
  groups: 65 roster files, 166 fit, anim and cnb files).

## Decisions and open items

- **Third wave, weak or not done:**
  - *Picture-only walkers* (Colossus, Shadow Coalition exo mule): the legs swing from the hip and the foot is
    sheared to its gait position, so the feet plant and do not slide, but there is no knee bend. A jointed walk
    needs these rebuilt as models, which replaces approved art: an owner decision.
  - *Still blades under the spin layer*: the approved body pictures keep their rotor blades, so on the roster
    aircraft the body's own few blade angles show under the turning layer. Leaving them out of the body frames was
    tried and withdrawn: the contract keeps the approved `idle` frame in the idle loop, so the blades would blink
    instead, and three checks failed. On the Shadow Coalition silent rotor the picture's opaque blades stay visible.
  - *Small parts*: truck tyres are 2 to 4 px, so their lugs flicker more than they read as a turning wheel; the
    Jackal's tread marks are dark on dark; the Arc Skimmer's fans show only as slivers under the hull; the Needle's
    drill string and the Watchdog's probe are 1 to 2 px wide.
  - *Maintenance Swarm*: its drones leave their stations while moving, so those frames have no spin layer.
  - *Boats* are marked `static` (their propellers are under water).
  - *Roster tracks*: the upper run does not sag (the shared track drawing draws it flat).
  - *APC guns* are on their own overlay sheets, which were not changed: the APC hull rocks but the gun sheet does
    not recoil along its barrel.
  - *Rotor and cutter speeds* are display rates chosen to read well, not measured rpm.
  - *Native kernel*: old-art units drawn by the Rust swarm kernel keep its linear kick and squat.
  - *Spin sheets* go into the atlas without a gutter between cells; at far zoom a little colour could bleed along a
    cell edge.
  - *Not seen in motion on screen*: boring speed under the floor and at the breakthrough (covered by
    `tests/test_motion12.gd`, not by eye), the recoil spring, the suspension bob, and most units beyond the eleven
    captured.
- **Budget audits, third wave**: all six agents audited OK from harness figures (runtime 278k tokens / 90 calls,
  picture units 258k / 82, borers 236k / 79, Machine 327k / 90, roster 311k / 121, catalog 306k / 81; about 1.72
  million in all, cap 800k each). The roster agent stopped on the guard's budget nudge with 17 of 18 units passing;
  the orchestrator finished the last one (the sensor drone's fan, now also seen through the duct intake).
- **Four-facing sheets stay on the normal path.** With hi-def on, `tests/test_g10_content` failed
  (`test_g10_four_facing_sheets_resolve_at_runtime`): it pins the atlas region and frame size of the Shadow
  Coalition's four-facing sheets, and the hi-def path changes both. The test was not changed. Instead the runtime
  skips hi-def for four-facing sheets (`BatchArt.hd_spec`, `ArtCatalog.hd_sprite`). Their `@2x` files are
  enlargements, so no real hi-def is lost. Using them needs the test updated, which is an owner decision.
- **Memory.** Hi-def costs about four times the atlas memory per unit type and team colour, and the first load of
  a large unit stalls for about two seconds per team colour (the tint is applied pixel by pixel in script). There
  is no in-game setting yet, only `ART_HD=0`.
- **Hi-def units draw through the script path**, not the native kernel. Large hi-def infantry crowds were not
  measured.
- **Picture-only units** (55) are not hi-def; see above.
- **Muzzle flash in the approved idle frame** of five roster soldiers (Ward Shadow, Plasma Gunner, Recon,
  Killswitch Tech, Coilgunner): their design pose is a firing pose. Changing it means changing approved art.
- **Weapon crews**: the runtime swaps `walk_0`, `walk_3`, `idle_0` and `fire_s` back to older columns for crews
  and the officer, so the officer's redraws of those four frames never show. The crews' casualty sheets have no
  `@2x` sheet.
- **Not looked at by eye (waves 1 and 2)**: every effect at each zoom (one firing shot and one mixed line-up were viewed), turn
  frame direction and foot sliding in motion (still screenshots only), and most hi-def strips beyond the two or
  three per group listed in the lane notes.
- **Budget audits, waves 1 and 2**: 16 of 18 agents audited OK from harness figures (about 3.79 million tokens, largest 335k
  against an 800k cap). The catalog and CNB hi-def agents ended on network errors without usage figures and could
  not be audited; their work was verified from disk.

## REBUILD12: the picture-only units rebuilt as models (2026-12-05)

The contract, the owner's decisions and the integration notes are in `docs/g12/REBUILD12_CONTRACT.md`; each lane's
notes are in `docs/g12/anim12/rb_*.md`.

What was built: all 81 units that were only older pictures are now drawn from models by `tools/art/g12_rb.gd`: 36
vehicles (12 in `g12_fit`, 24 in `g12_anim`) and 45 foot units (19 in `g12_fit` plus the other 26 Shadow soldiers,
moved from `g10_coalition` into `g12_fit`). Every one has eight facings, a hi-def sheet rendered from the model (none
upscaled), the ANIM12 frame sets and MOTION12 data. All 40 Shadow soldiers are at true scale. 18 vehicles use a larger
cell than before (owner: "Yes, larger cells").

Checks on the live art after the last regeneration (orchestrator's own run, `.plan/s12/tmp/orch/int/chain5.log`):

```
ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0
ANIM12_CHECK_INF group=g12_fit units=45 ok=45 skip=0 fail=0
HD12_CHECK group=g12_fit units=57 ok=57 skip=0 upscaled=0 fail=0
MOTION12_CHECK group=g12_fit units=12 ok=12 fail=0 walker=1 wheeled=1 tracked=6 spin=4 armed=9
ANIM12_CHECK group=g12_anim units=24 ok=24 skip=0 unarmed=1 fail=0
HD12_CHECK group=g12_anim units=24 ok=24 skip=0 upscaled=0 fail=0
MOTION12_CHECK group=g12_anim units=24 ok=24 fail=0 walker=1 wheeled=10 tracked=2 spin=5 armed=23
```

Tests (the 46 art test files, same run): 416 tests pass, 1 fails. The failure is
`test_art_g3b::test_g3b_units`, "sane frame size", on 25 units with cells over 128 px (for example `a_overlord`,
230x142). None of the 25 is a rebuilt unit; the failure is in the repository at `fa328ec6`, before this work, and
was left alone. The full suite was not run.

Seen in the running game (debug scene, 1600x900, screenshots in `.plan/s12/shots/rb1` to `rb4`): Shadow soldiers at
true scale with team colour; the laser tank's beam; the grown tank, IFV, trucks, APC and pickups beside each other
and beside soldiers; the three grown aircraft and a drone in the air with one ground shadow each. Three faults were
found this way and fixed (pale rotorcraft, missing team colour on four units, two shadows under the Shadow aircraft);
the contract lists them.

Not done, or not looked at:

- Weapon crews: 23 pairs of figures still overlap by more than 6 px in some frame (worst: the heavy machine gun's
  `peek_l`, and the wounded / aid frames).
- Hull rock on tracked units is at most 1 px at normal size.
- The scaled trucks' wheels turn by the unscaled distance.
- Shadow soldiers are very dark and the ace numerals are 1 px.
- The Colossus muzzle flash is small. The exo mule's knee direction was drawn from memory of the LS3, not checked.
- Several references in `rebuilt12.refs` are search summaries, not pages that were opened.
- Most hi-def sheets were checked by the tool, not by eye. Crews, the Colossus and the boats were not looked at in the
  running game after the last regeneration.
- `tools/art/g12_anim.gd` clears only `units/*.png` before writing, so an icon of a unit that leaves the group would
  stay.
- A dark oval shows inside every aircraft's ground shadow, the other factions' too. It was not traced.
- Found while testing, not fixed (simulation, not art): `sim/systems/machine_g6.gd` treats any definition with a
  `disguise` field as a Machine mimic and reads it as a dictionary. `x_stealth_apc` and `x_sleeper_cell` carry
  `"disguise": true`, so a script error is raised every five ticks while one of them is alive
  (`_mimic_step`, line 416), and `disguise_for` (line 591) takes the same path.
  Fixed afterwards: the Shadow boolean is the G10 civilian-cover tag, not a mimic. `machine_g6.gd`, `intel.gd` and
  `render_snap.gd` now treat only a dictionary `disguise` (the `m_mimic_drone` shape) as a mimic. Test:
  `test_machine_g6::test_shadow_bool_disguise_is_not_a_mimic`.

Budget audits: 18 agents, all `GUARD AUDIT OK` against an 800k cap from harness figures, about 4.70 million tokens in
all, largest 323,761. Three lanes ended on a network error and were resumed under their original cap; for those the
tool-call counts are the agents' own reports.
