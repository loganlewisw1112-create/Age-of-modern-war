# G13 full floors: Security + command, Storage, Vehicle workshop, Lab

Written 2026-12-15. This is the build record for four bunker floors whose layouts and art the owner approved between
2026-12-11 and 2026-12-14 and which had no build item in [`G13_SCOPE.md`](../G13_SCOPE.md). The items are FLR-02 to
FLR-05 and RES-01 to RES-03. Nothing here is built.

**Tags.** **Owner** = the owner decided it (date given). **Verified** = read in the repo or computed on 2026-12-15.
**Proposed** = written for this plan; the build uses it unless the owner says otherwise. Every cost, time and strength
below is **PROVISIONAL** and gets a balance pass before its slice closes.

## 1. Owner decisions (2026-12-15)

| # | Question | Answer |
|---|---|---|
| 43 | The game has small Security, Workshop and Storage modules; the approved art shows full floors. How does the player get the full floor? | **Upgrade the small module.** Build it as today, then pay to expand it. It keeps its current effect and gains the new functions. G12 saves keep working. |
| 44 | What does the approved lab floor do? | **One main lab floor for everything:** all research branches, plus counter-nanite packages. "future lab types can be added on in modular style (connecting labs to this main lab floor via tunnels, bay doors, etc)". |
| 45 | Which add-on labs are in G13? | **Geology + materials only.** Vehicles + weapons, medicine + life support, and power + propulsion can be attached later. |
| 47 | What does the command post do? | **Runs this bunker's defense:** auto-defend every floor, send the reaction force to the raided floor, lock everything down with one button. Losing the floor turns those off. It does not command other bunkers. |

Decision 46 (power sharing) is in [`POWER_GRID.md`](POWER_GRID.md).

## 2. What the game has today (Verified)

- One module per floor, from six: workshop, storage, security, barracks, power, air
  (`sim/systems/understrike11.gd:21-28`). There is no order to remove one.
- **Security** opens four guard slots at the entrance (`garrison.gd`, `cap_of`) and lowers a raid's resistance by one.
- **Storage** credits 12 salvage x depth for each floor dug. When raiders take the floor they loot up to 40 salvage,
  unless the floor is locked down.
- **Workshop** repairs parked vehicles and builds borers. A two-bay borer (the Leviathan) needs two free bays.
- Auto-defend and lockdown are set floor by floor; auto-reinforce is already one switch per bunker
  (`understrike_sector_defense`, `understrike_lockdown`, `understrike_auto_reinforce`).
- Research runs one project at a time at any completed `research: true` building (`progression.gd`).
- Packages are queued at the surface Counter-Nanite facility (`cn_facility.gd`: `cn_lab_queue`, `cn_lab_upgrade`).

## 3. Rules for all full floors (FLR-02)

**One order: Upgrade to full floor.** It is on the small module's own card, with its price, its time and the first reason
it is refused. No placement step: the layout is fixed.

| Step | What happens |
|---|---|
| Order | Price paid once. Cancel before digging ends: full refund of what has not been dug. |
| Dig | Crews open the back rooms through the floor's own gates. The small module keeps working. |
| Fit-out | The module goes offline, parked vehicles move to free bays, stationed infantry stay. The floor is drawn part-built (stages: FLR-02-R). |
| Done | The full floor opens with everything the small module did, plus its new functions. |

**Refused, with the reason shown, when:**
- the floor is raided, occupied, damaged or without power;
- parked vehicles have nowhere to go;
- a dug wing, corridor or rear stairway stands where the new rooms go. The card names it and offers to fill it in for
  half its price back (Proposed);
- the rooms would hit a shaft, or a shaft would hit the rooms (section 4).

**Clear module** (new order, Proposed). Removes a module for half its price back. It is needed because Security + command
only works on floor 1, and a G12 bunker often has another module there: the G12 practice bunker has its Workshop on B1.

**How many** (Proposed): one Security + command and one main lab per bunker; any number of Storage and Workshop floors.

**Three states, all drawn.** Every floor has a running, an emergency and a shutdown version, in the hall and the back rooms.

| State | The game shows it when |
|---|---|
| Running | the floor is online and powered |
| Emergency | a raid is on this floor, or the floor is damaged or on fire. Security + command also shows it during a bunker-wide lockdown |
| Shutdown | the player switches the floor off, or production power is cut |

**Art.** The approved views are the reference for the game. A difference goes to the owner first. Moving parts pass
`anim12_check.gd --motion`. Not drawn yet, for all four floors: the dig and fit-out stages (FLR-02-R).

**Fixed frame.** The hall stays 20 x 14 tiles on the fixed screen. The back rooms are shown by opening their view, as
on the air wing floors. The only panning here is the lab, east to its add-on labs (section 8).

## 4. Where each floor can go (Verified by script, 2026-12-15)

Each layout file was tested against every shaft in `maglev/stack_fit.json` and `maglev/layout_v7.json`, on the shared plan
grid.

| Floor | Back rooms reach | Hits the central launch tube | Hits the Basilisk ramp | So it must be |
|---|---|---|---|---|
| Security + command | 24 m north | no | no | floor 1; it fits any bunker |
| Storage | 24 m north, 28 m west | yes: spares store, line control, both corridors | yes: dust filter plant and its corridor | below the tube and the ramp |
| Vehicle workshop | 28 m north, 34 m west | yes: compressor room, paint booth, electronics shop, their corridors | yes: wash water plant, POL store and its corridor | below the tube and the ramp |
| Lab | 40 m north, 32 m west | yes: test cell, its corridor and control room | yes: change rooms, hot lab and the change corridor | below the tube and the ramp |

- None of the four hits the shared weapons lift, the Wyvern weapons shaft, the Seraph tube or any maglev shaft.
- "Below the tube" means below the deepest floor that launches through it. In the bunker order Claude proposed on 2026-12-10 that is Furies on
  floor 10, so Workshop 12, Storage 13 and Lab 14 all fit. A bunker with no air wing can have them on any floor.
- **The check runs both ways.** Ordering a launch tube that would cut an existing floor is refused too. The upgrade card
  warns first: "This floor's west rooms will block a central launch tube in this bunker."
- **Decision 4 stays.** The zone where the *player* digs is still 6 tiles. These back rooms belong to the floor type and go
  deeper (up to 10 tiles), as the approved air wing floors already do. FLR-01 has to allow that.

## 5. Security + command (FLR-04, slice 4)

Layout: `security/layout_security_v2.json` (29 items, 13 checks pass). Art: `tools/art/g13_floor_security*.gd`, six views.
Floor 1 only. Research: `security/RESEARCH_v2.md`.

| Part of the floor | What it does in the game |
|---|---|
| Four guard posts, gatehouse, guard mount, armory | Guard slots go from 4 to 8, two per post. Guards still defend floor 1 only. |
| Screening, blast tunnel, two-door lock, vehicle sally port | A raid's resistance drops by 2 instead of 1. While locked, raiders must breach the lock before pressure builds. |
| Quick reaction force: two vehicle bays and a ready room | The player assigns up to two vehicles and two squads. They wait here and count as busy. |
| Command post and security control | Three standing orders for the whole bunker (below). |
| Decontamination line | Infantry entering through floor 1 are cleared of nanite exposure, by the rule the surface facility's walkway uses (`cn_facility.gd`). Where a match has no exposure, it is scenery. |
| CBRN filter plant | Keeps its drawn job: the inner side stays sealed while the floor is powered. No separate gas rule is added. |
| Aid post | Wounded guards recover as they do in a Barracks Wing. |
| Escape shaft | If the stairs and lift are both lost, infantry on floor 1 can still leave. It opens outward only; raiders cannot use it. |
| Holding cells | Scenery. Prisoners are a G13.1 idea that still needs its own yes (I10). |

**The three standing orders** (on this floor's card, and on the bunker's card):
1. **Auto-defend bunker.** Every floor uses the existing auto-defend rule. New floors join by themselves.
2. **Send reaction force.** When a floor is raided, the reaction force goes there and then returns. Infantry take the
   stairs; vehicles take the lift if the floor has a free bay. If a route is shut, the card says which and why.
3. **Lock down bunker.** One button seals every floor with the existing lockdown rule, and one button opens them.

**Losing it.** If floor 1 is captured, damaged or without power, all three stop. Settings the player made on single floors
stay as they were. Nothing changes owner: a capture takes this floor only.

**Done when:** U3-38 passes.

## 6. Storage (FLR-03, slice 2)

Layout: `storage/layout_storage_v1.json` (17 items, 9 checks pass). Art: `tools/art/g13_floor_storage*.gd`, six views.
It arrives with located stock (LOG-01c), which it is the big version of.

| Part of the floor | What it does in the game |
|---|---|
| High-bay store with two stacker cranes | Four times the small module's capacity for every physical good. |
| Shipment staging, weigh + pack | The next load is staged ahead, so a carrier leaves without waiting for picking. |
| Skip hopper, crushers, metal recovery, picking | Salvage from digging goes from 12 to 24 x depth, plus a small amount of rare metals. |
| Secure salvage cage | Rare metals are kept here. Raiders who take the floor loot the open store first, and reach the cage only after holding the floor for a set time. A locked floor is still not looted. |
| Assay lab | Scenery until slice 6. Then samples wait here for the Geology + materials lab. |
| Aggregate bunkers, conveyors, baler | Scenery until slice 6. Spoil is not a resource before IND-R1 (decision 5), so no aggregate is counted or shown as stock. |

**Slice 6 link.** This line already draws tipping, crushing, sorting and storing spoil. IND-R1's review starts from this
floor instead of designing a second one. Whether a surface spoil yard is still needed is asked there.

**Done when:** U3-37 passes.

## 7. Vehicle workshop (FLR-05, slice 2)

Layout: `workshop/layout_workshop_v1.json` (24 items, 8 checks pass). Art: `tools/art/g13_floor_workshop*.gd`, six views.
It comes with freight, because that is when damaged vehicles start arriving from other bunkers.

| Part of the floor | What it does in the game |
|---|---|
| Four repair bays under a 32 t crane | Four vehicles are repaired at once. Bays 3 + 4 together take the Leviathan; any two bays side by side can. |
| 16 m drive aisle | New and arriving vehicles may use four bays, not two. This is a per-floor value in NET-02's two named vehicle-space functions, never a new hard-coded number. |
| Powerpack shop, engine test cell, track shop, parts store | Repairs run faster than in the small module. They add no new repair cost. |
| Paint booth, weld shop, electronics shop | Where retrofits happen (VEH-02, slice 7). The small module still retrofits, one vehicle at a time. |
| Wash bay | Vehicles arriving for repair or retrofit drive through it first. Look only. |
| Battery shop | UGVs parked here recharge and repair (slice 8). Look only before that. |
| POL store, compressors, water plant, office | Scenery that shows how the floor works. |

A vehicle waiting for a bay queues in the aisle's parking order, and the card says how many are ahead of it.

**The scaffold on bay 4** is for the Leviathan's cutterhead. It stands there while bay 4 is empty and while a Leviathan is in bays 3 + 4. When a
smaller vehicle starts for bay 4 the scaffold is rolled away with its crew and cutter pallet, so the vehicle can be seen and clicked; it comes back when the
vehicle has left. The crane stays. In the art it is its own sheet (`scaffold` in the layer records, `g13_fullfloor_sprites.gd -- --scaffold`).

**Flat floor art lies under the vehicles**, on both full floors: the lube pit of bay 1, the shop and rack slabs, painted edges. Only what stands up is drawn over a
vehicle behind it. In the art the flat pixels are in the shadow layer; a full export puts them back into the props bands, so run `g13_fullfloor_sprites.gd -- --flat`
after it (last, after `--scaffold`).

**Clicking a vehicle** takes the one whose drawn pixels are under the pointer, the front one first, or the nearest one within 6 px. A drag box takes every vehicle it touches.
This holds on every bunker floor of a G13 match.

**Done when:** U3-39 passes.

## 8. Lab (RES-01 to RES-03, slice 6)

Layout: `lab/layout_lab_v1_1.json` (25 items, 8 checks pass). Art: `tools/art/g13_floor_lab*.gd`, six views.

### 8.1 Main lab floor (RES-01)

There is no small Lab module to upgrade, so this floor is built directly on an empty floor.

| Part of the floor | What it does in the game |
|---|---|
| Compute room, research office | Runs any research project, from any branch. Adds one project at a time on top of the surface research building (Proposed). |
| Hot lab, test cell, change rooms and showers | Counter-nanite research: the package lab's tiers can be bought here as well as on the surface. |
| Package clean room, dispatch | Makes counter-nanite packages, with the same types, costs and tier rules as the surface lab. |
| Sample cold store | Holds samples from surveys (DISC-02). |
| Reagent bay, air, effluent and filter plants | Scenery that shows how the floor works. |

- **Where packages go.** They are stock in this bunker. Freight, the lift or a maglev supply car takes them to a surface
  Counter-Nanite facility, where strike teams load as today. A team cannot load inside the bunker.
- **Unlock.** Packages need the same counter-nanite research the surface facility needs. Without it, the floor only does
  research.
- **Staff.** Worker residents, placed by the bunker's automation (rule 9). Fewer staff means slower work, and the card says so.
- **Raids.** DEF-03: a raid pauses the work; captured or destroyed, the floor loses the work in progress.
- The surface research building and the surface package lab keep working as they do now.

### 8.2 Add-on labs (RES-02)

**Owner, 2026-12-15:** labs are added "in modular style (connecting labs to this main lab floor via tunnels, bay doors,
etc)". This replaces decision 4's "single lab" wing: a lab is now either the main floor or an add-on to it.

**Where they go** (Proposed; the free space is Verified). East of the hall, on the same floor:
- A door in the hall's east wall at y 30-34 m. That strip is already clear: the clean room ends at y 30 and dispatch
  starts at y 34.
- A 4 m tunnel with a bay door, then a corridor with **four add-on bays**, two on each side.
- The whole strip is x 84-168 m, y 0-56 m. It misses every shaft in the bunker, at any depth: the Seraph tube and the small
  maglev tube stop north of it, and the terminal lift starts at x 170.

| Rule | Detail |
|---|---|
| Order | "Add lab" on the main lab's card, then pick the type. It takes the next free bay. |
| First add-on | Also digs the tunnel and corridor, so it costs more. |
| Needs | A working main lab. If the main lab goes offline, its add-ons pause. |
| Gives | One more project at a time, in that lab's own branch only. |
| Seen by | Panning east from the lab, as on the Seraph and maglev floors. The main hall still fits the fixed screen. |
| Raids | The bay door can shut. A captured add-on does not give up the main lab, or the other way round. |
| Later types | Adding one is a new entry in the lab table plus its art. No rule changes. |

### 8.3 Geology + materials lab (RES-03)

The one add-on in G13. It does the research step of the discovery chain (DISC-02): a sample goes in; its identity moves
from unknown to tentative to supported; the true origin is never shown.
- It unlocks extraction and refining for each material it supports (DISC-03).
- Unknown and dangerous samples are handled in sealed boxes. They travel from the cold store through the tunnel.
- Without it, finds can be surveyed and sampled, and the card says what is missing to go further.
- **Art: none yet.** RES-03-R does the web research, then a layout, then a contact sheet, each approved before the next.

**Done when:** U3-40 passes.

## 9. First-pass numbers (PROVISIONAL)

Anchors (Verified, `content/buildings.json`, `understrike11.gd`): Motor Pool 450 credits; Research Station 300; small
modules 100-180; Workshop Wing 200. Timber is a quarter of the credits (decision 19).

| Floor | Credits | Ore | Timber | Time | Power use |
|---|---|---|---|---|---|
| Storage, upgrade | 700 | 150 | 175 | 60 s | 30 |
| Vehicle workshop, upgrade | 1,100 | 260 | 275 | 80 s | 50 |
| Security + command, upgrade | 1,000 | 240 | 250 | 80 s | 40 |
| Main lab floor | 1,600 | 300 | 400 | 100 s | 60 |
| First add-on lab, with tunnel | 800 | 180 | 200 | 60 s | 25 |
| Each further add-on lab | 600 | 120 | 150 | 45 s | 25 |

All unlock at Stage 8 with the bunker, except the Geology + materials lab, which comes with the discovery chain.

## 10. Every approved floor and the item that builds it

Checked 2026-12-15 against every file in `contact/floors/`. "Views" counts the main drawings, not close-up loops.

| Approved art | Views | Build item | Slice |
|---|---|---|---|
| Tunnel portal: launch, in service | 2 | LOG-01a | 1 |
| Storage: hall, back rooms, each running / emergency / shutdown | 6 | FLR-03 | 2 |
| Vehicle workshop: the same six | 6 | FLR-05 | 2 |
| Security + command: the same six | 6 | FLR-04 | 4 |
| Wyvern, with build line, hangar, lower store, lift room, turn and full layout | 7 | AIR-03, AIR-08, AIR-11 | 5 |
| Gryphon, with build line, garage, lift room and turntable | 5 | AIR-04, AIR-08, AIR-11 | 5 |
| Basilisk, with hangar, lift room, ramp head and full layout | 5 | AIR-05, AIR-08, AIR-11 | 5 |
| Seraph, with bought module and attached rooms | 3 | AIR-06, AIR-08 | 5 |
| Furies, with the Strix, Harpy and Halo lines, store and lift room | 6 | AIR-07, AIR-08, AIR-11 | 5 |
| Hospital: floor, rooms | 2 | AIR-12 | 5 |
| Deep stores: floor, lift station | 2 | AIR-11 | 5 |
| Lab: the same six | 6 | RES-01 | 6 |
| Maglev terminal: hall, rooms, heavy strip, throat | 4 | LOG-05a to LOG-05f | 9 |

`floor_security_v1*` is the first Security layout, kept as a record. It is not a reference.
