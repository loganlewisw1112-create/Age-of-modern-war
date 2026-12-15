# G13 maglev (LOG-05): design record and build plan

Status 2026-12-12, revised 2026-12-15: the owner's first interview added (section 2, item 0), "sophisticated power" designed, stale rows corrected. This is the full record behind the LOG-05 rows of the [G13 scope](../G13_SCOPE.md) (slice 9).
Every size and position below is read from `docs/g13/maglev/layout_v7.json` (written by
`tools/art/g13_maglev_v7_wireframe.py`), from the art scripts named in each section, or from the QA notes in
`docs/g13/FLOORS_QA.md`. Coordinates are metres: **f** runs along the tracks from the west wall (east is +), **r** runs
across from the north wall (south is +); r < 0 is behind the north wall; 4 m = 1 tile.

Tags: **Verified** = read from the repo or the checks were run; **Inferred** = concluded from what is named;
**Proposed** = written for this plan, not yet approved by the owner.

## 1. Where it stands

| Part | State | Evidence |
|---|---|---|
| Owner design rounds (train, cars, terminal floor v4 → v7.1) | Done, owner decisions recorded below | script headers in `tools/art/g13_maglev_*.gd` (Verified) |
| Terminal floor layout v7.1 | Approved by the owner 2026-12-10 | `tools/art/g13_floor_maglev.gd` line 2; `layout_v7.json` (Verified) |
| Floor art, passes 1, 2, 3, 3b, 3c (four views, 48-frame loop) | Done, committed (`15513e78`, `e015b99f`, `43c40db4`, `2e5be8bd`) | `docs/g13/FLOORS_QA.md` "Maglev terminal floor (LOG-05)" (Verified) |
| Owner sign-off of passes 3-3c | Treated as approved (decision 38, 2026-12-14); written sign-off at the owner's next review | `G13_SCOPE.md`, decision 38 |
| Machine checks | 0 problems in both overlap audits; all 20 layout checks pass; bunker stack 0 conflicts | `g13_maglev_audit.gd`, `g13_maglev_views_audit.gd`, `layout_v7.json` checks, `docs/g13/maglev/stack_fit.json` (Verified as recorded; not re-run 2026-12-12) |
| Car and train design contact sheets, clips, full floor loops (LOG-05-R) | **Committed 2026-12-12** as the binding art reference, `docs/g13/maglev/art/` (section 10) | `docs/g13/maglev/art/MANIFEST.json` |
| Written design brief ("UNDERSTRIKE maglev design brief (G13 LOG-05)") | The owner's answers are now in section 2, item 0. The brief itself is the owner's Claude Doc, not a repo file. Where it differs from this file, this file is newer | read 2026-12-15 (Verified) |
| Game code (sim, data, orders, sprites) | **None.** Nothing under `sim/`, `content/` or `assets/` mentions maglev; every art script says "nothing is written under assets/" | `grep` of `sim` and `content` (Verified) |
| "Sophisticated power" | **Designed 2026-12-15:** [POWER_GRID.md](POWER_GRID.md). Not built | Verified |
| Pushed to GitHub | Yes: merged into `MAIN-g12-current` | `git log` (Verified 2026-12-15) |

**So:** the maglev is designed and drawn; none of it is in the game. The build work is section 9.

## 2. Owner decisions, in order

0. **The interview that set the direction** (owner, 2026-12-10; ten questions, answered one at a time; recorded here
   2026-12-15 because it had only been in the design brief):

   | Question | Decision |
   |---|---|
   | Main job | A fast, **unarmed logistics backbone** between bunkers, faster than LOG-03 rail |
   | How it floats | **One hybrid train**, no wheels. On a power cut it coasts on the side-wall coils, then settles on its skids |
   | Where it runs | **Shares the existing link.** "Lay maglev" puts the trough down one side of the Leviathan gallery; vehicles and carriers keep the other lane |
   | Lining | **Atlas lining required.** Maglev can only be laid on a lined link, so a maglev line can never be caved in |
   | Cargo | Goods, vehicles and people, including evacuations |
   | Trains | **Assembled per order** by the logistics system. The player can save layouts but never has to |
   | Loading | Its own terminal floor |
   | "Sophisticated power" | **A superconducting grid between bunkers.** Every maglev link also carries a power line ([POWER_GRID.md](POWER_GRID.md)) |
   | Speed | **Real speed-up:** hard acceleration to about four times rail speed on long, straight trunk lines; short links and switches stay near rail speed |
   | Look | **Faceted military armour**, deep red coils, the whole train visibly lifting off its skids |

   Changed since by the rounds below: the brief's "container car" (the game has no containers; UM-2 carries pallets), its
   four car types (now nine cars and a nose), and its fixed 20 x 14 terminal floor (now 48 x 29 tiles, panning).
1. **The train** (owner interview 2026-12-10; `g13_maglev_models.gd` header): one hybrid train. It runs in a U-shaped
   concrete trough, cruises on superconducting side-wall coils (SCMaglev-style EDS) and hovers at stations on
   wraparound beam magnets round a centre steel rail (Transrapid-style EMS). No wheels; steel skids. Unarmed
   logistics. A nose car plus cars assembled per order. **No shipping containers: the game has none.** Faceted military
   armour, bunker grey-green with team patches, deep red coils (the Gryphon / Seraph pod colour). Signature: the whole
   train visibly lifts off its skids and red light floods the trough under it.
2. **A dedicated terminal floor** (owner, 2026-12-10; `g13_maglev_station.gd`): full-length platforms, a visible
   bending switch, a transfer table, a vehicle ramp to the freight lift, a troop / evacuation concourse.
3. **v4** (owner 2026-12-10; `g13_maglev_terminal.gd`): two pull-in tracks so transport never stops; loading in
   depth; no swing-out vehicle deck; easy movement for every load in and out. "More realistic design for
   loading/unloading from the train cars in full depth" (`g13_maglev_service.gd`): one bay per kind of load.
4. **v5**: the terminal floor is allowed past the fixed 20 x 14 tile frame ("owner's exception, 2026-12-10",
   `g13_maglev_station_designs.gd`).
5. **v6, round 3** (`g13_maglev_v6.gd`): Q1 A the bunker's main lift stays at its fixed tiles and the terminal gets
   its own lift in the same design; Q2 A a bigger floor; Q3 A double-sided swap bays (CargoBeamer style); Q4 C supply
   cross-dock with AMR carts, plus the high-bay store as an unlockable module; Q5 A an Air Transfer Hangar module and a
   heavy launch tube module big enough for the Anvil, linked to the Serpent Line later.
6. **v7.1, round 4 + bunker-stack fit** (2026-12-10; `layout_v7.json`): the 192 x 116 m floor in section 3. View
   decision **B**: full game scale, the same as every other floor; this floor alone pans. Navigation decision **C**
   ("seamless movement to see the whole floor as player needs"): a live overview map in the bottom card (click or drag
   to move), jump buttons (West bays, Aircraft crane, Yard, Terminal lift, Heavy strip once unlocked), alerts move the
   view, every move glides; edge-scroll, drag and arrow keys also work. Owner condition: lose no depth, detail or
   seamless animation when scrolling.
7. **Bunker stack** (owner, 2026-12-10; `AIR_WING_DESIGNS.md` "Bunker stack"): the maglev terminal is the **deepest**
   floor, under Basilisk, Seraph, Hospital, Gryphon, Wyvern, Furies and Deep stores; floor pitch 24 m. The air wing's
   shared weapons lift runs on down to this floor's weapons lift room.
8. **Art passes, 2026-12-11** (owner feedback each time; `g13_floor_maglev.gd`, `FLOORS_QA.md`):
   - pass 2: real ramps; no random traffic (every vehicle is on a job and starts and ends out of sight); Human A
     vehicle types; the aircraft turn moved onto a 20 m turntable inside the hangar vestibule; easier-to-read tracks;
   - pass 3: ramps drawn depth-sorted; the B0 loader slot; lane-width vehicles only (the 6 m hover APC is off the 7 m
     lanes); turns made in the crossovers; cargo robots onto the pallet conveyor bridge; full-length transfer tables;
     the small launch tube moved west to f 96-114;
   - "where does the pivot go - a tube up, the vehicle storage, or both?" answered **both**: aircraft go through the
     air transfer hangar and up the small tube; vehicles go to a separate vehicle store;
   - pass 3b: the hangar 16 m deeper for a parts store; a 35-cell vehicle stacker; the weapons lift runs both ways; a
     power substation and a vehicle service point added; the spares cage and crew post the owner did not want removed;
   - pass 3c: heavy strip and throat working details (section 6).

## 3. The terminal floor (layout v7.1)

**Size:** f 0-192 m by r 0-116 m (48 x 29 tiles); with the heavy strip unlocked, r 0-152 m. **Tracks** (centre r):
A1 33.1, A2 78.9 (platform tracks), BY 110.4 (bypass), H1 22.5 and H2 89.5 (holding sidings). Every trough is 3.8 m
wide. **Car pitch** 18.6 m.

### 3.1 Strips across the floor, north to south

| Strip | r (m) | Use |
|---|---|---|
| N apron | 0-4.5 | walk: module doors, crane leg runway |
| N module lane | 4.5-11.5 | road, two-way 7 m: lifts, storage, weapons, hangar |
| N ramp line | 11.5-19 | underpass ramps (7.5 m) between the two lanes |
| N bay lane | 19-26 | road, two-way 7 m: A1 outer bays |
| A1 outer zone | 26-31.2 | trays / dock edge |
| A1 | 31.2-35 | platform track |
| A1 inner zone | 35-40.2 | trays / dock edge |
| N island walk | 40.2-46 | troops, fuel racks; the main stairs land at its west head |
| island lane N | 46-53 | road, two-way 7 m: A1 inner bays |
| island ramp line | 53-60.5 | underpass ramps |
| island lane S | 60.5-67.5 | road, two-way 7 m: A2 inner bays |
| S island walk | 67.5-71.8 | troops, fuel racks |
| A2 inner zone | 71.8-77 | trays / dock edge |
| A2 | 77-80.8 | platform track |
| A2 outer zone | 80.8-86 | trays / dock edge |
| S bay lane | 86-93 | road, two-way 7 m: A2 outer bays |
| S ramp line | 93-100.5 | underpass ramps |
| S far lane | 100.5-107.5 | road, two-way 7 m: south side, heavy strip access |
| barrier | 107.5-108.5 | wall |
| BY | 108.5-112.3 | bypass: through trains never stop |
| barrier | 112.3-113.3 | wall |
| S apron | 113.3-116 | walkway; the heavy strip wall once unlocked |

### 3.2 Bays (one car each, f along both platform tracks)

| Bay | f (m) | On A1 | On A2 |
|---|---|---|---|
| B0 | 11.4-30.0 | vehicles 2, swap | vehicles 2, swap |
| B1 | 30.0-48.6 | vehicles, double-sided swap | vehicles, double-sided swap |
| B2 | 48.6-67.2 | supply cross-dock | supply cross-dock |
| B3 | 67.2-85.8 | fuel + bulk | fuel + bulk |
| B4 | 85.8-104.4 | troops | troops |
| B5 | 104.4-123.0 | aircraft, gantry crane | vehicles 2, swap |

Six car slots per platform track. A train stopped with every car centre on its bay centre has its nose tip at f
143.02 (`HEAD` in `g13_floor_maglev.gd`), so a train is a nose car plus up to six cars (Inferred).

### 3.3 Routing rules (owner layout)

- Air cars always stop on A1, because B5 on A1 has the gantry; the yard sets car order so the air car lands at B5 from
  either direction.
- Trains that do not stop take BY.
- Vehicles cross tracks only through the two underpasses; aircraft never use them.

### 3.4 Everything on the floor

| Item | f (m) | r (m) | Level | What it is |
|---|---|---|---|---|
| main lift | 4-20 | 4-20 | surface | the bunker's fixed lift (tiles 1-4, `understrike_floor11.gd` `LIFT = Rect2i(1, 1, 4, 4)`) |
| main stairs | 4-12 | 36-48 | surface | every floor's stairs |
| terminal lift | 170-186 | 45-69 | surface | 16 x 24 m, the same design as the main lift |
| W underpass | 20-34 | 6-107.5 | below | 14 m wide, 6.5 m below the floor, two-way |
| E underpass | 126-140 | 6-107.5 | below | the same |
| W ramp N / island / S | 34-74 | 11.5-19 / 53-60.5 / 93-100.5 | surface | 1:6, descend west |
| E ramp N / island / S | 86-126 | 11.5-19 / 53-60.5 / 93-100.5 | surface | 1:6, descend east |
| T1 transfer table | 152-170.6 | 20.5-37 | surface | moves one car A1 <-> H1 |
| T2 transfer table | 152-170.6 | 76.5-93 | surface | moves one car A2 <-> H2 |
| H1 / H2 holding sidings | 152-190 | 20.6-24.4 / 87.6-91.4 | surface | two cars each |
| gantry N / S leg runways | 105-124 | 0.5-4.5 / 35.5-39.5 | surface | the B5 aircraft crane's legs |
| pallet conveyor bridge | 64-67 | 1-85 | overhead (+7.6 m deck) | pallets between all four B2 docks and the high-bay port; traffic and trains pass under; supports at r 1, 44.8, 69.5, 85 |
| station control booth | 4-16 | 54-60 | surface | glazed booth at the island's west head: signals, swap bays, crossing |
| inspection arch, module lane | 75-77 | 4-12 | overhead | scans every vehicle out of the stacker |
| inspection arch, S bay lane | 76-78 | 85.4-93.6 | overhead | scans every vehicle off A2's swap bays |
| aircraft crossing | 126-146 | 0-26 | crossing | gated: the cart crabs north from the bay lane to the hangar door; barriers stop lane traffic |
| vehicle service point | 142-165 | 53.5-60 | surface | lift bay + charge and inspection bay (section 4.5) |
| power substation | 172-190 | 12-18.5 | surface | fenced transformers and switchgear for the coils and lifts |

**Crossovers** (vehicle turns across the island): W f 20-34 (14 m, over the tunnel), mid f 74-86 (12 m), E f 126-140
(14 m, over the tunnel). **North-wall doors:** blast door f 20-28, stacker door f 50-58, pallet door f 70-78,
hangar door f 126-146.

### 3.5 Modules behind the north wall (unlockable)

| Module | f (m) | r (m) | Contents |
|---|---|---|---|
| weapons lift room | 16-38 | -18-0 | compact 22 x 18 m; holds the air wing's shared weapons lift shaft (x 20.4-27.6, y -9.4..-0.6), extended down one floor |
| storage module | 44-86 | -36-0 | vehicle stacker (west) + pallet high-bay (east), shared shuttle aisle |
| stacker returns lift / spur | 44-48 / 24-48 | -34..-25 / -36..6 | vehicles come back up into the stacker from the W underpass, 6.5 m down |
| air transfer hangar | 90-152 | -64-0 | stalls, re-wing station, small launch tube, parts store |
| hangar vestibule | 122-150 | -25-0 | 28 x 25 m door bay, inner door f 130-142 north to the re-wing bay |
| aircraft turntable | 126-146 | -22..-2 | 20 m: turns a stowed Wyvern (17.1 m diagonal) clear of every road and track |
| re-wing bay | 122-152 | -48..-26 | the re-wing gantry puts the outer wings back on |
| hangar stalls | 90-120 | -24-0 | two ready airframes, wings on |
| small launch tube | 96-114 | -44..-26 | jets and helicopters; auto or player-selected launches |
| hangar parts store | 90-152 | -64..-48 | two rack rows and a mobile stacker robot (dock in the north wall) |

### 3.6 The heavy strip (unlockable, r 116-152)

| Item | f (m) | r (m) | What it is |
|---|---|---|---|
| heavy troughs | -8-200 | 119-131 | Serpent Line twin trough, Anvil gauge, through both end walls |
| heavy gantry | 70-100 | 117-146 | 28 m span RTG over troughs and lane; legs at r 117.5 and 145.5 (an Anvil on the SPMT clears the south legs) |
| SPMT lane | 28-156 | 133-143 | self-propelled modular transporter lane |
| heavy lift | 4-28 | 132-152 | 24 x 20 m, Juggernaut-class |
| big launch tube | 156-188 | 134-152 | the Anvil (21.3 x 12.2 m) and smaller |

### 3.7 The link throats (both ends)

A single link track (r 72) comes through a portal and fans out to A1, A2 and BY in a 200 m throat cavern (f -200..0 at
the west end; the east end is the same, mirrored). Two Transrapid-style bending-beam switches: S1 sends a train to BY
or on along the main; S2 sends it to A1 or A2. 60 m was too short for maglev curves (pass 3). S2 runs f -140..-90 in the
layout and the art (the throat art was redrawn to the layout on 2026-12-14, decision 34).

## 4. The trains and what each bay does

### 4.1 Cars (`g13_maglev_models.gd`, `CARS`)

| Id | Car | Length | Carries / how it unloads |
|---|---|---|---|
| UM-1 | Stiletto nose car | 20 m | crew cab, sensor head, cryogenic plant (keeps the magnets cold), debris plough |
| UM-2 | supply car | 18 m | 26 pallets (13 rows of 2: ammo, food, medicine, timber); shutters roll up and a roller floor pushes whole rows sideways onto the dock conveyor |
| UM-3 | tanker car | 18 m | fuel or water, 60 m3 saddle tank; amber band = fuel, blue = water |
| UM-4 | vehicle carrier | 18 m | 2 sliding vehicle trays, side transfer (CargoBeamer); vehicles loaded facing the road out drive straight off |
| UM-5 | troop / resident car | 18 m | double deck, 48 seats or 72 evacuees, 4 plug doors |
| UM-6 | bulk hopper car | 18 m | ore, salvage, rare metals (spoil once it is a resource); 3 pockets, bottom gates over the pit grates |
| UM-7 | airframe car, Wyvern | 18 m | 1 Wyvern wings off; panels in the well; side cradle |
| UM-7B | airframe car, Basilisk | 18 m | 2 Basilisks wings off |
| UM-7D | drone canister car | 18 m | 48 Furies canisters in 4 cassettes: one chain magazine |
| UM-8 | air magazine car | 18 m | 4 vented cells (bay racks, pods, belts, noses, flares); blow-out roof vents |

Hover gap drawn 0.32 m, about twice the real 100-150 mm so it reads at game scale (`LIFT_M`). Car floor 1.25 m above
the trough floor = platform height.

### 4.2 Bays

- **Vehicles (B0, B1; A2 B5):** pullers draw both trays sideways at once onto the staging lane; vehicles drive off
  toward the ramps, the stacker or the lifts. B1 is double-sided: outbound trays slide out one side while pre-staged
  trays slide in from the other in the same move.
- **Supply cross-dock (B2):** dock conveyors at floor height, pallet lift towers on all four B2 docks up to the
  conveyor bridge, AMR carts; pallets ride to the high-bay port in the north wall and back.
- **Fuel + bulk (B3):** top-loading rack (gangway, loading arm, earth clamp with a permissive light, pump skid, flow
  meter); bulk drops through trough grates into a pit belt and a bucket elevator to storage.
- **Troops (B4):** platform screen doors in line with the plug doors, gap-filler plates, walkways to the main stairs.
- **Aircraft (A1 B5):** the gantry lifts a wings-off airframe between the air car and the airframe cart.

### 4.3 One loop of the main view (48 frames; `g13_floor_maglev.gd`)

Every actor has its own timeline (t = PH + k); vehicle k at PH 1 stands where vehicle k + 1 stood at PH 0, so every
loop is seamless. Main events: the A2 B1 swap (one vehicle a loop); the aircraft delivery (gantry lowers a Wyvern onto
the cart .00-.12, the cart crosses north over the gated crossing .32-.48, the turntable turns it .48-.56, into the
hangar .56-.62, back out empty .70-.76); the terminal lift down with two vehicles .00-.20, up empty .55-.80; B2 pallets
on the bridge; B3 fuel through the rack arm; B4 a file of troops to the main stairs.

### 4.4 The rooms view (`g13_floor_maglev_rooms.gd`)

Vestibule turntable turns the airframe nose-north; the cart runs it through the inner door into the re-wing bay; the
re-wing crane lifts it, turns it nose-west and refits the outer wings; the tube's self-driving cradle takes it west
into the small launch tube and rises with it to the surface iris, then returns empty. The vehicle stacker (35 cells:
two 4-tier racks, five 4 m columns, a rail-guided crane, the returns lift and an I/O conveyor) sends one vehicle out
each half loop and puts the returned one away in the emptied cell. The pallet high-bay takes pallets off the bridge
port at 7 m and sends others back. The weapons lift room: shelving on three walls, two pick slots, a robot cart loads
the shared weapons lift; the lift brings unspent loads back down; a service stacker puts returns away and restocks.

### 4.5 Vehicle service point and substation (pass 3b)

Lift bay (f 143-152.6): four mobile column lifts raise a vehicle 1.7 m; wheel dolly, hose-reel boom, oil caddy, tyre
changer, wheel balancer. Charge + inspection bay (f 154.6-164.6): inverted pantograph charger, charger cabinet, a
rail-mounted inspection arch over an underbody camera strip. Fluid island between the bays. The substation is fenced
transformers and switchgear.

## 5. The heavy strip loop (`g13_floor_maglev_heavy.gd`)

A heavy train (power car 20 m, two 26 m flatcars, power car 20 m) comes in from the west portal and stops with its
Anvil under the gantry; the gantry sets the Anvil on the SPMT; the train leaves east empty; the SPMT drives the Anvil
into the big launch tube; the cradle rises to the surface iris and comes back empty; the Juggernaut waits on the heavy
lift deck. Pass 3c details: raised control cabin (f 100-110, r 148-154; LOAD / TRANSFER / LAUNCH board), two foam
monitors with hydrants (f 60, 140), Anvil cargo-pod staging rack (f 34-62, r 147-151) with a pod loader and inspection
stand, launch beacons (.7-.98), gantry stair and gangway (f 101-104), heavy lift barrier at f 28.6.

## 6. The throat loop (`g13_floor_maglev_throat.gd`)

An inbound train runs S1 (main) and S2 (A2) into A2 .00-.30; S2 throws to A1 .30-.36; a train leaves A1 westbound
.36-.68; S1 throws to BY and S2 back to A2 .70-.76; a through train runs the bypass eastbound .76-.98; S1 back to main
.98-1.0. Each switch throws about 5 m at its free end. Pass 3c details: route indicators before both switches, switch
cabinets (point machine, beam heater), four jet fans, a cable trough with junction boxes every 25 m, two refuge
niches, maintenance walkways along the A1 and BY branches.

## 7. Checks run (Verified as recorded in the QA notes and the layout JSON)

- `tools/art/g13_maglev_audit.gd`: the main floor, every vehicle, the cart and its Wyvern, troops, against every
  fixed item and each other, 48 frames: 0 problems.
- `tools/art/g13_maglev_views_audit.gd`: the three extra views, sampled four times a frame, including the throat
  details against every trough and both switch sweeps: 0 problems.
- `tools/art/g13_maglev_v7_wireframe.py`: 20 layout checks, all pass. Among them: no two surface items overlap; every
  bay opens straight onto a road; module doors clear of crane legs; the cart path north misses the small tube; the
  turntable fits a Wyvern turning in place (20.0 m vs 17.1 m + 1.5 m); 6 cars fit the platform; every crossover takes
  one turning APC; main stairs land 1 m clear of A1; the weapons lift room holds the shared shaft spot.
- `tools/art/g13_bunker_stack_fit.py`: 40,320 orders of the seven air floors and this floor; the chosen order has 0
  conflicts (`docs/g13/maglev/stack_fit.json`).

## 8. Known limits and open questions

**Art limits** (`FLOORS_QA.md`): the rooms view cuts loads off where they rise into the floor above instead of fading
them; in the throat a train always draws over its trough; the heavy strip uses the owner's local Anvil and Juggernaut
models when present (not in the repo), otherwise same-size blocks; the high-bay's cross-dock pallet does not match
the bridge pallets one for one; the hangar robot's crate and the high-bay pallet are separate loops; vehicles in the
service point stay parked; the switch throw is about 5 m (a real low-speed Transrapid switch: 3.65 m).

**Answered by the owner, 2026-12-14: every recommendation below accepted** (decisions 34-42 in the scope's table):
1. **Switch S2's extent** (decision 34): the layout said f -140..-90, the throat art f -140..-105. Done: the art was redrawn to f -140..-90 (2026-12-14).
2. **"Sophisticated power"** (decision 35): its own research item and design in slice 9. Design written 2026-12-15:
   [POWER_GRID.md](POWER_GRID.md).
3. **The Serpent Line** (decision 36): the heavy strip's troughs are "Serpent Line, Anvil gauge", linked "later". No plan item
   builds or routes the Serpent Line. Answered: the heavy strip stays inside one bunker in G13; the network is the owner's later call.
4. **Floor size against the fixed frame** (decision 37): decision 4 of the scope keeps "fixed floor and frame; the dig zone is not
   enlarged". The maglev floor is a written owner exception (v5, then view decision B). FLR-01 has to support a
   larger floor that pans (LOG-05a).
5. **Lane width check** (decision 40): one layout check rests on "Stryker width 2.72 m", marked Unverified in the JSON itself.
6. **Commit the contact sheets** (decision 39): done 2026-12-12 (section 10).
7. **Formal sign-off** of art passes 3-3c (decision 38; Inferred only, section 1).
8. **The heavy strip's Anvil and Juggernaut models** (decision 41): the heavy view was drawn with the owner's local
   model files (`tools/art/g13_anvil_dropship_model.gd`, `tools/art/g13_juggernaut_model.gd`), which are not in the repo;
   without them the view re-renders with stand-in blocks. The committed loop is the reference either way.
9. **Which clips are final** (decision 42): section 10 marks four clips superseded by the v7.1 floor (Inferred).

## 9. Build plan for the game (Proposed)

Nothing below exists in code. LOG-05 depends on LOG-04 (hubs, stations, freight lifts) and LOG-05-R; LOG-04 depends
on LOG-03 (rail) and the slice 1-2 network (LOG-01a-e). Sizes are my estimates, not reviewed.

| ID | Build item | Done when | Size | Depends on |
|---|---|---|---|---|
| LOG-05a | **Maglev terminal floor type.** A floor of 48 x 29 tiles (+9 tiles of heavy strip once unlocked) that pans, built only as a bunker's deepest floor; the main lift at its fixed tiles, the terminal lift at f 170-186, r 45-69; layout read from `layout_v7.json`. Includes the power substation. View: decision B (full scale, pans) and navigation C (overview map, five jumps, alerts move the view, eased moves, edge-scroll / drag / arrows). | A bunker builds it as its deepest floor and no other; the player reaches every jump; every loop keeps running off screen (a loop's frame after scrolling away and back matches its clock) | One slice | FLR-01, LOG-04 |
| LOG-05b | **Maglev link and throats.** "Lay maglev" on an Atlas-lined link only: the 3.8 m trough and its power line go down one side of the gallery and the other lane stays a road. Then a 200 m throat at each end of the floor with switches S1 and S2; tracks A1, A2, BY, H1, H2; the three routing rules in 3.3. | A sim test sends a stopping train to A1 and A2 and a non-stopping train on BY; an air car always lands at A1 B5; routes are deterministic on five seeds | One slice | LOG-05a, LOG-01b |
| LOG-05c | **Trains and cars.** Definitions for UM-1 to UM-8 (ten cars) with their loads; a train is a nose car plus up to six cars, assembled per order; unarmed; hover lifts at stations, settles on its skids when powered off. Speed-up as in section 2, item 0. In-game sprites from the approved designs, moving parts to MOTION12. | Each car loads and unloads its load kind in a sim test; goods are counted once before, in transit and after; MOTION12 check passes | One slice | LOG-05b, LOG-05-R |
| LOG-05d | **Bay services.** The six bays of 3.2 with their machinery (trays and swap, cross-dock and bridge, fuel rack and bulk pit, troop doors, aircraft gantry), the transfer tables T1 / T2 and sidings H1 / H2, the two underpasses and six ramps, inspection arches, the control booth. | A full train is served at all six bays at once with no unit crossing a track except through an underpass (sim test); a car is moved A1 -> H1 and back by T1 | One slice | LOG-05c |
| LOG-05e | **Modules (unlockable).** Weapons lift room on the shared shaft (AIR-11); storage module (35-cell vehicle stacker with returns lift, pallet high-bay); air transfer hangar (vestibule turntable, re-wing bay, stalls, small launch tube, parts store); vehicle service point. (The power substation moved to LOG-05a: no train runs without it.) | Each module unlocks, builds and runs its job; an airframe goes car -> gantry -> cart -> turntable -> re-wing -> small tube -> surface iris in one order; the stacker store never runs down in a 10-loop test | One slice | LOG-05d, AIR-11, AIR-01 |
| LOG-05f | **Heavy strip (unlockable).** Heavy troughs, 28 m gantry, SPMT lane, heavy lift (Juggernaut-class), big launch tube (Anvil). Inside one bunker only in G13 (decision 36). | An Anvil arrives by heavy train, goes gantry -> SPMT -> big tube -> surface iris; the Juggernaut uses the heavy lift; counted once throughout | One slice | LOG-05e, ANV-02, JUG-01 |
| LOG-05g | **Gate, orders and shipments.** Everything maglev unlocks at Stage 10 (decision 6; G14 moves the gate). Maglev joins LOG-01e's standing shipments and "send this vehicle" as a route type. | Below Stage 10 every maglev order is refused with a plain reason; at Stage 10 a standing order "keep X at bunker B" chooses maglev when it is the connected route | Small | LOG-05b, LOG-01e |
| LOG-05h | **Attacks and cuts.** DEF-02 and DEF-04 extended to maglev links, throats and terminals; a cut link mid-trip reroutes or holds the train with a plain reason (LOG-02b's rule). | Sim test: a link cut mid-trip; no duplicate or vanished cargo; an undiscovered maglev link cannot be targeted | Small | LOG-05b, DEF-02, DEF-04 |
| LOG-05i-R | **Art for the grid:** the substation tripped and wrecked, the vapour vent, the line's cut and cooling states, Network page icons. | Owner approves the contact sheet | Small | - |
| LOG-05i | **Sophisticated power:** the superconducting grid of [POWER_GRID.md](POWER_GRID.md). | U3-41 and U3-42 in the scope pass | One slice | PWR-01, LOG-05a, LOG-05b, LOG-05i-R (drawing) |

FCT-S9 (faction lock), SAFE-S9 (saves and hashes) and PLAY-09 (the close-out match) already name maglev. Proposed
additions to them: FCT-S9 refuses every LOG-05a-h order to non-Human-A sides, by capture, editor, old saves and
difficulty overrides; SAFE-S9 adds a save mid-trip, mid-switch-throw, mid-transfer-table and mid-launch, each
resuming with an identical hash; PLAY-09 includes one maglev terminal with at least one train served at every bay.

**Test rows** added to the scope's "Done when" table (Proposed):
- U3-32 maglev shipment: a sim test ships goods, a vehicle and troops by maglev between two bunkers; stock before =
  stock after + in transit.
- U3-33 maglev routing: the three routing rules hold on five seeds; the same seed gives the same routes.
- U3-34 maglev cut: a link cut mid-trip reroutes or holds the train with a stated cause; nothing duplicated or lost.

## 10. Final art: the binding reference for the game

Owner, 2026-12-12: "make sure every final art piece/animation/etc for maglev system is provided in full in addition
to g13 - so when we build g13 - it uses our art as exactly what i want to see in game".

**Rule.** Every in-game maglev sprite, animation and floor is built to match the items marked **final** in
`docs/g13/maglev/art/MANIFEST.json`. A difference is allowed only with the owner's approval. Items marked
**superseded** are the design record, not a reference. The labelled sheets and close-ups
(`docs/g13/contact/floors/floor_maglev*_sheet.png`) and the layout (`docs/g13/maglev/layout_v7.json`) are binding too.

**What is in `docs/g13/maglev/art/`** (written by `tools/art/g13_maglev_art_package.py`):
- `sheets/`: the car and train design sheets as drawn (`maglev_cars.png`, `maglev_cars_outlines.png`, `maglev_train.png`,
  `maglev_air_cars.png`).
- `clips/`: 14 animation clips, each twice: a captioned GIF preview (12 fps) and a **lossless** WebP with every frame
  at full size. Final: lift-off (the signature), switch, transfer table, link gallery, and the six bay-loading clips
  (troops, supply, bulk, fuel, vehicles, airframe). Superseded (v4 / v5 floors, Inferred): move-up at the 80 m
  platform, the v5 terminal, the v4/v5 lift core, the v5 weapons lift room.
- `floors/`: the four floor views (platform hall, rooms, heavy strip, throat), all 48 frames each at full size,
  **lossless** WebP.
- `MANIFEST.json`: for every file its status, source script, exact command, size, frame count, file sha256 and the
  sha256 of every frame's RGBA pixels.

**How the build proves a match.** Decode the reference WebP, render the game's version of the same frame, compare.
The packer itself decodes every WebP it writes and checks each frame against its source PNG pixel for pixel, so the
reference is exact. A re-render of the art scripts can be checked against `frame_rgba_sha256` (the heavy view only
with the two local model files present).

## 11. Files

Layout: `docs/g13/maglev/layout_v7.json`, `tools/art/g13_maglev_v7_wireframe.py`; stack: `docs/g13/maglev/stack_fit.json`,
`docs/g13/maglev/floor_pitch.json`, `tools/art/g13_bunker_stack_fit.py`. Floor art: `tools/art/g13_floor_maglev.gd`,
`g13_floor_maglev_rooms.gd`, `g13_floor_maglev_heavy.gd`, `g13_floor_maglev_throat.gd`. Machinery: `g13_maglev_models.gd`
(cars), `g13_maglev_station.gd`, `g13_maglev_service.gd`, `g13_maglev_lifts.gd`, `g13_maglev_v6.gd`. Earlier rounds:
`g13_maglev_terminal.gd` (v4), `g13_maglev_station_designs.gd` (v5), `g13_maglev_v6_designs.gd`, `g13_maglev_designs.gd`
(car sheets). Audits: `tools/art/g13_maglev_audit.gd`, `tools/art/g13_maglev_views_audit.gd`. Renders:
`docs/g13/contact/floors/floor_maglev*` (sheets and loop GIFs).
