# Building the life floors in the game

In the game since slice 3 (see "In the game" below). Source of truth for every shape: `tools/art/g13_life_{water,medicine,hydro,support,commons,residential}.gd` (drawn
on `g13_life_kit.gd`, which extends the approved full-floor kit). If this file and a script differ, the script wins.

## Common to all
- Grid 20 x 14 tiles, 1 tile = 4 m. `x` runs 0-20 (east), `y` runs 0-14 (south). Positions below are `x, y` in tiles;
  a range is the footprint. Heights are metres.
- Main lift x 1-5, y 1-5. Stairs x 1-3, y 9-12. Landing x 0.3-5.2, y 5.35-8.6: painted, kept clear.
- Drive aisle (walking and truck lane) x 5.2-20, y 5.35-6.75, lift to the east wall: painted, kept clear.
- Every position, footprint, post, lamp, door and crop is in the generated block at the end (medicine: in its own file); it is written by
  `godot --headless --path . -s tools/art/g13_life_audit.gd -- --write` from the drawing scripts. Do not edit it by hand.
- Workers: machine loops are 48 frames (6 s); worker loops are 144 frames (18 s, a few 72 = 9 s), both at 8 frames a
  second. Walking is 1.4 m/s or slower; a planted foot moves back 1.44 m per gait cycle so it does not slide.
- Gauges: every tank has a level strip on the face toward the camera, filled from the stock (0-1).
- States (`K.compose` in `g13_life_kit.gd` draws the lighting and signs): `work` (light pool at every machine; no sign),
  `idle` (dimmed, full store lit with a level panel, bars sign), `input` (amber dusk, empty store ringed, amber aisle
  lights, warning triangle on its own post, struck-ring sign), `nocrew` (dark blue, lit ring and pale figure at each post,
  person sign), `power` (dark, red lamps, bolt sign), `damaged` (red cast, red aisle lights, cross sign, flames, smoke,
  spray), `build` 1-3 (stills). The sign is one board on a mast behind the lift, only when the floor is stopped; the lift
  deck is always plain steel. Signs and lights are sorted by depth with the machines. Machine "moving part" below = what changes over the `work` loop; in every
  other state it is frozen at PH 0.11; only flames, smoke and spray move when damaged, only the amber lamps blink on input.
- Status lamps: stack lamps on 2.9 m posts; green work, amber idle / input / no crew, red damaged, off with no power.

## Water plant (`water/`)
North gate 1: borehole head, riser pipe, handwheel. North gate 2: chemical drums and sacks. West door: spare membrane
elements. Brine sump pit with a guard rail.

| Machine | Moving part | States that change it |
|---|---|---|
| Raw tanks (2) | - | level low on input (amber marks), lower when damaged |
| Feed pumps (2), suction on the tank side | motor shake, fan | stopped |
| Multimedia filters (4), outlet valves | gauge needles; wheel 3 turns during the operator's backwash | - |
| Cartridge housings, UF rack with end headers | flow slugs | damaged: one housing on the floor |
| RO banks (2) with east collectors, panel, high-pressure pumps | flow, motor shake | stopped |
| Clean tank, distribution pumps | level rises | full mark when idle, low on input |
| UV reactor, dosing drums | violet ports and glow | only lit when working |
| Stores (big bags, elements) | - | bags gone on input |

Gauges: clean tank level = water stock; raw tank levels = borehole supply; filter pressure dials = pumps running.

## Medicine lab (`medicine/`)
Doors, posts, machines, moving parts, states, gauges and sizes: `medicine/IMPORT.md`. It is generated from the drawing
scripts by `tools/art/g13_life_med_import.gd -- --write` and is the only list for that floor.

## Hydroponics (`hydro/`)
North gate: cool room with crates of greens. West door: seed shelves (empty on input). No pipe runs at floor level
across the drive aisle: the nutrient header, the clean-water line and the condensate line cross at 6 m or higher.

| Machine | Moving part | States that change it |
|---|---|---|
| Racks 1-6, three deep tiers (rows 4-6 south of the lane; row 4 tomatoes on two) | nutrient in the riser; the harvest tray of row 3 empties and refills | LEDs off with no power; all six rows wilt on input; row 6 collapses when damaged |
| Scissor lift | arms open, deck 0.95 m to 2.3 m with the grower | folded |
| Germination cabinet, sowing table | the seeder's tray: in the hands, on the table, in row 5's bottom tier, where it stays | cabinet shelves empty on input |
| Tray washer, drying rack, three seedling trolleys (front left) | - | bare trolleys while building |
| Dose tanks and pumps -> manifold; clean tank -> circulation pump -> riser | pump motors, flow | levels low on input, empty mark on the clean tank |
| Air handler | fan wheels behind two portholes | stopped |
| Wash sink and packing table, crate feeder | heads drift to the packer; crate fills; empty crates drop into the slot | sink dry and line empty on input |
| Roller line to the store hatch | moves one stack on per loop | stopped |
| Food crate stack (4 x 4 on a pallet) | - | stepped, up to 4 high, working; 6 high with the square full mark idle; one crate on input |
| Food hoist and its crate feeder | full crate rides up (harvester loop) | platform down |

Gauges: clean tank level = water supply; dose tank levels = nutrient; crate stack = food sent up.

## Life support (`life_support/`), commons (`commons/`) and residential quarters (`residential/`)
Machines, places, sizes, workers and states: the three `WRITEUP.md` files. What the game reads from the simulation:

| Floor | Workers | Store layers |
|---|---|---|
| Life support | 3 engineers (one job): air handler, oxygen, heat; the first of them is there first | `store` = full bottles in the bank = the bunker's air reserve; `storew` = hot layer in the two tanks = its heat reserve |
| Commons | 4 stewards (one job): cook, server, dish washer, teacher | none |
| Residential | none | none |

- Both have the looks `work`, `nocrew`, `power`, `damaged`, `build1`-`build3`. The simulation never holds them for want of input or a full
  store, so there is no such picture; the commons' night picture is on the sheet only.
- The example residents of the commons sheet are left out. Whoever draws residents (POP-02) finds every seat in `manifest.json`
  `seats`: `[x, y, looks (0 north, 1 south), way x, way y, room]`, 300 in the canteen, 30 in the classroom, 24 in the hall. The way
  point is on a tile people can walk to; from there it is a straight line along y to the seat's x, clear of other chairs.
- Commons tiles are set by hand (`DEFS`): its half walls, glass and tables are thinner than a tile. Aisles x 13, 17 and 19 and row y 7 in
  the canteen, x 9 in the classroom; into the kitchen through the doorway at 5, 9. People only, except row y 0, which stays
  open to vehicles for loads from a portal in the north wall.

- Residential quarters: looks `work`, `idle` (night), `power`, `damaged`, `build1`-`build3`; there are no jobs, so no "no crew" picture. The night
  picture shows while the bunker's day plan says sleep (`Day13.plan`, 1400 of the day's 4800 ticks). By day only the machines move (washers, dryers, pump,
  washing in the air, ribbons, steam, barber's pole), at night only the fan. The example residents are left out; the drawn curtains, closed toilet doors
  and steaming showers are fixed and do not follow the number of residents.
- Its `manifest.json` lists `doors`, all 240 `berths` and `places` (sofas, tables, basins, washers, mending tables) with a way point each, for whoever
  draws residents (POP-02); the formats are explained at `doors()`, `berths()` and `places()` in `g13_life_residential.gd`, and
  `g13_life_residential_ways.gd` checks that the lines from the way points cross no furniture.
- Its tiles are set by hand (`DEFS`). Squads walk the cabin corridors y 1 and 3, the corridor x 13, the aisles in front of rack rows 1 and 3
  (y 8 and 10), the basins (y 8), the laundry (y 12) and the common room. Rack rows 2 and 4 and the cross corridor between the cabins are for residents
  only, because a tile step there would cut a rack or a cabin wall. Known flaw: the first cabin row stands 1.4 m from the north wall, so the row y 0 is kept open
  for loads from a portal there, and what drives along it from x 7 on is drawn over the backs of those cabins.

## In the game
- `tools/art/g13_life_sprites.gd` cuts the floors into `assets/art/g13_life/<type>/`: per look (`work`, `idle`, `input`,
  `nocrew`, `power`, `damaged`, `build1`-`build3`) the picture at rest and an atlas of 16 px tiles with the quads of the
  layers `still`, `store`, `storew` (hydroponics' water tank, life support's hot water), `motion` and one `crewN` a post. Each layer is cut into bands one
  tile of x + y deep, so vehicles and squads pass behind and in front of the machines. `--verify` puts the layers together
  again and counts the pixels that differ from a fresh render.
- `presentation/view/life_view13.gd` draws them; the look, the filled posts, the store and the build stage are read from
  `Life13`. An unfilled post has no worker, and what that worker moves stands still.
- What the simulation does not have, the game does not show: with no power or when damaged nobody is at the posts (the
  sheets draw them), and the water plant has no "no input" and no "store full" state, so its two pictures stay unused.
- `manifest.json` lists the tiles under machines and glass walls (`blocked`): a quarter of the tile or more between knee and
  head height, less the ones kept open beside the lift, to the stairs and to the worker posts (`DEFS` in the script). The
  simulation's copy is `HALL_BLOCKS` in `sim/systems/content13_s3.gd`; people and vehicles walk round them from the
  fitting-out on. The medicine lab's clean rooms take people only (`HALL_FOOT`), through the air lock; so do the commons' rooms.
- These modules exist only as whole floors; a small G12 module keeps its G12 room.

## Notes for the builders
- Workers are drawn by `person()` in `g13_life_kit.gd` (their own civilian poses, never a soldier rig).
- Jobs per module equal the posts drawn: water 5, medicine 6, hydroponics 5, life support 3, commons 4 (orch ruling `s3.life_crew`), the
  same as the sim's.

<!-- BEGIN GENERATED g13_life_audit.gd -->
## Positions from the drawing scripts (generated, do not edit)
Tiles (x, y), heights in metres. Extents are the solid boxes and cylinders each group draws; pipes are not counted.

### water

| Door / pit | Axis | x | y |
|---|---|---|---|
| room | n | 6.0 to 8.0 | -3.0 to 0.0 |
| room | n | 14.0 to 16.0 | -2.5 to 0.0 |
| room | w | -2.5 to 0.0 | 7.0 to 9.0 |
| pit | - | 18.3 to 19.7 | 12.2 to 13.6 |

Stack lamps: 6.3,5.05; 14.3,4.9; 19.7,4.9; 8.0,8.0; 19.6,11.6.

Worker posts (empty-post figure with no crew): 12.45,3.3; 15.9,8.66; 9.55,12.45; 17.78,8.72; 11.55,13.36.
No-input warning sign: 6.3,4.8.
State sign: a cased board on a mast at 1.0,1.0, only when the floor is stopped; nothing on the lift deck.

| Loop file | Loop s | Crop centre x, y, z | px |
|---|---|---|---|
| `cycle_filter_operator.gif` | 18 | 11.8, 3.5, 1.2 | 120x90 |
| `cycle_membrane_tech.gif` | 18 | 16.2, 8.85, 1.0 | 110x84 |
| `cycle_water_chemist.gif` | 18 | 8.75, 12.1, 1.0 | 156x100 |
| `cycle_pump_fitter.gif` | 18 | 18.1, 9.85, 1.0 | 120x100 |
| `cycle_control_operator.gif` | 9 | 11.5, 13.2, 1.0 | 90x70 |

| Worker | Loop s | x range | y range | Walked m per loop | Top speed m/s |
|---|---|---|---|---|---|
| filter_operator | 18 | 11.00-12.45 | 3.30-3.65 | 14.4 | 1.40 |
| membrane_tech | 18 | 15.72-16.48 | 8.52-8.98 | 13.5 | 1.40 |
| water_chemist | 18 | 7.78-9.55 | 11.62-12.45 | 17.2 | 1.40 |
| pump_fitter | 18 | 17.78-17.78 | 8.72-10.82 | 16.8 | 1.40 |
| control_operator | 9 | 11.55-11.55 | 13.36-13.36 | 0.0 | 0.00 |

| Group | x | y | Height m |
|---|---|---|---|
| Raw tanks (2) + feed pumps (2) | 5.64-9.83 | 1.11-4.59 | 5.5 |
| Multimedia filters (4) | 10.06-13.84 | 1.41-2.19 | 4.4 |
| Cartridge housings + UF rack | 14.60-19.69 | 0.94-2.70 | 4.3 |
| RO banks, panel, high-pressure pumps | 12.66-19.32 | 7.56-12.18 | 3.8 |
| Clean tank, distribution pumps, UV, dosing, bench | 4.50-11.71 | 9.11-13.25 | 6.5 |
| Pipework | 0.16-19.85 | -0.05-13.54 | 7.6 |
| Mezzanine, stores, desk, switchgear, CIP skid, totes | 7.06-19.81 | 0.18-13.77 | 6.0 |

### medicine

Everything about the medicine floor is in `medicine/IMPORT.md`, written by `g13_life_med_import.gd`.

### hydro

| Door / pit | Axis | x | y |
|---|---|---|---|
| room | n | 16.0 to 18.0 | -2.5 to 0.0 |
| room | w | -2.5 to 0.0 | 7.0 to 9.0 |

Stack lamps: 16.0,4.9; 6.55,7.0; 16.0,7.2; 16.0,13.5.

Worker posts (empty-post figure with no crew): 10.4,13.2; 5.0,10.38; 7.0,4.62; 18.05,12.2; 4.72,12.3.
No-input warning sign: 16.45,9.25.
State sign: a cased board on a mast at 1.0,1.0, only when the floor is stopped; nothing on the lift deck.

| Loop file | Loop s | Crop centre x, y, z | px |
|---|---|---|---|
| `cycle_grower.gif` | 18 | 10.4, 12.9, 2.4 | 100x100 |
| `cycle_seeder.gif` | 18 | 5.7, 10.8, 1.0 | 140x110 |
| `cycle_harvester.gif` | 18 | 6.55, 4.75, 1.4 | 110x100 |
| `cycle_nutrient_tech.gif` | 18 | 18.1, 12.0, 1.0 | 130x100 |
| `cycle_packer.gif` | 18 | 4.3, 12.5, 1.0 | 120x100 |

| Worker | Loop s | x range | y range | Walked m per loop | Top speed m/s |
|---|---|---|---|---|---|
| grower | 18 | 10.34-10.34 | 12.80-12.80 | 0.0 | 0.00 |
| seeder | 18 | 5.00-6.45 | 10.00-10.55 | 13.7 | 1.40 |
| harvester | 18 | 6.03-6.88 | 4.56-4.86 | 7.3 | 1.40 |
| nutrient_tech | 18 | 16.95-19.15 | 12.17-12.17 | 17.6 | 1.40 |
| packer | 18 | 4.28-4.72 | 12.40-12.40 | 7.0 | 1.40 |

| Group | x | y | Height m |
|---|---|---|---|
| Grow rack row 1 | 6.55-15.58 | 0.81-1.29 | 5.0 |
| Grow rack row 2 | 6.55-15.58 | 2.40-2.90 | 5.0 |
| Grow rack row 3 | 6.55-15.58 | 4.00-4.50 | 5.0 |
| Grow rack row 4 | 6.85-15.58 | 7.55-8.04 | 5.0 |
| Grow rack row 5 | 6.85-15.58 | 9.86-10.34 | 5.0 |
| Grow rack row 6 | 9.35-15.58 | 12.15-12.65 | 5.0 |
| Nutrient station + clean tank + pumps | 16.14-19.76 | 7.71-13.43 | 4.0 |
| Air handler | 16.20-19.60 | 0.26-3.66 | 4.7 |
| Germination cabinet, tables, crate stack, food hoist | 0.08-6.83 | 4.50-13.05 | 4.7 |
| Pipework | 0.18-19.84 | 0.23-12.46 | 6.7 |
<!-- END GENERATED -->
