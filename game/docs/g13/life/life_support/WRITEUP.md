# Life support - air and heat for 600 residents, with its own reserve

Design sheet for LIFE-01a. In the game since slice 3 (`docs/g13/life/IMPORT.md`, "In the game"); nothing here has been approved. Every number is PROVISIONAL.
Drawn by `tools/art/g13_life_support.gd` (floor, crew) and `tools/art/g13_life_support_parts.gd` (machines);
sheets by `tools/art/g13_life_support_sheets.gd -- --module=support`.

## What the player sees

The air goes round once, and the colours of the bands and arrows on the ducts say where it is.

1. Ochre bands: stale air from every floor comes in by the west door, high over the landing, and drops to the foot of two steel towers.
2. In the towers a teal liquid rains down through the rising air (seen through the sight glasses) and takes the carbon dioxide out.
3. The liquid is pumped to a slim red column, boiled clean and pumped back. The carbon dioxide leaves by a thin grey pipe of its own.
4. Light-blue bands: the cleaned air crosses the aisle six metres up and drops into the air handler.
5. There it meets fresh outside air, which has come down the shaft, through a blast valve and through five stacks of gas filters.
6. The air handler filters the mix (wall of pleated panels), warms it (red coil) and two fans blow it along the back walls to the riser.
7. Green: two oxygen skids fill a bank of 28 bottles and feed oxygen into the supply air.
8. Red and dark blue: two heat pumps draw heat from three rock loops into two hot water tanks. The manifold sends it out in six circuits.

The bottle bank and the two tanks are the reserve. The window in each tank shows how far down the hot layer reaches.
In the game the full bottles follow the bunker's air reserve and the hot layer its heat reserve, in five steps.

## The floor in metres (hall 80 x 56 m, 1 tile = 4 m, person 1.8 m = 18 px)

| Part | Place (tiles) | Drawn size |
|---|---|---|
| Gas filters, 5 stacks of 4 drums | x 7.0-11.8, y 1.0-2.5 | drum 2.2 m wide, stack 2.8 m high |
| Air handler: mixing box, filter wall, coil, 2 fans | x 13.7-19.5, y 1.0-2.9 | 23 x 7.6 x 3.3 m, fan guards 2.4 m |
| Panel washer | x 13.9-14.3, y 3.1-3.5 | 1.5 x 1.5 x 3.0 m |
| Scrubber towers (2) and stripper | x 6.5-11.2, y 7.7-10.2 | towers 2.6 m wide, 5.8 m high; stripper 1.8 m wide, 6 m high |
| Oxygen skids (2) | x 11.9-14.8, y 7.7-8.6 | 5.2 x 3.8 x 3.4 m each |
| Bottle bank (28) and filling post | x 11.8-16.4, y 9.3-9.7 | bottle 1.66 m high |
| Hot water tanks (2) | x 17.1-19.7, y 7.9-9.0 | 4.3 m wide, 6 m high |
| Heat pumps (2), rock loops (3) | x 12.0-19.6, y 11.4-12.8 | skid 12.8 x 3.7 m |
| Heating manifold, two pumps | x 7.8-11.1, y 11.5-13.0 | 13 m long, 3.1 m high |
| Control board and desk | x 4.3-7.3, y 11.3-12.5 | board 11.8 x 2.5 m |

Lift, landing (x 0.3-5.2, y 5.35-8.6) and drive aisle (y 5.35-6.75) are clear; ducts and pipes cross the aisle at 6 m or higher.
Outside the aisle the oxygen, heating and return mains run down columns; between the bottle bank and the heat pumps they lie at 0.35 m.
Yellow steps lead over the floor pipe between the control position and the heat pumps.

## The three engineers (loop 18 s, walking at 1.4 m/s)

| Id | Look | Loop |
|---|---|---|
| air_engineer | yellow top, blue helmet | pulls a dirty panel out of the filter wall, carries it to the washer, puts it in below, takes the clean one out above, fits it, writes down the pressure. The dirty panel rides up through the washer and is the next clean one. |
| oxygen_engineer | yellow top, red helmet | lifts a full bottle from the filling post on to a two-wheel truck, puts the empty one in its place, connects the hose, wheels the full one to the bank, swaps it there, wheels the empty one back. |
| heat_engineer | yellow top, yellow helmet | works the keys at the desk under the board, calls in by radio, walks to the manifold, opens a circuit with the hand wheel, checks its dial, walks back. |

## States

| State | What changes |
|---|---|
| Working | flow pulses in the pipes, spray in the towers, fans turn, arrows run along the ducts |
| Reserve full (idle) | dim hall, tanks and bottle bank lit and framed in cyan, crew stands by |
| No power | dark, red lamps, fans and spray stopped, board dark, three engineers with torches: at the bottles, at the manifold wheel, at the air handler |
| No engineers | three outlined figures at the empty posts, half the reserve used |
| Damaged | the duct over the aisle has fallen, one heat pump burns, scrubbing liquid spills, board shows high carbon dioxide |
| Build 1-3 | marked ground; bases, frames and kerbs; machines without ducts, pipes, bottles or crew |

## Numbers

From the simulation (`sim/systems/content13_s3.gd`, itself PROVISIONAL): 600 residents, 3 engineers, air reserve 4800 and heat
reserve 7200 resident-steps, which at 24 steps a day is 8 hours of air and 12 hours of heat for 600 people.

Own estimates, used only to choose believable machine sizes. They have not been checked by anyone:

| Quantity | Estimate | Basis |
|---|---|---|
| Filtered outside air | 1800 m3/h | 3 m3/h per person (figure seen on a shelter vendor's page) |
| Carbon dioxide to remove | about 600 kg a day | about 1 kg per person a day, general knowledge, no source opened |
| Oxygen used | about 500 kg a day | about 0.84 kg per person a day, general knowledge, no source opened |
| 8 hours of oxygen | about 168 kg, 12 bottles of 50 l at 200 bar | 28 bottles are drawn, so the bank has a margin of about two |
| Circulating air | 9000 m3/h | own choice; it would need a duct about 1 m wide |

## References

Photographs opened and looked at (Wikimedia Commons). None was copied into the repository.

| File | Taken from it |
|---|---|
| `Filterraum.JPG` | bunker filter room: round grey drums stacked in a row, a valve on each riser, a round silver header above, spare drums on the floor |
| `Pressure_Swing_Adsorption_Oxygen_Generator.jpg` | oxygen skids: pairs of dark vessels, white cabinet with screen and red switch, pipework in front, black pallet |
| `Chiller_and_Heat_Pump.jpg` | heat pump: blue frame, finned motor, silver lagged vessel with a bright elbow, white cabinet with vents |
| `NS_Savannah_air_conditioning_plant_MD1.jpg` | plant room: machines on base frames, lagged pipes, coloured deck |
| `Capitol_Power_Plant_Chiller_(16654642165).jpg` | bolted flanges and gauges on large casings |
| `HVAC_ductwork_in_the_chiller_plant_room_of_the_future_LIRR_passenger_concourse._(CM014B,_01-09-2019)_(31760231797).jpg` | silver ducts hung over a plant room, with a worker for scale |
| `Amine_Plant.jpg` | liquid scrubber: slim tall columns, a pipe down the outside of a column, a ringed platform with a ladder, pipe racks |
| `Aminwäsche.jpg` (a drawing, not a photograph) | the loop: absorber, stripper with boiler, heat exchanger between the two liquids, pump |

Facts seen only as search result text; the pages themselves were not opened: outside air per person in filter mode
(swissshelters-com.pages.dev, a vendor), particle filter before gas filter (ready.gov, shelter guide), shelter filter units of
100-1500 m3/h (Temet ES-600, Draeger SBL 100), carbon dioxide scrubbing with a liquid that is boiled clean again, and oxygen
candles as a last resort in submarines (imarest.org papers).

The photograph is of a gas-cleaning plant outdoors, far larger than this floor; no photograph of a scrubber for breathing air was found.

## Stop conditions

- The owner has not judged this floor.
- `person` figures are the standard 1.8 m crew figure.
- Costs, power and crew numbers stay as they are in the simulation file; this sheet proposes no change.
