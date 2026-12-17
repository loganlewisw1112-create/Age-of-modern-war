# AMENDMENTS A1-A19 (ORCH, 2026-12-15). READ FIRST: where they differ from C1-C14 or plan/s1.md below, THESE WIN.
Source: reviews/s1/contracts-chk1.md (finding numbers in brackets; evidence there). ORCH re-read the cited code for 1, 2, 3, 4, 5, 8, 12.
- A1 [1]. WP1 adds `template_def(id)` = `TEMPLATES.get(id, Content13.template(id))` to understrike_works11.gd (that one function; WP2a owns the file
  afterwards). EVERY `TEMPLATES[...]` read goes through it: floor11 :171, :184 (WP1); works11 :300, :360, :614 (WP2a); bunker_hud :250, :309, :318, hud :1236-1237,
  :1752, :2028, under_floor_view :227, :490-491, :580, :609, :611, :1281, :1306 (WP3b). Until WP3b lands nobody runs the bunker VIEW with a portal.
  :609 must skip the portal (`String(work.template) != "portal"`), else it is painted as a service bay. Closing check:
  `grep -rn "TEMPLATES\[" sim presentation tools` shows only works11's own table access.
- A2 [2]. `Network13.setup` (world.gd:625) makes state only. New line after `Scenario12.setup(w)` and before `w._spawn_bridge()`:
  `if w.sys_state.has("network13") and bool(w.cfg.get("practice13", false)): Network13.setup_practice(w)` (WP1 adds the line and an empty function; WP1b fills it).
- A3 [3]. A borer is BUSY when it is `bore.borer` of a link with a bore record, `lining.atlas` of a link with a lining record, or a trip's `unit_id`. Read that from
  sys_state.network13, never from `uorder` (floor11 erases uorder at the target). `net13_bore`/`net13_line` only mark the drive to the eye. One shared
  function `Network13.busy(w, unit_id) -> bool` (WP1). "Borer lost" in C6 = not found on the `from` portal floor, or given another order by the player.
- A4 [4]. Through preview_command/submit G12's `_common_validate` speaks first and its texts stand: defeated -> "Issuer is not an active side.";
  missing/foreign building -> "Not your building.". Network13's own order: 1 "UNDERSTRIKE III is not on in this match." 2 "Only Modern Human bunkers can do this."
  3 "Select a bunker entrance you control." (not an ENTRANCE, or no floors). Tests assert through `preview_command`.
- A5 [5]. understrike11.gd:1076 `_lift_error` down branch also refuses when `reserved_bays(floor) > 0`: "A vehicle from another bunker is coming to this floor: use another floor."
  Production of a vehicle inside the bunker also respects reservations (site :285).
- A6 [5, 9]. count_check rule 3 = the sums match (no clamp trick). Overfill is checked where bays are taken: `Trips13._reserve` refuses unless
  `bays_used + reserved_bays + bays <= arrival_bays`; tests assert that after every reservation and every arrival.
- A7 [6]. Entrance destroyed: a trip at_portal there -> unit restored to w.entities at entrance.pos, then `w.destroy(id, "bunker_entrance_destroyed", killer)`, TripEnded "lost".
  A trip in a link with that bunker at either end -> phase returning, `dir` toward the live end, `portal` = the live end's portal, reason "%s was destroyed.", dead
  reservation released. Both ends dead -> the stranded rule of C7.
- A8 [7]. count_check rule 4: portal.link and link.a/b agree for every end whose portal record exists; a `severed` link has exactly one live end.
- A9 [8]. A link is USABLE iff open, both ends owned by the same human_a side, and both portal floors are `U.sector_operational(floor)` with no active raid on them
  (builder: confirm the raid key's name in understrike11.gd). Far end reached while its floor is not operational -> held at that end, "Waiting: B%d of %s is held by the enemy."
  (or "is being restored."), re-checked every 20 ticks, returning after CUT_WAIT_TICKS.
- A10 [9 + R11]. Turning back, a vehicle that can ride the lift takes any free bay in its start bunker (R11 order), so at_portal happens only when the whole bunker is full or the machine
  cannot use the lift. Cancel Trip works in to_portal AND at_portal: at_portal, the unit is put on that portal floor at the eye even over the bay count, uorder and trip
  erased, TripEnded "cancelled". Other phases refuse: "That trip is in the link: it cannot be stopped now." The button shows in both phases.
- A11 [10]. WP1 writes FULL bodies for `Links13.usable`, `eye`, `route`, `build_portal_now` and `cut` (with their tests in test_network13); the rest are stubs. WP2a takes the file over with them.
  WP1b's tests may wait for `fact wp2a.done` and `fact wp2b.done`; its code need not.
- A12 [11]. No clamp at hard-coded sites: :285 -> `bays_used(floor) + reserved_bays(floor) + bays <= arrival_bays(floor)`; :1231 -> `arrival_bays(level) - bays_used(level) -
  reserved_bays(level) < load`. `arrival_free` (clamped) is for validators and display.
- A13 [12]. :1145 -> `var ids := active.keys()`, then `ids.sort()` only when `w.sys_state.has("network13")`. G12 order stays when off.
- A14 [13]. hud.gd:1263 uses arrival_free only when `Network13.on(w)`; otherwise the G12 line.
- A15 [14 + R11]. The reservation ends in the tick the unit is appended to the RESERVED floor. If the reserved floor is not the portal floor, the unit is appended to the portal floor as a
  passing vehicle (lift lane exemption, `passing_to`), keeps its reservation, and its own reservation does not count against it when the lift loads. If the reserved floor
  stops being operational or the lift has no power: reason shown, next free floor tried every 20 ticks.
- A16 [15]. to_portal also says "Waiting: no power for the lift in %s." and "Waiting: B%d is held by the enemy.". A unit sent to the surface -> trip cancelled, reason "Sent to the surface.",
  and its `net13_trip` key erased (no G13 key ever reaches a surface entity).
- A17 [16]. `route(w, a, b)` is computed from the lesser cell (x, then y) and reversed when asked the other way.
- A18 [S1, S2]. count_check rule 1 looks inside `cargo` recursively. The scripted cave-in sets "done" only when `cut` returns ""; 30 % is measured from the trip's own start end.
- A19 [S3]. bunker_stack `ROW_H` is a const: use a `_row_h()` function at every use (:59, :81, :87, :91-94); it returns the const when G13 is off.

# Contracts (shared names). New names: post need contract.<name>.

# G13 slice 1 contracts: FINAL (arch2, 2026-12-15, successor of arch1; ORCH rulings 1-8 of 2026-12-16 written in)
Line numbers read on this tree (base 979f0fbd). arch1 claims spot-checked by arch2 with sed on 13 sites; all held:
understrike11.gd:285, :1231, :1145, :1368-1380, :1388; world.gd:625, :676-678; economy.gd:64; replay12.gd:65-67;
bunker_stack.gd:130; hud.gd:1263; understrike_floor11.gd:295-296; understrike_works11.gd:156-165, :368-372.
(Correction: the HUD site is hud.gd:1263, inside the function ending :1265.)

## C1. Switch
- `cfg.network13: bool`, `cfg.practice13: bool`. Absent or false = G12 exactly. `SimWorld.validate_config`
  (world.gd:462-541, beside the bool checks at :522-524): "network13 must be true or false.", "practice13 must be true or
  false.", "practice13 needs network13." Launch: `--autostart-options=network13,practice13` (main.gd:160-162 sets cfg[k]=true).
- `Network13.setup(w)` called in `new_match` right after `MatchWorld12.setup(w)` (world.gd:625); it does nothing unless
  `bool(w.cfg.get("network13", false))`. `Network13.on(w) -> bool` = `w.sys_state.has("network13")`. Every G13 code path,
  hook and button starts with `on(w)`; with it false no G13 key is created anywhere (sys_state, entity, floor or unit).
- SCHEMA_VERSION stays 4. No content/*.json change (C10).

## C2. Files (all new files have no class_name; preload by const)
| File | Owner WP | Holds |
|---|---|---|
| sim/systems/content13.gd | WP1 | the G13 data accessor (C10): RULES, TEMPLATES, units/production slots, `units_hash_part()` |
| sim/systems/network13.gd | WP1 | KEY, setup, on, bunker registry, tick dispatch, command routing + common refusals, hooks, `count_check`, population |
| sim/systems/links13.gd | WP1 creates stub, WP2a owns | portals, geology route, bore, lining, cut, reopen, damage |
| sim/systems/trips13.gd | WP1 creates stub, WP2b owns | send-vehicle trips, phases, reservations, reroute, cancel |
| sim/systems/practice13.gd | WP1b | NET-04 practice builder + the scripted cave-in |
| sim/systems/floor_types13.gd | WP4 | FLR-01 type table + `clash` / `shaft_clash` |
| presentation/hud/bunker_switcher13.gd | WP3a | switcher row (drawn by bunker_stack) |
| presentation/hud/network_page13.gd | WP3a | Network page rows (pure `rows(w, fid)`) + `build(hud, e)` card builder |
| presentation/view/network_surface13.gd | WP1b stub, WP3b owns | surface overlay: dug link line, bore head |
`world.gd` gets `const Network13 = preload("res://sim/systems/network13.gd")` beside :17-19 so G12 files can call
`SimWorld.Network13.*` without a cyclic preload (pattern of `SimWorld.UnderstrikeFloor11` at understrike11.gd:1388).
network13.gd preloads links13/trips13/practice13/content13 by const. links13/trips13 call back through `SimWorld.Network13`.

## C3. sys_state.network13 (ver 1). All ids are ints from `w._new_id()` (no "next", no "last_used").
All loops over these dicts go over `keys()` sorted ascending. Every field below is read by named code.
```
sys_state.network13 = {
  "ver": 1,
  "named": int,            # bunkers ever named (read by register_bunker for the next "Bunker n"); never reused
  "bunkers": { <entrance_id>: {"id": int, "name": "Bunker n", "owner": int,   # owner: last seen entrance.owner (capture check)
                               "shafts": [], "floor_types": {}} },            # read by FloorTypes13.clash; empty in slice 1
  "portals": { <work_id>: {"id": int (= the works11 wing id), "bunker": entrance_id, "floor_id": int, "link": link_id | -1} },
  "links":   { <link_id>: {
        "id": int, "a": portal_id, "b": portal_id,            # a < b
        "route": [Vector2i, ...],                             # surface cells, a's entrance cell .. b's, 4-connected (C6)
        "length": int,                                        # route.size() - 1, tiles
        "state": "boring" | "open" | "blocked" | "collapsed" | "severed",
        "hp": int, "max_hp": int, "lined": bool,
        "bore":  {"from": portal_id, "borer": unit_id | -1, "done": int, "ticks": int, "pause": String} (state boring, and
                 while a collapsed span is re-bored: plus "span": [first_cell, last_cell]),
        "lining": {"atlas": unit_id | -1, "from": portal_id, "done": int, "ticks": int, "pause": String} (while lining),
        "cut":   {"at": int cell, "cause": String, "tick": int} (blocked / collapsed),
        "clear": {"ticks": int} (crew clearing a blocked link) } },
  "trips":   { <trip_id>: {
        "id": int, "owner": int, "unit_id": int, "from": entrance_id, "to": entrance_id,
        "route": [link_id, ...], "leg": int,                  # index into route of the link being used / headed for
        "portal": portal_id,                                  # the portal this leg starts from
        "phase": "to_portal" | "in_link" | "held" | "returning" | "at_portal" | "to_bay",
        "pos": int, "dir": 1 | -1, "step": int,               # milli-tiles from the link's a end; step per tick (C7)
        "wait_until": int,                                    # held: tick to turn back
        "reserve": {"entrance": id, "floor_id": id, "bays": int} or {},
        "reason": String,                                     # plain words, "" while all is well
        "unit": {} } },                                       # the unit dict ONLY in phases in_link/held/returning/at_portal
  "practice": {"cave_in": "armed" | "done", "first": trip_id | -1}   # only when cfg.practice13; Practice13 reads and writes it
}
```
Floor key (only ever written when on): `floor.net13_reserved = {<trip_id>: bays}` on the reserved bay's floor; erased when empty.
Unit key: `unit.uorder.net13_trip = trip_id` (send) or `unit.uorder.net13_bore = link_id` / `net13_line = link_id` (borer jobs).
Later slices add bunker keys (`role`, `stock`, `grid`, `residents`) and link keys (`kind`, default "road") with `.get(key, default)`;
slice 1 does not create them.

## C4. Who owns the unit in every trip phase (ruling 1) and the count-once invariant
| phase | container that holds the unit dict | in w.entities | population counted by |
|---|---|---|---|
| to_portal | origin floor's `vehicles` (or the lift cabin while it rides the lift, G12 code) | no | Understrike11.add_parked_population |
| in_link, held, returning, at_portal | `trip.unit` | no | Network13.add_transit_population (economy.gd:64, next line) |
| to_bay | the reserved floor's `vehicles` | no | Understrike11.add_parked_population |
Moves: to_portal -> in_link only when the unit is on the portal floor within 0.75 tile of the eye; it is erased from
`floor.vehicles` and stored in `trip.unit` in the same tick (`U._track(w, entrance)`). in_link -> to_bay when `pos` reaches
the far end: appended to the far portal floor's `vehicles` with `ufp = eye`, `ufloor = floor.id`, and
`uorder = {"type": "move", "floor_id", "target": Floor11._home(entrance, floor, unit, index), "path": [], "phase": "plan", "net13_trip": id}`;
`U._track(w, far_entrance)`. to_bay ends when the unit has no `uorder.net13_trip` (reached its bay, or the player gave it a new
order): reservation erased, trip erased, `Network13TripArrived`.
`Network13.count_check(w) -> Array[String]` (empty = fine), callable by tests every tick:
1. every unit id appears exactly once across w.entities, every entrance's floor `vehicles`, `understrike_lift.units`,
   `understrike_infantry`, and every `trip.unit`;
2. each trip's unit is in the container its phase names (table above) and nowhere else;
3. for every floor, sum(`net13_reserved`) == sum of `reserve.bays` of trips whose reserve names that floor, and
   `arrival_free(floor) >= 0`; no two trips reserve more bays than a floor's `arrival_bays`;
4. `trip.unit` is {} in floor phases; `portal.link` and `link.a/b` agree both ways; side population (`f.pop` after an
   economy pass) equals the same pass with every trip unit parked instead.

## C5. Commands (add to SimWorld.COMMANDS, world.gd:195-228, handler Network13)
Bunker commands carry `building_id` and `vehicle_id`, never `unit_ids` (world.gd:804-813 checks those as surface units).
Common refusals, in this order, for every network13_* command and for a works plan whose template is a G13 template:
1 "UNDERSTRIKE III is not on in this match." 2 "Your side has been defeated." (`not w.factions[issuer].alive`)
3 "Only Modern Human bunkers can do this." (issuer faction_def != "human_a", or the entrance owner's faction_def != "human_a")
4 "Select a bunker entrance you control." (entrance missing, not ENTRANCE, owner != issuer, no floors).
| type | fields | specific refusals (exact text), then cost via `w.can_afford` |
|---|---|---|
| network13_connect | building_id, portal_id, to_portal_id, vehicle_id | "Choose a finished portal in this bunker." / "Choose a finished portal in another bunker." / "The two portals are in the same bunker." / "That portal already has a link." / "Park a Leviathan-class borer on B%d, the portal's floor." / "This borer is busy with another job." / "Restore bunker power." / geology (C6) / "Not enough ore for the first tile (%d)." RESUME: when `portal_id` already has a link in state boring (bore paused, or a collapsed span), the same command with a Leviathan on that floor resumes it; to_portal_id is ignored. |
| network13_line_link | building_id, link_id, vehicle_id | "Only an open, unlined link can be lined." / "This link is already being lined." / "Park an Atlas-class borer on B%d, the floor of this link's portal." / "This borer is busy with another job." / "Restore bunker power." |
| network13_reopen_link | building_id, link_id, vehicle_id (-1 unless collapsed) | "This link is not blocked." / "Crews are already clearing this link." / collapsed: "A collapsed link must be re-bored: park a Leviathan-class borer on B%d." / can_afford(REOPEN_COST) |
| network13_send_vehicle | building_id, vehicle_id, to_bunker | "Choose a parked vehicle." / "This vehicle is already on its way." / "This borer is busy with another job." / "This bunker has no finished portal." / "There is no open link to %s." / "This machine is too big for the link." (understrike_bays > LINK_CLEARANCE) / "This machine cannot use the lift: park it on B%d, the portal's floor." (understrike_no_lift and not on the portal floor) / "The portal floor is busy: wait for the vehicle ahead." (LANE_LIMIT) / "%s has no free vehicle bay on B%d, its portal floor." |
| network13_cancel_trip | building_id, trip_id | "That trip has already left the bunker." (phase != to_portal) / "That trip has already arrived." (no such trip) |
Borer identity by definition only: Leviathan-class = `understrike_support.vehicle_gallery > 0`; Atlas-class =
`understrike_lining_ore > 0` (units.json:166, :204). A borer is busy when its `uorder` has net13_bore/net13_line/net13_trip.
Network13.validate_command routes after the common checks to Links13.validate(w, cmd, entrance) / Trips13.validate(...);
apply_command likewise. Stub bodies (WP1) return "Not built yet." until WP2 lands.
G13 portal build uses the EXISTING `understrike_plan` command (kind "wing", template "portal"); no new build command.
FCT: UnderstrikeWorks11.validate_command (works11.gd:368) runs the common refusals 2-3 only when `cmd.template` is a G13
template (Content13.TEMPLATES has it); G12 templates keep today's checks byte for byte.

## C6. Links: route, geology, bore, lining, cut, reopen (Links13; ruling 4-6)
- `Links13.route(w, cell_a, cell_b) -> {cells: [Vector2i], error: String}`: 4-connected integer line from a's entrance cell
  to b's (step the major axis; step the minor axis when the doubled error passes the major delta; ties: x first). Refusals:
  "The link would leave the map." (a cell not `w.in_bounds`), "The link would cross water at %d, %d." (`Terrain.is_water`,
  sim/terrain.gd:52, of `w.terrain_at(c)`), "Too far: a link can be %d tiles at most." (MAX_LINK), "Too close: build the portals
  further apart." (length < MIN_LINK). Same input, same cells, both directions (test).
- Connect apply: spend nothing up front; create the link {state boring, hp = max_hp = LINK_HP + LINK_HP_PER_TILE*length,
  lined false, bore {from: portal_id, borer: vehicle_id, done 0, ticks BORE_TICKS, pause ""}}; set `portal.link` on both ends;
  Leviathan `uorder = {"type": "move", "floor_id", "target": eye, "path": [], "phase": "plan", "net13_bore": link_id}`.
  Emit Network13BoreStarted. One order: the link opens by itself when done == length (Network13LinkOpened), and the
  Leviathan is sent back to its bay (`uorder` move to `_home`, no net13 key).
- Bore tick (per link, sorted): progress only while (a) the borer exists on the `from` portal floor (`Floor11.find_unit`)
  within 0.75 tile of the eye, (b) the bunker has power, (c) at the start of each tile `w.spend(owner, {"ore": BORE_ORE}, "network13_bore")`
  succeeded. Else `bore.pause` = "Paused: the Leviathan is not at the portal." / "Paused: no power in %s." / "Paused: not
  enough ore (%d a tile)." (event Network13BorePaused once per change of reason). Ore spent is never refunded; tiles dug stay
  dug. Borer lost (destroyed, or moved off: its uorder no longer has net13_bore and it is away from the eye): `borer = -1`,
  pause "Paused: the Leviathan was lost. Park another on B%d and order Connect again." Far portal's bunker destroyed or
  captured mid-bore: link removed, `portal.link = -1` on the live end, event Network13BoreFailed{reason "%s was destroyed."},
  no refund. Near bunker destroyed: the Leviathan dies with it (G12, understrike11.gd:1373-1378); link removed the same way.
- Lining (LOG-01b second order): Atlas `uorder` to the eye with net13_line; per tile `w.spend({"ore": LINE_ORE})`, LINE_TICKS a tile,
  same pause rules; traffic keeps running; at done == length `lined = true`, `lining` erased, Network13LinkLined.
- `Links13.cut(w, link_id, cause, at := -1) -> String` (the ONE cut entry point; slice 2 raids call it): "" = cut done.
  Refusals: "This link is lined and cannot collapse." (lined), "This link is not open." (state not open). `at` default
  `length / 2`. cause "cave_in" -> state blocked; cause "damage" -> state collapsed; any other cause -> blocked (slice 2 adds).
  Sets `link.cut`, emits Network13LinkCut{link_id, cause, state, at}, then `Trips13.on_cut(w, link, at)`.
- `Links13.damage(w, link_id, amount, cause) -> void`: lined links floor hp at 1; unlined at hp <= 0 call `cut(w, id, "damage")`.
- Reopen: blocked -> REOPEN_COST spent, `clear.ticks = REOPEN_TICKS`, counted down while either end bunker has power; then
  state open, cut erased, Network13LinkReopened. Collapsed -> needs a Leviathan on a portal floor of the link: re-bore the span
  `[at - COLLAPSE_SPAN/2, at + COLLAPSE_SPAN/2]` clamped, ore per tile as for the bore, then open. Held trips resume at once.
- Owners: a link is USABLE iff state == open and both end bunkers have the same owner and that owner is human_a.
  A captured end makes the link unusable without changing `state`; recapture makes it usable again (no order needed).
- Severed: when an end bunker is destroyed the link becomes `severed`; trips inside follow C7; once no trip names it the
  link is erased and the live portal's `link = -1` (Network13LinkLost).

## C7. Trips (Trips13; rulings 1, 6, 7)
- Send apply: route = cheapest path over USABLE links from `from` to `to` (Dijkstra on bunkers, cost = sum of lengths, ties
  by the sorted list of link ids); reserve the bays on the destination's portal floor of the last leg
  (`floor.net13_reserved[trip_id] = bays`); `step = maxi(MIN_STEP, int(round(speed * 1000.0)) / TICK_RATE)` from the unit's def
  speed; unit `uorder` = move to the eye of the first leg's portal with `net13_trip`. phase to_portal. Network13TripStarted.
  The floor-11 lift carries it to the portal floor when it is elsewhere (lane rule below).
- to_portal each tick: if the unit's uorder lost `net13_trip` -> cancelled (player re-ordered), reason "New orders given.";
  if `uorder.phase == "blocked"` -> reason "Waiting: the way to the portal is blocked."; at the eye: link not usable -> reroute or
  cancel (reason "The link to %s is %s."), link full (trips in in_link/held/returning on it >= LINK_CAPACITY) -> wait at the eye,
  reason "The link is full: waiting at the portal."; else enter (C4). Unit lost while on the floor (entrance destroyed, G12
  kill) -> trip erased, reservation released, Network13TripEnded{result "lost"}.
- in_link: `pos += step * dir`. Far end reached: destination bunker -> to_bay (C4); intermediate bunker -> exit at that eye
  into that floor (`vehicles`), next leg, phase to_portal toward the next portal (lane rule).
- `on_cut(w, link, at)`: for each trip on the link (sorted): "ahead of the cut" = (dir > 0 and pos < (at+1)*1000) or
  (dir < 0 and pos > at*1000). Ahead -> phase held, `wait_until = tick + CUT_WAIT_TICKS`, reason "Stopped: the link is blocked
  ahead (%s). Waiting." (cause in words: "cave-in", "collapse"). Past the cut -> goes on, no change. A unit inside the cut cell
  is "ahead": it is stopped, never crushed (nobody is silently killed).
- held: link usable again -> back to in_link (reason ""). At wait_until -> returning: dir flipped, reason "Turned back: the
  link is blocked." Reservation at the destination released.
- returning reaches its leg's start portal: reroute from this bunker to `to` over usable links; found and it starts from this
  portal -> in_link on the new leg (new reservation if needed; if none free -> fall through); found from another portal here
  -> exit to this floor, phase to_portal toward that portal; none -> needs a bay here: `arrival_free(portal floor) >= bays`
  -> reserve, exit, to_bay, `to` = this bunker, reason "Turned back: %s." ; else phase at_portal (unit stays in trip.unit, drawn
  at the eye), reason "Waiting at the portal: no free bay on B%d.", retried every 20 ticks (tick % 20 == trip_id % 20): first a usable route to the original `to` (new reservation there; enter the link again), else a free bay here.
- Lane rule: at most LANE_LIMIT trips in phase to_portal that must ride the lift to one portal floor (send refuses beyond it).
  In `_tick_transfer` (floor11.gd:828) a queued vehicle whose `uorder.net13_trip` names a trip heading to that floor's portal is
  not limited by the destination's free spaces (it is passing through to the portal).
- Entrance destroyed (hook first line of Understrike11.on_entrance_destroyed, understrike11.gd:1368, before G12 kills the
  floors): bunker record and its portals erased; reservations on its floors released; trips with the unit on its floors ->
  ended "lost" (G12 then destroys the unit with cause bunker_entrance_destroyed, so the Lost alert shows); trips in a link
  heading TO it -> returning (reason "%s was destroyed."); heading away -> continue; a trip whose both ends are gone -> its unit
  is restored to w.entities at the dead entrance's pos and `w.destroy(id, "network13_stranded", killer)`; event
  Network13UnitsLost{trip_id, count, cause, building_id}; alert "Lost in the link: %s. Both ends were destroyed."
- Capture (entrance.owner != bunker.owner, checked each tick): `bunker.owner` updated; its links become unusable (C6); trips
  of the previous owner act as on a cut at that end (held then returning; at_portal there -> stranded rule if no live end);
  if the captor is human_a it gets that bunker only: no link is usable between different owners (a capture never transfers
  the network).
- Side defeated (`alive` false): its trips finish under the same rules; new network commands refused (C5 refusal 2).
- Save/load: every phase lives in sys_state, entity dicts and floor dicts; `Network13.restore(w)` is called right after
  `Understrike11.restore_parked_tracking(w)` (world.gd:1201) and re-tracks (U._track) every entrance with a reservation or a
  to_bay/to_portal trip. A save in any phase loads to the same state_hash and runs on to the same hashes as the unsaved run.

## C8. Vehicle spaces (understrike_floor11.gd, beside vehicle_capacity :295-296)
- `vehicle_capacity(floor)` unchanged (spaces incl. the Workshop Wing service bay).
- `arrival_bays(floor) -> int` = `BAYS.size()` (2). `reserved_bays(floor) -> int` = sum of `floor.net13_reserved` values (0 when
  absent). `arrival_free(floor) -> int` = `maxi(0, arrival_bays(floor) - U.bays_used(floor) - reserved_bays(floor))`.
- Sites: understrike11.gd:285 `bays_used(floor) + bays <= 2` -> `bays <= SimWorld.UnderstrikeFloor11.arrival_free(floor)`;
  :1231 `2 - bays_used(level) < load` -> `SimWorld.UnderstrikeFloor11.arrival_free(level) < load`; :1388 keep the same
  comparison through `arrival_bays(floor) - reserved_bays(floor)`; floor11.gd:392 and :828 `free := vehicle_capacity(dest) - U.bays_used(dest)` and :923 `vehicle_capacity(level) - U.bays_used(level)`
  -> each also subtracts `reserved_bays(...)`; :828 also gets the lane exemption (C7); bunker_stack.gd:130 -> `Floor11.vehicle_capacity(floor)`;
  hud.gd:1263 `size() < 2` -> `SimWorld.UnderstrikeFloor11.arrival_free(floors[i]) > 0` (presentation only; with a Leviathan
  parked the floor now reads full, which is true).
  With G13 off every new term is 0, so G12 numbers and hashes do not move (five-seed check).
- understrike11.gd:1145 `for id in active.keys()` -> sorted keys (`var ids := active.keys(); ids.sort()`).

## C9. Tick order and hooks
- world.gd:677 then insert at :678 (before `var live`): `if sys_state.has("network13"): Network13.tick(self)`. Not in SYSTEM_ORDER.
- Network13.tick: (1) owner sync of bunkers, sorted; (2) Links13.tick (bores, linings, clearings, severed cleanup), sorted;
  (3) Trips13.tick, sorted; (4) `Practice13.tick(w)` when `practice` exists.
- Hooks (each guarded by `w.sys_state.has("network13")`): Understrike11.open_first_floor (understrike11.gd:33-37) ->
  `Network13.register_bunker(w, entrance)` (human_a owners only); UnderstrikeWorks11._finished (works11.gd:617) when
  `work.template == "portal"` -> `Links13.on_portal_built(w, entrance, floor, work)`; on_entrance_destroyed (C7);
  economy.gd:64 next line `SimWorld.Network13.add_transit_population(w, pop)`; world.gd:1201 next line `Network13.restore(w)`.

## C10. G13 data: Content13 accessor and the replay hash (ruling 3)
- `content13.gd`: `const RULES := {...}` (C12 numbers), `const TEMPLATES := {"portal": {...}}`, `static func rule(k)`,
  `static func template(id) -> Dictionary`, `static func is_g13_template(id) -> bool`, `static func units() -> Dictionary`
  (slice 1: {}; slice 2+: reads `res://content13/units13.json`), `static func production() -> Dictionary` (same),
  `static func unlocks(w, building_def) -> Array` (G13 recipes a building adds; [] unless `Network13.on(w)`),
  `static func units_hash_part() -> Dictionary`.
- G13 JSON never goes under `content/` (Content merges `content/` fragment dirs, content.gd:55-70): use `res://content13/`.
  Content.unit()/Content.rules() and every production list stay byte-identical with G13 off; a later slice teaches
  Content.unit a fallback to Content13.units() and Production/AI menus to add `Content13.unlocks(w, def)` only when on, so an
  off match keeps identical rules, production lists, AI choices and hashes (slice 2 carrier, slice 5 aircraft, slice 8 UGV
  Stage 8 unlocks all land this way).
- works11: `static func template_def(id: String) -> Dictionary` = `TEMPLATES.get(id, Content13.template(id))`; every
  `TEMPLATES[...]` read in works11 (:300, :360, :614), bunker_hud.gd:250, :309, :318, hud.gd:1752, :2028 and
  under_floor_view.gd:227, :490-491, :580 goes through it. plan() refuses a G13 template with "Choose a wing." unless
  `Network13.on(w)`; the dig card lists G13 templates only when on.
- Replay header (replay12.gd:25): add `"units_hash": units_hash()` = sha256 of JSON (sorted keys) of every unit def in
  `Content.table("units")` plus `Content13.units_hash_part()`, with each def's `"name"` removed (JUG-00 renames later).
  `check()` (replay12.gd:76 area) compares it ONLY when the header has the key: "This replay was made with different unit
  data and cannot be rerun." Old replays (no key) still check. `content_hash()` unchanged.

## C11. Events (w.emit; building_id wherever a bunker is involved)
Network13BunkerAdded{building_id,name}; Network13PortalBuilt{building_id,floor_id,portal_id}; Network13BoreStarted{building_id,link_id,length};
Network13BoreProgress{building_id,link_id,done,length} (each tile); Network13BorePaused{building_id,link_id,reason}; Network13BoreFailed{building_id,link_id,reason};
Network13LinkOpened{link_id,a,b}; Network13LinkLined{link_id}; Network13LinkCut{link_id,cause,state,at}; Network13LinkReopened{link_id};
Network13LinkLost{link_id}; Network13TripStarted{building_id,trip_id,to}; Network13TripWaiting{building_id,trip_id,reason};
Network13TripReturning{building_id,trip_id,reason}; Network13TripArrived{building_id,trip_id,floor_id}; Network13TripEnded{building_id,trip_id,result,reason};
Network13UnitsLost{building_id,trip_id,count,cause}. Waiting/Returning are emitted once per change of `reason`, never per tick.

## C12. PROVISIONAL numbers (content13.gd RULES; each anchored)
| key | value | anchor |
|---|---|---|
| portal cost | credits 400, ore 90, timber 100 | Workshop Wing 200/45 for 5x4 (works11.gd:37); portal 5x6 + blast doors ~2x; timber = credits/4 (rule 5) |
| portal fit_ticks | 240 | Workshop Wing 120 (works11.gd:37) x2 |
| portal size, door, eye | 5x6 north zone, origin y = -6, door 3 tiles; eye = origin + (2.5, 0.8) | docs/g13/portal/RESEARCH.md section 2 |
| BORE_ORE / BORE_TICKS per tile | 8 ore / 40 ticks | GALLERY_COST ore 8 (works11.gd:22); "ore only" (ruling 4) |
| LINE_ORE / LINE_TICKS per tile | 6 ore / 30 ticks | Atlas lining ore (units.json:204, understrike_lining_ore 1 per floor cell) scaled to a 2-lane gallery |
| LINK_HP / LINK_HP_PER_TILE | 400 / 20 | arch1 proposal; portal-class structure hp scale |
| LINK_CLEARANCE / LINK_CAPACITY / LANE_LIMIT | 2 bays / 4 vehicles / 2 | Leviathan understrike_bays 2 (units.json:166); two lanes (RESEARCH.md) |
| MIN_LINK / MAX_LINK | 8 / 120 tiles | practice bunkers >= 30 apart |
| MIN_STEP | 20 milli-tiles a tick (1 tile/s) | tunnels10 travel_ticks_per_cell 4 is too fast to watch |
| CUT_WAIT_TICKS | 200 (10 s) | |
| REOPEN_COST / REOPEN_TICKS | ore 70 / 400 | works11 REOPEN_COST 60/10 + REOPEN_TICKS 400 (works11.gd:29-30), paid in ore only |
| COLLAPSE_SPAN | 3 tiles | |

## C13. Presentation names
- `UnderViewSwitch._last_bunker: int` (presentation only). `toggle()` (under_view_switch.gd:69-77) opens it when that entrance
  still has floors and is the player's, else `find_entrance()` (:54-61). Set in `enter()` (:80).
- `Network13.bunker_list(w, fid) -> [{id, name, floors}]` sorted by id; `Network13.page_data(w, fid) -> {bunkers, links: [{id,
  a_name, b_name, state, lined, hp, max_hp, length, done, pause, reason}], trips: [{id, unit_name, from_name, to_name, phase,
  percent, reason}]}`; `Network13.portal_on(w, entrance, floor_id) -> Dictionary` ({} if none); `Network13.trip_of(w, unit_id)`.
- Bunker card page "network" (bunker_hud.gd:18 `page`), hotkey J. Alerts grouped by key (C14 of plan, WP3b).

# ORCH rulings after arch2 (2026-12-15)
- R9. No order may be unreachable. C14's "max 3" (Connect) and "max 4" (Send) are per card page: with more bunkers a "More" button on the card shows the next ones. test_orders13 covers 6 bunkers.
- R10. No game code (sim/, presentation/, tests/) changes until STATE.md says the G12 speed baseline is recorded.
- R11. Arrival is at ANY free bay of the destination bunker, not only its portal floor (LOG-01v: "parks in a free bay at bunker B"). Choose at send:
  the far portal floor if it has room, else the other floors in ascending index that have room. A machine that cannot use the lift
  (understrike_no_lift) may only take the portal floor. `reserve.floor_id` names the chosen floor. In to_bay a vehicle bound for another floor rides
  the G12 lift there (normal floor11 transfer), and its OWN reservation must not count against it in the lift's free-space test.
  Refusal when nothing fits: "%s has no free vehicle bay." ; for a no-lift machine: "%s has no free vehicle bay on B%d, its portal floor."
  The turn-back search for a bay follows the same order. Replaces the portal-floor-only lines in C5, C7 and plan/s1.md WP2b and note 5.
- R12. U3-35 (FLR-02) is slice 2; slice 1 delivers the FLR-01 table and checks only.
- R13 (WP3b). art1 did NOT test its sprites in the game: sort keys, strip slicing, pivots, the west wing, and a vehicle passing between layers must be proved in
  under_floor_view with screenshots (launch, service, blocked, collapsed, each build stage). The game must draw the Leviathan, vehicles, guards/engineers and wall pipes.
- R14 (2026-12-15, B-003..B-006). A severed link waits only for trips INSIDE it. Connect resumes a bore only from the bunker it started in, and only when
  it is paused or its borer is lost; otherwise "The Leviathan is already boring this link." / "This link is being bored from %s." `bore` and `lining`
  carry `owner` (fid at the order): a first bore fails with the name of the bunker that was captured; a re-bore or lining whose near bunker changed hands is dropped.
  Damage that takes a blocked link to 0 hp turns it into `collapsed` (clearing stops, the cut stays where it is).
- R15. Nothing in slice 1 may read `trip.unit`, portals or links outside network13/links13/trips13 and presentation; presentation reads only.
- R16 (2026-12-15, B-007). `link.cut` is the truth about a cut, whatever `state` says: a severed link keeps its cut, and no trip passes it. When an end bunker is
  destroyed, a trip with a live, uncut way to the surviving end turns back to it; a trip whose only surviving end lies beyond the cut has no way out, so the C7
  stranded rule applies at once: unit destroyed, one Network13UnitsLost, TripEnded "lost" with a reason that names the destroyed bunker and the cut. The link is then
  lost and the live portal is free. This replaces wp2c's "stays held" choice and its test. Nothing in slice 1 clears a severed link.
- A20 (2026-12-15, ORCH, B-015): link records carry `owner` (set at creation); Network13BoreFailed and Network13LinkLost carry `owners`: [fid, ..], the sides to tell.

## A21 (ORCH, 2026-12-16, on the owner's decision "yes bigger ring")
- The portal ring grows so the WHOLE Leviathan passes, tracks included. Measured cause: cutter r 4.1 m centred 4.6 m up fits the old r 4.2 m ring, but the crawlers (8 m wide at the floor) stand outside the bottom of the circle. The "twice as wide" claim in B-031 came from `_ring_box` (hw = 0.4 + 0.3 * bays = 2.2 tiles = 17.6 m wide), which is a wrong guess.
- Target: opening radius about 5.6 m, centre about 3.6 m above the floor (check: contains the corner (4.0 m, 0) and the cutter, about 0.3 m clear; its floor chord is then at least 8.4 m). The fixer measures the model and posts the exact EYE_R / EYE_Z before drawing. The floor runs level into the opening.
- One ring for every portal and every state (every link is bored by the Leviathan). Same opening in launch, service, blocked, collapsed and the fit stages. No adapter plate.
- Vehicle widths in the view come from a measured table, never from the bay count.
- Wing footprint, door, eye cell and every sim number stay as they are. The redrawn ring is owner-ordered but owner-unseen: OWNER_REVIEW row, never "approved".

## A22 (ORCH, 2026-12-16): where big vehicles turn
With the portal at x0 3..7 the Leviathan turns inside the portal chamber at (x0+2.5, -2.0); at 8..9 in the hall at (x0+2.5, 3.5). No portal position is closed to it. A vehicle coming out of the mouth and one staging in the chamber must never overlap or deadlock (tested). `Trips13.body_radius`, `Trips13.stage_clear` are public.

## A23 (ORCH, 2026-12-16): a vehicle in a link whose ends are both captured (B-036)
- A capture never transfers the network (scope rule 6, U3-16). A side may route through, preview or order on a link only if it is `link.owner` and owns the end bunkers it uses. A captor is refused with a true reason, including another Human A side.
- The trapped vehicle is not teleported, not destroyed and does not shuttle. It stands still in the link (held), says once "both ends of the tunnel are in enemy hands", keeps counting once for its own side, and holds no bay.
- When its side owns either end again it drives to that end (its destination first if that is the one) and settles by the existing rules.
- Cancel while trapped is refused with that same reason. A link collapse keeps its existing result. A trapped vehicle must not change who wins: whatever a vehicle stored in a captured bunker counts for today applies to it too.

## A24 (ORCH, 2026-12-16): completes A22 and A23 after reva4
- Trapped (A23) means: no end of the link belongs to the vehicle's side, whether an end is captured or its bunker is destroyed. If both ends are destroyed the existing link-gone result stands. One end destroyed and the other captured: it stands still, says so truthfully, and leaves by the captured end if that is retaken.
- The lane gate (A22) counts every vehicle standing in the chamber or door lane, on a trip or not. An arriving vehicle waits with a reason. A parked or cancelled vehicle must never block a portal for ever: a cancelled stager drives itself clear of the lane, to a bay or a clear spot in the hall.
- No vehicle comes out onto a raided or enemy-held floor by any path.

## A25 (ORCH, 2026-12-16): trip vehicles do not drive through each other in the hall (B-056, B-057)
- Scope: vehicles on a network trip (driving to a portal, or from a portal to a bay) and vehicles clearing a lane (`net13_clear`), on one floor. Ordinary G12 floor moves keep G12's rules. With network13 off nothing changes.
- A trip vehicle waits in a safe place (its own bay before it starts, or inside the link before it comes out) until its drive can be made without its body touching another such vehicle's remaining drive. It never stops halfway in the hall for this. It says why while it waits.
- Order is deterministic (trip id) and can't deadlock or starve: an arrival and a departure that need each other's space always resolve, also when the arrival needs the bay the departure is leaving.
- Vehicles whose drives don't touch still move at the same time. The cost in time is measured and reported.

## A26 (ORCH, 2026-12-16): the eye of a west portal (B-059)
A west wing is the north wing with x and y swapped, so its eye is origin + (bay.y, bay.x) = (0.8, 2.5). `Links13.eye` (fx19) and `PortalView13.info` (fx20) both swap for zone w. Zone n is unchanged.

## A27 (ORCH, 2026-12-16): the view only reads (R15, B-066, B-068)
- No presentation code calls a sim function that writes. Trips13 gets one pure query, `emerge_block(w, trip) -> String` ("" = it will come out now), that covers every gate the sim checks before a vehicle leaves the link: owner, closed floor, lane, mouth (A28), hall (A25), next bunker, void hold. The sim's `_at_end` and `_settle` use the same function, so the view and the sim can't drift.
- Sending an idle vehicle out of the lane happens only in the sim's tick.
- Test: one match run twice, with and without the bunker view updating every step, with an idle vehicle in the lane: equal hashes every step. And a check that every Trips13 or Links13 function the view calls is on a list of pure functions.

## A28 (ORCH, 2026-12-16): the mouth is one lane (B-069)
A vehicle does not come out of the eye while another is between its staging point and the eye or still within its own length inside the link from that end; and a vehicle does not drive from its staging point into the eye while another is coming out or standing at the eye. Ties go by trip id, as in A25.

## A29 (ORCH, 2026-12-16): lift riders (B-067)
A vehicle on another floor that must wait for the hall waits in its own bay on its own floor, not on the lift landing. A vehicle that rode the lift past a hold and whose trip then ends on that floor drives on by lift to a floor of its bunker with room (its home bay if it has one); `count_check` flags any floor over its arrival bays.

## A30 (ORCH, 2026-12-16): one order for the hall (reva5 note)
Arrivals waiting in the link and departures queued in bays share one queue ordered by trip id; each yields only to lower ids and to vehicles already driving. Nothing waits behind an endless convoy.

## A31 (ORCH, 2026-12-16): count_check over-full flag in hand-made tests
In test_a_reserved_bay_taken_meanwhile_sends_the_arrival_elsewhere the two hand-placed squatters overfill the floor on purpose; under A29 count_check must flag that, so the test expects the over-full message while the squatters stand there and nothing flagged at the end. Accepted (fx26 change).
B-070 clearance test: no hand-picked list of "good" columns. Every portal column must give the parked-vehicle pass a positive clearance, or the vehicle must wait / take another bay. A column that is geometrically impossible goes to ORCH with the numbers before any test excludes it.

## A32 (ORCH, 2026-12-16): B-070 where no clear way exists
Clearance is measured with the circle model (body_radius sum). For each portal column the arrival's drive to its bay takes the shortest way with positive room to every vehicle standing still; where none exists (fx29's hand geometry says x0 6: about 0.27 tile short with an IFV parked in BAYS[0] and the arrival bound for BAYS[1]), it takes the widest way (largest minimum room), never a worse one. The test computes, per column, the best room the geometry allows by its own search and asserts the drive gets it (positive where possible); no hand-picked column list. The remaining touch at x0 6 is logged for the owner as a taste note (minor), not hidden.

## A33 (ORCH, 2026-12-16): A32 amended: a visible gap
Among ways with room, prefer the shortest way whose least room is at least ROOM_GAP = 0.25 tile (a gap the player can see); if none reaches 0.25, the widest way. A way with 0.02 tile of room is a touch on screen. The B-070 test asserts room >= min(0.25, best) - 0.02 per column, best from its own search.

## A34 (ORCH, 2026-12-16): B-077 keeps the hi-def art
The ghosted Leviathan is an old G12 fault (G12's under_floor_view also draws ArtCatalog.entity_sprite with HD12 on): the 2x hi-def frame with mipmaps and LINEAR_WITH_MIPMAPS averages the alpha of thin parts at the bunker view's scale. Turning hi-def off in the bunker view (fx34's floor_sprite) is NOT accepted: the owner's approved art must show. The fix keeps the hi-def frame and draws it crisp and opaque at this scale (no mip averaging of alpha: e.g. a mip-free or nearest/linear-no-mip filter for the bunker view's draw, or premultiplied/alpha-tested mips), without changing how the surface draws. Test: a moving Leviathan, Atlas and IFV in the bunker view with HD on: every body pixel that is opaque in the source frame is opaque on screen.

## A35 (ORCH, after reva6 F4): two fixture changes accepted
- test_trips13 `_five`: the Badger parks at the first tick with a free bay, until 1500 (was: at 700). Riders now wait in their own bays under A29, so B1 is full at 700. `refused == []` stays.
- test_net_flow13 r16: both senders leave from B1. The subject of that test (the cut and the save) is unchanged. Lift-rider coverage lives in test_a29 and reva6's probe (evidence/s1/reva6-probe-save.log).
- The two PURE lists (sim Trips13.PURE / Links13.PURE and the test's PURE_SIM_CALLS) may drift: logged as cosmetic for G13 close-out, no change now.

## A36 (ORCH, 2026-12-17, B-098): one order for every wait at a portal mouth
Every vehicle at or near a mouth is in one class: moving < entering < started < queue. A vehicle may wait only for one in a lower class, or for one in its own class with a lower trip id (started) or a smaller queue key (queue). A started departure never waits for a queued or idle vehicle: an idle one is sent clear, a queued one gets a make-way drive to its home bay and stays queued. Each waiting reason must be true. Argument: handoff/dbg1-design.md. Reviewers check any new wait against this order.
- A37 (ORCH 2026-12-17): Network13._unit_name added to test_portal_motion13 PURE_SIM_CALLS after reading it: it reads trip.unit, w.entities, UnderstrikeFloor11.find_unit -> bunker_units -> bunked_infantry, Content.unit; writes nothing. Used by network_page13.remember_trip_names (B-116, 47124e6c). The audit check itself is unchanged.
