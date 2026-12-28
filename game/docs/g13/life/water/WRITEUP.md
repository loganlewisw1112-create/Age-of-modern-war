# Water treatment plant (Human A, one whole bunker floor)

Design sheets, not approved. No game code and no import. Sheets: `floor.png`, `machines.png`, `cycle.png`, `states.png`; loops: `cycle_<post>.gif` (8 frames a second, game size shown at 3x; 18 s, the control operator 9 s). Floor plan for builders: `../IMPORT.md`.
Drawn by `tools/art/g13_life_water.gd`. Research: `../RESEARCH.md`.

## What the player sees
A wet plant you can read from left to right: a borehole head behind the north gate fills two green raw-water tanks; blue
feed pumps push into four blue sand/carbon filters; two bolted stainless cartridge housings; 
a square-framed ultrafiltration rack with dark header pipes and an elbow into every tube; pipes cross high over the drive aisle to two big pumps and two banks of dark-blue reverse-osmosis vessels; a long UV
reactor glowing violet; and a large white clean-water tank whose gauge is the stock. Pipes are colour coded (brown raw,
teal filtered, blue clean, orange brine, yellow dose) and bright slugs run along them while water moves.

## What it does
Makes the new `water` resource for this bunker. Residents drink and wash from it; hydroponics and medicine draw on it.

## Floor, in metres (tile = 4 m; x east, y south; hall 80 x 56 m)
| Element | x | y | Size |
|---|---|---|---|
| Raw tanks (2) | 23-37 | 6-13 | 6-6.6 m dia, 5 m |
| Filters (4) | 40-55 | 6-9 | 3 m dia, 4.4 m; mezzanine behind |
| Cartridge housings (2) | 58-65 | 8-11 | 1.9 m dia |
| UF rack (8 housings) | 66-79 | 4-11 | 9.2 m long, 4.2 m high |
| RO banks (2 x 12 vessels) | 50-62 | 30-48 | 11.6 m long, 3 m high |
| High-pressure pumps (2) | 71-77 | 32-45 | |
| UV reactor | 34-45 | 44 | 10.4 m |
| Refill store (big bags, boxed elements, pallet truck) | 39-50 | 29-37 | |
| Control desk | 44-48 | 51-53 | |
| Clean tank | 19-29 | 37-47 | 10.8 m dia, 6 m |
| Kept clear | 4-20 x 4-20 (main lift), 4-12 x 36-48 (stairs), 21-80 x 21-27 (drive aisle to the east wall) | | |

## Workers (worker residents, never soldiers; placed by automation, player may override)
Yellow tops over dark navy legs, as on the Storage floor; hat colour by job. Each post has a pale floor mat. All walking
is at 1.4 m/s or slower (`g13_life_audit.gd`).

| Post | Clothing and tools | Loop, in order |
|---|---|---|
| Filter operator | yellow top, yellow hard hat | walk to filter 3; both hands on the backwash wheel, turning; lean back and read the gauge; walk back |
| Membrane technician | yellow top, red hard hat, green gloves; element trolley | unlatch the end cap; draw an element out on to a roller stand, stepping back; walk round behind it; carry it to the trolley; hose it down; carry it back; push it home into the vessel. The element is one 1.5 m tube the whole time |
| Water chemist | white coat, red cap, blue gloves; sample bottle, tablet | hold the bottle under the running tap of the sample stand; walk to the bench with the bottle; hold it to the light; log it; walk back |
| Pump fitter | yellow top, red hard hat; tablet | bend with both hands on a high-pressure pump motor; stand and note; walk to the other pump; the same; walk back |
| Control operator | yellow top, yellow hard hat | type at the desk; turn to the camera with the radio at the ear; type; turn side on and point down the hall with a straight arm |

The module has 5 jobs, one per post drawn (orch ruling `s3.life_crew`, 2026-12-22). `sim/systems/content13_s3.gd` still
has to be changed to ask for 5.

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

## Numbers (all PROVISIONAL, as in `sim/systems/content13_s3.gd` on 2026-12-22)
| | Value | Sim name |
|---|---|---|
| Output | 600 water per in-game day at full crew (1 water = one resident for one day) | `WATER_PER_DAY` |
| Power | 16 grid units, class life | `ROOM_LOADS.water_plant` |
| Input | the floor's own borehole, no cost; it does not run dry | |
| Workers | 5 (one per post drawn; sim to follow) | `ROOM_JOBS`, no `FULL_JOB_MULT` |
| Storage | 1800 water (3 days), shown by the clean tank gauge | `WATER_TANK` |
| Cost | 900 credits, 150 ore, 225 timber | `FLOORS.water_plant` |

Stops when: no power (dark), damaged, no crew, or the tank is full (idle). The borehole stops only with the module.

## Changes after the art reviews of 2026-12-22
| Point | What changed | Picture |
|---|---|---|
| Membrane element (must) | one solid tube of fixed length and thickness, in the vessel, on the stand, in both hands and on the trolley | `cycle_membrane_tech.gif` |
| State signs (must) | board on a mast only when stopped, plain lift deck, aisle lights amber or red only | `states.png` |
| Signs and lights in depth (must) | drawn with the machines in one depth buffer | `states.png` |
| Chemist's tap | a stand with a tap, a basin and a line from the clean tank; the water runs into the bottle | `cycle_water_chemist.gif` |
| Control operator | radio and pointing arm readable | `cycle_control_operator.gif` |
| Pump fitter | stands at the open end of the pumps; the feed pipe of the second pump runs at floor level behind them | `cycle_pump_fitter.gif` |
| Clean water inlet | the pipe rises, crosses over the tank roof and drops in | `floor.png` |
| Turning workers | the directions in between are drawn | all loops |
