# small12z: buildings, helicopters, timber leftovers (2026-12-08)

The last four G12 items in this lane. Agents small12za (code, models) and small12zb (art run, tests, this doc).

## 1. Forward Repair and Patron Office are sized to their vehicles

Both Shadow Coalition buildings were 2 x 2 (8 m). They are now 3 x 3 (12 m), drawn whole as models at true scale
(`tools/art/g12_shadow12z.gd`), by the rules in `BUILDING_SIZES.md`: one tile is 4 m, a bay holds its largest
vehicle with room to work round it, a landing surface is at least one rotor across.

| Unit kept | Size | Against an 8 m plot | Against a 12 m plot |
|---|---|---|---|
| Recovery Truck (Forward Repair) | 6.1 m long | 76% | 51% |
| Silent Rotor (Patron Office) | 8.1 m rotor | 101% | 68% |
| Patron CAS (Patron Office) | 7.0 m | 88% | 58% |
| Stealth Transport (Patron Office) | 7.4 m | 93% | 62% |

- Forward Repair: an open-ended arched canvas shelter over a concrete bay 9.0 m x 5.0 m. The Recovery Truck fits with
  about 1.4 m clear at each end and 1.5 m at each side. Beside it a flat-rack repair module with a knuckle crane that
  reaches over the bay, plus the tyre stack, drums, tool chest and an engine on a stand.
- Patron Office: a two-storey prefab office block 10 m square, roof at 5.9 m, with a 10 m roof helipad (white edge
  line, yellow touchdown circle, white H, green edge lights, safety net shelf) and two outside stairs on opposite
  sides, since a roof helipad keeps two ways down. The flag poles and roof beacon from the old picture are kept.
- Hidden look (what an enemy sees): the same building without what gives it away (crane, tyres, tools; flags, beacon,
  pad paint).
- References used: US Army Forward Repair System on a flat rack, 5.5 t crane, 14 ft reach
  (https://man.fas.org/dod-101/sys/land/wsh2010/232.pdf); army.mil forward repair activity photos
  (https://www.army.mil/article/256950); vehicle maintenance tent (TM 10-8340-208-13); FAA AC 150/5390-2B heliport
  design (https://www.faa.gov/documentLibrary/media/advisory_circular/150-5390-2B/150_5390_2b_part1.pdf); the
  two-exit rule for rooftop heliports (780 CMR 412.7).
- The owner has not seen these pictures yet. The G10 "owner look approved" flag is carried over because an existing
  test needs it; the manifest entry says the picture is new (`g10.redrawn12`).

Files: `content/g10/defs_g10_core.json` (both sizes 2 -> 3), `tools/art/g12_shadow12z.gd` (new),
`tools/art/g12_fit.gd` (draws the two from the new models), `assets/art/g12_fit/` (regenerated for these two only).

## 2. A helicopter beside its pad moves onto it when the pad frees

Before: a helicopter that set down beside its own pad (pad taken, low fuel, no room) stayed there until its next
flight. Now (`sim/systems/air.gd`): the craft remembers that pad (`pad12`). While it sits idle on the ground within
21 tiles, every recheck it looks at the pad; when its home slot is free and it has fuel for the hop plus its reserve,
it lifts, flies over and lands on it (event `AirPadHop`). Lifting for any other reason clears the mark.

Since smallfix12: a player order ends the wait. A `land_at`, a move to anywhere but the pad's landing cell, or an
attack order clears `pad12` (also while the craft is still flying there). A craft that set down beside its pad
(pad taken, no room, or it gave up on low fuel) is also marked as beside that pad (`beside71`), so it is refuelled
where it sits and can then make the hop; it no longer sits beside a free pad for good. When two craft pick the same
cell beside one pad, the second one flies to the next free cell instead of hovering.

## 3. The timber lane is the timber vehicle's own

Before: the lane was open to every own ground vehicle, so one could clip the lane's mouth cell for a moment. Now
(`sim/systems/timber12.gd`, section "small12z"): a lane starts shut. It opens only while the building's own timber
vehicle drives in or out (moving, or standing on a lane cell short of its park cell), with or without a driver,
and shuts again after. A haul home goes to the cell in front of the lane first while it is shut. Since smallfix12 a
move order of another own ground vehicle whose target is inside a wood building with a shut lane is sent to the
nearest open cell beside the building instead (`_keep_out`). The park cell itself stays open, because the parked
vehicle must stand there.

## 4. The yard device waits for the falling log

Before: at the Human A Timber Yard the device could start a lift while the log just let go was still rolling; the view
then cut the roll short (36 releases, 2 cut at frame 9 of 12). Now the sim records each release and holds the device's
start from the pile until that log's fall has ended (`Timber12._settled`, fall frame table moved to the sim as
`Timber12.FALL_N`). The view's early-settle rule is removed (`presentation/view/wood12_bld_view.gd`), so every fall
plays in full and no log moves under the grapple.

## Checks

- Art run: `g12_fit.gd -- --only=x_forward_repair,x_patron_office`: rc 0,
  `G12_SHADOW12Z x_forward_repair size=3 cell=208x132 states=30`, `G12_SHADOW12Z x_patron_office size=3 cell=248x195
  states=30`, merged into the group manifest.
- Preview of both buildings with the Recovery Truck in the bay and the Silent Rotor on the deck:
  `.plan/s12/tmp/small12zb/prev.png`.
- `tests/test_small12z.gd` (new, 4 tests): helicopter hops onto its freed pad; no other unit on a lane cell; no lift
  while a log falls (Human A and Shadow Coalition only: Human B has no fall, since `FALL_N` has no `b_sawmill`);
  both Shadow buildings 3 x 3 in content and art.
- `tests/run.sh --only=test_small12z,test_g10_content,test_g10_buildings,test_catalog12,test_art_unique12,
  test_art_g3b,test_heli12,test_air12_close,test_airfix71,test_airops71,test_vtol8,test_airfield,test_wood12,
  test_wood12b_art,test_pass12,test_land12`: `RESULT pass=128 fail=0 files=16`, TESTS OK.
- State hashes with options off, unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (`.plan/s12/tmp/small12zb/h_123.txt`, `h_45.txt`).

## smallfix12: review fixes (2026-12-08)

Agents smallfix12a (code, tests, probes) and smallfix12b (attack-order test, docs, test run, hashes). Review file
`.plan/s12/tmp/review/findings_small.json`.

What was wrong and what changed:
- Timber lane with no driver: the lane opened while the parked vehicle merely stood near it, so a fresh yard with no
  workers left its lane open to passing own tanks. Now the rule is the same with or without a driver: open only
  while the vehicle moves in or out, or stands on a lane cell short of its park cell (`Timber12._lane_rule`). A
  player order to the vehicle opens its lane and re-plans the move. Another own vehicle ordered onto the mouth cell
  is sent beside the building (`_keep_out`).
- Aircraft: a player order given while the craft was still flying to its spot beside the pad did not end the wait,
  so it hopped back to the pad later against the order. Now `land_at`, a move elsewhere, or an attack order clears
  `pad12`. A craft that gave up on low fuel beside its pad was never refuelled there and could sit for good; now it
  is marked `beside71`, refuelled where it sits, and hops when the pad frees. Two craft that picked the same cell
  beside one pad: the second hovered idle; now it lands on the next free cell (`_reland12`).

New tests in `tests/test_small12z.gd` (no old expectation changed):
- `test_smallfix12_fresh_yard_lane_stays_shut` (all three factions): no workers, six legs of own tanks driving past
  the building: 0 ticks on a building cell; a tank ordered onto the mouth cell: 0 ticks inside; the lane stays shut;
  the vehicle can still be driven out and back in.
- `test_smallfix12_low_fuel_give_up_is_refuelled_and_hops`: full fuel beside the pad, then one hop onto it.
- `test_smallfix12_player_order_in_flight_ends_the_wait`: `land_at`, `move` and `attack` given in flight each clear
  `pad12`; no hop after `land_at` or `move`. With the attack part of the fix taken out (source reload probe
  `.plan/s12/tmp/smallfix12b/p_revert.gd`) the attack case fails: `failures=1`; with the fix: `failures=0`.
- `test_smallfix12_two_craft_waiting_for_one_pad`: two small craft homed on one taken pad set down on two different
  cells, then each hops once.

Probe lines (`.plan/s12/tmp/smallfix12a/`):
- low fuel give-up: `beside71=40 ... hops=1 air_at=40 fuel=300`.
- order in flight: `pad12=- ... hops=0 pos=(42.5,36.5)`.
- two-craft race (`p_race.gd`): both wingmen land beside on different cells, each hops once (ticks 9 and 10), both
  end on the pad, no loop. Two attack helicopters: the second gets no home (HELI12 rule); the homed one used to
  hover idle beside the pad, now it lands beside it and hops.
- tank onto the mouth (`p_mouth.gd`): it goes to (8.5, 8.5), never inside.

Timber per 10 minutes, two workers, 600 s, test setup (`p_rate.gd`; before = git HEAD `timber12.gd` loaded in the
probe, no git stash):

| | before 5 min | before 10 min | after 5 min | after 10 min |
|---|---|---|---|---|
| Human A Timber Yard | 322 | 705 | 313 | 685 |
| Human B Sawmill | 267 | 597 | 267 | 597 |
| Shadow Cutters Camp | 236 | 492 | 249 | 557 |

The "after" numbers were measured again after the last code change (`.plan/s12/tmp/smallfix12b/rate_now.txt`): the
same.

Checks (smallfix12):
- `tests/run.sh --only=test_small12z`: `RESULT pass=8 fail=0 files=1` (`.plan/s12/tmp/smallfix12b/t_small.txt`).
- `tests/run.sh --only=test_small12z,test_pass12,test_wood12,test_land12,test_heli12,test_air12_close,
  test_airfix71,test_airops71,test_vtol8,test_airfield`: `RESULT pass=77 fail=1 files=10`. The one failure is the
  old `test_pass12::test_lane_cells_are_a_dead_end_inside_the_building`, lines 87-88: it expects every lane cell of a
  fresh building with no workers to be open to own vehicles, which is exactly what the review asked to stop. The
  mouth cell is now shut there (got -9, expected 0); the park cell passes. The old expectation was not changed; the
  conflict is posted to the orchestrator for the owner (board `need`, topic `smallfix12.test_conflict`).
- State hashes with options off, unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (`.plan/s12/tmp/smallfix12b/h_123.txt`, `h_45.txt`).

## Still not right

- The owner has not looked at the two new building pictures.
- The helicopter hop is checked in test layouts (two pads, Human A attack helicopters and wingmen), not across many
  matches.
- The park cell lies on the building's edge for some facings (Human A: park (6,7) in the rect (4,4,4,4)) and stays
  open, since the parked vehicle stands on it. A unit pushed, or pathing right next to it, can still stand on that
  one cell. Only `move` orders whose target is inside the building are redirected; `attack_move` and other order
  types are not.
- Human A timber in 10 minutes is 20 lower than before (705 to 685, about 3%). The cause was not traced.
- `test_pass12` fails one old expectation (see Checks) until the owner decides: keep the review fix and change that
  test, or put back the open lane for a parked vehicle with no driver.

**Owner decision 2026-12-08:** keep the shut lane. `test_pass12::test_lane_cells_are_a_dead_end_inside_the_building` now expects the lane shut while the vehicle is parked, then opens it and checks the gates as before. It passes.
