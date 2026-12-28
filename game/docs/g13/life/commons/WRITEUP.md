# Commons - canteen, recreation hall and classroom for 600 residents

Design sheet for POP-04. In the game since slice 3 (`docs/g13/life/IMPORT.md`, "In the game"); nothing here has been approved. Every number is PROVISIONAL.
Drawn by `tools/art/g13_life_commons.gd` (floor, crew, example residents) and `tools/art/g13_life_commons_parts.gd` (furniture,
kitchen); sheets by `tools/art/g13_life_support_sheets.gd -- --module=commons`.

## How 600 residents are served

- **Meals: 300 seats, two sittings.** 30 tables of 3.6 x 0.8 m with ten chairs each are drawn. 600 people eat in two sittings.
- **Counter: one line.** The drawn server hands out one plate every 6 seconds, which is 10 a minute. One line at that pace serves
  300 people in 30 minutes. That is slow for a sitting; the drawn pace is set by the 18-second loop, not by the simulation.
- **Classroom: 30 places.** Classes take turns.
- **Hall: about 30 places** (library sofas, two chess tables, two table-tennis tables, one pool table, 16 seats at the screen) and a
  play corner, open in free time.

The simulation has one meal phase a day and `CANTEEN_SERVES` 600. The two sittings are a drawing assumption and change nothing there.

## What the player sees

1. Food comes in by the west door on pallets and goes to the dry store and three refrigerators.
2. The kitchen has a range with a hood, two tilting kettles (deep steel bowl, dark rim, lid up behind it, red tilting wheel), three ovens and a preparation table with vegetables, bread and a mixer.
3. The cook carries full pans to the steel counter and takes the empty ones back.
4. Residents come from the washrooms in the north, take a tray, move along the rail with five stops, sit down, eat, give the tray in at
   the orange hatch and leave the way they came.
5. A belt takes the trays through the hatch to the wash-up: spray sink, hood machine, plate dispenser.
6. North side: classroom with a green board, world map and globe; then the hall.

**The people without yellow tops are example residents.** The class and the play corner are children (1.26 m, the residential floor's child figure). They are there so the art director can judge scale and use. In the game the
simulation draws residents itself (POP-02, up to 60 on an open floor), so the script leaves them out when it draws for the game
(`GAME`), and `RESIDENTS = false` removes them from the sheet too.

## The floor in metres (hall 80 x 56 m, 1 tile = 4 m, person 1.8 m = 18 px)

| Part | Place (tiles) | Drawn size |
|---|---|---|
| Dining | x 10.0-19.9, y 7.2-13.8 | 30 tables 3.6 x 0.8 m, rows 4.1 m apart, columns 5.4 m apart |
| Doorways, one person and a trolley wide | dry store x 5.6, y 9.3-10.0; wash-up x 9.0-9.7, y 10.8 | 2.9 m |
| Serving counter | x 9.8-10.1, y 7.3-11.0 | 13.8 m long, 0.94 m high, glass to 1.7 m |
| Salad and bread bar | x 11.7-12.0, y 8.3-10.4 | 8.4 m long |
| Kitchen | x 5.6-9.6, y 7.3-10.8 | 16 x 14 m, tiled half walls 1.05 m |
| Wash-up | x 5.6-9.6, y 10.8-13.7 | belt 16 m, machine 1.8 m wide |
| Dry store, refrigerators | x 3.7-5.4, y 9.4-13.5 | racks 6.4 m, 2.2 m high |
| Classroom | x 6.2-10.5, y 0.4-4.8 | 17 x 17 m, board 9 x 1.4 m, 15 desks for two |
| Hall | x 12.0-19.9, y 0.4-5.0 | table tennis 2.7 x 1.5 m, pool table 2.6 x 1.5 m, screen 8.8 x 2 m |

Lift, landing and drive aisle are clear of furniture. Residents cross the aisle on foot between the washrooms and the counter.

## The four stewards (loop 18 s, walking at 1.4 m/s)

| Id | Look | Loop |
|---|---|---|
| cook | yellow top, white cap | stirs the kettle with a paddle, fills a pan with three ladles, carries it to the counter, sets it down, lifts the empty pan out, puts the full one in, takes the empty one back |
| server | yellow top, orange cap | takes a plate, fills it from the pan, hands it under the glass; three times a loop |
| dish_washer | yellow top, blue cap | loads a basket, rinses it with the spray arm, pushes it into the machine, pulls the hood down, wipes the table while it washes, lifts the hood, pulls it out, stacks the clean plates, carries the empty basket back |
| teacher | yellow top, red cap | writes at two places on the board, turns round and explains, points to the class, five pupils put a hand up, wipes the board |

## States

| State | What changes |
|---|---|
| Meal time (working) | steam, ovens lit, film on the screen, trays on the belt, residents |
| Night (idle) | chairs on the tables, warm night lamps, nobody there; no board over the lift, because night is not a stop |
| No power | dark, red lamps, ovens, burners and screen off; stewards with torches |
| No stewards | four outlined figures at the empty posts; six residents wait at the counter |
| Damaged | range on fire with the cook at the extinguisher (the light of the fire stays inside the kitchen walls), part of the ceiling down on four tables, soup spilled |
| Build 1-3 | marked ground; half walls, machine bases, furniture on pallets; furnished floor without food, plants or people |

## Numbers

From the simulation (`sim/systems/content13_s3.gd`, itself PROVISIONAL): 4 stewards, `CANTEEN_SERVES` 600.

| Quantity | Drawn | Basis |
|---|---|---|
| Floor per seat | about 3.5 m2 (9.9 x 6.6 tiles for 300 seats) | generous: 0.9-1.3 m2 a seat is usual for canteens (search result text) |
| Kettles | two, bowl 1.3 m wide | own choice, larger than usual so that they can be read; no volume is claimed |

## References

Photographs opened and looked at (Wikimedia Commons). None was copied into the repository.

| File | Taken from it |
|---|---|
| `Cherry_Point's_mess_hall_opens_for_business_140909-M-BN069-001.jpg` | tables with light wooden tops and a dark edge, orange-red chairs, light-blue trays, blue cups, condiments in the middle |
| `Steam-jacketed_kombi_kettle_with_a_mixing_tool.jpg` | tilting kettle: deep polished bowl, wide rim, tap below, stands on both sides |
| `'Phoenix'_feeds_the_masses_at_FOB_Falcon,_maintains_sanitatio_DVIDS57376.jpg` | serving line: steel pans, glass guard on posts, tray rail of tubes, servers behind it |

Seen only as search result text, pages not opened: sizing a canteen from people and meal length (WBDG / UFC 4-722-01), a belt
dishwasher from about 600 meals (Berkeley dining guideline), 10-14 square feet a seat.

**No photograph of a classroom or a recreation room was opened, and of the kitchen only the kettle.** The other parts are drawn from general knowledge.

## Stop conditions

- The owner has not judged this floor.
