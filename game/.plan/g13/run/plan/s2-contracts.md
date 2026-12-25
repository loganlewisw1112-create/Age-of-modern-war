# G13 slice 2 contracts: DRAFT (arch2, 2026-12-16). Numbered D1-D16 so they cannot be confused with slice 1's C1-C14 / A1-A20 / R9-R16.
Plan: RUN/plan/s2.md. Slice 1 contracts (RUN/CONTRACTS.md) still hold; where a D line differs, the D line wins for slice 2 code only.
Line numbers read on the tree at c460ec4b (2026-12-16). Slice 1 is still in review: every builder re-greps the FUNCTION named next to each line before editing.
Tags: **SRC** = from a doc (cited). **PROVISIONAL** = a doc number marked provisional. **PROPOSED** = no source gives a number; arch2 proposes it.
Owner column: the work package (plan/s2.md) that writes the name. Everyone else only calls it.

## D1. Switches (owner WP6)
- No new top-level switch: slice 2 runs when `cfg.network13` is on (C1). Nothing in D2-D16 creates a key unless `Network13.on(w)`.
- `cfg.practice13_s2: bool` (needs practice13). `SimWorld.validate_config`: "practice13_s2 must be true or false.", "practice13_s2 needs practice13."
  Launch: `--autostart-options=network13,practice13,practice13_s2`.
- Old G12 save into G13 (U3-35): `--load-options=network13` (new, main.gd) sets `cfg.network13 = true` on the loaded world and calls
  `Network13.adopt(w)` once, right after load. `adopt` = `setup` + `register_bunker` for every live `ENTRANCE` with floors whose owner's
  faction_def is human_a, in ascending entrance id. Nothing else changes. Without the option a G12 save stays G12 (rule 2).
  Refusal text when a non-G13 save is asked to upgrade: the button is not shown (G13 off).

## D2. Files (no class_name; preload by const; G12 files reach them only through `SimWorld.<Name>` consts added to world.gd beside :20)
| File | Creates | Then owns | Holds |
|---|---|---|---|
| sim/systems/stock13.gd | WP6 | WP6, then WP9b | located stock: capacity, put/take, spend_at, reconcile, intake from the surface, loot, totals, count check part |
| sim/systems/freight13.gd | WP6 (stub) | WP8b | standing orders, shipments planner, suggested plans, one-shot ship |
| sim/systems/fullfloor13.gd | WP6 (stub) | WP9a, then WP9b | upgrade / cancel / clear / fill-in / switch, look_state, bay points, repair rate, repair queue |
| sim/systems/raids13.gd | WP6 (stub) | WP10 | link discovery (`seen`), link raids, carrier loot/destroy |
| content13/units13.json, content13/production13.json | WP7 | WP7 | the carrier unit and its recipe (res://content13/, never content/) |
| presentation/hud/freight_page13.gd | WP11a | WP11a | Stock page rows + buttons |
| presentation/hud/floor_card13.gd | WP11a (stub) | WP11b | full-floor buttons on the floor card |
| presentation/view/full_floor_view13.gd | WP11b | WP11b | full floor drawing from the art manifest (hall + back rooms, three states, dig and fit stages) |
| assets/art/g13_carrier/, assets/art/g13_floor_storage/, assets/art/g13_floor_workshop/ | ART1 / ART2 | same | sprites + manifest.json (names, sizes, pivots, frames, hz, sort keys, per-state draw lists) |
| tools/art/g13_carrier_sprites.gd, tools/art/g13_fullfloor_sprites.gd | ART1 / ART2 | same | sprite exporters built on the approved generators |
world.gd consts: `Stock13`, `Freight13`, `FullFloor13`, `Raids13` (WP6). Content13 gains `units()`/`production()` bodies (WP7).

## D3. State added to sys_state.network13 (ver stays 1; every new key optional, read with `.get(k, default)`, created only by a write)
```
bunkers[<entrance_id>] += {
  "stock":  {<key>: int},            # located stock in this bunker (D4 keys); absent = all 0. Written only by Stock13.
  "held":   {<key>: int},            # stock frozen in a bunker its owner lost (D5 capture); absent = none
  "intake": int                      # tick of the next surface intake step (D5); absent = 0
}
links[<id>] += {"load": int}         # trips in phases in_link/held/returning on this link (replaces Trips13._link_load's sort);
                                     #   kept by Trips13 on every phase change; absent = 0; count_check recomputes and compares
trips[<id>] += {
  "kind":  "vehicle" | "carrier",    # absent = "vehicle" (slice 1 trips)
  "job":   shipment_id | -1,         # carrier trips only
  "home":  entrance_id               # carrier trips only: where it goes back to when the job is done
}
"orders":    {<order_id>: {"id", "owner", "bunker": entrance_id, "key": String, "amount": int, "source": "surface" | entrance_id,
                           "plan": String}}          # "plan" = the suggested plan text, "" while the order is met or moving
"shipments": {<ship_id>: {"id", "owner", "order": order_id | -1, "from": entrance_id, "to": entrance_id,
                           "carrier": unit_id, "trip": trip_id | -1,
                           "state": "assigned" | "to_source" | "loading" | "moving" | "unloading" | "returning" | "held" | "failed",
                           "goods": {<key>: int},     # what the carrier carries NOW (also in carrier.cargo.goods, D6) - one truth: see D6
                           "want": {<key>: int},      # what the job asked for
                           "ticks": int, "reason": String}}
"seen":      {<fid>: {<link_id>: tick}}               # Raids13 discovery record per raider side (D12)
"link_raids":{<link_id>: {"owner": fid, "cell": int, "since": tick, "strength": int}}  # Raids13; one raid per link
```
Floor / room keys (only when on; G12 code ignores them):
- `room.full13 = "storage" | "workshop"` once upgraded. `room.type` is NEVER changed, so every G12 rule that reads "storage"/"workshop" keeps working (decision 43).
- `room.up13 = {"type", "phase": "dig" | "fit", "ticks": int, "total": int, "paid": {cost}, "owner": fid, "reason": String}` while upgrading.
- `room.off13 = true` while the player has switched a full floor off (D10). Mirrors to `room.enabled = false` for storage (G12 flag).
- `room.queue13 = [unit_id, ...]` repair queue of a full workshop floor (D11).
- `floor.cage13 = {"since": tick}` raiders holding a full Storage floor (D9).
Unit keys: carrier `cargo = {"goods": {key: int}, "vehicle": {unit dict} | {}}` (absent = empty). count_check already recurses into `cargo` (A18).

## D4. Located stock keys and capacity (owner WP6; numbers WP9b for the full floor)
- `Stock13.KEYS = ["salvage", "ore", "fuel", "ammo", "rare_metals", "timber", "food"]`: world.gd LEDGER_KEYS (:851) minus credits, plus food.
  food exists only when `Food12.on(w)` (sys_state.food12) and only for sides that have it (Food12.has_food); the Machine has none.
  Credits stay side-wide (scope :162). New keys (slice 3, 6) are appended here and nowhere else.
- `Stock13.capacity(w, entrance, key) -> int` = sum over the bunker's floors of: finished small Storage (room.type "storage", not fitting) CAP_SMALL;
  full Storage (room.full13 "storage", not fitting, not off) CAP_FULL = 4 x CAP_SMALL (SRC FULL_FLOORS.md section 6 "four times").
  A floor being fitted out holds nothing new but keeps what it had (D8 fit rule). No Storage -> 0.
- CAP_SMALL = 400 per key (PROPOSED; anchor: G12 raid loot 40 = a tenth, understrike11.gd:807). CAP_FULL = 1600 (SRC ratio, PROPOSED base).

## D5. The ledger and located stock: the one rule (owner WP6)
- The side ledger (`w.factions[fid].stock`, world.gd :851-:905) stays the ONLY place `w.can_afford` / `w.spend` / `w.credit` look. G13 never
  changes those three functions. Located stock is a PART of the ledger: it says where some of it is.
- Invariant L (checked by `Stock13.check(w) -> Array[String]`, joined into `Network13.count_check`): for every side and every key,
  `sum(bunkers[*].stock[k]) + sum(carrier cargo goods[k] of that side's carriers) + sum(held[k] of that side) <= ledger[k]`
  (food: `Food12.stock(w, fid)`). Surface pool = ledger - that sum. Nothing is ever counted in two places.
- `Stock13.reconcile(w)` (Network13.tick step 0, sides and keys sorted): if a ledger dropped below the located sum (a surface spend, food eaten),
  the shortfall is taken from bunker stock: the bunker holding most of that key first, ties lowest entrance id. Cargo in a carrier is never
  taken (it is moving); `held` is never taken. Event Network13StockDrawn{owner, key, amount, building_id} once per bunker per change.
  Reason (D15): goods go up the lift when the surface needs them.
- `Stock13.spend_at(w, entrance, cost, cause) -> bool`: bunker-local costs. Credits from the ledger. Each physical key: from this bunker's stock
  first, the rest from the surface pool ONLY if `Stock13.entrance_open(w, entrance)` (entrance floor B1 operational, no raid on it, lift has
  power or reserve). Then `w.spend(fid, cost, cause)` once for the whole cost (ledger), and the bunker stock is lowered by the local part.
  `Stock13.can_spend_at(w, entrance, cost) -> String`: "" or "Not enough %s in %s (%d here; the entrance is shut)." / G12 can_afford text.
  Slice 2 callers (WP6 changes them): Links13 bore / lining / reopen ore, the portal plan cost, D8 upgrade cost. G12 bunker costs
  (rooms, wings, excavation) are NOT switched in slice 2 (Q3 in plan).
- `Stock13.put(w, entrance, key, n) -> int` (returns what fit under capacity; never above the surface pool) and `take(w, entrance, key, n) -> int`.
  Only Stock13, Freight13 (load/unload through Stock13) and D9 write stock.
- Intake from the surface: an order with `source "surface"` fills its bunker through its own entrance: every INTAKE_TICKS = 20 (PROPOSED) ticks
  (`(tick + entrance_id) % 20 == 0`), up to INTAKE_STEP = 10 (PROPOSED: 10 units / s) units of that key move from the surface pool to the bunker,
  while `entrance_open`. Nothing moves without an order (no silent move, Specs/05:18).
- Capture (entrance.owner changes, Network13 owner sync): the old owner's located stock in that bunker moves to `held` (still in the old owner's
  ledger, unspendable, invisible to reconcile). Retaken by the same owner: `held` returns to `stock` (up to capacity; the rest is surface pool).
  Destroyed: `held` and `stock` leave the old owner's ledger (`w.spend(..., "network13_stock_lost")`), event Network13StockLost.
  A capturing side never gets the stock into its ledger by capture (a capture never transfers the network, decision 16); looting is D9 / D12.
- G13 off: none of this runs. G12 save adopted (D1): every bunker starts with no `stock` (all goods are in the surface pool).

## D6. The carrier (owner WP7 data; WP8a behaviour)
- Unit id `a_g13_carrier`, name "Dray Freight Carrier" (SRC carrier RESEARCH.md title "Dray"), in res://content13/units13.json.
  `Content.unit(id)` (sim/content.gd:196) falls back to `Content13.units()` ONLY for ids missing from the G12 table, so G12 lookups are byte-identical.
  Fields (all PROPOSED unless marked): hp 700 (between a_apc 520 and a_mb_leviathan 1300), armor "medium", speed 2.4, pop 0 (uncrewed: SRC
  RESEARCH.md Q5), understrike_bays 1 (Q1 in plan), lift weight heavy (3), `carrier13: {"pallets": 18 (SRC 3 x 6), "pallet": 25 (PROPOSED),
  "load_ticks_pallet": 20, "load_ticks_staged": 100, "vehicle_ticks": 800 (SRC "about 40 s, PROVISIONAL")}`, move class ground, no weapon,
  `anim61.motion12 = {"kinds": ["wheeled"]}` (D16).
- Recipe (content13/production13.json): built at a bunker entrance whose bunker has a finished Workshop (small or full) with a free bay, like a borer.
  cost credits 600, ore 150 (PROPOSED; no timber: units never cost timber, rule 5), time 30 s (PROPOSED). Offered only through
  `Content13.unlocks(w, "a_understrike_entrance")` (on only); production.gd's bunker branch (:29-35, :148-151) treats `Content13.is_carrier_recipe`
  like a borer recipe (workshop bay), never like infantry.
- Fits on the carrier (SRC RESEARCH.md section 5, Q2): a vehicle fits when its def is in `Content13.CARRY_FITS` (list built by WP7 from measured
  sizes against 3.7 m wide x 10 m long x 3.3 m tall; a_apc is measured and fits). Not borers, not aircraft, not another carrier.
- `cargo.goods` is the ONE truth for goods in transit; `shipment.goods` mirrors it and count_check compares them.
  `cargo.vehicle` holds the passenger unit dict (out of every floor list and out of w.entities while carried).

## D7. Commands (add to SimWorld.COMMANDS, handler Network13; bunker commands carry building_id, never unit_ids)
Common refusals first (C5 1-4 and A4); then, BEFORE any other check, `Network13.validate_command` refuses any present id field that is not an
int (B-010 pattern): "That order is not valid." Every apply builds the whole record, then stores it (revb1 F1: nothing half-applied).
| type | fields | specific refusals (exact text), in order | owner |
|---|---|---|---|
| network13_keep | building_id, key, amount (int >= 0; 0 = remove), source ("surface" or entrance id) | "Choose a stored good." (key not in KEYS or food off) / "This bunker has no Storage: build one to hold goods." (capacity 0) / "Keep at most %d %s here: that is this bunker's Storage." (amount > capacity) / source bunker: "Choose another bunker of yours as the source." / "There is no open link to %s." (no route now: refused only when no link EVER joins them; a cut link is a plan, not a refusal) | WP8b |
| network13_ship | building_id (source), to_bunker, key, pallets (1..18) | "Choose a stored good." / "Only %d %s is stored here." / "%s has no room for %s." / "No free carrier in %s: build one in the workshop." / "There is no open link to %s." | WP8b |
| network13_load_vehicle | building_id, carrier_id, vehicle_id | "Choose a carrier." / "This carrier is busy." / "This carrier already carries %s." / "Park the vehicle on the carrier's floor." / "%s does not fit on the carrier." | WP8a |
| network13_unload_vehicle | building_id, carrier_id | "This carrier carries no vehicle." / "No free bay on B%d to unload into." | WP8a |
| network13_send_vehicle (extended) | + carrier: a carrier with or without cargo may be sent; it keeps its cargo | slice 1 texts, plus for a loaded carrier: "%s has no room for this load." (goods over the destination's free capacity) | WP8a |
| network13_set_home | building_id, carrier_id | "Choose a carrier." / "This is already its home." | WP8a |
| network13_upgrade_floor | building_id, floor_id | "Choose a floor with a small Storage or Workshop." / "This floor is already a full floor." / "This floor is being upgraded." / "Reach Stage 8 first." / "Secure this sector first: it is raided or held." / "Let crews repair this floor first." / "Restore bunker power." / "Parked vehicles here have nowhere to go: free %d bay(s) on another floor." / "%s stands where the new rooms go: fill it in first (half its price back)." (names the wing or corridor; the card shows Fill In) / FloorTypes13.clash text / `Stock13.can_spend_at` text | WP9a |
| network13_cancel_upgrade | building_id, floor_id | "This floor is not being upgraded." / "The fit-out has started: it cannot be cancelled now." | WP9a |
| network13_clear_module | building_id, floor_id | "This floor has no module." / "Finish or cancel the upgrade first." / "Move the vehicles off this floor first." / "Move the squads out of the Barracks first." (barracks with bunked infantry) | WP9a |
| network13_fill_work | building_id, floor_id, work_id | "Choose a dug wing or corridor on this floor." / "This portal has a link: it cannot be filled in." / "Move everyone out of it first." | WP9a |
| network13_floor_switch | building_id, floor_id, on (bool) | "Only a full floor can be switched off." / "This floor is already on." / "This floor is already off." | WP9a |
| queue_unit (carrier recipe at an entrance) | G12 fields | G12 texts; "Build a Vehicle Workshop first." when no workshop bay (same as borers, production.gd:33) | WP7 |
Refund rules: cancel before the fit-out = full refund of the cost not yet dug (`paid * (total_dig - done_dig) / total_dig`, integer, ledger +
bunker stock as paid). Clear module = half the module's price back (SRC decision 55; full floor: small module price + upgrade price, halved).
Fill in = half the wing's price back (SRC FULL_FLOORS section 3 Proposed). Refunds credit the ledger and `Stock13.put` the physical part into
the bunker (overflow stays in the surface pool).

## D8. Full-floor upgrade (owner WP9a; SRC FULL_FLOORS.md section 3)
- Cost and time: `FloorTypes13.TYPES[type].cost` and `.ticks` (storage 700/150/175, 1200 ticks; workshop 1100/260/275, 1600 ticks; PROVISIONAL,
  SRC section 9). Split: dig = ticks * 2 / 3, fit = the rest (PROPOSED). Paid once at the order through `Stock13.spend_at`.
- dig: counts down while powered and the floor is operational and not raided; the small module keeps working (room_online unchanged).
- fit: starts when dig ends AND the floor's `vehicles` list is empty. At dig end the automation moves every parked vehicle to a free arrival bay on
  another floor of this bunker (normal G12 lift transfer, `understrike_lift` commands issued by Network13 with the side as issuer, ascending floor
  index); reason while waiting "Waiting: moving %d vehicle(s) off this floor.". Infantry stay. During fit: `room_online(entrance, type)` is false
  for this floor (hook in understrike11.gd:234), the workshop repairs nothing, storage capacity is frozen at what it held.
- done: `room.full13 = type`, `up13` erased, event Network13FloorUpgraded{building_id, floor_id, type}. The floor's bay points, arrival bays and
  capacity now come from D11 / D4.
- `FloorTypes13.bunker_view(w, entrance) -> Dictionary` builds the `bunker_rec` that `clash` reads (floor_types from `room.full13` / `room.up13.type`,
  shafts from the bunker record) on demand. No mirrored `floor_types` is written (one truth; contracts-chk lesson).
- Back-room cells vs works11 cells: a work blocks the upgrade when any of its cells (works11 `cells`, plan grid = FloorTypes13 grid, verified:
  SHAFTS main_lift [1,1,4,4] = floor11 LIFT) falls inside a back-room rect of the type, or its door cells do. The rear stairway (floor11 REAR
  Rect2i(17,2,2,3)) blocks it when a back room covers it.

## D9. Storage floor effects (owner WP9b; SRC FULL_FLOORS.md section 6, U3-37)
- Capacity: D4 (4x). Staging: a carrier loading at a bunker whose shipment source has a finished full Storage loads in `load_ticks_staged` (100),
  else `load_ticks_pallet` x pallets (20 x n). Unloading the same rule at the destination.
- Salvage from digging (understrike11.gd:568-569, hook): G13 on and a full Storage online in that bunker -> 24 x depth salvage (SRC) plus
  rare_metals = max(1, depth / 3) (PROPOSED "a small amount"), else G12's 12 x depth. Credited to the ledger AND `Stock13.put` into the bunker
  (overflow stays in the surface pool). G13 off: the G12 line exactly.
- Raid loot (understrike11.gd:804-809, hook): G13 on -> `Stock13.loot(w, entrance, floor, raider)`: a locked floor is not looted (G12 rule kept).
  Open store first: each key except rare_metals, up to LOOT_CAP 40 each (PROPOSED, G12's 40), ascending KEYS order. Human B: ledger moves to the raider
  (`w.spend` owner + `w.credit` raider). Machine: `w.spend` owner only (destroyed; decision 16: never loots or uses). Food to the Machine:
  destroyed. Full Storage: rare_metals only after `floor.cage13.since + CAGE_HOLD_TICKS` (600 PROPOSED) with the floor still occupied, same rule.
  Located stock lowered in the same tick (never only the ledger).
- Aggregate bunkers, conveyors, baler, assay lab: drawn only. No spoil or aggregate key (decision 5).

## D10. Floor look state (owner WP9a; SRC FULL_FLOORS section 3 table)
`FullFloor13.look_state(w, entrance, floor) -> "running" | "emergency" | "shutdown"`, pure, read by the view only:
emergency when `floor.raid` or `floor.occupied_by` or `repair_ticks > 0` (a fire state does not exist in the sim: grep "fire" in understrike11 to
confirm; if none, the fire loops are not used in slice 2); shutdown when `room.off13` or the bunker has no power; else running. Emergency wins.
Dig and fit stages: `FullFloor13.stage(floor) -> "" | "dig" | "fit"` and `progress(floor) -> int` percent.

## D11. Vehicle spaces on full floors (owner WP6 hooks, WP9b values; SRC FULL_FLOORS section 7, U3-39)
- `UnderstrikeFloor11.bay_points(floor) -> Array[Vector2]` replaces every read of the `BAYS` const for a position or a count:
  floor11.gd :287 (_home), :296, :301; trips13.gd :710, :766; under_floor_view.gd :810, :997, :1292-1293, :1436. G12 floors return BAYS.
  Closing check: `grep -rn "BAYS\[\|BAYS.size\|in BAYS" sim presentation` lists only floor11's own const and bay_points.
- Full workshop: bay_points = the four repair bays of docs/g13/workshop/layout_workshop_v1.json, centre of each in tiles:
  (10.4, 3.0), (13.1, 3.0), (15.9, 3.0), (18.6, 3.0) (SRC layout: x 36-47, 47-58, 58-69, 69-80 m; y 4-20 m; 4 m a tile).
  `arrival_bays` = 4, `vehicle_capacity` = 4 + 1 with a Workshop Wing (G12 rule kept). A 2-bay vehicle takes two ADJACENT free bays (1+2, 2+3, 3+4).
- Full storage (ORCH ruling, plan section 10, replaces the PROPOSED aisle bays): NO vehicle bays. bay_points = [], arrival_bays = 0,
  vehicle_capacity = 0 (+ G12's Workshop Wing rule unchanged). The upgrade is refused with a reason while its parked vehicles have nowhere to go;
  the card says before the upgrade that the floor will no longer park vehicles. Carriers load/unload on the portal floor; goods come down the lift.
- G13 off or no full13: every function returns today's numbers (U3-39 last clause; test).
- Repair: `FullFloor13.repair_mult(floor) -> int` percent: 150 on a full workshop (PROPOSED; SRC says only "faster"), 100 otherwise. Applied in the
  repair loop (understrike11.gd:1186-1192, hook) as `repair_per_tick(unit, priority) * mult / 100`. G13 off: no hook runs.
- Repair queue: a damaged vehicle sent to a bunker (D7 send) prefers, in order: a full workshop floor with free bays, a small workshop floor, then R11's
  order. When the bunker's workshop floors are full it is still sent if any bay is free elsewhere and joins `room.queue13` of the nearest-index full
  workshop; `FullFloor13.tick` moves the head of each queue in when a repair bay frees (lift transfer by Network13). The card says "%d ahead of it".

## D12. Raids on links (owner WP10; SRC scope DEF-01 :171, decision 16, understrike11.gd:695-739)
- Raiders: units whose side has `w.ai_state`, faction_def in ["human_b", "machine"], not air, not garrisoned (the same filter as _detect_raids :705-712,
  copied with a comment; a test compares both on one world).
- Seen (`seen[fid][link_id] = tick`): only under today's visibility rule (`distance_squared <= 36` and `w.is_visible(fid, pos)`), at a signature cell:
  (a) the working face of a bore, lining, re-bore or clearing (the cell of `bore.done` / `lining.done` / the cut); (b) the cell under each trip in the
  link (vehicle noise; Specs/05 acoustic signals); (c) the link of a portal on a floor the side raids or occupies. Nothing else reveals a link.
  Scanned every RAID_SCAN_TICKS = 20 (PROPOSED), links staggered by id. Seen never decays in slice 2 (INT-01 decay is slice 4).
- Raid: 3 or more raiders of one side within 6 tiles of a cell of a SEEN usable link for SABOTAGE_TICKS = 200 (PROPOSED) -> `Links13.cut(w, id,
  "sabotage", cell)` (state blocked; a lined link refuses, so it is damaged instead: `Links13.damage(w, id, 50 * raiders, "sabotage")` every 200 ticks,
  hp never below 1 on a lined link). An unlined blocked link that keeps being raided takes the same damage and collapses at 0 hp (R14 rule).
- Carriers: a carrier trip held within 2 cells of a raid cell for LOOT_TICKS = 200 (PROPOSED): Human B loots its goods (ledger moves to the raider,
  cargo emptied) and leaves the carrier; the Machine destroys the carrier and its cargo (goods leave the ledger; passenger vehicle destroyed with it;
  one Network13UnitsLost). Never silent; never a G12-off change.
- Portals: raided as floors already are (G12 floor raids). A capture never transfers the network (C6 usable rule). Undiscovered links: never targeted (test).
- `Links13.cut` gains cause "sabotage" -> state "blocked", words "sabotage" (WP10 edits links13.gd and trips13 CAUSE_WORDS through WP8a: see plan ownership).

## D13. Events (w.emit; building_id where a bunker is involved; `owners: [fid]` on every event an alert reads, A20 / B-015)
Network13StockDrawn{owner,key,amount,building_id}; Network13StockLost{owner,key,amount,building_id,cause}; Network13OrderSet{owner,order_id,building_id,key,amount,source};
Network13OrderPlan{owner,order_id,building_id,text} (once per change of text); Network13ShipmentStarted{owners,ship_id,from,to,goods};
Network13ShipmentLoaded{owners,ship_id,building_id}; Network13ShipmentDelivered{owners,ship_id,building_id,goods};
Network13ShipmentHeld{owners,ship_id,reason}; Network13ShipmentFailed{owners,ship_id,reason,goods_lost};
Network13CargoLooted{owners,trip_id,looter,goods}; Network13LinkSeen{link_id,by} (no alert to the raider's victims: they do not know);
Network13LinkRaided{owners,link_id,attacker,cell}; Network13UpgradeStarted{owners,building_id,floor_id,type}; Network13UpgradeStage{owners,building_id,floor_id,stage};
Network13FloorUpgraded{owners,building_id,floor_id,type}; Network13UpgradeCancelled{owners,building_id,floor_id,refund}; Network13ModuleCleared{owners,building_id,floor_id,refund};
Network13WorkFilled{owners,building_id,floor_id,work_id,refund}; Network13FloorSwitched{owners,building_id,floor_id,on}; Network13RepairQueued{owners,building_id,unit_id,ahead}.
Emitted once per change, never per tick.

## D14. UI hooks and buttons (owners WP11a / WP11b). Only when `Network13.plays(w, _pf())`.
Every button goes through `_add_understrike_action` (hud.gd:1340) / `_cmd_button` so the disabled reason is the validator's text. Every number in a
tooltip is formatted from Content13 / FloorTypes13 / Stock13 constants (B-014). Button text is one line (review A blocking 2). Keys: the strings below;
WP11a/b grep `_register_hotkey` in presentation/ AND the raw keys in under_floor_view `_unhandled_input` (A, S, H, V, B) first; a test builds every
card below and asserts no key appears twice on one card or clashes with the view's raw keys.
| Card / page | Button | Shown when | Key | Tooltip | Command |
|---|---|---|---|---|---|
| Floor card | Stock | always (on) | D | "Goods in this bunker, and what to keep here." | page "stock" |
| Stock page | one row per key: "Fuel 180 / 400 · keep 200 · from Bunker 1" | always | Q W E R T Y U | "Pick this good." | selects the row (presentation only) |
| Stock page | Keep +100 / Keep -100 | a row picked | . / , | "Keep %d %s here." | network13_keep |
| Stock page | Source: <Surface / Bunker N> (cycles, no dropdown) | a row picked | F | "Where the goods come from." | network13_keep (source) |
| Stock page | Ship To: <Bunker N> (cycles the other own bunkers, no dropdown) | a row picked | G | "Where the next load goes." | target pick (presentation only) |
| Stock page | Ship 1 Load | a row picked, stock > 0 | Z | "A carrier takes up to %d pallets (%d each) to <Bunker N>." | network13_ship |
| Stock page | Back | always | D | "Floor controls." | page "floor" |
| Floor card (carrier selected) | Load <vehicle> (per fitting parked vehicle on the floor, max 3 + More) | carrier selected, no cargo | SHIFT+L (first), SHIFT+M More | "Drive <name> onto the carrier." | network13_load_vehicle |
| Floor card (carrier selected) | Unload | carrier has a vehicle | SHIFT+L | "Drive it off into a free bay." | network13_unload_vehicle |
| Floor card (carrier selected) | Home: this bunker | carrier's home is elsewhere | SHIFT+E | "Come back here after each job." | network13_set_home |
| Floor card (carrier selected) | Send to Bunker N | as slice 1 (U I O Z) | U I O Z | slice 1 text + "with its load" | network13_send_vehicle |
| Floor card (small Storage/Workshop) | Upgrade to Full Floor | the floor's module is small Storage or Workshop | SHIFT+F | "%s: %d credits, %d ore, %d timber, about %d s. The module works until the fit-out." | network13_upgrade_floor |
| Floor card | Cancel Upgrade | up13 in dig | SHIFT+C | "Stop and get back what is not dug yet." | network13_cancel_upgrade |
| Floor card | Fill In <wing> (per blocking work, max 2) | the upgrade is refused for a work | SHIFT+N | "Fill it in for half its price back." | network13_fill_work |
| Floor card | Clear Module | floor has a finished module | SHIFT+X | "Remove the module for half its price back." | network13_clear_module |
| Floor card (full floor) | Switch Off / Switch On | full floor | SHIFT+O | "Shut this floor down." / "Start it again." | network13_floor_switch |
| Floor card (full floor) | Back Rooms / Hall | full floor, or upgrading | SHIFT+R | "Show the rooms behind the walls." | view mode only |
| Network page | shipment row "Bunker 1 -> Bunker 2 · 6 pallets fuel · moving 40 % · reason" | per shipment | next row keys | "Shipment." | none (info) / Cancel when assigned: network13_keep 0 |
| Network page | order row "Keep 200 fuel at Bunker 2 · from Bunker 1 · <plan>" | per order | next row keys | the plan text | page "stock" of that bunker |
Alerts (keyed, replaced in place; one line per key): "plan:<order>" Network13OrderPlan text + "Next: <step>"; "ship:<ship>" held / failed;
"loot:<trip>" CargoLooted ("Human B looted 6 pallets of fuel from a carrier in Bunker 1 - Bunker 2."); "raid:<link>" LinkRaided
("Machine forces are sabotaging Bunker 1 - Bunker 2 at tile 14. Next: send troops there, or line the link."); "up:<floor>" stage changes;
FloorUpgraded / ModuleCleared / WorkFilled: one line each. StockDrawn: no alert (shown on the Stock page). Grouping: one line per cause.
- `UnderFloorView.view_mode: "hall" | "rooms"` (presentation only, reset to "hall" on floor change). `FullFloorView13.draw(view, floor, mode)`.
- Inspect line of a carrier: "Dray · 6 pallets fuel · to Bunker 2 · <reason>" / "Dray · carrying MB APC".

## D15. Suggested plans (no silent move, Specs/05:18; owner WP8b). Each is one plain line, shown on the order row and as the "plan:<order>" alert.
"No carrier in %s: build one in its workshop." / "All carriers are busy: next one free in about %d s." / "No open link from %s to %s: reopen Bunker 1 - Bunker 2."
/ "%s has only %d %s above its own keep level." / "The surface has no %s left." / "%s's entrance is shut: goods cannot come down." / "%s's Storage is full."
Planner pass every ORDER_TICKS = 100 (PROPOSED), each order on `(tick + order_id) % 100 == 0`; orders sorted by id; source bunkers by route cost then id.
A shipment is planned only for the deficit `amount - stock - inbound` and only from stock above the source's own keep level for that key (no ping-pong).

## D16. Art contracts (owners ART1, ART2, ART3)
- Carrier: assets/art/g13_carrier/manifest.json in the G12 unit shape (anim61 + motion12 kinds ["wheeled"]), 8 facings (same count as a_apc's sheet;
  ART1 confirms), clips: idle, move12 (>= 8 frames, every tyre turning, bogies swivel), crab and spin pose rows, kneel/rise, ramp_down/ramp_up (both ends),
  towers_down/up, arms_up/down + chocks, lamps swapped by direction, damaged_light, damaged_heavy, deck_anchor (pivot of the passenger vehicle) per facing.
  Loads: empty, pallets (1-18 drawn in 6 steps), passenger drawn by the game from its own sprite at deck_anchor (never baked).
- Full floors: assets/art/g13_floor_<type>/manifest.json: `views: {"hall", "rooms"}`, `states: {"running", "emergency", "shutdown", "dig", "fit"}`,
  per view+state a draw list of layers (ground, sorted props with sort keys, loops with frames and hz), plus `bay_points` and `blocked` cells the sim
  BLOCKERS (floor11.gd) must match. Names never change once WP11b reads them.
