# UA-01 Wyvern: full animated sheets (G13 slice 5, round 3 of 5)

Owner, 2026-12-08: "approved, start the wyvern" (the Seraph set was approved in the same message). Built the same
way as the Gryphon and Seraph (`docs/g13/anim/gryphon.md`, `docs/g13/anim/seraph.md`), following the
animated-sheet answers recorded in `docs/g13/AIR_WING_DESIGNS.md` ("Full animated sheets"). Art only: nothing is
written under `assets/`, no unit definition and no game code. The G13 slice build still waits for the owner.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g13_wyvern_anim.gd` |
| Sheet generator (cells, effects, merge, manifest) | `tools/art/g13_wyvern_sheet.gd` |
| Looping previews (uses the Gryphon preview's panels) | `tools/art/g13_wyvern_preview.py` |
| Sheets, @2x, shadow and team-mask sheets, effect sheets, manifest | `docs/g13/anim/wyvern/` |
| Previews (GIF, game speed) | `docs/g13/anim/wyvern/preview/` |

Build (from `game/`):

```
godot --headless --path . -s tools/art/g13_wyvern_sheet.gd -- --cells --sheets=hover,cruise,deck,strike,gun,damage --rows=0-15 --hk=1 --tmp=<dir>
godot ... --cells ... --hk=2 --tmp=<dir>          (split --rows across workers)
godot ... --fx --tmp=<dir>
godot ... --merge --tmp=<dir>
python tools/art/g13_wyvern_preview.py docs/g13/anim/wyvern
```

## Format

Same as the Gryphon and Seraph: true scale (10 px per metre, soldier 18 px), 16 facing rows (row r faces yaw
r x 22.5 deg), a model-rendered `@2x` sheet and a `_shadow` sheet beside every sheet, `alt_m` per frame in the
manifest, fan blades turning inside each frame (no spin layer), effects laid over the outlined craft
(`O.render_air`). The same runtime work is still needed before any of it can be used in the game (16 facings in
`presentation/view/batch_art.gd`, a per-frame shadow, the ground-wash ring).

- The airframe is the approved Wyvern exactly as `A.wyvern`: EWR VJ 101C style wingtip nacelles, an F-35B style
  lift fan behind the cockpit under a spine door, a swivelling tail nozzle, folding wings, belly missile bay and a
  nose cannon.
- It keeps its team-colour patches (spine and both wings, approved as drawn), so each sheet also has a `_mask`
  and `@2x_mask` sheet, named as in G12. The previews tint them blue.
- Its own weapons make its impacts (owner): a 25 mm cannon burst sheet and a bay-missile hit sheet. The pilot's
  parachute after an ejection is its own effect sheet.

## Sheets (16 facing rows each; @2x, _shadow and _mask beside each)

| Sheet | Frames | Cell (1x) | Pivot |
|---|---|---|---|
| `wyvern_hover.png` | 14: idle_0, idle_1, idle_2, idle_3, idle_4, idle_5, slide_l_0, slide_l_1, slide_r_0, slide_r_1, pivot_l_0, pivot_l_1, pivot_r_0, pivot_r_1 | 194 x 165 | 97, 116 |
| `wyvern_cruise.png` | 16: move_0, move_1, move_2, move_3, tocruise_0, tocruise_1, tocruise_2, tocruise_3, tocruise_4, tocruise_5, ab_0, ab_1, bank_l, bank_r, dive, pullup | 302 x 201 | 151, 132 |
| `wyvern_deck.png` | 14: deck, unfold_0, unfold_1, unfold_2, unfold_3, convert_0, convert_1, convert_2, spool_0, spool_1, lift_0, lift_1, lift_2, climb | 200 x 176 | 100, 115 |
| `wyvern_strike.png` | 16: run_0, run_1, run_2, run_3, run_4, run_5, run_6, run_7, station_0, station_1, station_2, station_3, station_4, station_5, station_6, station_7 | 356 x 218 | 178, 128 |
| `wyvern_gun.png` | 4: gun_0, gun_1, gun_2, gun_3 | 642 x 325 | 321, 210 |
| `wyvern_damage.png` | 14: dmg1_0, dmg1_1, dmg2_0, dmg2_1, dmg3_0, dmg3_1, crash_0, crash_1, crash_2, crash_3, crash_4, crash_5, crash_6, crash_7 | 375 x 257 | 187, 179 |

78 frames in all. Previews (`preview/`, 18 GIFs at game speed, facings 3 and 10): idle, slide,
pivot_on_the_spot, cruise_and_banks, hover_to_cruise_and_back, dive_afterburner_pullup, launch_from_deck,
recovery_into_tube, missile_run_and_impact, hover_station_missile_and_impact, cannon_strafe_and_hits,
damage_stages, crash_and_ejection, turn_16_facings, fx_cannon, fx_missile, fx_eject, fx_ground_wash_by_terrain.

## Sequences: what moves, and the real mechanism

| Sequence | Frames | What moves | Modelled on |
|---|---|---|---|
| idle | 6, loop | hovers on four points: the lift fan (cold air, see-through downwash), the tail nozzle turned straight down and both wingtip nacelles pointing down (hot flickering jets); slight bob | F-35B lift fan and swivel nozzle; VJ 101C tip nacelles |
| slide_l, slide_r | 2 + 2, loop | rolls 6 deg into the slide so the lift tilts | vectored lift |
| pivot_l, pivot_r | 2 + 2, loop | one tip nacelle tips back and the other forward, so it turns on the spot (the runtime steps the facing) | VJ 101C differential nacelle tilt |
| move | 4, loop | jet-borne cruise: fan door shut, nozzle aft, nacelles forward | fast-jet cruise |
| to_cruise | 6 | nacelles swivel forward, the tail nozzle swings aft, the fan door closes last. Reversed = back to hover | F-35B conversion |
| ab | 2, loop | afterburner with shock diamonds in the plume, for the strafing run and the overshoot | |
| bank_l, bank_r | 1 + 1 | wide fast-jet bank, 35 deg | owner: fast jets bank in wide arcs |
| dive | 1 | nose down, diving from the high band into an attack | owner: jets fly high and dive to attack |
| pullup | 1 | nose up with afterburner, pulling away after the pass | |
| launch | 14 | on the slide-out deck with the wings folded; the wings swing out; it converts to lift (nacelles down, nozzle down, fan door opens); spools up; lifts off with the gear coming up; climbs. Recovery into the tube = reversed | owner: launched from its own bunker tube |
| run | 8 | missile run in cruise: belly bay doors swing open, a pair of missiles drop on their ejectors, the motors light and they fly on ahead, the doors close | internal-bay release |
| station | 8 | the same missile shot from a hover station at standoff range | owner 2a/2c: picks the mode by the situation |
| gun | 4 | nose cannon burst with muzzle flash, tracers and gun smoke (loop frames 0-2 while firing) | 25 mm nose gun strafing |
| dmg1, dmg2, dmg3 | 2 each, loop | 1: grey smoke from the right nacelle; 2: black smoke, sparks, soot; 3: fire at the right wing root | |
| crash | 8 | the right nacelle blows off; the canopy goes and the pilot ejects on the seat; the craft rolls in and hits; it burns down to a blackened wreck with the torn-off nacelle lying behind the tail | ejection-seat sequence |

## Effects

| Effect | Frames | What it shows |
|---|---|---|
| `fx_cannon` | 4, loop | 25 mm high-explosive rounds bursting along the ground while the gun fires |
| `fx_missile` | 12, once | a bay missile hitting: shock ring, fireball, smoke, scorch left on the ground |
| `fx_eject` | 8, once | the ejected pilot under the parachute, from 17 m down to landing; pivot = landing point, played from the crash point |
| `fx_wash` | 8, loop, 4 rows | the ground ring blown out under the craft when it is low, one row per terrain: dust, water, snow, leaves. Drawn at the craft's ground point, fading out by 10 m of height (ring from 4 to 10 m out) |

## Known limits

- From these top-down views the belly bay doors and the missile drop are mostly hidden under the fuselage; the
  missiles show once they are ahead of the nose.
- The damage stages use the cruise pose (the Wyvern mostly takes hits on its attack passes).
- Recovery into the tube is the launch played backwards.
