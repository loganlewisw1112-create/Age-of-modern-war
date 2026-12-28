# Medicine production (Human A, one whole bunker floor)

Design sheets, round 2. Not approved. No game code and no import.
Sheets: `floor.png`, `floor_plain.png`, `machines.png`, `cycle.png`, `states.png`. Loops: `cycle_<post>.gif` (144 frames, 18 s, game
size and 3x). Positions for builders: `IMPORT.md` (generated). Photos used: `REFERENCES.md`.
Drawn by `tools/art/g13_life_medicine.gd` (floor), `g13_life_med_parts.gd` (machines), `g13_life_med_crew.gd` (workers).

## What the player sees
Goods come in at the lift and the back wall, finished cartons leave from the front corner. The drive aisle runs between two halves.

**Along the back wall:** orange racking with drums and sacks, a filtered weighing booth, two fermenters with turning agitators
and glowing amber sight ports, two media tanks, three columns on tripod stands with a pump skid, and a freeze dryer whose round
door swings open and shut (open in the middle third of the loop). Trolleys of filled vials wait beside it. On the wall: green crosses and a blister card 8 m wide.

**The glass cleanroom suite,** with a smooth blue-green floor, tall glass at the back and low glass at the front:
- Air lock with two doors, one lamp over each, and a gowning room with lockers, a bench and white suits. A lit green cross stands over it.
- Granulator: the perforated bowl on wheels is filled from a powder bin whose level sinks and is topped up, rolled under the tower, locked, and comes out empty.
- Tablet press: turning punches between columns, two hoppers fed by curved pipes, a step with four treads, tablets falling down
  a chute into an open yellow tub.
- Blister line: film reel, forming, a red hopper of capsules, foil reel, sealing, cards, and white cartons with a green cross.
- Vial line: washer, hot tunnel, filling needles under glass, stoppering wheel, and a round table of capped vials.
- Quality control: microscope, analyser, incubator, fume hood.
- Finished goods: a wrapper, four pallets of white cartons with green crosses, and a cold cabinet of vials.

**Beside the suite:** water stills and tank, cleaning skid, air compressor, switchgear, packaging store, and the clean-air duct.

Two small carts take turns carrying weighed bins from the booth across the aisle to the pass box in the glass wall.

## What it does
Makes the `medicine` resource from water and bought feedstock.

## Workers (worker residents, never soldiers)
Six posts, six jobs, as in `ROOM_POSTS.medicine_lab`. White suits with a red cap, blue mask and blue gloves; the analyst wears a white
coat over dark trousers; the packer wears bright blue with a yellow cap. Each loop is 18 s. Walking speed is 1.4 m/s.

| Post | Loop, in order |
|---|---|
| Compounder | scoops from the drum on to the balance twice; fills the bin; lifts it; sets it on the cart; takes the empty bin back to the bench |
| Fermentation tech | draws a sample at the vessel port; holds it to the light; loads it in the analyser; types; walks back |
| Granulator operator | three scoops from the bin into the bowl; pushes the bowl under the tower; locks it; watches the run; unlocks; pulls the empty bowl out |
| Press operator | takes the bin off its stand; climbs the step; tips it into the hopper; puts it back to refill; scoops tablets from the tub; logs them |
| Medicine packer | lifts a carton off the line; turns; sets it on the rollers; seals it; it rolls into the wrapper (twice a loop) |
| QC analyst | microscope; takes a vial to the analyser; loads it; types the release |

The packed carton's move from the wrapper to the pallet is not drawn; a pallet truck stands there.

## States
| State | What shows |
|---|---|
| Working | everything above moves; green lamps; no sign |
| Idle, store full | machines still; all four pallets full, framed in cyan, with a board of four full bars on a post at the corner; crew waiting; bars sign on the mast |
| No power | dark, red emergency lamps, all stopped |
| No input | bare orange racking, ringed; a small warning triangle on its own post on the open floor; amber aisle lights; one low pallet left; two of the crew at the rack |
| Damaged | fire and smoke at the columns and blister line, spilled broth, broken vials, crew repairing |
| No crew | lights down, a pale figure at each of the six posts |
| Building 1-3 | set out; plinths and floor; machines set, not connected |

## Numbers (all PROVISIONAL, as in `sim/systems/content13_s3.gd` on 2026-12-22)
| | Value | Sim name |
|---|---|---|
| Output | 8 medicine per in-game day | `MED_PER_DAY` |
| Input | 2 water and 4 credits of feedstock per medicine | `MED_WATER`, `MED_CREDITS` |
| Store | 48 medicine | `MED_STORE_LAB` |
| Power | 12, class production | `ROOM_LOADS.medicine_lab` |
| Workers | 6 | `ROOM_POSTS.medicine_lab` |
| Cost | 1100 credits, 180 ore, 275 timber | `FLOORS.medicine_lab` |
| Build time | 1600 ticks, unlock stage 8 | `FLOORS.medicine_lab` |

The four pallets and the cold cabinet stand for the store; the sheets do not draw one carton per unit.

Signs: the same mast board as on the other two floors, only when stopped; the lift deck is always plain steel.

## Changes after the art reviews of 2026-12-22
| Point | What changed | Picture |
|---|---|---|
| One import file (must) | `medicine/IMPORT.md` is the only list, generated from the drawing scripts; `../IMPORT.md` points to it | - |
| State signs and depth (must) | see States | `states.png` |
| Granulator bin | level sinks with each scoop and is refilled during the run | `cycle_granulator_op.gif` |
| Idle bars | a board on a post instead of bars in the air | `states.png` |
| No-input triangle | no longer over the bare racking | `states.png` |
| Turning workers | the directions in between are drawn | all loops |
