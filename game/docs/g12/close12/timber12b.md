# timber12b: the timber lane, last two leftovers (2026-12-09)

Agent timber12ba. The last "Still not done" timber bullet (see `small12z.md`, "Still not right"). Land use on only:
nothing here runs in a normal match.

## 1. The park cell is the timber vehicle's own

Before: the park cell (the first lane cell, where the timber vehicle stands) stayed open to every own ground vehicle
while the lane was shut. For some facings it lies on the building's edge (Human A: park (6,7) in the rect (4,4,4,4)),
so a unit pushed there, or pathing right beside it, could stand on that one cell.

Now (`sim/systems/timber12.gd`, section "timber12b"):
- With the lane shut, the park cell is closed (a plain building cell for every unit) while the timber vehicle is not
  on it. It is open while the vehicle stands on it, whenever the lane is open (vehicle driving in or out), and just
  before a new vehicle appears there (`_park_rule`, `_park_set`, state list `pshut`).
- It never closes on top of another unit. A unit standing on it is sent out to the open ground beside the building
  first (`_guard`); the cell closes on a later second, once it has left. The unit drives out normally (largest step
  0.6 tiles or less), it is not thrown out.
- The vehicle still gets home. Sent home from afar by a player order, it drives to the porch first; on the tick it
  comes within 2.5 tiles of the porch its lane opens and it is re-planned onto its park cell (`_lane_orders`,
  `_lane_in`). The haul cycle already went by the porch.

## 2. Every order type is sent round a shut lane

Before: only a `move` order whose target lay inside the building was redirected (`_keep_out`).

Now `_guard` checks every own ground vehicle, whoever gave the order: one standing on a lane cell, ordered to a
point inside the building, or whose planned path ends inside it is sent to the open cell beside the building. An
order with a target point keeps its type and gets the new point; any other order keeps its target and only the path
changes. It runs when a command is applied (for the units in it, so an order given right beside the lane is caught
at once) and once a second for every unit (orders the computer player sets on units directly, patrol legs, guard
and follow, attack, the morale retreat). Soldiers and workers never pass a lane (the lane is vehicle only), so
gather and build orders of workers needed no change. Aircraft are not on the ground grid.

## Numbers

Timber per 10 minutes, two workers, test setup (`.plan/s12/tmp/timberfix12a/p_cycle.gd`, 600 s):

| | before | after |
|---|---|---|
| Human A Timber Yard | 718 (5 min 331), 11 trips | 718 (331), 11 trips |
| Human B Sawmill | 603 (273), 11 trips | 603 (273), 11 trips |
| Shadow Cutters Camp | 557 (250), 13 trips | 557 (250), 13 trips |

Ticks the lane was shut out of 12,000: 11,433 / 11,530 / 11,476, the same before and after.
Files: `.plan/s12/tmp/timber12ba/rate_before.txt`, `rate_after.txt`.

Own tank on a wood building's cells, all three factions (new tests): before the fix 6 to 7 ticks inside for
`attack_move` and `patrol` given from the porch, and a tank left standing on the park cell; after the fix 0 ticks
for every order type below.

## Checks

- New `tests/test_timber12b.gd`, 4 tests, all three factions:
  - `park_cell_is_the_vehicles_own`: vehicle away, the park cell is closed and a building cell for own vehicles; a
    tank ordered onto it never enters; the vehicle ordered home stands on its park cell again, the cell opens, the
    lane is shut.
  - `a_unit_on_the_park_cell_is_not_trapped`: a tank standing on the open park cell drives out within 3 s, by normal
    steps, and the cell then closes.
  - `every_order_goes_round_the_building`: move, attack_move, patrol, guard, attack, and orders set straight on the
    unit (computer move, computer attack_move, morale retreat): 0 ticks on a building cell; the parked vehicle is not
    pushed off its cell.
    Review (timber12br): guard, attack and plain move already stayed out before this lane (0 ticks inside with the
    old code too), so those three cases pass with `_guard` cut out. The cases that fail without the fix are
    attack_move, patrol and the three orders set straight on the unit. That guard, attack and move stay covered
    rests on reading the code and on the once-a-second check, not on a test that fails on revert.
  - `order_beside_the_lane_is_kept_out_at_once`: attack_move and patrol from the porch: 0 ticks inside.
- Each part taken out in turn (`.plan/s12/tmp/timber12ba/p_revert.gd`, source reloaded in memory, file on disk
  untouched) fails its test: `_guard` out: 9 and 15 failures; park-cell rule out: 6 and 3; check on apply out: 6;
  `_lane_in` out: 4 (the vehicle stops short of its park cell). All in: 0 (`revert.txt`, `revert2.txt`).
- `tests/run.sh --only=test_timber12b,test_small12z,test_pass12,test_wood12,test_wood12b_art,test_wood12u,test_wood12v`
  (every test file that names timber12): `RESULT pass=57 fail=0 files=7`, TESTS OK (`.plan/s12/tmp/timber12ba/t_all2.txt`).
- State hashes with options off, unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (`.plan/s12/tmp/timber12ba/h_123.txt`, `h_45.txt`).

- Rerun after the review (timber12br, 2026-12-10, doc change only, no code change): same 7 test files
  `RESULT pass=57 fail=0 files=7`, TESTS OK; hashes 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (`.plan/s12/tmp/timber12br/t_all.txt`, `h_123.txt`, `h_45.txt`).

## Still not right

- Checked in test layouts (one wood building, tanks sent at it), not across many full matches with land use on.
- A unit is kept off by re-planning its path once a second (and when an order is applied). A unit pushed by a crowd
  against a closed park cell was not tested; if one ends up on a lane cell, it is sent out on the next second.
- Review (timber12br, not fixed: the owner asked for bugs only, this is a nit): only the park cell waits for other
  units to leave before it closes. When the lane shuts, its inner cells close even if a unit stands on one. That
  unit is then pushed out by the movement code in one jump of about 1 tile in a single tick, not driven out (review
  probe: out after 3, 4 and 18 ticks for Human A, Human B, Shadow; with the code before this lane the Shadow tank
  stayed stuck). No normal way to reach that state was found; it was seen only with a tank placed there by a probe.
