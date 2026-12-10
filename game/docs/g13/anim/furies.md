# UA-05 Furies: full animated sheets (G13 slice 5, round 5 of 5)

Owner, 2026-12-08: "Approved, start the Furies" (the Basilisk set, side bays included, was approved in the same
message). Two notes from the owner while it was being built:

- "furies (the 2 rocket/drones) need realistic jet propulsion no air -- make them realistic". The Strix and the Halo
  now fly on micro turbojets with a hot exhaust. The Harpy keeps its ducted props.
- "need a full sheet for every variation of the furies". There is one full sheet for each of the 8 loadout variants,
  holding every sequence of that variant.

Built the same way as the Basilisk (`docs/g13/anim/basilisk.md`), following the animated-sheet answers in
`docs/g13/AIR_WING_DESIGNS.md` ("Full animated sheets"): true scale, 8 facings for the drones, impacts made with each
drone's own weapons, looping previews plus the sheets. Art only: nothing is written under `assets/`, no unit
definition and no game code. The G13 slice build still waits for the owner.

## Files

| What | Where |
|---|---|
| Posable models and every frame's pose | `tools/art/g13_furies_anim.gd` |
| Sheet generator (cells, effects, merge, manifest) | `tools/art/g13_furies_sheet.gd` |
| Looping previews (uses the Gryphon preview's ground, cells and GIF writer) | `tools/art/g13_furies_preview.py` |
| Full sheets, @2x, shadow and team-mask sheets, effect sheets, manifest | `docs/g13/anim/furies/` |
| Previews (GIF, game speed) | `docs/g13/anim/furies/preview/` |

Build (from `game/`, about 4 minutes on 10 workers):

```
godot --headless --path . -s tools/art/g13_furies_sheet.gd -- --cells --prefix=strix_w --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --prefix=<each variant> --hk=1 and --hk=2 --tmp=<dir>      (one worker per variant and density)
godot ... --fx --tmp=<dir>
godot ... --merge --tmp=<dir>
python tools/art/g13_furies_preview.py docs/g13/anim/furies
```

## Format

- True scale (10 px per metre). The drones are about 2 m long, so a Strix is about 20 px at 1x and 40 px at @2x.
- 8 facing rows: row r faces yaw r x 45 deg, the G12 8-facing rows.
- Each sheet has a model-rendered `@2x` sheet, a `_shadow` sheet, and `_mask` and `@2x_mask` team sheets named as
  in G12.
  - The Strix (rear wings) and the Halo (top of the ring) keep their team patches as drawn.
  - The Harpy has none, as approved, so its mask sheets are empty.
- `alt_m` per frame in the manifest: the drone's centre is drawn that high above the pivot.
- One cell size per sheet. The ground point (pivot) is always inside the cell, even for the upright tail-sitter frames,
  which cast almost no shadow.
- Effects (jets, prop air, smoke, fire) are laid over the outlined drone (`O.render_air`).
- The same runtime work as the other aircraft is still needed before it can be used in the game: a per-frame shadow
  and the ground-wash ring. 8 facings are already supported by `presentation/view/batch_art.gd`.

## The drones (as approved, with the mechanisms that move)

- **UA-05A Strix**, loitering munition (Switchblade 600, Coyote Block 2).
  - Tandem wings lie folded flat on its back in the tube, the front pair pointing forward and the rear pair back.
    They swing open on sprung hinges after the cold-gas shot.
  - The cruciform tail fits inside the tube, so it never folds.
  - **Jet (owner's note):** a micro turbojet in the tail, fed by a scoop intake under the belly, with a hot exhaust out
    of the tail nozzle. It lights after the wings open: a tongue of flame and a puff of smoke as it catches. A longer
    flame shows at full power.
  - The nose module is fitted by the magazine:
    - seeker warhead (red band, amber seeker);
    - bomblet dispenser (olive, with ports in the belly);
    - jammer (white, with two antennae that glow while it jams).
  - **Coming home**, as jet target drones are recovered (BQM-167, Banshee):
    - it zooms up over the reload feed and cuts the engine;
    - a recovery parachute streams out of the bay behind the nose and fills, so it hangs nose-up;
    - the wings swing back flat, and it sinks tail-first into the feed, nose up as it sits in the drum.
    - The magazine repacks the chute.
  - The warhead Strix comes home this way only if it is called off before it strikes.
- **UA-05B Harpy**, hover attack drone (SQUID), the mass-produced bunker-defence swarm.
  - It is fired as a folded dart. The four arms swing out, the segmented shroud of each fan opens round its 3-blade
    prop, the props spin up, and it pitches level into a hover.
  - Loads: two grenades in release clips (the right one drops first), a red-banded dive charge, or a jammer antenna.
  - It keeps its see-through prop downwash. Only the two rocket-shaped drones changed to jets.
  - **Coming home:** over the feed it pitches nose-up on its fans, cuts them, folds its arms and drops tail-first.
- **UA-05C Halo**, ring-wing drone hunter. It needs no folding.
  - **Jet (owner's note):** a micro turbojet in the body, fed by two cheek intakes ahead of the ring. Its nozzle sits
    at the ring's centre with four jet vanes in the exhaust to steer it. That lets it stand on its jet as a
    tail-sitter, as the Anduril Roadrunner does.
  - The ring is now only a wing.
  - Loads: a proximity charge (red band) or a jammer (white section that glows).
  - **Coming home:** it pitches up into a tail-sitter over the feed and sinks tail-first on its jet.

## Sheets: one full sheet per loadout variant (8 rows each; @2x, _shadow and _mask beside each)

| Sheet | Variant | Frames | Cell (1x) | Pivot |
|---|---|---|---|---|
| `strix_w.png` | Strix, seeker warhead | 39 | 90 x 92 | 45, 74 |
| `strix_b.png` | Strix, bomblet dispenser | 42 | 90 x 86 | 45, 74 |
| `strix_j.png` | Strix, jammer / decoy | 40 | 90 x 86 | 45, 74 |
| `harpy_g.png` | Harpy, 2 grenades | 45 | 58 x 72 | 29, 60 |
| `harpy_d.png` | Harpy, dive charge | 43 | 62 x 74 | 31, 60 |
| `harpy_j.png` | Harpy, jammer | 43 | 58 x 72 | 29, 60 |
| `halo_h.png` | Halo, proximity charge | 42 | 98 x 77 | 49, 62 |
| `halo_j.png` | Halo, jammer | 44 | 98 x 77 | 49, 62 |

Each sheet runs, in order:
- launch;
- flight (Harpy: hover);
- attack;
- home;
- damage and crash.

Frame names:
- **Strix:**
  - launch: `eject_0..2`, `unfold_0..2`, `over_0..3`;
  - flight: `move_0..3`, `bank_l`, `bank_r`, `dive`, `climb`;
  - attack, by nose: `term_0..2` (warhead), `drop_0..5` (bomblets) or `jam_0..3` (jammer);
  - home: `home_0..6`;
  - damage: `dmg1_0..1`, `dmg2_0..1`, `crash_0..6`.
- **Harpy:**
  - launch: `eject_0..1`, `open_0..1`, `level_0..3`;
  - hover: `idle_0..5`, `move_0..3`, `slide_l_0..1`, `slide_r_0..1`;
  - attack, by load: `drop_0..5` (grenades), `dive_0..3` (dive charge) or `jam_0..3` (jammer);
  - home: `home_0..5`;
  - damage: `dmg1_*`, `dmg2_*`, `crash_0..6`.
- **Halo:**
  - launch: `eject_0..2`, `steady_0..1`;
  - flight: `hover_0..3`, `toflat_0..3`, `move_0..3`, `bank_l`, `bank_r`, `hard_l`, `hard_r`, `dive`, `climb`;
  - attack, by load: `strike_0..1` (proximity charge) or `jam_0..3` (jammer);
  - home: `home_0..5`;
  - damage: `dmg1_*`, `dmg2_*`, `crash_0..6`.

Each variant's sequences are in the manifest under `<variant>_<sequence>`, with fps, loop and a note. For example:
`strix_b_launch`, `strix_b_bomblets`, `strix_b_home`, `harpy_g_drop`, `harpy_d_dive`, `halo_h_strike`, `halo_j_jam`,
`halo_h_to_flat` (played reversed, it goes back to a hover), and `*_crash`.

## Effects (`furies_fx_*.png`, with @2x)

| Sheet | Frames | Cell (1x) | Used by |
|---|---|---|---|
| `furies_fx_warhead` | 12, once | 200 x 180 | Strix seeker warhead on its ground target |
| `furies_fx_grenade` | 8, once | 96 x 84 | each Strix bomblet and each Harpy grenade where it lands |
| `furies_fx_dive` | 10, once | 140 x 126 | Harpy dive charge on contact |
| `furies_fx_prox` | 10, once | 160 x 160 | Halo proximity charge beside an air target (pivot at the target in the air) |
| `furies_fx_jam` | 8, loop | 176 x 112 | jammer pulse rings round any of the three jammers (pivot at the drone's centre) |
| `furies_fx_wash` | 8 x 4 terrains | 120 x 76 | ground ring under a low Harpy or Halo: dust, water, snow, leaves |

## Previews (`preview/`, 30 GIFs)

Each preview is a small scene seen on two facings side by side. The drones move over the ground in it, and each weapon
effect plays where it lands. The close-ups are enlarged to 4x (labelled), and the long runs and the swarm are at game
size (2x).

- **Strix:** `strix_launch_from_portal`, `strix_cruise_banks_dive_climb`, `strix_warhead_strike`,
  `strix_bomblet_run` (a stick of 6 along its track), `strix_jammer`, `strix_home_parachute_into_feed`, `strix_crash`.
- **Harpy:** `harpy_launch_from_portal`, `harpy_hover_fly_slide`, `harpy_grenade_drop`, `harpy_kamikaze_dive`,
  `harpy_jammer`, `harpy_home_into_feed`, `harpy_crash`, `harpy_swarm_salvo_of_6` (fired one a second, each out to
  its station).
- **Halo:** `halo_launch_tail_sitter`, `halo_hover_to_dart_and_back`, `halo_dart_banks_turns`,
  `halo_hunt_and_proximity_burst`, `halo_jammer`, `halo_home_into_feed`, `halo_crash`.
- **All:** `turn_8_facings_all_loadouts`, `damage_stages_all_three`.
- **Effects:** `fx_warhead`, `fx_grenade`, `fx_dive`, `fx_prox`, `fx_jam`, `fx_ground_wash_by_terrain`.

## Known limits

- **Realism change from the approved drawing (owner's note):** the Strix and Halo lost their bladeless air rings for
  turbojets. The design table in `AIR_WING_DESIGNS.md` still says "Bladeless ring thrusters" for the Furies as the
  step-1 record. The Harpy keeps its props.
- **Additions not in the approved drawings, from real recovery methods:**
  - the Strix's recovery parachute;
  - the warhead Strix's called-off recovery.
- **Feed art:** the dark ellipse in the previews only stands in for the portal and the magazine's reload feed. That
  art comes with the factory, hangar and tube contact sheets.
- **Launches:** in each launch the drone climbs straight out of its ground point. The runtime places that point on the
  portal. The bomblets and grenades are drawn falling in the attack frames, and the runtime plays `fx_grenade` where
  each lands.
- **Damage pose:** the damage stages use the cruise or hover pose.
- **Crew:** none of the three drones has a crew, so there is no ejection.
- **Rolling the Halo:** the Halo is round, so its banks look much like level flight. Only the team patch on the ring
  shows the roll.
