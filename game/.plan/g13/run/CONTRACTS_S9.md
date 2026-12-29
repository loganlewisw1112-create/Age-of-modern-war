# Slice 9 "Maglev, shared grid, distant bunkers, close-out": names and rules (s9-plan1, 2026-12-28)

Plan and job list: RUN/tmp/s9-plan1/PLAN.md. Tree: a new branch g13-s9 in a new worktree, made by ORCH.
**Everything here comes from READING. Nothing was run.** [NV] = not even opened, or a guess that a builder must check first.
Trees read: wt3 (slices 3, 6), wt4 (slice 4), wt5 (slice 5), wt7, wt8 (slices 7, 8), all uncommitted states of 2026-12-28. Line numbers move: look a line up again before editing.
`sim/systems/` is left out of paths. Names checked free with `git grep` over TRACKED files of the five trees: maglev13, grid13, far13, yard13, mag_trains13, mag_modules13, mag_heavy13,
mag_art13, maglev_page13, content13_s9, practice13_s9, squads13, g13_maglev_layers, the plan files, view files, car types, order names and event names below. Untracked files were not searched.

## 1. Rule, files, consts
- Match rule `maglev13` (bool in cfg). Needs `network13` and `rail13`. Text: "maglev13 needs network13 and rail13."
- Match rule `grid13` (bool). Needs `network13` and `civil13` (power13 exists only with civil13). Text: "grid13 needs network13 and civil13."
- Match rule `far13` (bool). Needs `network13`. Text: "far13 needs network13." It may change only speed, never a result (section 9).
- Practice rule `practice13_s9`. Needs practice13, maglev13, grid13. Text: "practice13_s9 needs practice13, maglev13 and grid13."
- Air cars need `airwing13`, heavy loads need `strike13`. Without them those orders are refused; the rest works.
- Rule off = no state key, one `has` check per hook, hash equal to the tree before slice 9.

| File | Holds | State key |
|---|---|---|
| content13_s9.gd (C9) | every number, car types, module and price tables, each PROVISIONAL with its anchor | none |
| mag_plan13.gd | pure: speed profile, throat, berth choice, make-up of a train | none |
| yard_plan13.gd | pure: layout from content13/maglev/yard.json, lane graph, routes, blocks | none |
| grid_plan13.gd | pure: `share()` | none |
| maglev13.gd | terminal, track kind, orders, gates, checks | `maglev13` |
| mag_trains13.gd | trains of kind "maglev" (records live in rail13.trains) | none of its own |
| yard13.gd | bays, tables, lanes, vehicles and squads in the hall | inside `maglev13.terminals[b]` |
| mag_modules13.gd | four modules (LOG-05e) | inside `maglev13.terminals[b].mods` |
| mag_heavy13.gd | heavy strip (LOG-05f) | inside `maglev13.terminals[b].heavy` |
| squads13.gd | squads and residents that ride (LOG-05g) | inside the car record |
| mag_attacks13.gd | LOG-05h | inside the terminal record |
| grid13.gd | shared grid (LOG-05i) | `grid13` |
| far13.gd | NET-05 | `far13` |
| practice13_s9.gd | PLAY-09 | none |

- Presentation: art/mag_art13.gd, view/maglev_floor13.gd, view/maglev_yard13.gd, view/maglev_link13.gd, view/grid_view13.gd, hud/maglev_page13.gd, hud/grid_page13.gd.
- Pattern of Rail13: G12 files reach these only through consts, `SimWorld.Network13.Maglev13` and `.Grid13`; no class_name; only `const`, no `static var` in sim files.

## 2. State
All optional sys_state keys; SCHEMA_VERSION stays 4; a missing key means the rule is off. Ints, strings, bools. Ids from `w._new_id()`. Loops over sorted ids.
```
maglev13 {ver 1, terminals {bunker_id: T}, layouts {fid: [{name, cars [type]}]}}      # at most 6 layouts a side
T {bunker, floor_id, owner, hp, held_by -1,
   berths {"A1": -1|train_id, "A2", "BY", "H1", "H2"},         # who stands there or has booked it
   pool {car_type: n},                                          # empty cars that stand in this bunker
   siding {"H1": [car], "H2": [car]},                           # two at most
   tables {"T1": {st "idle"|"to_siding"|"to_track", t, car {}|car}, "T2"},
   bays {"A1:0".."A2:5": {open bool, hold "", job {}|{train, car, dir "in"|"out", left, total, pause}}},
   lanes {block_name: actor_id},                                # section 7
   actors {id: X}, lift {at 0|1, t, load -1|actor_id, on bool},
   mods {"weapons"|"storage"|"air"|"service": M}, heavy {}|H, jobs [{what, left, total, paid {}, pause ""}],
   sub {hp, trip_until, on bool}}
X {id, kind "vehicle"|"squad"|"cart", unit {} | units [], at [milli-tile x, y], way [node], i, goal, wait "", since}
M {hp, on bool, t, load {}, why ""}      H {hp, on, gantry {st, t, load}, spmt {st, t, load}, lift {at, t, load}, tube {st, t, load}, trough {st, t, load}}
Car {type, goods {key: n}, unit {}, craft_id -1, squad [unit], people {}|place}          # people = a Xeno place record
grid13 {ver 1, bunkers {id: {share bool, reserve int, out n, in n, from {id: n}, why ""}}, lines {link_id: {on bool, cool_until, moved n}}}
far13 {ver 1, bunkers {id: {far bool, since}}, books {}}
```
- Tracks: `rail13.tracks[link]` with `kind "maglev"`, plus the optional field `line {hp, done}` (the power line on the trough's side).
- Trains: `rail13.trains[id]` with `kind "maglev"`, plus the optional field `mag {berth, v, block, reserve, prio}`; `v` is the speed in milli-tiles a tick.
  All other fields keep the meaning of trains13.gd. Shipments stay slice 2 records in `net.shipments` with `train` set.
- **Save traps** (var_to_bytes, no JSON step): never hold one dictionary in two places, store ids; the insertion order of keys is part of the hash, so never rebuild a dictionary in another
  order; read every optional field with `.get`.
- **One owner of a thing**: a vehicle in the hall or in a car has left `w.entities` and lives in exactly one `unit` field. An aircraft is NOT copied: its record stays in `air_wing13.crafts`, the car holds `craft_id`.
  Residents are moved with `Evac13.move_group(place, place, n)`; the car holds a real place record.

## 3. Kinds and numbers (content13_s9.gd). Every one PROVISIONAL
| Name | Value | Where from |
|---|---|---|
| STAGE | 10 | decision 6. The floor table says `unlock_stage 8` today: change it to 10 |
| Terminal | 2600 credits, 600 ore, 650 timber, 3000 ticks, power 50 | above the dearest air floor (Wyvern 2000 / 460 / 500, 2400 ticks, 50); timber = credits / 4 |
| Module storage | 1200 / 300 / 300, 1800 ticks, power 15 | air stores 1200 / 320 / 300, 1800 |
| Module weapons | 900 / 220 / 225, 1400, power 10 | rail hub 900 / 220 / 225, 1400 |
| Module air | 1800 / 420 / 450, 2400, power 25 | Seraph floor 1800 / 420 / 450, 2400 |
| Module service | 600 / 140 / 150, 900, power 8 | rail station 600 / 140 / 150 |
| Heavy strip | 3200 / 800 / 800, 3600, power 40 | terminal plus a quarter; no closer anchor |
| Maglev track | 10 ore a tile, 36 ticks a tile, tile_hp 150; taking up rail or maglev gives half the ore back | rail: 5 ore, 24 ticks, 150 hp; the half has no anchor |
| Power line | in the price of the track, hp 100 a tile | no anchor |
| Nose UM-1 | 800 credits, 320 ore, hp 1100 | rail engine 500 / 200, 900 |
| Car, any type | 200 credits, 80 ore, hp 400 | 40 percent of the rail engine, as no closer anchor was read |
| CARS_MAX | 6 behind the nose | LOG-05c |
| Speed | end 240, top 960, gain 12 (milli-tiles a tick; a tick) | 240 = rail; 960 = 4 x rail. Table in PLAN section 6 |
| Pallets | UM-2 holds 26 pallets of 25 goods = 650 | MAGLEV.md, PALLET 25 |
| UM-3, UM-6 | 600 goods | rail freight car 600 |
| UM-4 | 2 vehicles up to 2.9 m wide, 1 wider | width: decision 40, see PLAN G22 |
| UM-5 | 48 soldiers or 72 residents | MAGLEV.md |
| UM-7 / 7B / 7D / 8 | 1 Wyvern / 2 Basilisks / 48 Furies canisters / air ammunition 650 | MAGLEV.md; the 650 is as UM-2 |
| Trains at home | 2 a terminal (A1, A2), 1 heavy | berths |
| BAY_OPEN 20, PALLET 6, VEHICLE 60, SQUAD 4 a soldier, FUEL 6 a 25 goods | ticks | PALLET_TICKS 6 and ALIGHT_GAP 60 of rail; the rest from the lengths of the approved clips at 12 fps |
| TABLE_TICKS | 97 | transfer clip, 58 frames at 12 fps = 4.8 s |
| SWITCH_TICKS | 20 | loop frames .30 to .36 of 4 s are 5 ticks, too short to protect a block; rounded up to a second |
| Grid | turn 5, limit 200 a second a line, reserve 100, cooling 3 + 3, train 15, cool-down 1200 ticks, battery at most 60 a second | POWER_GRID.md |

Car types: `mag_nose`, `mag_supply`, `mag_fuel`, `mag_vehicle`, `mag_troop`, `mag_bulk`, `mag_wyvern`, `mag_basilisk`, `mag_furies`, `mag_air_ammo`. A car is never an entity and never in a global unit table:
new rows there can change every match (`test_hot_state`, 10k hash).

## 4. Orders and refusals
Common order of checks: shape of the fields, rule on, `Network13.common_error` (faction: "Only Modern Human bunkers can do this."), owner, stage, state of the place, price last.
Number fields go into ID_FIELDS; every String and bool field gets its own `is` check BEFORE any int(), bool() or String(). Broken shape: "This order is not valid."

| Order | Fields | Refusals (exact text) |
|---|---|---|
| maglev13_build | building_id, floor_id | "The maglev terminal needs Stage 10." · "The maglev terminal must be the deepest floor." (floor_types13) · "Finish digging this floor first." · "A bunker has only 1 maglev terminal." · clash text · price text |
| maglev13_module | building_id, module, on? | "Build the maglev terminal first." · "This module is already built." · "Another module is being built here." · "Fill in the dug rooms behind the north wall first." |
| rail13_lay (exists) | link_id, kind "maglev" | exists: "Line this link first: a maglev needs a lined tunnel." · exists: "This link already carries rail: beside its road a link takes one kind of track." · new: "Take up the rail first." as its next step · "Both ends need a maglev terminal." |
| maglev13_take_up | link_id | "This link carries no track." · "A train is on this link: wait until it has left." |
| maglev13_train | building_id, cars [type] | "Build the maglev terminal first." · "A train needs one to six cars." · "This terminal already keeps two trains." · "The air wing is not on in this match." |
| maglev13_layout | name, cars, drop? | "You can keep six train layouts." |
| maglev13_send | building_id, to, load {goods, vehicles, crafts, squads}, cars? | "No maglev link leads to %s." · "%s: the line is cut." · "No free train: the next one is back in %s." · "%s has no free bay for that." · "That vehicle is too wide for a car: send it by road." · "This aircraft must stand in its hangar first." |
| maglev13_order | train_id, act "hold" / "go" / "recall" / "home" / "scrap", to? | texts of trains13.gd. Must also work for a train that waits on its way home (fault B2 of slice 4, not to be repeated) |
| maglev13_bay | building_id, bay, open | "A car is being served: the bay shuts when it is done." is a note, not a refusal |
| maglev13_table | building_id, table, car, to | "The siding is full." · "A train is coming in on this track." |
| maglev13_heavy | building_id, act "gantry" / "spmt" / "lift" / "tube" / "auto", unit_id? | "Build the heavy strip first." · "The Serpent Line runs inside one bunker only." · "The launch tube is shut." |
| maglev13_service | building_id, unit_id | "Build the vehicle service point first." |
| maglev13_on | building_id, part, on | none beyond the common ones |
| grid13_set | building_id, share?, reserve? | "The reserve is 0 to 100 percent of the battery." |
| grid13_line | link_id, on | "Only a maglev link carries a power line." |
| grid13_repair | building_id | "The substation is not damaged." |
| network13_send_vehicle (exists) | by "maglev" | as maglev13_send |
| network13_keep / _ship (exist) | by "maglev"? | as today; without `by` the quickest open way is taken |
| evac13_start (exists) | by "maglev"? | "No free train: they walk." is a note, not a refusal |

Nothing waits for ever without words: every held thing carries `reason` or `why`, and the HUD shows it.

## 5. Events (each with owner; a side reads only its own)
Mag13Started, Mag13Built, Mag13ModuleBuilt, Mag13TrackDone, Mag13TakenUp, Mag13TrainMade, Mag13Left, Mag13Arrived, Mag13Held {reason}, Mag13Rerouted, Mag13BayDone, Mag13CarMoved, Mag13Lost,
Mag13Raised (vehicle on the terminal lift), Mag13Heavy {act}, Mag13Trip, Grid13Import {from, n}, Grid13Export, Grid13LineDown, Grid13LineUp, Grid13Short.
Alert texts (POWER_GRID.md): "Importing 50 from Bravo", "Sharing 30", "Grid link down: Bravo substation". One alert for one cut, however many links the substation serves.

## 6. Trains, berths, links
- `Rail13.tick` and `Trains13` hand a train with kind "maglev" to `MagTrains13.step(w, st, t)`. Reused as they are: train record, link lock, shipment accounts, `pose`, `damage`, `loot`, `assets`, `check`.
- A link reaches the terminal by its portal's side: portal x of the other bunker west of ours = west throat, else east; equal x = the smaller link id west. Fixed when the track is laid (`tracks[link].side`), never worked out anew.
  The ramp from the portal's floor down to the terminal is part of the terminal: no length, no order, no price.
- Berth by task: a train with aircraft cars takes A1 (bay 5 is the aircraft crane); vehicles first A2 (two vehicle bays more), then A1; any other the first free of A1, A2; a train that goes through takes BY and never stops;
  H1 and H2 hold cut-off cars only. No berth free: it waits before the switch with "Waiting for a free track in %s."
- Speed: `MagPlan13.next_speed(v, left_milli, held)`: gains 12 a tick to 960, brakes so that it enters the terminal at 240. Always under one tile a tick, so no cell is skipped.
- Power: each running train adds a consumer row of 15 units a second, half in each end's bunker; class "production", but "life" for evacuation trains and for food, water or medicine going to a bunker short of it.
  Without that power the train sets down on its skids and waits: "No power for the line in %s."
- Order of trains for a berth and a link: evacuation, life goods, troops and vehicles, freight; then lower id.
- `Rail13.passes` answers for kind "maglev" too; `Trips13.find_route` stays the one route search. A failed search is kept until `net` changes (link, track or terminal state), not repeated each tick: the worst rail ticks come from it (PLAN section 6).

## 7. The hall is a lane graph, not a Floor11 grid
- Floor11 is 20 x 14 tiles with two bays; the terminal hall is 48 x 29. As with the air floors the table row keeps no Floor11 bays (`bays: []`). A vehicle that comes in by the main lift or leaves by it changes between a Floor11 unit and an actor X at the lift's landing (5.6, 3.0), and nowhere else.
- Nodes and blocks are data (content13/maglev/yard.json, made from docs/g13/maglev/layout_v7.json by a tool; metres / 4). Blocks: each bay apron, each ramp (one way at a time), underpass W and E (two lanes), crossovers W, M, E, service point, terminal lift, aircraft crossing.
- **No lane node lies on a track.** The only ways over A1 and A2 are the underpasses; the aircraft crossing (f 126 to 146) is opened to the cart only while its block is held and no train has A1 booked within its braking way.
- An actor holds its block and books the next one; blocks are asked for in ascending block order inside a ramp and underpass pair, so two actors cannot wait for each other. After 600 ticks of waiting `yard13` lists it in `check()` as stuck.
- A driver never leaves the hall by itself: no free place at the goal = it stays in its bay with a reason.

## 8. Modules, heavy strip, tubes
- Storage: 35 cells plus high-bay; goods there are the bunker's stock (Stock13 capacity), never a second account. Weapons lift room: one more stop of `air_stores13`'s shared lift, no second lift.
- Small and big tube are lanes of slice 5: `AirTube13.add_lane(w, bunker, "maglev_small" / "maglev_big", words)`, `book(..., {"lane": name})`. The bunker record exists there without a central tube (bottom -1).
- Shafts: all four `rises` are kept free from the day the terminal is built, so a later module always fits. **`small_launch_tube` must move**: its rect [24, -11, 4.5, 4.5] cuts `seraph_tube` [20.5, -9, 7.5, 8] and neither `clash` nor the stack tool compares shaft with shaft.
  New rect for the floors above: [24, -13.5, 4.5, 4.5] (the tube leans 10 m north in the rock above the terminal's roof; the approved floor picture does not change). A new check in `clash` compares rising shafts with each other.
- Heavy: the Anvil and the Juggernaut are ordinary units (`e.anvil13`, `e.jugg13`), so they move as whole `unit` dictionaries like any vehicle. Their systems (`Anvil13.begin`, `Jugg13.begin`) must not find them while they are below: they are out of `w.entities`, but `anvil13.ids` and the yard's `ships` still name them.
  Entry points to add in slice 8's files: `Anvil13.take_below(w, id) -> Dictionary`, `Anvil13.come_up(w, unit, at)`, the same two in Jugg13 (its hangar already does both: `_store`, `_back`).
- Aircraft: `AirWing13.move_craft(w, craft_id, to_floor_id) -> String` is a new entry point in air_wing13.gd, built on `_move_home`; state "stowed" only; new craft state "car" is listed in `BELOW`.

## 9. Shared grid and far bunkers
- `GridPlan13.share(rows, lines) -> {sent, got, by_class, line_use}` is pure integers. rows = [{id, need {life, defense, production}, make, battery, reserve, rate}], lines = [{a, b, limit}]. Rules as POWER_GRID.md: own needs, own reserve, spare; classes life, defense, production over ALL bunkers; 5 units a turn in id order; donor with the fewest links, then the lowest id.
- `Grid13.step` runs once per GRID_TICKS **before** the bunkers' own `_step`: first every bunker's needs and make are read, then shared, then each `_step` gets one more source `{"id": "grid", "backup": false, "output": got}` and one more consumer row `{"cls", "load": sent, "type": "grid"}` that is never cut. Tick order in power13 therefore becomes two passes; with grid13 off the old single pass stays, line for line.
- Reserve in play: max(100, 50 percent of store_max) (`DEFENSE_RESERVE_PCT`), changed by grid13_set. From the battery at most 60 a second. Emergency generators are backup and are never shared. The surface feed counts as the bunker's own make. Imports never charge a battery.
- power13 feeds a room whole or not at all; the grid counts units. A room that gets 10 of 30 stays off and the page says "10 of 30".
- A captured or wrecked terminal, a cut line, or a line in its cool-down ends sharing on those links only. The captor gets nothing.
- `Far13`: a bunker is far when for 600 ticks no enemy was seen in it or near it and no order touched it. This depends on sim state ONLY, never on what the player looks at (replays, saves and two players would part). Far means: people13 and yard steps are summed over their period instead of done one by one, with the same result to the unit. A bunker comes back at once on a raid, an order or an arrival.

## 10. Hook lines in shared files (all made by job S9-1, with empty bodies, so later jobs never touch these files)
| File | Line |
|---|---|
| sim/world.gd | COMMANDS rows of section 4; bool rules `maglev13`, `grid13`, `far13`, `practice13_s9`; needs-texts; setup after Rail13 and Power13; practice call |
| network13.gd | consts Maglev13, Grid13, Far13; tick after Signature13; on_entrance_destroyed before Rail13's line; count_check; add_transit_population |
| rail13.gd | `lay_error`, `_track_done`, `passes`, `serves`, `assets`, `page`, `check`, `rider_units`: branch on kind "maglev" |
| trains13.gd | `tick`, `order_error`, `damage`, `pose`: hand over to MagTrains13 |
| content13_s4.gd | KINDS row "maglev", CARS rows |
| freight13.gd | `by`, order of priorities |
| power13.gd | `sources`, `consumers`, two passes |
| evac13.gd, people13.gd | riders on trains in the head count |
| floor_types13.gd | stage 10, price from C9, new rect of the small tube, shaft against shaft |
| understrike11.gd | survey and dig below refused: "The maglev terminal must stay the deepest floor." |
| air_wing13.gd, air_tube13.gd, air_stores13.gd | move_craft; two lanes; one more stop |
| anvil13.gd, jugg13.gd | take_below, come_up |
| attacks13.gd, raids13.gd | target kinds "throat", "line", "substation", "terminal" |
| presentation: under_floor_view.gd, full_floor_view13.gd, bunker_hud.gd, hud.gd, bunker_stack.gd, network_page13.gd, match_view.gd | page tab, floor buttons, alerts, `MaglevFloor13.uses`, pan and jump calls |

## 11. View
- The sim runs in its own thread. The view reads only what was taken between two steps: `MaglevFloor13.read(w)` and `GridView13.read(w)` are called with the world at rest (pattern air_floor13.read, called from the hand-over); the surface side goes through `RenderSnap.register_g71("maglev13", ...)`. Rows are fresh plain dictionaries, no references into the world.
- No static table may fill while a match runs (`test_b328_no_static_query_state`); its file list must gain every `_s9.gd` and `mag_*`, `grid*`, `yard*`, `far*` file (fault F8 of slice 4's review: `_s4.gd` files were not looked at).
- The picture is the state: no train in the berth = empty trough; no vehicle = empty ramp. Idle machines stand in their rest position.
- Pan: eased; edge scroll, middle drag, arrows, five jumps (West bays, Aircraft crane, Yard, Terminal lift, Heavy strip), overview map in the bottom card. Alerts carry `floor_id` and `at`. The view's place is never in the sim and never in a save.
- Loops keep their clock off screen: phase = ticks since the actor's own start, not frames drawn.
- Pictures: `mag_art13.gd` on the pattern of air_art13.gd (chunks of 16 frames, tiles of 32, decode on workers, 4 MB landed a tick). It shares ONE budget with air_art13 (128 MB): only one bunker floor is on screen. Nothing is read before a maglev floor or link is opened.

## 12. Hash, save, faction, stage
- All rules off: `hash5` equal to the tree before slice 9 on 5 seeds, and the same tick time. Only `grid13` on with no maglev link: power13 state equal to grid13 off.
- Saves at each of these moments, loaded and run on beside the match that was NOT loaded (the test of slice 4 compared two loaded matches, F2): mid-trip, mid-switch-throw, mid-table, mid-lift, mid-launch in either tube, mid-share, during a cool-down, far and near.
- FCT-S9: every order of section 4 is refused for other factions, for a captured bunker, for one placed by the editor, from an old save, at every difficulty. A captured terminal does nothing: no trains, no sharing.
- Stage 10 for the terminal, its modules, its trains and the track kind. Below it: "The maglev terminal needs Stage 10."

## 14. Corrections after job P1 (ORCH, 2026-12-28)
- Pure rules are committed (005af1cc4); signatures: board fact `s9.p1.final`. Grid lines carry an `id` (the link id).
- UM-4: the "2 vehicles up to 2.9 m wide" is replaced by: at most 3700 mm wide, 3600 mm high, two of at most 8500 mm or one of at most 12000 mm.
- Main battle tank (4.0 m), bridge layer and aerostat are too wide, five vehicles too high: the order is refused with that reason and the page names the road or the heavy strip instead. To be told to the owner with slice 9.
- One aircraft car a train. Lanes, ramps and underpasses are one way. No road reaches the heavy strip across BY: S5 must use the lift or the crossing in the layout, or post a need.
- `MOVING_MAX` 7 stays: it is what makes a deadlock impossible.
