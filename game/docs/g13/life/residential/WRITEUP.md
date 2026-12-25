# LIFE POP-04: residential quarters, homes for 240 (design sheets)

Status: in the game since slice 3 (`docs/g13/life/IMPORT.md`, "In the game"); **not approved.** Every number that is not taken from
`content13_s3.gd` or a cited source is provisional.

Scripts: `tools/art/g13_life_residential.gd` (floor, people, loops, states), `g13_life_residential_parts.gd` (furniture and
machines), `g13_life_residential_folk.gd` (residents and their poses), `g13_life_residential_sheets.gd` (sheets).

    godot --headless --path . -s tools/art/g13_life_residential_sheets.gd -- --module=residential

Sheets here: `floor.png`, `floor_plain.png`, `states.png`, `machines.png`, `cycle.png`, five `loop_*.gif` (3 x game scale).

## How 240 people live there

Everyone has an own bed; nobody shares one. All 240 berths are drawn and counted from the script's own tables.

| Who | Where | Count |
| --- | --- | --- |
| Families, couples, elders | 30 cabins of 4 berths, each with its own toilet, basin and shower | 120 |
| Single residents | 40 steel racks of 3 berths with lamp, curtain and ladder | 120 |

The hall is 80 x 56 m = 4,480 m2 for everything, so it is dense but not a camp. The bunker works in three shifts: by day
about a third is asleep behind drawn curtains, a third is at work on other floors, a third is up and at home. The sheet
draws a part of the third that is up (about 60 figures besides the sleepers), so the floor stays readable. Meals are taken
on the commons floor; here there is only a tea counter.

## Layout in metres (1 tile = 4 m, 8 px per metre)

| Zone | Tiles x, y | Size | Contents |
| --- | --- | --- | --- |
| Cabins, 3 rows of 2 x 5 | 6.75-12.6 and 13.2-19.05; y 0.35, 2.15, 3.95 | 4.7 x 4.2 m each (19.7 m2) | two double bunks in an L, wet cell, lockers, a table, desk, sofa corner or play rug |
| Cabin corridors | y 1.40-2.15 and 3.20-3.95, cross corridor x 12.6-13.2 | 3.0 m; cross 2.4 m | open to the lift side in the west and to the aisle |
| Berth racks, 4 rows of 10 | 13.95-19.4; y 8, 9, 10, 11 | 2.18 x 0.94 m, 2.75 m high | 3 berths each; 3.1 m from row to row |
| Washhouse | 8.95-13.1; 7.25-9.85 | 16.6 x 10.4 m | 20 toilets, 18 showers, double row of basins with mirrors |
| Hot water | 7.35-8.65; 7.35-8.35 | 5.2 x 4 m | 2 cylinders, pump, red and blue pipes |
| Laundry | 8.95-13.1; 10.3-13.75 | 16.6 x 13.8 m | 14 washers, 10 dryers, folding table, ironing board, linen cupboard, lines |
| Common room | 4.0-8.6; 8.85-13.8 | 18.4 x 19.8 m | sofas, book wall, tea counter with urn, tables, play mat with slide, table tennis |
| Store and mending | 13.9-19.7; 11.95-13.8 | 23 x 7.4 m | linen and luggage shelves, sewing, shoe and radio tables, barber |
| Air unit | 0.4-3.95; 12.55-13.6 | 14 x 4.2 m | intake, filters, coil, fan; duct on the back walls and across the cross corridor at 4.95 m |

The lift, the stairs, their landings and the 5.6 m drive aisle stay clear. From every cabin door and every rack one walks a
corridor of at least 2.4 m to the aisle and along it to the lift.

## What each device shows

- Air unit: intake grille, filter cassettes, red and blue coil pipes, a turning fan; orange ribbons blow at the grilles and
  hang still without power.
- Hot water: cold (blue) goes in, hot (red) comes out and both pipes run on over the washhouse wall to the basins; gauges, a pump.
- Washers and dryers: clothes turn behind the round doors. The resident of the laundry loop opens the sixth one and empties it.
- Berths: grey steel frame, dark lining, one blanket colour a row. A plain dark curtain is drawn while someone sleeps; a few
  sleep with it open, head on the pillow. One ladder a rack.
- Light panels on the north wall show the hour: hills under a day sky, a moon at night.

## Loops (24 s, 8 frames a second, walking at 1.4 m/s)

1. `laundry`: takes two dry shirts down, stores them in the cupboard, empties the washer into the basket, hangs the wet ones.
2. `bed_maker`: a middle berth: pushes the blanket back, takes and shakes the pillow, smooths the sheet, pulls the blanket up.
3. `shift_worker`: from the lift with the tool bag to the first cabin, puts it down, drinks, takes it up, back to the lift.
4. `washing`: brushes teeth, bends and rinses, dries the face.
5. `child`: pushes a truck over the mat to the tower, stacks three blocks, takes them down, pushes it back.

## States

Day, night, no power, damaged, building 1 to 3. This floor has no input and no jobs in the rules, so there is no "no input"
or "no crew" picture. Night is a normal state and carries no sign.

Damaged: a cabin burns, the washhouse main has burst (jet, water over the floor and out of the door), the branch duct has a gap
with torn ends and its fallen length lies under the gap on the open floor south of the cabins,
on the line of the cross corridor, beside the washhouse's east corner.

## Residents (`g13_life_residential_parts.gd`)

`RESIDENTS` (and `GAME`) leaves out every person, because the simulation draws residents itself (POP-02). What they handle is
then at rest: basket on the laundry floor, bed made, mug on the desk, taps closed, tower and bat down. Machines still run.
`--still=work:4 --empty` renders that picture.

## Sources and what was taken (pictures only looked at, none copied here)

- Wikimedia Commons, `US_Navy_101018-N-0711P-005` (berthing on USS Theodore Roosevelt): steel racks three high, red step
  handles, lamp and vent at every berth, lockers at the end, narrow aisle.
- Wikimedia Commons, `Berthing_compartment_at_RTC_Great_Lakes,_c._2019.jpg`: rows of bunks, low night light, ladder ends.
- Wikimedia Commons, `Capsule_hotel.jpg`: steps and grab rails, light near the floor, numbered places.
- Wikimedia Commons, `US_Navy_110402-N-0074G-055` (shipboard laundry): large round machine doors.
- UK MSN 1844 (M) Amendment 1, crew accommodation (gov.uk): berth at least 198 x 80 cm, headroom 203 cm, 14.5 m2 for a
  cabin of four, one toilet, basin and shower for six people without their own, washers, dryers and irons, warm water.
- Core77, "US Navy's Sit Up Berths": 18 to 20 inches of clear height in a three-high rack.
- USS Cod museum: 36 bunks, three high, in one compartment (read as a search summary only, page not opened).

Compared with MSN 1844: a cabin has 19.7 m2 (14.5 asked). The racks have 20 toilets and basins for 120 people (20 asked) but
**18 showers (20 asked)**, and 0.86 m from berth to berth. The three-high racks follow warship practice, not the merchant rule,
which allows two tiers at most.
