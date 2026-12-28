# Hydroponics bay (Human A, one whole bunker floor)

Design sheets, not approved. No game code and no import. Sheets: `floor.png`, `machines.png`, `cycle.png`, `states.png`; loops: `cycle_<post>.gif` (8 frames a second, game size shown at 3x; 18 s). Floor plan for builders: `../IMPORT.md`.
Drawn by `tools/art/g13_life_hydro.gd`. Research: `../RESEARCH.md`. Not a new resource: it adds to the G12 food stock.

## What the player sees
Six long racks, each at its own stage (new plugs, young, half grown, harvest ready) and one row of tomatoes on strings. Each
rack has perforated posts with braced ends, three deep dark trays with a steel lip and a feed channel, a lamp bar under
every shelf, and two files of plants with a third on the open top. Varieties change from bay to bay; heads differ in size and
lean, and some hang over the lip. The young row stands in pale net pots; the plug row goes from bare brown cubes to seedlings with two leaves. Also: a nutrient station with a clean-water tank and green, amber and red dosing tanks; a panelled air handler with
fan doors, round windows, a coil section, chilled water pipes and ducts; a glazed germination cabinet, a sowing table, a packing line with a wash sink and rollers to the store hatch, and a yellow scissor lift with orange arms.

## Floor, in metres (tile = 4 m; hall 80 x 56 m)
| Element | x | y | Size |
|---|---|---|---|
| Racks, 3 north | 26-62 | 4-18 | 35 m long, 1.6 m deep, 5 m high, 3 tiers 1.35 m apart |
| Racks, 3 south | 28-62 (front rack from 38) | 30-51 | the tomato rack has 2 tall tiers |
| Scissor lift aisle | 26-62 | 52-55 | |
| Nutrient station | 65-79 | 31-54 | tanks 2-5 m dia |
| Food crate stack (the food gauge) | 22-26 | 29-32 | up to 96 crates, 4 x 4 on a pallet |
| Food hoist | 23-25 | 18-20 | 4.7 m, with a feeder of empty crates |
| Air handler | 65-78 | 5-13 | |
| Germination, sowing table | 16-23 | 36-45 | |
| Packing table, roller line, store hatch | 0-23 | 49-52 | line 16 m long |
| Kept clear | main lift, stairs and the drive aisle y 21-27 m: every pipe that crosses it does so at 6 m or higher | | |

## Workers (worker residents, never soldiers)
White tops, orange caps and gloves, dark navy legs: one job group. All walking is at 1.4 m/s or slower.

| Post | Tools | Loop, in order |
|---|---|---|
| Grower | shears, tablet | ride the lift up holding the rail; at the top tray pick four leaves and put each in the pouch; log; ride down |
| Seeder | seedling tray, scoop | take a tray from the cabinet; walk to the sowing table; set plugs; carry the tray to the plug row; bend and slot it in; walk back |
| Harvester | shears, crate | cut six heads one after the other, lift each across into the crate on the trolley; lift the full crate; walk it to the food hoist; load it (it rides up); take an empty crate from the feeder; walk back and set it down |
| Nutrient technician | sample bottle | walk along the front of the manifold to tap A, B, pH, B in turn; fill a bottle; hold it to the light |
| Packer | crate | lift two heads at a time out of the sink, three times, into the crate; put a lid on; carry it to the roller line; take an empty crate back. Second crate goes on top of the first and the line moves on |

The module has 5 jobs, one per post drawn (orch ruling `s3.life_crew`, 2026-12-22). The sim still has to be changed.

## States (same signs on all three floors: one board on a mast behind the lift, only when the floor is stopped)
The lift deck is always plain steel. Lights along the drive aisle are only ever amber (no input) or red (damaged). Signs and
lights stand in the hall: what is nearer to the camera covers them.

| State | Sign | Hall |
|---|---|---|
| Working | none | warm light pool at every machine, green stack lamps, everything moves |
| Idle (store full) | cyan stacked bars in a frame | work lights off, hall dimmed, only the full store lit, with cyan collars and a tall full-level panel on it |
| No input | amber struck-out ring, blinking | amber dusk, amber lights along the aisle; the empty store ringed amber with an empty panel and red sliver; a small warning triangle on its own post; crew beside it |
| No crew | pale figure | hall dark blue; at every post a lit ring, a pale full-height figure (18 px) and an amber pointer |
| No power | red lightning bolt | dark, red emergency lamps, nothing moves |
| Damaged | red cross, blinking | red cast, red lights along the aisle, fire, smoke, spray |
| Building 1-3 | none | set out; plinths and supports; machines set, not connected |

Every one of the six rows wilts (leaves yellow-brown, tomatoes dull) when there is no water.

## Numbers (all PROVISIONAL, as in `sim/systems/content13_s3.gd` on 2026-12-22)
| | Value | Sim name |
|---|---|---|
| Output | 144 food per in-game day into the G12 food stock | `HYDRO_FOOD_PER_DAY` |
| Power | 20 grid units, class life (it feeds people; orch answer) | `ROOM_LOADS.hydroponics` |
| Input | 24 water per day | `HYDRO_WATER_PER_DAY` |
| Workers | 5 (one per post drawn; sim to follow) | `ROOM_JOBS`, no `FULL_JOB_MULT` |
| Storage | none of its own: straight into G12 food | |
| Cost | 1000 credits, 120 ore, 250 timber | `FLOORS.hydroponics` |

Stops when: no power, no water, damaged, no crew.

A crate is the same blue box (0.6 m square, 0.34 m high, six heads) in hands, on the trolley, the hoist, the table, the line and the stack.

## Changes after the art reviews of 2026-12-22
| Point | What changed | Picture |
|---|---|---|
| Racks (must) | drawn again from photographs: depth, trays, lamps, posts, back files, varied plants, readable young and plug rows | `machines.png`, `floor.png` |
| Harvester (must) | hands cut and lift every head; the crate fills by those heads and keeps its size | `cycle_harvester.gif` |
| Packer (must) | takes produce from the water, fills, closes and stacks two crates per loop | `cycle_packer.gif` |
| Scissor lift (must) | two pairs of arms of fixed length that open; deck at 2.3 m, hands at the top tray | `cycle_grower.gif` |
| State signs and depth (must) | see States | `states.png` |
| Harvester's shadow | the hoist mast no longer throws it over the worker | `cycle_harvester.gif` |
| Nutrient technician | walks in front of the manifold, taps in reach | `cycle_nutrient_tech.gif` |
| Food crates | stepped 4 x 4 stack of real crates, six high when full | `states.png` |
| Air handler roof | seams, fan cowls, hatch, coil box, cable tray | `machines.png` |
