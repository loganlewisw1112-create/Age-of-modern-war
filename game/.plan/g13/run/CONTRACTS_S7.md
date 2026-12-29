# Slice 7 "Designs, borer branches, blueprints, templates, reorganization": names and rules (s7-plan2, 2026-12-25)

Tree: branch g13-s7 in G13_Dev/wt7, after slices 4, 5, 6 and 8 are merged into it. Plan and job list: RUN/tmp/s7-plan2/PLAN.md.
`sim/systems/` is left out of paths; world.gd, render_snap.gd and save_system.gd lie in `sim/`. Line numbers are **wt4 (slice 4 committed, a1737c6e9)** unless marked wt7 (main, slices 1 to 3).
Four slices still move them: find the place by the function name, the number is only a help.
**[NV]** = NOT VERIFIED: not opened or not found; the reason stands beside it. Without the mark the place was opened by reading. Nothing was run.
Name check, exact words in sim, presentation, tests, tools and content of wt3, wt4, wt5, wt7, wt8: every new file, class, order, event and test name below is free. Two names were
taken and are not used: `hull13` (jam13, trips13) and the alias `C7` (engineer7 and others); the alias of the number table is `CS7`.
All numbers are PROVISIONAL. **20 ticks are one second** (world.gd:8 `DT := 1.0 / 20.0`).

## 0. Decisions that already stand
- Row 8 (G13_SCOPE.md:461): slot packages on existing bases; save, produce and retrofit all in G13; customization is optional; other factions and modular tech are G14.
- Row 20 (:473): one upgrade branch for each of the twelve borers. No new hulls (VEH-01: those are G16).
- FULL_FLOORS.md section 7: the small Workshop refits one vehicle at a time, the full Workshop up to four; the Leviathan takes bays 3 and 4; the wash bay is look only.
- The approved looks never change. A package is a separate picture on top. New art is marked "ART DIRECTOR PASS - OWNER REVIEW PENDING".

## 1. Rule, files, classes
- Match rule `design13` (bool). Needs `network13`: "design13 needs network13." Practice rule `practice13_s7`: "practice13_s7 needs practice13 and design13." Uses rail13, civil13, finds13, strike13, airwing13, land when they are on, needs none of them.
- Off = no state key, every hook is one `has` or `is_empty` check, hashes as before the slice.

| File | Class const in SimWorld or Network13 | Holds | State |
|---|---|---|---|
| content13_s7.gd | alias CS7 | every number: HULLS, PACKS, BRANCHES, PART_ORDERS, BUILT_IN, TEMPLATES, REORG | none |
| design13.gd | SimWorld.Design13 | saved designs, legality, price, value functions, fitting | sys_state.design13, unit.design13, unit.d13mv |
| retrofit13.gd | SimWorld.Retrofit13 | refit jobs in the Workshops | sys_state.retrofit13 |
| blueprint13.gd | SimWorld.Blueprint13 | copy, check, ordered building of bunkers, built-in underground templates | sys_state.blueprint13 |
| template13.gd | SimWorld.Template13 | surface templates: sites, check, jobs on Fortify's lines | keys `tpl13` on a line of Fortify's state |
| reorg13.gd | SimWorld.Reorg13 | split, merge, transfer, company refit, `in_bunker` | sys_state.reorg13 (refit jobs only), company.line13 |
| practice13_s7.gd | - | PLAY-07 setup and script | network13.practice.s7 |
| presentation/hud/design_page13.gd, blueprint_page13.gd, template_page13.gd, reorg_page13.gd | - | screens | none |
| presentation/view/package_look13.gd | - | finds the overlay for a unit's packages; shared by map, bunker floors and cards | cache only |
| presentation/view/template_view13.gd | - | ghosts and lanes of a template preview | none |

- G12 files reach G13 only through `SimWorld.<Name>` (rule in network13.gd:6). The first job adds ALL world.gd lines: consts (:18-23), COMMANDS rows (:234-243), rule list and needs texts (:539-549), setup, practice, tick; and stubs for all files, so no later job touches world.gd.
- Orders are routed in Network13.validate_command (network13.gd:276) by a new list DESIGN_COMMANDS beside LINK_COMMANDS (:27). ID_FIELDS (:272) gets `design_id`, `blueprint_id`, `job_id`, `company_id`, `to_company`, `platoon_id`. `name`, `base`, `template`, `slot` need a String check, `packs` a Dictionary check, `skip`, `platoons`, `unit_ids` an Array check with a number check per entry, `now` and `undo` an `is bool` check, all before int().
- common_error (:254) already refuses other factions and foreign bunkers. reorg13_* and template13_* have no bunker: they check `faction_def == human_a` themselves.
- Tick order inside Network13.tick (:317), after Raids13 and the slice 4 to 6 ticks: Retrofit13, Blueprint13, Reorg13. Templates have no tick of their own (Fortify.tick runs them).

## 2. State (ints, strings, bools; optional keys; SCHEMA_VERSION stays 4)
```
sys_state.design13   {ver 1, next, n_sight, sides {fid {did {id, name, base, packs {slot: pid}, v}}}}
unit.design13        {id, name, packs {slot: pid}, paid {credits, salvage, ore}}       only on a vehicle with at least one package; no key = standard
unit.d13mv           float factor beside b13mv (morale.gd:337); absent = 1.0
sys_state.retrofit13 {ver 1, jobs {uid {id: uid, owner, bunker, floor, packs, name, did, cost, paid, ticks, left, phase "wait"|"work", why, group}}}
sys_state.blueprint13 {ver 1, next, sides {fid {bid {id, name, v, parts [..]}}}, jobs {bunker_id {id, owner, bid, name, parts [..], state [..], at, why, mode "now"|"plan"}}}
part                 {n, kind "floor"|"room"|"full"|"wing"|"corridor"|"gallery"|"stair", floor (1 = B1), type, x, y, x2, y2, needs [n]}   only the keys its kind uses
Fortify line         + tpl13 {id, name, origin, rot, sizes, undo_ids}
sys_state.reorg13    {ver 1, next, jobs {jid {id, owner, company, bunker, did, back, members {uid phase}, done, lost, why}}}
company.line13       [{tick, what "split"|"merge"|"transfer", other, n}]   the last 12
```
- A unit's own copy of its packages is what counts. Deleting or changing a saved design changes no vehicle.
- unit.design13 travels with the unit dictionary: into bunkers, lifts, links (trip.unit), on carriers and trains, back to the map. Nothing is looked up in the design list.
- Copies are written with duplicate(true): a dictionary shared by two units splits on load and breaks the equal hash.
- At most 24 designs and 12 blueprints a side. Names 1 to 24 printable characters.
- **Between matches: nothing is kept.** The scope says "match state" (VEH-01); export and Workshop sharing are G18. `Design13.import_error(data)` and `Blueprint13.import_error(data)` exist and are tested, because U3-19 asks that imported data with foreign faction, unknown package, unknown field version or free building is refused; no screen calls them.

## 3. Hull classes, slots, packages
Bases: `CS7.HULLS`. 62 Human A vehicle definitions exist in the data: 12 borers, the carrier and 49 others. Of the 49, seven cannot take packages: g7_cn_barrier, g7_cn_sentry (do not move), g7_cns_aegis, _bastion, _breaker, _purifier (armoured suits), a_paladin (soldier with shield). That leaves **42 ground vehicles + 1 carrier + 12 borers = 55 bases**.

| Class | Bases | Slots |
|---|---|---|
| armoured (14) | mbt, ifv, a_old_tank, a_laser_tank, a_spaag, a_guided_arty, a_sp_howitzer, a_g71_breacher, a_g71_flame_tank, g71_hunter_tank, a_apc, a_cg_apc, g7_cn_strike_apc, g7_op_tactical_apc | armour, top, drive, systems; `front` too on mbt, ifv, a_old_tank, a_laser_tank, g71_hunter_tank, a_apc, g7_cn_strike_apc, g7_op_tactical_apc |
| truck (14) | a_aerostat, a_ambulance, a_bridge_layer, a_cg_suit_cage_truck, a_cg_ward_coach, a_command_vehicle, a_ew_truck, a_g71_mlrs, a_loiter_truck, a_mine_clearer, a_mlrs, a_recon_car, a_timber_harwarder, logistics_truck | armour (plates only), drive, systems |
| inside (14 + carrier) | a_ugv, g71_ugv_mg, g71_purge_bot, g71_robot_mule, a_packhorse, a_rampart, g8_cargo_carrier, a_cg_exo_mule, a_cg_ghost_runner, a_cg_net_ugv, a_cg_seismic_crawler, a_g71_drone_ambulance, a_g71_heavy_mech, a_g71_light_mech, a_g13_carrier | drive, systems (nothing visible) |
| borer (12) | a_mb_* | branch (its own only, visible), drive, systems |

Slice 6 (a_g13_splitter, a_g13_cask, a_g13_ejector) and slice 8 (nine a_ugv_*, a_juggernaut, a_anvil_fuel_robot, a_anvil_repair_mite) join class `inside` with one line each when they are on main. The slice 8 robots keep their own fixed weapon variants and levels: a package never changes a weapon.
A vehicle without a recipe (11 of the 42: breacher, drone ambulance, flame tank, g71_mlrs, hunter tank, purge bot, robot mule, ugv_mg, strike APC, tactical APC, cargo carrier) can be refitted, not built.

Packages (`CS7.PACKS`). Effects are factors in percent; the armour class never changes, because every damage rule reads it from the definition.

| Id (name shown) | Slot | Effect in the simulation | Price credits/salvage/ore | Ticks | Seen on the sprite | Size it adds, cm (width, length, height) | Anchor |
|---|---|---|---|---|---|---|---|
| plates (Armour Plates) | armour | damage taken 88 %, speed 94 % | 140/60/30 | 300 | bolted plates on hull sides and turret cheeks | 24, 0, 0 | depth upgrade "applique" 0.85 for a whole side at 250; loadout "plates" 0.75 at speed 0.85 |
| slat (Slat Cage) | armour | guided and rocket hits 70 %, speed 97 % | 80/50/0 | 200 | bar cage around the sides and rear | 50, 30, 0 | weld shop slat 60/40 |
| mast (Sensor Mast) | top | sight +2 tiles | 120/40/20 | 240 | folding mast with sensor head | 0, 0, 10 (folded) | sight 9 of the mbt |
| cage (Roof Cage) | top | hits from the air 70 % | 90/50/0 | 200 | grid roof on posts over the turret | 0, 0, 40 | slat |
| nose (Nose Armour) | front | hits from the front 85 %, speed 97 % | 110/50/20 | 200 | thick block across the bow | 0, 45, 0 | plates |
| engine (Uprated Engine) | drive | speed 112 % | 160/40/40 | 360 | nothing | - | doctrine vehicle speed 1.10 |
| springs (Reinforced Springs) | drive | takes away the speed loss of the other packages | 90/30/20 | 240 | nothing | - | - |
| optics (Better Optics) | systems | accuracy 108 % (armed bases only) | 120/30/30 | 240 | nothing | - | depth upgrade "thermals" 1.10 at 200 for a whole side |
| field_kit (Field Repair Kit) | systems | repairs itself after 200 ticks without moving or being hit: 1 % of full strength per 40 ticks, up to 60 %; pays salvage as the repair order does (rules.repair.salvage_per_100hp 20) | 100/50/10 | 200 | nothing | - | repair.gd:245 |
| quiet (Quiet Running) | drive, borers only | Signature13.reach one tile less, never below 3 (Needle and Phantom stay the quietest at 2) | 120/30/40 | 240 | nothing | - | signature13 REACH; offered only with rail13 |

Rules of combining (Design13 is the only place):
1. One package a slot. Products of percents, rounded once at the end like damage (snappedf in Damage).
2. **No double counting with G12's side-wide vehicle upgrades** (depth12.gd: applique, thermals; only with cfg.depth): the better of package and side upgrade counts. `Design13.damage_mult` returns `min(own, side) / side`, `accuracy_mult` returns `max(own, side) / side`; the side's factor is still applied at combat.gd:1048 and :2065 (wt7).
3. Slat: a weapon counts as guided or rocket when `s.guided` is true or `s.salvo > 1` (the test counterdrone.gd:148-157 uses). [NV] how a single unguided launcher (RPG) is marked was not found: job 1 looks and writes it into CS7.
4. Roof cage: the shooter's definition has `is_air`. Nose: `Damage.hit_side(src.pos, t) == "front"` (damage.gd:55).
5. Price of a design = base recipe + packages. Packages use no timber (scope: units never do).

## 4. The twelve borer branches (`CS7.BRANCHES`; slot `branch`; VEH-03)
Each branch raises ONE field that the borer already has. No two branches touch the same field, none gives a field the borer lacks: test_branch13 proves both from the tables. Price 40 % of the borer's credits and ore rounded to 10; ticks 50 % of its build time.

| Borer | Branch | Field and change | Where it acts (wt4) | Why it stays itself | What one sees |
|---|---|---|---|---|---|
| Wraith MB-01 | Deep Echo | survey_ticks 200 to 400 | understrike11 :489 via _borer_support | still only surveys and carries four | second folded sounding arm along the back |
| Needle MB-02 | Long Ear | raid_warning 60 to 100 | _raid_warning :671 | still cannot bore or carry | longer probe rack with six rods |
| Viper MB-03 | Quick Fang | bore_ticks 85 to 70 | bore_exit :462-480 | infantry exits only; the Striker's 60 stays the fastest | second ring of cutter teeth behind the head |
| Delver MB-04 | Hard Bite | hard_rock_work 1 to 2 | :605 | deep rock and any-rock digging stay the Titan's | collar of heavy disc cutters |
| Badger MB-05 | Full Squad Hold | seats 8 to 12 | cargo_slots, transport.gd:349 | assault carrier; no vehicle aboard | raised troop roof, two more hatches |
| Striker MB-06 | Hot Swap | cooldown after a bore 600 to 400 | :476-481 | bore time stays 60 | spare cutter cassette and cooling fins at the rear |
| Watchdog MB-07 | Crossfire | raid_guns 2 to 3 | _parked_support :659, used at :815 | raid_defence stays 1, still no bore | ammunition box and gun shield on the station |
| Ironclad MB-08 | Ram Prow | full strength 120 % | max_hp at fitting | wide exit and hold unchanged | thick armoured collar behind the cutter |
| Titan MB-09 | Roof Master | shoring_discount 50 to 75 | works11 shoring_cost :453 | digging speed unchanged | rack of rock bolts and roof shields |
| Leviathan MB-10 | Second Shift | gallery and vehicle link tile time 80 % | links13 _tick_bore :383, works11 gallery tiles | only it digs vehicle galleries | second muck conveyor on the last segment |
| Phantom MB-11 | Far Reach | chosen exit 14 to 20 tiles away | understrike11 :401 and hud.gd:1292 | four soldiers, one chosen exit | navigation dome and coil on the tail |
| Atlas MB-12 | Continuous Liner | Line Link tile time 75 % | links13 _tick_lining :444 | only it lines links | second ring segment magazine |

- One reading function: `Design13.support(unit, benefit, base) -> int` inside _borer_support (:647), _parked_support (:659) and the excavation readout (:635); `Design13.value(unit, field, base) -> int` for bore_ticks, cooldown, seats, exit range; `Design13.tile_ticks(w, unit_id, base) -> int` for links and galleries. All return `base` when the unit has no design13.
- A damaged part (borer_parts13, slice 4) still takes the whole benefit away: the lost() check stands before the reading and stays there.
- The motion rules of MOTION12 hold: the spinning cutter layer (`spin12`) is not touched; a branch picture that would lie over the cutter disc is cut out there.

## 5. Orders (all: type, issuer). Refusals are full sentences; the first match wins
| Order | Fields | Refusals in this order, after the common ones |
|---|---|---|
| design13_save | name, base, packs, design_id (optional: change) | "Give the design a name of 1 to 24 letters." / "This vehicle cannot take packages." / "The <name> has no <slot> place." / "Unknown package." / "The <package> does not fit the <name>." / "Choose at least one package." / "You already have a design with that name." / "You can keep 24 designs. Delete one first." |
| design13_rename | design_id, name | "That design is gone." + the name texts |
| design13_delete | design_id | "That design is gone." |
| queue_unit (existing) | + design_id (optional) | after its own checks: "That design is gone." / "This design is for the <base>." / price through the same call that checks the recipe, with the packages added |
| retrofit13_order | building_id, vehicle_id, design_id or packs ({} = back to standard) | "Choose a vehicle in this bunker." / "This bunker has no Workshop." / "This vehicle cannot take packages." / slot texts / "The <name> already has these packages." / "The <name> is already being refitted." / "The <name> is on a trip." / "The <name> is boring." / "The <name> is in the reaction force: take it off first." |
| retrofit13_cancel | building_id, vehicle_id | "That vehicle is not being refitted." |
| blueprint13_copy | building_id, name | name texts / "You can keep 12 blueprints. Delete one first." / "This bunker has nothing to copy yet." |
| blueprint13_delete | blueprint_id | "That blueprint is gone." / "A built-in blueprint cannot be deleted." |
| blueprint13_go | building_id, blueprint_id, skip [n], now bool | "That blueprint is gone." / "This bunker already follows a plan. Cancel it first." / "Nothing of this blueprint can be built here." |
| blueprint13_change | building_id, skip [n], now bool | "This bunker follows no plan." |
| blueprint13_cancel | building_id | "This bunker follows no plan." |
| template13_place | template, origin, rot 0 to 3, unit_ids, skip [n] | "Only work crews can build a template." / "Unknown template." / Template13.check's first reason when nothing at all can be built |
| template13_cancel | job_id, undo bool | "That template is finished or gone." |
| reorg13_split | company_id, platoons [gid], name | "That is not one of your companies." / "The company must keep at least one platoon." / "Choose at least one platoon of this company." / "No lieutenant or soldier of these platoons can take command." / "<Platoon> is on a mission: cancel it first." / "The company is confused. Wait until its new captain has taken over." |
| reorg13_merge | company_id, to_company | "Choose two different companies." / "Together they would have <n> elements; <max> are allowed." / mission and confusion texts / "The army would have only one company left: disband it first." |
| reorg13_transfer | platoon_id, to_company | "The platoon already belongs there." / "The company would have no platoon left: merge the companies instead." / size and mission texts |
| reorg13_refit | company_id, building_id, design_id, back bool | "Choose a bunker with a Workshop." / "No vehicle of this company is a <base>." / "This company is already being refitted." |
| reorg13_cancel | job_id | "That refit is finished or gone." |

Editor, old saves, difficulty presets, captured buildings and practice setups go through the same functions (`Design13.legal(w, fid, base, packs)`); a unit that changes hands loses nothing visible, but a side that is not Human A gets base values (`Design13.active(w, unit)` asks the owner's faction).

## 6. Events (all carry owners [fid]; bunker events also building_id)
Design13Saved, Design13Deleted, Retrofit13Queued, Retrofit13Started, Retrofit13Paused {why}, Retrofit13Done {vehicle_id, name}, Retrofit13Cancelled {refund}, Retrofit13Lost {paid}, Blueprint13Copied, Blueprint13Started, Blueprint13PartDone {n}, Blueprint13Waits {n, why}, Blueprint13Done {built, skipped}, Template13Placed, Template13Waits, Template13Done, Reorg13Done {what, from, to, n}, Reorg13RefitDone {refitted, lost, skipped}.

## 7. Simulation rules
### 7.1 Building a design
`Production.validate/apply queue_unit`: the entry gets `design {name, packs, did}` as a copy and `paid` holds base + packages together. Build time = recipe + half the packages' ticks (fitted on the line). Cancel gives everything back, as today. `_complete` calls `Design13.fit(w, unit, packs, name, did, price)`. Works at Motor Pools and in the bunker Workshop alike.
### 7.2 Fitting
`Design13.fit` writes unit.design13, sets max_hp from the definition (hp keeps its share), sets or erases d13mv, counts n_sight, calls HotState.touch and erases the cache key g6_hooks_mask, as loadouts.gd does after a change. An empty packs erases the keys completely: the unit then hashes like one that never had any.
### 7.3 Refit in a Workshop
1. The order works for any own vehicle in the bunker. In the full Workshop the vehicle joins `room.queue13` through FullFloor13.queue_repair and moves to a bay by the existing rule; in the small Workshop it is ordered to that floor by `understrike_order`. The Leviathan needs two bays (its size does that already).
2. Work starts when `Retrofit13.why(w, entrance, floor, unit) == ""`: it asks `Understrike11.repair_why` (:248; room, power, fit-out, switched off, floor secure, in a bay, not boring) and adds: not moving, not on Hold, and in the small Workshop no other job at work. The full Workshop works on up to four.
3. **The price is paid when work starts**, by Stock13.spend_at (:195) from this bunker's own stock first. Too little: the job waits with can_spend_at's sentence. Waiting costs nothing.
4. Ticks: sum of the NEW packages; taking a package off costs a quarter of its ticks and gives nothing back. FullFloor13.repair_mult (150 % in the full Workshop) applies.
5. The old packages stay until the job is done; then the change happens in one tick.
6. No repair and refit at the same time: repair_why returns "No repairs: this vehicle is being refitted".
7. While at work the vehicle is `Network13.busy` (:219 gets one line), so Jam13._fixed (:438) leaves it alone; an order to leave is refused with "The <name> is being refitted. Cancel the refit first." No order key is written, so Trips13.G13_KEYS (:1490) stays as it is.
8. Cancel: waiting = nothing paid; at work = paid x left / ticks, rounded down.

| What happens | Result |
|---|---|
| Raid on the floor, floor held by the enemy | paused, "No repairs: this floor is not secure" shown as the reason; progress and price kept; goes on when the floor is secure |
| Bunker cut off, entrance shut | work goes on; a waiting job pays only from this bunker's stock and says what is missing |
| Power lost, Workshop switched off or being fitted out | paused with that reason, progress kept |
| Workshop room removed or floor lost | job ends, the unused share of the price returns by rule 8 |
| Vehicle destroyed on the floor | job ends, price lost, Retrofit13Lost names the amount |
| Entrance destroyed | everything inside dies as today (:1449); jobs and plan of this bunker are erased, Retrofit13Lost |
| Bunker changes hands | jobs are dropped as rule R14 drops a lining (links13 :447); price lost |

### 7.4 Carriers, trains, links
Content13.fits_carrier (content13.gd:141) knows only the definition. New `Design13.fits_carrier(unit)`: measured size + the size the packages add, against CARRY_LIMITS 3.7 x 10.0 x 3.3 m; asked at trips13.gd:5106 (`CARRY_FITS.has(v.def)`) and in the list of freight_page13.gd:384. Trains: content13_s4.gd:97 gauge_error (4.0 x 12.0 x 3.6 m), called at trains13.gd:351, gets the unit's added size the same way. With plates these still fit: a_command_vehicle (3.68 m wide), a_g71_flame_tank, a_mlrs, a_guided_arty, a_old_tank, a_recon_car, g71_hunter_tank, ifv, logistics_truck; these no longer: a_apc (3.68 + 0.24), a_g71_breacher, a_g71_mlrs, a_mine_clearer. On a train the mbt (4.00 m wide) no longer fits with plates or slats, the APC does with plates. Of the 16 vehicles that ride the carrier only the drone ambulance, the purge bot and the cargo carrier are narrow enough for a slat cage, and those three have no place for one: whoever fits slats gives up the carrier. The design page says so before saving. Driving through a link by itself is not limited by packages.
### 7.5 Blueprints
- **Copied:** dug floors, room type of each floor, full floor yes or no, wings, corridors, galleries, stairways. **Not copied:** links, portals, stock, vehicles, people, guards, standing orders, switches, raid damage, finds and chambers, unfinished work.
- `Blueprint13.check(w, entrance, blueprint, skip) -> {parts [{n, state, why, cost, seconds}], cost, missing}` is pure. It asks the existing functions with the ground of the TARGET: rock_at (:54), excavation_cost (:226), UnderstrikeWorks11.plan, FullFloor13.upgrade_error, the build_room checks, FloorTypes13.clash. States: `ready`, `later` (needs a part before it, a survey, a Leviathan, a stage or stock), `there` (already so), `no` (cannot be built here, with the sentence of the check).
- Parts below a `no` part become `no` with "Needs part <n>". Nothing is moved to another place silently: the player leaves parts out or builds them by hand.
- `CS7.PART_ORDERS`: floor = understrike_expand_floor, room = understrike_build_room, full = network13_upgrade_floor, wing, corridor, gallery, stair = understrike_plan; a needed survey = understrike_survey_sector. A room type without a row (hub, hangars, lab additions) is `no`: "This floor is built by hand." [NV: the build orders of slices 5 and 6 were not opened.]
- The job issues the next ready part as a normal order through SimWorld's normal validate and apply, one at a time per bunker, only when the last one is finished. Each order pays for itself at that moment and is refunded by its own cancel rule, so a plan holds no money and cannot make any. `now` false = the plan is stored and shown, nothing is ordered (Plan Only).
- It stops and asks for: shoring a fault (understrike_work_decision stays the player's), any part whose price rose by more than 25 % against the preview. It never reorders the player's own work and never builds over it.
- Cancel stops the plan; work already begun goes on as a normal work.
- Built in and read only (`CS7.BUILT_IN`): "Underground Works" (B1 Workshop full, B2 Storage full, B3 Utility with a corridor and a wing) and "Underground Fortress" (B1 Security full, B2 Barracks, B3 Storage, a second stairway B1 to B2).
### 7.6 Surface templates
Facts: G12 has no buildable roads and no power lines. ROAD is map ground (construction.gd:182 refuses building on it) and only cn_facility.gd:483-503 paves. Power is one number a side; a generator gives 100. So a template keeps lanes FREE instead of building roads, never covers a road, and brings enough generators for itself.

| Template | Size | Buildings in building order | Sum credits/salvage/ore (timber comes on top by w.cost_of) | Power |
|---|---|---|---|---|
| works_yard "Works Yard" | 14 x 12, one lane 2 wide across, one down to the bunker | generator x2, depot, refinery, motor_pool, a_repair_bay, guard_tower x2 | 2350/1060/260 | +200 -115 = +85 |
| ring_fort "Ring Fort" | 15 x 15 around the entrance, two gates 2 wide | generator, a_t7_hmg_nest x2, a_t7_autocannon x2, a_wall_tower x4, a_gate x4, a_wall x48 | 2690/1100/140 | +100 -40 = +60 |

Steps, in the order of PROCEDURAL_WORLD_AND_ENGINEERING.md:15:
1. `Template13.sites(w, fid, template, around) -> [{origin, rot, score, blocked}]`: origins in rings 0 to 10 around the chosen point, each with four rotations, ascending; at most 400 places, no random source; the best three are offered.
2. `Template13.check(w, fid, template, origin, rot, skip) -> {parts [{n, def, cell, state, why, cost}], lanes_ok, cost, power, why}`: Construction.placement_error (construction.gd:135, wt7) for every building, which already holds land use (Timber12.gate_place), terrain, shore, exploration, stage, tech and the 20 tiles build range; then no overlap inside the template; lanes free of buildings and deposits; every building touches a lane; the lanes reach open ground (a bounded flood fill); the entrance's own door and landing stay free.
3. Rank: fewest blocked parts, then distance, then ring order.
4. Preview with ghosts, price, power, reasons. The player moves, turns, leaves parts out. **Until Confirm nothing is in the simulation, so undo is Escape.**
5. template13_place checks again and writes ONE line into Fortify's state with `tpl13`. Fortify's crews already build queued cells in order, pay each at its start, wait when money is short, help each other and leave when told (fortify.gd:368-470, wt7). Three hooks there: `_reserved` counts the whole footprint; `_next_job` waits instead of skipping when the reason is a building of the same template that is still being built; the end event is Template13Done.
6. template13_cancel: parts not begun disappear. `undo` true also cancels the unfinished foundations by cancel_building (full price back below REFUND_FULL_BELOW, half above). Finished buildings stay.
### 7.7 Reorganization
What exists: companies.gd trains, forms armies, refills; **split, merge, transfer and refit do not exist**. `form_from_units` (:916, wt7) makes officers for nothing and is for the editor only: never call it here.
- Split: the chosen platoons with their elements, refill entries (with their `paid` and `progress`) and losses-by-element move to a new company id. The captain is the first living lieutenant of those platoons, else the first living soldier, by the steps of _promote (:1154) without confusion and morale loss. No unit is created. If the old company is in an army with fewer than four companies the new one joins it, else it is independent.
- Merge: everything moves to `to_company`; the second captain becomes lieutenant of a platoon without one, else a member of the first platoon; `losses` add up; the empty company is removed; its id is not used again.
- Transfer: one platoon with its elements and refill entries.
- Limits stay element_cap 45, platoon_max 15, army 2 to 4. Every unit keeps its id, experience and equipment. Each of the companies gets a `line13` entry.
- Conservation, checked by the tests before and after every order: set of unit ids, sum of elements, sum of refill `paid`, sum of losses, credits and stock.
- **Fix that slice 7 needs:** `_alive` (companies.gd:1080) and Ops.prune (ops.gd:261) know only the map and transports. A company vehicle inside a bunker, lift or link counts as dead: losses +1 and a refill is bought. One line in each asks `Reorg13.in_bunker(w, uid)` (Floor11.find_unit over the side's bunkers, waiting lift loads and network trips, one set per tick in w.cache), only with design13 on; with it off G12's behaviour and hash stay.
- Refit of a company: for each member whose def is the design's base: drive to the chosen bunker, wait outside until the Workshop has a place, enter, refit by 7.3, and with `back` true leave again and rejoin. Only as many enter as there are places; the rest stand outside, so no ring inside. A member that dies counts as lost, one without stock keeps its old equipment. One line on the company card: "Refit 3 of 8: waiting for 60 ore." A surface vehicle drives to the entrance by a move order and goes down by understrike_lift, checked by _lift_error (understrike11.gd:192) [NV: _lift_error's own conditions were not opened].

## 8. Data and art
- No row goes into units13.json: it is part of the unit hash (content13.gd:145, wt7). All numbers are in content13_s7.gd.
- **90 overlay pictures**: armoured 14 x 4 (plates, slat, mast, cage) = 56, nose 8, trucks plates 14, branches 12. **17 design sheets** for the owner (5 kits, 12 branches). No approved sheet is redrawn.
- Folder assets/art/g13_packages (kits), assets/art/g13_branches (branches); generator tools/art/g13_packages.gd and g13_branches.gd. Files `<base>_<pack>.png` and `_2x.png`, one row per facing (8), one column, more only for a moving part. No team mask: steel, unpainted.
- Manifest section `packs13` keyed `<base>|<pack>`: {file, hd_file, fw, fh, pivot, of: sheet name and its frame count, off: [8][frames] of [dx, dy] in whole 1x pixels, skip: [frame names], order: [per facing 0 over the body, 1 under it]}.
- Made from the same model as the sheet in use: the body is rendered as a hold-out, so a part hidden by turret or barrel is already cut away and the overlay can simply lie on top. `off` comes from the generator's own hull movement per frame (idle bob, recoil, turning).
- Size, measured on the sheets in use (cell sizes from the manifests, overlay taken as 60 % x 50 % of the cell): mbt 1.0 MB raw in both resolutions, ifv 0.4 MB, Leviathan 2.2 MB; all 90 together about 58 MB raw and an estimated 3 MB on disk. Redrawing whole sheets instead would be about 5.8 GB raw. Loaded only for packages that are in the match.
- Shown by one function `PackageLook13.layers(unit_or_snapshot, frame, row, hd) -> [{texture, offset}]`, called by ArtCatalog.entity_sprite (art_catalog.gd:480-520, wt7, beside `spin`), batch_art.gd (a new cache slot beside c[45]) and under_floor_view.gd floor_pictures (:2239-2260). Wrecks show no packages.

## 9. Read functions for the screens (pure; {} or [] for a side that may not see)
Design13.page(w, fid), Design13.preview(w, fid, base, packs) -> {price, ticks, lines, fits_carrier, reach, error}, Design13.words(unit) -> [String], Retrofit13.page(w, bunker_id, floor_id), Retrofit13.job_of(w, uid), Blueprint13.page(w, bunker_id), Blueprint13.check, Template13.list(w, fid), Template13.sites, Template13.check, Reorg13.page(w, company_id).

## 10. Screens and controls (ground rule 11). Pages are full screen in the bunker, no drop-downs, card at the bottom; pattern hud/command_page13.gd: card() -> {title, lines, buttons}
| Item | Controls |
|---|---|
| Designs page (bunker screen, and a button on the Motor Pool card) | base list by class; one button row per slot; Save, Save as New, Rename, Delete (asks once); preview of price, time, speed, sight, damage taken, carrier yes or no, borer noise |
| Vehicle card, on the map and on a floor | its packages by name; "Refit" with the designs that fit and "Back to Standard"; at work: progress, reason of a pause, Cancel |
| Workshop floor card | list of jobs with place in the queue, Cancel each; "1 of 1" or "3 of 4 bays" |
| Build list (hud.gd:1251, wt7) | each recipe shows its saved designs beneath it with their price |
| Borer card | branch name, old and new value of the one field |
| Bunker card | Copy Blueprint; Use Blueprint opens the plan page: parts coloured ready, later, there, no, with reasons; leave out by click; Build Now, Plan Only, Change, Cancel Plan |
| Work crew card | Templates: choose, move with the mouse, turn (R as buildings do [NV]), leave out by click, Confirm, Escape; a running template: Cancel, Cancel and Undo |
| Company card (ui6/a/company_card.gd) | Split (tick platoons), Merge With, Move Platoon, Refit Company; one progress line |

Keys: pages use the shared row Q W E R T Y U I for their own buttons (command_page13, rail_page13, network_page13 do). Letters already taken around them: B, V, N, G, A, S, H, P (pause), Z, O, J, K, Shift+A, Shift+D, Shift+K, Shift+R, Shift+Z/X/C/V, civil page A S D F G H J, drones Q to O. Proposed page keys: Shift+Q Designs, Shift+W Blueprint, both on the bunker screen; job 10 checks them against all merged pages [NV: slice 5 and 6 pages were not complete when read].
A page's values must be in the card signature (hud.gd:1043-1048, wt7), but not the ticks: progress is drawn in steps of 5 %.

## 11. Tests
test_design13, test_retrofit13, test_branch13, test_blueprint13, test_template13, test_reorg13, test_package_art13, test_hud13s7, test_fct13s7, test_save13s7, test_play13s7. Existing tests that must stay equal: the hash tests with design13 off, test_g10_mechanics (weld shop), the companies, fortify and construction tests [NV: names not listed].

## 12. Resolved here
- D1. The weld shop (weld_shop10.gd) is Shadow Coalition only and its packages change nothing in the simulation (only test_g10_mechanics reads them). Its pattern is used (slot to package, base definition kept, sorted jobs); its file, state key and unit fields are not.
- D2. Effects run through G6Hooks.damage_mult, accuracy_mult and sight_bonus like loadouts, and speed through d13mv beside b13mv. No new weapon, no change of armour class, no change of fuel or ammunition.
- D3. No package in the game is called "blade" or "launcher": a picture that promises digging or firing must do it.
- D4. Paying at the start of work replaces reserving: nothing can be locked away by a job that never starts.
- D5. The seven "ground vehicle" definitions listed in section 3 as unable stay so, with "This vehicle cannot take packages."
