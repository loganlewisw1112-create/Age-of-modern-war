# UA-04 Seraph: full animated sheets (G13 slice 5, round 2 of 5)

Owner, 2026-12-08: "approved, start the seraph" (the Gryphon set was approved in the same message). Built the same
way as the Gryphon (`docs/g13/anim/gryphon.md`), following the animated-sheet answers recorded in
`docs/g13/AIR_WING_DESIGNS.md` ("Full animated sheets"). Art only: nothing is written under `assets/`, no unit
definition and no game code. The G13 slice build still waits for the owner.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g13_seraph_anim.gd` |
| Sheet generator (cells, ground wash, merge, manifest) | `tools/art/g13_seraph_sheet.gd` |
| Looping previews (uses the Gryphon preview's panels) | `tools/art/g13_seraph_preview.py` |
| Sheets, @2x sheets, shadow sheets, wash sheet, manifest | `docs/g13/anim/seraph/` |
| Previews (GIF, game speed) | `docs/g13/anim/seraph/preview/` |

Build (from `game/`, about 14 minutes on 6 workers):

```
godot --headless --path . -s tools/art/g13_seraph_sheet.gd -- --cells --sheets=hover,cruise,cradle,land,load,hoist,damage --rows=0-15 --hk=1 --tmp=<dir>
godot ... --cells ... --hk=2 --tmp=<dir>          (split --rows across workers)
godot ... --fx --tmp=<dir>
godot ... --merge --tmp=<dir>
python tools/art/g13_seraph_preview.py docs/g13/anim/seraph
```

## Format

Same as the Gryphon: true scale (10 px per metre, soldier 18 px), 16 facing rows (row r faces yaw r x 22.5 deg),
a model-rendered `@2x` sheet and a `_shadow` sheet beside every sheet, `alt_m` per frame in the manifest, no team
colours, fan blades turning inside each frame (no spin layer), effects laid over the outlined craft
(`O.render_air`). The same runtime work is still needed before any of it can be used in the game (16 facings in
`presentation/view/batch_art.gd`, a per-frame shadow, the ground-wash ring).

- The airframe is the approved S1 Lifeline exactly as `O.ser_w6(kind 4)`: tandem Gryphon cockpits scaled 1.25x,
  4 maglev air-lift pods (deep red coils, cold air only), split side doors, rear ramp, hoist davits, small tail,
  dark gunmetal.
- The Seraph is unarmed, so it has no weapon impacts (owner: impacts are made with each aircraft's own weapons).
  Its only effect sheet is the ground wash, sized to its wider pod spread (ring from 8 m out to 21 m; the
  Gryphon's runs from 6 to 17 m).
- The work happens on the left side (hoist and litter ramp), the side the front three-quarter rows show. Both sides
  have the same doors and davit.
- The padded cradle belongs to the cradle tube's own art (the tube contact sheets come after the five aircraft), so
  it is not drawn on the aircraft sheet; the Seraph sits at the cradle's height (alt 0) with its gear up.

## Sheets (16 facing rows each; @2x and _shadow beside each)

| Sheet | Frames | Cell (1x) | Pivot |
|---|---|---|---|
| `seraph_hover.png` | 16: idle_0, idle_1, idle_2, idle_3, idle_4, idle_5, slide_l_0, slide_l_1, slide_r_0, slide_r_1, pivot_l_0, pivot_l_1, pivot_r_0, pivot_r_1, bank_l, bank_r | 296 x 254 | 148, 179 |
| `seraph_cruise.png` | 12: move_0, move_1, move_2, move_3, tocruise_0, tocruise_1, tocruise_2, tocruise_3, tocruise_4, tocruise_5, spiral_0, spiral_1 | 290 x 257 | 145, 184 |
| `seraph_cradle.png` | 7: cradle, spool_0, spool_1, lift_0, lift_1, lift_2, climb | 288 x 250 | 144, 177 |
| `seraph_land.png` | 11: glide_0, glide_1, glide_2, glide_3, descend_0, descend_1, descend_2, touch, open_0, open_1, open_2 | 298 x 289 | 149, 214 |
| `seraph_load.png` | 6: load_0, load_1, load_2, load_3, load_4, load_5 | 369 x 235 | 185, 144 |
| `seraph_hoist.png` | 10: hoist_0, hoist_1, hoist_2, hoist_3, hoist_4, hoist_5, hoist_6, hoist_7, hoist_8, hoist_9 | 288 x 276 | 144, 203 |
| `seraph_damage.png` | 14: dmg1_0, dmg1_1, dmg2_0, dmg2_1, dmg3_0, dmg3_1, crash_0, crash_1, crash_2, crash_3, crash_4, crash_5, crash_6, crash_7 | 410 x 303 | 205, 229 |

Previews (`preview/`, 16 GIFs at game speed, facings 3 and 10): idle, slide, pivot_on_the_spot, cruise_and_banks,
hover_to_cruise_and_back, corkscrew_descent, launch_from_cradle, recovery_onto_cradle, glide_flare_land_doors_open,
litter_teams_loading, take_off, hoist_rescue, damage_stages, crash, turn_16_facings, fx_ground_wash_by_terrain.

## Sequences: what moves, and the real mechanism

| Sequence | Frames | What moves | Modelled on |
|---|---|---|---|
| idle | 6, loop | body bobs 0.12 m with slight pitch and roll; each pod trims on its own; downwash drifts and swirls; fan blades turn; the roof light bar flashes red and white in turn | Do 31 / X-22 hover station keeping |
| slide_l, slide_r | 2 + 2, loop | all four pods tilt 22 deg sideways and blow the air the other way; the body leans into the slide | vectored lift |
| pivot_l, pivot_r | 2 + 2, loop | front pods tilt one way and rear pods the other, so it turns on the spot (the runtime steps the facing) | owner: each pod swivels on its own to pivot |
| bank_l, bank_r | 1 + 1 | cruise pose rolled 9 deg | banked turn |
| move | 4, loop | pods along the body pushing cold air back, slight nose-up, small bob | tilt-pod cruise |
| to_cruise | 6 | front pods swivel first, rear pods follow a beat later; nose dips as it gathers speed. Reversed = back to hover | V-22 / X-22 conversion |
| spiral | 2, loop | banked 11 deg, nose down, pods half down and tipped into the turn, for a corkscrew descent (the runtime turns the facing and lowers it) | owner 4C: corkscrew when anti-air is near |
| launch | 7 | on the cradle at the top of its tube with the gear up; the pods spool up (coils light); lifts off and climbs to hover height. Recovery = reversed | owner: padded cradle carries it the full height of its own tube |
| land | 11 | glides in from 7 m with the pods part-way down and flares nose-up to bleed speed; descends with the gear coming down; touches down; the pods swivel level and spool down while both split side doors open (top half up as a shelter, bottom half down as a litter ramp) and the rear ramp lowers. Take-off = reversed | owner 4B glide and flare; CH-47 / V-22 casualty evacuation |
| load | 6, loop | landed with doors and ramp open; two litter teams (four medics in pale vests) carry casualties across the ground and up the side-door ramp into the cabin; two security troopers kneel on guard | owner 6C: lands beside the wounded when the ground is clear |
| hoist | 10 | hovers 6 m up; the side door's top half swings up; a rescue litter basket goes down on the hoist cable with a medic riding it, slowly turning; on the ground the medic straps the waiting casualty in; both are winched up and swung in at the door; the door closes | owner 6C: hoist when it cannot land; UH-60 / CH-47 rescue hoist |
| dmg1, dmg2, dmg3 | 2 each, loop | 1: grey smoke from the rear right pod; 2: thick black smoke, sparks, soot scorches; 3: fire at that stub wing's root as well | |
| crash | 8 | the rear right pod blows apart and tears off; the craft rolls right, yaws and drops trailing smoke; it hits belly-first in a fireball and dust; it burns down to a blackened wreck, the torn-off pod lying on the ground beside it | |

## Ground wash

| Effect | Frames | What it shows |
|---|---|---|
| `fx_wash` | 8, loop, 4 rows | the ground ring blown out under the craft when it is low, one row per terrain: dust, water (ripples and spray), snow, leaves. Drawn at the craft's ground point, fading out by 10 m of height |
