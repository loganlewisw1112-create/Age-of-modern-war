# Slice 6 "Discoveries, specialized research, processing": names and rules (s6-plan1, checked against the code by s6-plan2, 2026-12-25)

Tree: a new branch g13-s6 from main in G13_Dev/wt3 once slice 3 is merged. Plan and job list: RUN/tmp/s6-plan1/PLAN.md.
Line numbers are wt3 at 96e9b7b17 unless marked (wt4 = ad2b15dac plus uncommitted screen work). `sim/systems/` is left out of paths below; forge12.gd, xeno12.gd, save_system.gd,
replay12.gd and world.gd lie in `sim/`. Look a line up again before editing: slices 3 to 5 still move them.
**[NV]** = NOT VERIFIED: the code or picture was not opened; the reason stands beside the mark. Without the mark: the place was opened by s6-plan1 or s6-plan2, by reading only. Nothing was run.
Name check (exact words in sim, presentation, tests, tools, content13 of wt3, wt4, wt5 and wt8): finds13, find13, lab13, refine13, cave13, spoil13, script13, haul13, content13_s6, practice13_s6,
raids13_s6, matter13, work13, glyphs13, passing13, addons13, find_chamber, find_cavern, g13_finds, a_g13_splitter, a_g13_cask, a_g13_ejector, quartz, exotics, lab_held13: all free.

## 0. Owner decisions that win over the scope (2026-12-25)
Two new resources only: `quartz`, `exotics` (always shown as "unclassified material"). Ore body -> `ore`. Coarse crystal -> `rare_metals`. No surface spoil yard:
the full Storage floor is the yard. Natural 93, ancient 4, nonhuman 2, unknown 1 in 100, at most three rare a match (PROVISIONAL).
The look of a find is shown, never its origin, until research supports it.

## 1. Rule, files, classes
- Match rule `finds13` (bool in cfg). Needs `network13` AND `civil13` (staff and power records exist only with civil13: people13, power13, life13 setup).
  Refusal texts in the world.gd:544-556 pattern: "finds13 needs network13 and civil13." Practice rule `practice13_s6` needs practice13 and finds13.
- Off = no state key, no hook does more than one `has` check, hashes equal to slice 3 (and slice 4 with rail13).

| File | Holds | State key |
|---|---|---|
| content13_s6.gd (const C6) | every number, tables FLOOR/WING/POSTS/LOADS/PROJECTS/ADDONS/KINDS, each PROVISIONAL with its anchor | none |
| finds13.gd (Finds13) | seeding, survey, strike, sample, open, extraction | `finds13` |
| lab13.gd (Lab13) | main lab floor, add-ons, projects, packages, sending | `lab13` |
| refine13.gd (Refine13) | books of quartz and exotics, raw piles, refinery wing | `refine13`, `refine13_books` |
| spoil13.gd (Spoil13) | spoil counters, truck trips | `spoil13` |
| cave13.gd (Cave13) | habitat records on xeno12, hydroponics region | `cave13` |
| script13.gd (Script13) | names, four scripts, dialect (pure; caches only) | none |
| raids13_s6.gd (Raids13S6) | DEF-03 | none of its own (floor.lab_held13, addon fields) |
| practice13_s6.gd | PLAY-06; setup called from world.gd in the pattern of practice13_s3 (world.gd:673-676) | none |

- G12 files reach these only through `SimWorld.<Name>` consts (network13.gd:6 rule). The first builder (s6-sim1) adds all consts (world.gd:20-30), COMMANDS rows (:240-247), the rule name in the bool list (:544)
  and its needs-text (:547-556), setup (:658-661), practice (:673-676) and tick lines with empty bodies, so later jobs never touch world.gd.
- Orders: the new types are routed in Network13.validate_command (network13.gd:270) like LINK_COMMANDS .. CARRIER_COMMANDS (:22-26). ID_FIELDS (:266) gets "find_id". `yes`, `dig`, `on` need an own `is bool` check, `slot` and `kind`
  an own String check, `count` a number check, all BEFORE any int() or bool(): ID_FIELDS covers numbers only.
- Tick order: Network13.tick (network13.gd:307-327) calls, after Raids13: Finds13, Lab13, Refine13, Spoil13, Raids13S6, Cave13. People13 and Power13 tick BEFORE Network13 (world.gd:716-722): staff and power read in slice 6 are of the same tick.
  Setup after Life13.setup (world.gd:661).
- Presentation: hud/finds_page13.gd, hud/lab_page13.gd, view/finds_view13.gd, view/lab_view13.gd, view/glyphs13.gd.

## 2. State (ints, strings, bools; Vector2i for cells; cave13.world is the one exception: Xeno state is floats; optional; SCHEMA_VERSION stays 4, world.gd:6)
```
finds13 {ver 1, rare int, places {key: true}, finds {find_id: F}, surveys {key: {owner, left, from}}}
  key: "f:<floor_id>" or "l:<link_id>"; places = rolled already
F {id, kind, where "floor"|"link", bunker, floor_id (-1 on a link), link_id (-1 on a floor), at Vector2i (chamber origin) or cell int (link),
   amount, left, known {fid: tick}, identity {fid: 0 unknown|1 tentative|2 supported}, sample {fid: ""|"taking"|"stored"|"spent"}, sample_left,
   state "closed"|"digging"|"open"|"worked_out"|"filled"|"lost", work_id (-1), job {} | {unit, owner, left, total, phase, pause},
   ask {} | {owner, by "work"|"bore"|"upgrade", id}, yes {fid: true}}
lab13 {ver 1, labs {bunker_id: L}, tiers {fid: int}, tier_job {fid: {bunker, left, paid}}, sends {id: S}}
L {bunker, floor_id, owner, slot J|{}, pkg [{kind, left, paid}], stock {kind: n}, samples [find_id], addons [A]}
A {id, type "geology", bay 0..3, phase "dig"|"fit"|"done", left, total, paid, slot J|{}, door "open"|"shut", held_by -1, held_since, damage 0..100, off bool}
J {project, branch, left, total, paid {}, pause "", find_id -1}
S {id, owner, from, facility, kind, n, left}
refine13 {bunker_id: {raw {quartz: n, exotics: n}, plants {work_id: {line "quartz"|"cell", left, batch, on, pause}}}}
refine13_books {fid: {made {key: n}, used {}, lost {}}}
spoil13 {bunker_id: {n, wait {floor_id: n}, made, used, lost, trips {unit_id: {phase, from, to, load}}}}
cave13 {world {} | (Xeno world, made with the FIRST habitat), habitats {region_id: {find_id|floor_id, bunker, kind, look 0 whole|1 harmed|2 dead, harm int}}, next tick, audit_bad}
```
- The true origin is NOT a field. It is `C6.KINDS[kind].origin`, read by finds13.gd and script13.gd only. No read function, event, log line or save text for the HUD returns
  it before identity 2 for that side.
- Ids from w._new_id() (as network13). Every loop over sorted ids.
- **Saves**: save_system.gd stores `var_to_bytes(world.to_dict())` and reads it with `bytes_to_var`: int keys, Vector2i and floats keep their types. There is NO JSON step, so nothing turns keys into strings. The real traps:
  (a) one dictionary held in two places becomes two copies after a load: store ids, never references; (b) the insertion order of a dictionary is part of `state_hash` (world.gd, about :1257): never rebuild a dictionary in another order;
  (c) from_dict takes sys_state as it is, there is no migration: a missing key means the rule is off, and every optional field is read with `.get`.

## 3. Kinds and finds
| kind | look word (HUD) | origin | material | chamber tiles |
|---|---|---|---|---|
| ore_body | rust-brown ore bands | natural | ore | 7x5 |
| crystal_body | coarse pink and white crystal | natural | rare_metals | 7x5 |
| quartz_vein | white quartz vein | natural | quartz | 7x5 |
| void | open split in the rock | natural | none | 7x5 |
| cavern | wet cavern | natural | none, habitat | 10x6 (section 11, X2) |
| hot_ground | hot ground | natural | none, heat | 7x5 |
| cut_stone / ribs / plates | cut and worn stone / ribs without a joint / black plates | ancient / nonhuman / unknown | exotics | 7x5 |

- Weights 40, 16 (quartz), 12 (crystal), 10, 8, 7, 4, 2, 1. A floor holds a find in FLOOR_PCT 45 of 100; a link of 20 tiles or more in LINK_PCT 35 of 100, never a cavern, ribs, stone or
  plates (no floor view exists for a link). When `rare` is 3, a rare roll is rolled again on the natural weights. PROVISIONAL.
- **Random stream**: `SimRng.new(...)` (sim_rng.gd) seeded from w.seed_value and a text key, the way forge12.gd:98 `_stream` does: `Finds13.stream(w, key, salt)`, key
  "find:f:<entrance.cell>:<depth>" or "find:l:<cell_a>:<cell_b>". Never the world's own random source, never an entity id in the key.
- Seeding: Finds13.tick every 20 ticks walks network13.bunkers, floors and links in ascending id and rolls each unseen place once. No hook in understrike11 `_new_floor` (:42).
  Order of rolls decides the rare cap, so the order above is binding.
- **Place on a floor**: north zone only, against the hall wall. The zone is NOT x 0..13: works11 `diggable` (:71) wants y >= -6, x <= 13 AND x + y >= -3. So:
  - 7x5 (y = -5): origin x 2 to 7 only. Try **x = 2 first**, then 3, 4, 5, 6, 7. Only x = 2 (cells 2 to 8) leaves room for a portal (5x6, origin x 3 to 9, `_portal_error` :384), and then only at portal x = 9.
  - 10x6 cavern (y = -6): origin x 3 or 4 only. Try **x = 4 first** (its door lies between the two bays), then 3. A cavern and a portal never fit on one floor.
  - Hall door = the middle three wall cells (`_access` :163): 7x5 at x = 2: cells 4, 5, 6; at x = 7: 9, 10, 11; cavern at x = 4: 8, 9, 10.
  - No free place = no find, silently. A portal at x 7 (practice13.gd PORTAL_X :18) leaves none. The place is tested when the floor is rolled and AGAIN at strike and at open: the player may have built there since.
  - Full floors, per cell by FloorTypes13.back_room_at (floor_types13.gd:399): Lab (back rooms from x 8) and Workshop (from x 6) leave no place; Storage (from x 9) only x = 2; Security (from 11.5) x 2 to 4.
  - The other way round: an OPENED chamber blocks a later Lab or Workshop floor (`blocking_works` fullfloor13.gd:179 refuses with its usual text). The card of a find says so before opening.
- **Survey** is a new order. The G12 order understrike_survey_sector (understrike11.gd:107) only names the next stratum and is not changed.

## 4. Orders (all: type, issuer, building_id). Refusals are full sentences; first match wins
Common first: Network13.common_error (network13.gd:248): "Only Modern Human bunkers can do this." covers FCT-S6. Id fields must be numbers (ID_FIELDS, :266): "This order is not valid."

| Order | Arguments | Refusals (in order) |
|---|---|---|
| find13_survey | floor_id or link_id | Select an excavated floor or an open link. / This place has already been surveyed. / A survey is already running here. / Restore power to the sensors. / Secure this sector first. / cost |
| find13_sample | find_id | Nothing is known there. / A sample has already been taken. / Secure this sector first. / No worker is free to take it. |
| find13_open | find_id, yes | Nothing is known there. / It is already open. / Something stands where the chamber goes: fill it in first (`_footprint_error` works11:232, also for a half-dug older try). / a rare find without yes: "Confirm: cutting into it cannot be undone." / cost |
| find13_work | find_id, vehicle_id, yes | Open the find first. / Its material is not supported yet: research a sample in the Geology + materials lab. / This machine cannot work it: use a Quartz Splitter-Loader (or Cask Carrier). / Another machine works it. / No way for a vehicle leads there. (find_path empty, section 8) / exotics without yes: as above / It is worked out. |
| find13_stop | find_id | No machine works here. |
| find13_decide | find_id, dig bool | There is nothing to decide here. |
| lab13_build | floor_id | the hub_error order (wt4 rail13.gd:521): no floor, stage 8, has a room, one per bunker, raided or held or damaged (sector_operational), no bunker power, vehicles parked or bays reserved, unfinished digging, FloorTypes13.clash, then back rooms blocked (FullFloor13._in_the_way :162), Stock13.can_spend_at |
| lab13_addon | addon_type | Build the main lab first. / The main lab is not working: <reason>. / All four bays are taken. / This lab is already here. / cost |
| lab13_research | slot "main" or addon id, project | <project> is not in this lab's branch. / is already researched. / is already being researched (surface `r.active` or another slot). / not for this side (the project's `factions` list: _validate_research tests it, PData.unavailable_reason does NOT) / PData.unavailable_reason text / This lab is busy with <project>. / cost |
| lab13_cancel | slot | Nothing is being researched here. (full refund, as progression.gd) |
| lab13_package | kind | Research Counter-Nanite first. / Unknown package. / This queue is full. / cost |
| lab13_tier | none | No lab upgrade available. / A lab upgrade is already running (here, or `F.lab.up >= 0` in any own facility). / cost |
| lab13_send | kind, count | No package of that kind here. / Build a Counter-Nanite facility on the surface first. / The entrance is shut. |
| lab13_switch | slot, on | This lab is already on (off). |
| refine13_set | work_id, line, on | Select a finished refinery. / Quartz (or: This material) is not supported yet. |
| spoil13_auto | on | This is already set. |
| haul13_order | vehicle_id, find_id or "spoil", on | Select a parked Spoil Ejector Truck. / Build a full Storage floor first. / No way for a vehicle leads there. |

- `find13_*` on a link uses building_id = the bunker at either end that the side holds.
- "yes" is a real bool true, sent by the confirm button. An automation never sends it.
- Machines are also ordered by right click: a click on a find with one of them selected sends find13_work or haul13_order.
- Costs are paid with Stock13.can_spend_at (:182) and spend_at (:204), never w.spend alone.

## 5. Events (all carry owners [fid], building_id)
Find13Surveyed {find_id or -1}, Find13Struck {find_id, by}, Find13Asks {find_id}, Find13Sampled, Find13Identity {find_id, level}, Find13Opened, Find13WorkedOut, Find13Paused {reason},
Lab13Built, Lab13AddonDone {addon_id}, Lab13Paused {slot, reason}, Lab13Lost {slot, project}, Lab13PackageReady {kind}, Lab13Sent, Lab13Arrived, Refine13Done {key, amount}, Cave13Harmed {region, look}, Raid13LabHeld, Raid13LabWrecked.
A research project finished underground also emits today's ResearchCompleted {fid, project} (progression.gd) so every reader of it works. Alerts are keyed per find or lab, one until it clears.

## 6. Data and art
- content13/finds/units13_s6.json, production13_s6.json, caves.json, scripts.json, projects.json. Loaded by C6 at script load (static var, never written again: content13.gd B-328 rule). Do NOT add to units13.json: it is in
  units_hash_part (content13.gd:145) and would change the replay header of slices 1 to 5. That header is computed without a match cfg (replay12.gd:70-85), so C6 units CANNOT be added to it only for finds13 matches: leave them out. Content.unit / production fall back to C6 when Content13 has no row (content.gd:199, :206; slice 8 adds its own fallback to the same two lines).
  Orders in a replay file: whether they pass through JSON was not opened [NV: only the hash functions of replay12.gd were read]; send plain numbers, strings and bools only.
- Units (sizes and prices from the new sheets: art director pass, owner review pending; PROVISIONAL): `a_g13_splitter` Quartz Splitter-Loader 350 cr / 60 ore; `a_g13_cask` Cask Carrier 450 / 80; `a_g13_ejector` Spoil Ejector Truck 300 / 60. No timber. move_class vehicle, understrike_bays 1,
  understrike_lift_class heavy, pop 0, anchored to a_g13_carrier. Drawn sizes: splitter 8.0 x 2.2 x 2.3 m, cask carrier 9.5 x 2.6 x 2.8 m, ejector 10.2 x 3.0 x 2.6 m (sheets opened).
- They are built in a workshop bay and parked there: production `_complete` calls Understrike11.park_borer (production.gd:223, understrike11.gd:412) for whatever `_workshop_recipe` (:150) names. Content13.is_carrier_recipe (:135) tests only the carrier. Add C6.is_bay_recipe
  in `_workshop_recipe`, in the offer checks (production.gd:34, :56) and in the Borers page (hud.gd:1251-1254). hud.gd:1746 and main.gd:1238 ask is_borer_recipe only: right for these machines too (they bore nothing). Content13.unlocks (:128) gets C6's recipes only with finds13 on.
- Art keys under assets/art/g13_finds/: chamber_<kind>_{fresh,open,worked,lost}, mark_{unknown,tentative,supported}, sign_<kind> (surface), cave_salamander, horseshoe_bat; g13_floor_lab/ (hall, rooms x running/emergency/shutdown, stages dig/fit);
  g13_geolab/{dug,fit1,fit2,running,shutdown,damaged,destroyed}, strip_tunnel; g13_refinery/{same states}; g13_splitter, g13_cask, g13_ejector.
  Formats (opened): the lab floor is a full floor: assets/art/g13_floor_lab/manifest.json {views, blocked, draws[hall|rooms][running|emergency|shutdown] {approved, ground {file}, ...}} as full_floor_view13.gd reads; its dig and fit-out stages do NOT lie there but in assets/art/g13_floor_stages/manifest.json
  (ad_pass[type][phase], views[type], draws[type][mode][dig1|dig2|fit1|fit2]). The refinery wing follows clinic_view13.gd and assets/art/g13_life/clinic. "approved" stays false until the owner has seen a sheet.

## 7. Stock (follows water and medicine, not LEDGER_KEYS)
tests/test_stock13.gd:82-86 and test_supply13.gd:51 pin LEDGER_KEYS and Stock13.KEYS. So: `Refine13.KEYS := ["quartz", "exotics"]`, added in Stock13.keys_of (:50), all_keys (:59), ledger (:63) exactly like CIVIL_KEYS, side books in
`refine13_books` like civil13_books (life13.gd, book / booked / ledger / spent) and one line in world.spend after Life13.spent (world.gd:914). Freight, intake, capture and loss then work through keys_of. can_spend_at loops over KEYS only: a price in quartz or exotics
is checked and paid by Refine13.can_pay / pay, called by Lab13 and the project code.
- Raw quartz and full casks are NOT stock: `refine13.raw` in the bunker. Stock `quartz` is refined quartz. Stock `exotics` counts classified casks after the sealed cell.
- ore and rare_metals from a find: w.credit then Stock13.put (as floor_dug, stock13.gd:431). No refining: they are today's goods.
- `spoil` is not a stock key: a bunker counter in spoil13, never in freight, ledger or top bar.
- Loot: Human B takes up to LOOT_CAP of quartz and exotics from an open Storage; its side has no such key, so it gains nothing (credit loops over LEDGER_KEYS only, world.gd:935). The Machine destroys them. exotics lie in the secure cage of a full Storage: skip the key in loot (stock13.gd:344) and take it in cage_tick (:367) with rare_metals.

## 8. Simulation rules
- **Dig through a find**: hook in works11 `_dig` (:640), only when a tile is started (`not work.has("cell_ticks")`): `if SimWorld.Finds13.hit(w, entrance, floor, work, c): return`. First contact makes the find known to the owner (Find13Struck).
  Natural: digging goes on, `left` falls by amount / chamber tiles per tile dug, a cavern is harmed. Rare: `ask` is set, hit() returns true, the crew waits, find13_decide answers: dig = goes on and the share is lost; not dig = the work is cancelled by works11 `_cancel` (:558).
  The hook stands after the "reachable" check and before `cell_ticks` is set. `_cancel` may erase the work from floor.works: call it from the find13_decide order only, never from inside `_dig` (its caller walks that list).
- **Full floor dug over a find**: FullFloor13._tick_upgrade (:356) at the end of "dig" asks Finds13.struck_floor; a rare find holds the phase with up.reason "Paused: something in the rock needs your decision."
- **Bore through a find**: Links13._tick_bore (:371) after "tile": Finds13.on_tile(w, link, done). Same rule; a wait is shown through _set_pause (:362).
- **Open**: find13_open adds an ordinary work {kind "wing", template "find_chamber" or "find_cavern"} at F.at, so digging, paths, raids and drawing follow works11. Templates through Works.template_def (:61) from C6.WINGS; Content13.is_g13_template (:36) must know them too (works11 :311, :405, :592 ask it). vehicles true, door 3, no props that block the lane.
  - A player's plain dig order naming find_chamber or find_cavern would pass plan(): works11 validate_command (:403-410) refuses them ("Choose a wing.") unless Finds13 sent it.
  - **Price floor**: `_cancel` refunds CELL_COST, 10 credits and 2 ore, for every undug tile whatever the wing cost. A chamber must cost at least 350 / 70 and a cavern 600 / 120, or cancelling makes money. No timber comes back.
  - Cancelled: dug tiles stay as a foot-only corridor that blocks a second try until filled; F.state goes back to "closed", work_id to -1. fill_in (:712) sets F.state "filled".
- **Lane to the chamber**: the sim never tests a hull against rock, only cells, doors and other hulls. The machine therefore drives to a stage point in the hall on the door's middle column, then in ONE straight line in (the shape of Links13._eye_path :258 and Trips13.approach_point :988); a plain find_path may enter the door aslant.
  Work point in the chamber: x 3.5, y about 3.4 of its 7 x 5 tiles, facing north, where the band is drawn. y 2.4 would put the nose in the drawn black plates (read by eye from finds_chambers.png, PROVISIONAL).
- **Sizes, worked out from the code**: 9.5 to 10.2 m = 2.4 to 2.55 tiles, half length 1.19 to 1.28; Trips13.HALF_LEN (:29) needs rows of 1.3 for the three machines (default is 1.1). Turning circle about 2.75 tiles: they turn inside a 7x5 chamber. Two abreast need 2.0 + ROOM_GAP 0.25 (:4430) = 2.25 tiles: they pass in a 3-tile door.
- **Extraction**: the machine drives to the chamber's work point and works while it stands within 0.75 tiles, the borer rule (links13.gd:16, :305 _job_check, reuse the shape). A link find is worked from the portal's eye (_send_to_eye :242), as a borer bores a whole link.
  - **NOT by an ordinary floor order.** understrike_order (understrike_floor11.gd:531) and the lift (:1021, :1035) refuse a floor without a free bay, and the full Storage and every civil floor have 0 bays. Write the order straight into the unit as _send_to_eye does: `uorder {type "move", floor_id, target, path [], phase "plan", find13: id}` (truck: `haul13: 1`),
    and add one line to Network13.passing_to (network13.gd:228, asked by the lift, jam13.gd:722 and trips13.gd:1909): an order with find13 or haul13 to `dest` passes.
  - **A working machine must count as busy**: one line in Network13.busy (:213, read by jam13, trips13, links13, network_page13), and "find13", "haul13" in Trips13.G13_KEYS (:1485). Without both, Jam13 and the parking code drive it off its place.
  - Before the order is taken the way is tested with find_path(vehicle true). On a full Storage or a civil floor the hall row in front of the door can be closed to vehicles; empty path = the refusal of section 4.
  - A machine standing in a chamber still takes one bay of that floor (bays_used).
  - At the end of a cycle the goods go to the bunker counter `refine13.raw` (or stock for ore and rare metals). No machine drives to the refinery and no "deliver cask" order exists.
- **Splitter** works ore_body, crystal_body and quartz_vein (section 11, X3). **Cask carrier** works the three rare kinds, one cask a cycle.
- **Lab floor**: lab13_build tests everything, pays with Stock13.spend_at FIRST (FullFloor13._start returns silently when the payment fails, which would leave an unpaid empty room), then sets floor.room = {id, type "lab", remaining_ticks 0, up13 {type "lab", phase "dig", ticks, total, paid, owner, reason ""}}: exactly the fields of `_start` (fullfloor13.gd:298;
  dig = two thirds of total; Construction.instant: total 2, dig 1) and emits Network13UpgradeStarted {floor_type "lab"} (never a key "type"). UPGRADABLE (:18) stays storage and workshop. FullFloor13.tick then runs dig, fit and full13 = "lab"; look_state, switch, hall blocks and clash come with it.
  - **Cancel** (apply :250): refund = paid x ticks / dig, then only `floor.room.erase("up13")` (:267), which LEAVES A SMALL LAB. One line there: room type "lab" -> `floor.erase("room")`. In the fit-out cancelling is refused, as for every full floor.
  - **While up13 stands the lab does not exist**: remaining_ticks is 0, so room_online, jobs_for and day13 would count it. Every slice 6 row asks `room.get("full13", "") == "lab"`.
  - Clearing: half the price back (network13_clear_module); the extra refusal of section 9 goes into `_clear_error` (:218).
  - FloorTypes13.TYPES.lab (floor_types13.gd:124): size, pans, back rooms and the east strip [21, 0, 21, 14] match layout_lab_v1_1.json. To do: bays [], landing AISLE_LANDING (2.4, 5.5) because (5.6, 3.0) lies in the entry lobby, hall_items and HALL_BLOCKS (section 12).
- **Projects**: the main slot runs any PData project the side may research; it does not touch f.research.active. A project may run in one place only: one line in Progression._validate_research (:103) asks Lab13.running(w, fid, id), and Lab13 refuses what is r.active or done. `_research_step` appends to done without looking: both locks are needed.
  Only progression.gd writes research.active; all other readers of active and done (AI, map, hud, stage gates, sonar, loadouts, companies) read at the time of use, so several projects at once break none of them. The surface cancel button cancels only the surface project. Ticks = time x 20, scaled by filled posts; done is appended to f.research.done.
- **Geology branch** (add-on only): "sample:<find_id>:1" (unknown to tentative), ":2" (tentative to supported), and C6.PROJECTS rows. The first supported find of a natural kind supports that kind for the side; a later one starts at tentative and needs one short project.
- **Packages**: prices, times, tiers from content/g7/defs_g7_facility.json via CnFacility.conf() (:55): never copied. Needs research g7_counter_nanite (the facility's own requires_research). Tier: lab13.tiers; every 20 ticks Lab13 takes the highest of lab13.tiers and all own facilities and writes it to those whose `F.lab.up < 0`.
  The facility finishes its upgrade with `tier + 1` (cn_facility.gd:664): a sync while up >= 0 would give two tiers for one payment. The other way round one line at :1535 refuses cn_lab_upgrade while lab13.tier_job of that side runs. package_tier (:208) is 0 without a facility.
  lab13_send counts down SEND_TICKS 200, then F.stock[kind] += n. Facility gone meanwhile: the packages return to the bunker. They are no freight goods.
- **Staff and power** through one-line hooks that ask C6: C3.room_jobs (content13_s3.gd:195), people13.jobs_for (:126; it gets no world argument) for add-ons and the refinery wing (`Lab13.job_rows(entrance, floor)`), day13.gd:45 (add-ons need their own call), power13.sources (:98), power13.consumers (:106). A job missing in C3.JOB_ORDER is appended by itself (people13.gd:95).
  Posts: main lab 12 (a guess: neither the approved layout nor FULL_FLOORS gives a number, PROVISIONAL), geology lab 6 and refinery 3 (both as drawn, one per post). FULL_JOB_MULT 3 multiplies rooms with full13 (people13.gd:136): the C6 row for "lab" is 4.
  - Without a "lab" row in ROOM_LOADS (content13_s3.gd:21) the full lab draws NO power although TYPES says 60; and the row must give 0 in the dig and fit-out.
  - Power13._clear_cuts (:63) takes `cut13` off floor.room and floor.works only: a cut add-on would stay cut for ever. It must clear the add-ons in lab13 too.
- **Spoil**: made 40 a dug floor, 10 per 100 m of link (SPOIL.md: art director pass, owner review pending). It waits at the floor or portal floor (`wait`). A truck brings 30 a trip to the full Storage floor by a directly written order (Extraction, above) and stands on the open "shipment staging" [10.75, 7, 3.25, 3]. Without a full Storage it goes up the lift as today and counts nothing. Capacity 1600. Use: lining, and reopening a cut link: 2 spoil replace 1 ore, at most half the ore (hook at the ore argument of Links13._work_tile :350);
  filling a find chamber takes 1 spoil a tile.
- **Heat**: hot_ground opened gives `Finds13.heat(entrance)`: a new non-backup source row in Power13.sources (:98), output 20. PROVISIONAL.
- **Cave life**: cave13.world is its own Xeno.new_world (xeno12.gd:122) stepped with Xeno.step (:174) and checked with Xeno.audit(before, after) (:334) every 600 ticks, so it works with the match option ecology on or off and never changes eco12m, whose region ids and harm index are tied to the surface grid (eco_match12.gd:53 rid, :162 region_of).
  Xeno.validate_regions (:77) refuses an EMPTY region set: the world is made with the first habitat, and later regions are added to world.regions and world.pop (every species, sorted keys). After each step clear the ledger, fed and events lists as eco_match12.step (:219) does, or saves grow.
  Region ids "c<find_id>" (cavern), "h<floor_id>" (hydroponics, closed: no neighbours). Species cave_salamander in sealed caverns, horseshoe_bat only with an open mouth, plus their food species (not drawn). Harm (dig 2 a tile, raid 4 a scan, fill = dead) books deaths by the eco_match12.step formula.
- **Names**: append to forge12.gd:56 NAME_KINDS "site", "artifact", "material", "bunker", "district" (each [2, 3]); existing kinds and CONCEPTS unchanged, so existing names stay. Name streams are keyed "name:<kind>:<scope>:<i>" (:98, :277), so an appended kind cannot shift the others.

## 9. What happens when ...
| Case | Find | Main lab | Add-on | Refinery | Machine |
|---|---|---|---|---|---|
| raid on the floor | survey, sample, work pause | slot, packages pause, progress kept | door shuts, pauses | pauses, batch kept | stands; can be lost as parked vehicles are today |
| floor occupied | same, stays known | project in progress and queue lost after LAB_HOLD 600 ticks, no refund; stock and samples stay | safe behind the door for 600 ticks, then held_by raider, its project lost | batch lost | today's rule |
| held WRECK_TICKS 2400 | chamber "lost", content gone | floor.room erased, stock and samples gone, done research stays | goes with the floor only if held too, else stays dark until a main lab is rebuilt | work removed | today's rule |
| retaken | goes on | goes on from what is left | held add-on cleared 100 ticks later; meanwhile the main lab works | goes on | — |
| bunker captured | knowledge stays with the side that had it | owner sync as Network13 (20 ticks): slots erased, nothing runs for the new owner unless Human A | same | raw piles frozen, no use | today's rule |
| cleared or filled by the player | "filled", rest lost, cave dead | network13_clear_module refused while a project, package or add-on runs or stands | cannot be cleared alone in G13 | half price back | — |
| no power or no staff | pauses | pauses / slows by posts | pauses | pauses | stands |
| main lab off | — | — | pauses, "The main lab is off." | — | — |
| entrance destroyed | gone; hook in Network13.on_entrance_destroyed | gone; sends under way still arrive | gone | raw booked nowhere, refined through Stock13.on_destroyed | destroyed with the floor |
| link cut | link find pauses | — | — | — | walks back |

## 10. Read functions (pure; {} or [] for a side that may not see)
Finds13.page(w, fid, bunker_id) -> [{id, kind_look, where, floor_id, link_id, at, identity 0..2, identity_word, sample, state, percent_left, name, script_seed, finding "" until 2, orders {order: refusal}}]
Finds13.marks(w, fid, floor_id), Finds13.signs(w, fid) (surface), Finds13.chamber(w, fid, floor_id) -> {kind, state, rect, job_phase}
Lab13.page(w, fid, bunker_id) -> {state, reason, posts, filled, slots [..], packages, tier, addons, samples, orders}; Lab13.project_list(w, fid, slot); Lab13.strip(w, fid, floor_id)
Refine13.page, Spoil13.page, Cave13.page(w, fid), Cave13.map_rows(w, fid) (F8), Script13.site_name(w, find), Script13.glyphs(kind, seed, eroded) -> [ids], Script13.bunker_name(w, bunker_id).
No page returns the kind id or origin before identity 2: `kind_look` is a word and `art` is a chamber picture key.

## 11. Resolved here (the builder follows these; reasons in PLAN.md)
X1 spoil is a bunker counter, not a third resource. X2 a cavern is dug 10 x 6 tiles; the seventh, painted row is the NORTH one (the drawn drive and door are on the south side, towards the hall). X3 one splitter works all three ore-like bodies. X4 chambers stand against the hall wall with a 3-tile door in the south side, where the sheets draw a one-tile drive near the middle; the drive is left out.
X5 no "component" goods. X6 packages go to the surface by lab13_send, not by freight. X7 room_def is changed by slices 3 (understrike11.gd:275) and 4 (wt4 :270) in different ways: after the merge it must ask ROOMS, C3.FLOORS, C4.FLOORS, then C6.FLOORS; and the `cut13` test in wt3's room_online and wing_online, which wt4 lacks, must survive the merge.
X8 machines reach a find and the Storage by an order written straight into the unit, not by understrike_order (0 bays). X9 the drawn refinery has its roller door in the WEST wall, 3.6 m wide; the wing rules open the south side (north zone) or the east side (west zone). -> a foot wing with the door the wing rule gives it (works11 `_access` :163, one cell without `vehicles`), no vehicles inside; job 2 draws the west door shut or leaves it out.

## 12. Main lab hall in tiles (layout_lab_v1_1.json in metres / 4; owner-approved layout v1, 2026-12-11)
| Item | Rect [x, y, w, h] | Item | Rect |
|---|---|---|---|
| entry lobby | [5, 1, 2, 4] | clean room gowning | [8.5, 5.75, 1.5, 1.75] |
| gowning room | [7, 1, 1.5, 2.5] | material pass box | [9.5, 2.5, 0.5, 1] |
| air shower | [7, 3.5, 1.5, 1.5] | package clean room | [10, 2, 9, 5.5] |
| reagent + utility bay | [1, 6.2, 2, 2] | package dispatch | [15, 8.5, 4, 2] |
| sample cold store | [5, 9, 4, 4] | compute room | [10, 9, 4, 4] |
| research office | [15, 11.5, 4, 1.5] | tunnel mouth, east wall | x 20, y 7.5 to 8.5 |

- Hall doors to the back rooms: change corridor x 8 to 9.5 and autoclave corridor x 13 to 16 in the north wall, cell corridor y 7.4 to 9.6 in the west wall. No parking bays, no vehicle on this floor.
- **Trap**: blocked cells are rounded outwards (floor_types13.gd `_cells_of`). The clean room closes row 7 and dispatch closes row 8, so the drawn 4 m lane to the tunnel (y 7.5 to 8.5) is shut for everyone at x 15 to 18. Keep it open on foot: STAIR_AISLE "lab": [[15, 8], [16, 8], [17, 8], [18, 8]].
- `blocked` in the art manifest must equal HALL_BLOCKS (as test_storage13 and test_workshop13 check). If a HALL_SOLIDS row is added, an AISLE_ROWS row is needed too: trips13.gd:4122 indexes it without a test. With no vehicles, add neither.
- Add-on strip: tunnel [20, 7.5, 1, 1], corridor [21, 7.5, 21, 1], bays 0 to 3 = [21, 2, 10, 5], [32, 2, 10, 5], [21, 9, 10, 5], [32, 9, 10, 5]; bay 0's door [25, 7, 1, 0.5]. The corridor is dug only as far as the last bay in use. (layout_geolab_v1.json; owner review pending)

## 13. As built (added by s6-safe1 on 2026-12-28; where this differs from the sections above, this holds)
All numbers PROVISIONAL.

**Numbers of job 7** (content13_s6.gd)
| Group | Values |
|---|---|
| Cave | CAVE_STEP_TICKS 600, CAVE_FARM_TICKS 200, CAVE_MOUTH_PCT 50, CAVE_HARM dig 2 / raid 4, CAVE_HARMED_PCT 60; a cavern starts with 9 salamanders and 24 bats |
| Raid | RAID_HOLD_TICKS 600, RAID_WRECK_TICKS 2400, RAID_FREE_TICKS 100, RAID_ADDON_DAMAGE 50; add-ons fall one after another, bay 1 at 600 ticks, then one every 600 |
| Spoil | SPOIL_FLOOR 40, SPOIL_LINK 2 per 5 tiles, SPOIL_HEAP 120 (new: above it the rock goes up the lift and is lost), SPOIL_CAP 1600, SPOIL_LOAD 30, SPOIL_TICKS load 200 / dump 100, SPOIL_ORE 2 for 1 ore, at most half |
| Survey and tests | SURVEY_COST 60 credits, 200 ticks; SAMPLE_TICKS 200; first test 150 credits / 600 ticks, full study 250 / 900, known kind 100 / 300; HEAT_OUTPUT 20; FIT_LEFT_PCT 33 |
| Lab | LAB_POINTS 100 (work points of a full crew in a tick; `left` and `total` of projects and packages are points), LAB_STEP 10 |

**State added to section 2**
- `spoil13` {bunker: {owner, auto, n, wait, made, used, lost, trips {unit: {phase, from, to, spot, load, left, only, find, auto, yard, pause}}, rest {unit: true}, fills {find: n}}}
- `cave13`: every habitat also holds `dug` and `next` (its own season tick); `cave13.next` is the earliest of them.
- `floor.lab_held13` {by, since, main}; an add-on may hold `freed`. `finds13` finds also hold `surveyed`; floors may hold `F.cut`.
- `network13.practice.s6` {raid, ids, at, tries, side, b, home, spot, cell, all, left}: the practice match only.

**Other differences**
- Work points: splitter (3.5, 1.45), cask carrier (3.5, 3.4), at black plates (3.5, 3.8). HALF_LEN 1.5 / 1.7 / 1.95.
- `art` is an opaque key: no kind id leaves the sim. `name` stays empty until identity 2.
- Finished slice 6 projects are in `lab13.done[fid]`, not in `research.done`.
- A find on a link opens as soon as it is known, and is always natural. `haul13_order` takes an optional `floor_id` or `find_id`.
- Events beyond the list: Lab13ProjectDone, Lab13Returned, Raid13LabFreed, Spoil13HeapFull, Spoil13Paused, Spoil13Done. `FullFloor13.withdraw` is new. The lab view has a state "empty".
- Hooks outside the listed files: network13.gd busy (Spoil13.hauls), trips13.gd player_command (Spoil13.ordered), finds13.gd on_work_filled (Spoil13.on_filled), links13.gd _tick_bore,
  understrike11.gd (a second line where a floor is dug); REOPEN_COST is paid in the clearing tick and in its check.
- The practice chooses its bunker place by the match's own rolls: `Finds13.peek(w, cell, depth)` and `Script13.floor_key(cell, depth)` read what a place will hold. For the practice only; no page may call them.
