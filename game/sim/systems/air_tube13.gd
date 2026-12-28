extends RefCounted
## G13 slice 5 AIR-01 the central launch tube, its armoured iris portal, guns, blast collar, pad and pad lift; AIR-02 the world side of launch control
## (docs/G13_SCOPE.md slice 5; docs/g13/AIR_WING_DESIGNS.md). The timetable rules are air_plan13.gd. sys_state.air_tube13 exists only with cfg.airwing13:
##   tubes {bunker id: tube}    found {side: {bunker id: tick it was found}}
##   tube  {bunker, owner, bottom (floor index the shaft reaches, -1 none), sects [hp a floor], lift hp, lift_down, portal, pad (building ids, -1 none), portal_low, pad_low,
##     job {} or {what tube | pad, step section | portal | pad, to, ticks, total, cell, site, paid, pause}, guns {mode auto | hold, up, cd, aa, target, air},
##     first (crews' first part), on (the aircraft standing on the pad, -1 none), shut [floor index: why its gate is shut], hp (the portal's last tick), lanes {name: lane}}
## Lanes: "central" (the tube) and "pad" (the pad lift) are made here; add_lane makes a floor's own tube (ramp, cradle, drone cells).
## What each loss stops: a tube section, all floors at and below it; the portal under 30 percent, every launch and return until crews free it;
##   the portal, the same until it is built anew, and what flew in the tube; the collar (under 60 percent), blast goes on into the first section;
##   the guns, one for each fifth of the portal; the pad lift, the way from the pad to the hangars; the pad, landing on it. Shallower floors go on.
## A shut portal is undiscovered (the DEF-04 rule): a side finds it when it sees it open or its guns up, by ground troops right beside it, or by raiding a
##   floor the tube stands at. Found stays found. Human A only; no random source; tubes, lanes, rows and sides in ascending order.
## Events (with owners): AirTubeStarted, AirTubeStep, AirTubeBuilt, AirTubePaused, AirPadBuilt, AirBuildLost, AirBuildCancelled, AirFloorStarted, AirFloorBuilt, AirPortalOpened, AirPortalShut, AirPortalFound,
##   AirPortalJammed, AirPortalFreed, AirPortalLost, AirPadLost, AirPadShut, AirPadFreed, AirSectionLost, AirSectionRepaired, AirLiftLost, AirLiftRepaired, AirCollarLost, AirGunLost, AirGunsFired, AirBookingBegan, AirBookingEnded, AirBookingLost.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")

const KEY := "air_tube13"
const NOT_ON := "The air wing is not on in this match."
const NOT_VALID := "This order is not valid."
const NO_TUBE := "Build a launch tube in this bunker first."
const CENTRAL := "central"
const PAD_LANE := "pad"
const KINDS := ["launch", "return", "eject", "pad"]
const COMMANDS := ["air_tube", "air_pad", "air_floor", "air_cancel", "air_portal", "air_guns", "air_repair"]
const PARTS := ["", "tube", "portal", "lift", "pad"]
const ID_FIELDS := ["issuer", "building_id", "floor_id"]
const LOOK_TICKS := 20
const NONE := {}


# ---------------------------------------------------------------- switch and small helpers
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("airwing13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {"ver": 1, "tubes": {}, "found": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func state(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## The tube record of a bunker, or {}. One without a shaft (bottom -1) only carries a floor's own lanes.
static func tube_of(w: SimWorld, bunker: int) -> Dictionary:
	if not w.sys_state.has(KEY):   # asked many times a tick: nothing is made for the answer
		return {}
	var tubes: Dictionary = w.sys_state[KEY].tubes
	return tubes[bunker] if tubes.has(bunker) else {}


static func _record(w: SimWorld, bunker: int) -> Dictionary:
	var tubes: Dictionary = state(w).tubes
	if not tubes.has(bunker):
		tubes[bunker] = {"bunker": bunker, "owner": int(w.entities[bunker].owner), "bottom": -1, "sects": [], "lift": 0, "lift_down": false, "portal": -1, "pad": -1, "portal_low": false, "pad_low": false,
			"job": {}, "guns": {"mode": "auto", "up": 0, "cd": 0, "aa": 0, "target": -1, "air": -1}, "first": "", "on": -1, "shut": {}, "hp": 0, "lanes": {}}
	return tubes[bunker]


static func _emit(w: SimWorld, type: String, tube: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(tube.owner)], "building_id": int(tube.bunker)}.merged(data, true))


static func _add_cost(a: Dictionary, b: Dictionary, n := 1) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = int(out.get(k, 0)) + int(b[k]) * n
	return out


static func _holds(w: SimWorld, tube: Dictionary) -> bool:
	return w.entities.has(int(tube.bunker)) and int(w.entities[int(tube.bunker)].owner) == int(tube.owner)


static func _percent(e: Dictionary) -> int:
	return int(float(e.hp) * 100.0 / float(e.max_hp))


## The tube a portal or pad building belongs to, or {}.
static func tube_with(w: SimWorld, building: int) -> Dictionary:
	for id in _sorted(w.sys_state.get(KEY, {}).get("tubes", {})):
		var tube: Dictionary = state(w).tubes[id]
		if building >= 0 and (int(tube.portal) == building or int(tube.pad) == building or int(tube.job.get("site", -1)) == building):
			return tube
	return {}


# ---------------------------------------------------------------- AIR-02: bookings (board fact s5.book)
## Books a move and returns {id, start, end, error}: start and end in match ticks, -1 while it has no time (error then says why; it gets one by itself
## when that is over). Ask `booking(w, bunker, id)` again each tick you need it: until it begins, its time may still move.
## segments: AirPlan13.launch / descend / eject / pad_move(floor index), or your own [[segment, from, to, moving 0 or 1], ...] in ticks from the start.
## opts: who (aircraft or salvo id), floor (floor index: its place in the order, and its gate must work), lane ("central", "pad" or your own),
##   not_before (tick), gap (a return: only when it is through before the next launch, else refused with error and id -1: take the pad), up (pad lift: hangar to pad).
static func book(w: SimWorld, owner: int, bunker: int, kind: String, segments: Array, opts := {}) -> Dictionary:
	var none := {"id": -1, "start": -1, "end": -1, "error": NOT_VALID}
	if not on(w):
		return none.merged({"error": NOT_ON}, true)
	var tube := tube_of(w, bunker)
	var lane: Dictionary = tube.get("lanes", {}).get(String(opts.get("lane", PAD_LANE if kind == "pad" else CENTRAL)), {})
	if lane.is_empty():
		return none.merged({"error": "Build the aircraft pad first." if kind == "pad" and not tube.is_empty() and int(tube.bottom) >= 0 else NO_TUBE}, true)
	if int(tube.owner) != owner or not _holds(w, tube):
		return none.merged({"error": "Not your bunker."}, true)
	var err := Plan.claims_error(segments)
	if err != "" or not KINDS.has(kind):
		return none.merged({"error": err if err != "" else NOT_VALID}, true)
	var floor := int(opts.get("floor", segments.map(func(c): return c[0]).max()))
	var id := w._new_id()
	var row := Plan.add(lane, id, kind, int(opts.get("who", -1)), floor, segments, w.tick, int(opts.get("not_before", 0)), _row_shut(tube, lane, floor, int(opts.get("who", -1))))
	if bool(opts.get("up", false)):
		row.up = true
	if bool(opts.get("gap", false)) and (row.start < 0 or Plan.in_the_way(lane, row)):
		err = row.why if row.start < 0 else "A launch is booked first."
		Plan.drop(lane, id, w.tick)
		return none.merged({"error": err}, true)
	return booking(w, bunker, id)


## {id, lane, kind, who, floor, state "wait" | "run" | "past", start, end, error, depth (floors below ground, B1 = 0, the portal or pad -1), moving}, or {} when
## it is over and forgotten (a margin after its end) or lost.
static func booking(w: SimWorld, bunker: int, id: int) -> Dictionary:
	var lanes: Dictionary = tube_of(w, bunker).get("lanes", {})
	for name in _sorted(lanes):
		var row: Dictionary = lanes[name].rows.get(id, {})
		if not row.is_empty():
			return {"id": id, "lane": name, "kind": row.kind, "who": row.who, "floor": row.floor, "state": row.state, "start": row.start, "end": row.end, "error": row.why,
				"cross": Plan.cross(row)}.merged(Plan.where(row, w.tick))
	return {}


## The bare row of a booking, or {}: for those who only ask how far it is, in every tick.
static func row_of(w: SimWorld, bunker: int, id: int) -> Dictionary:
	var lanes: Dictionary = tube_of(w, bunker).get("lanes", {})
	for name in lanes:
		if lanes[name].rows.has(id):
			return lanes[name].rows[id]
	return {}


## The aircraft was lost, or its order is taken back: its segments are free, and everyone behind it moves up.
static func cancel(w: SimWorld, bunker: int, id: int) -> void:
	var lanes: Dictionary = tube_of(w, bunker).get("lanes", {})
	for name in _sorted(lanes):
		Plan.drop(lanes[name], id, w.tick)


## A floor's own tube (Basilisk ramp, Seraph cradle, drone cells). with_iris: it has its own iris portal over it. False when the bunker has it already.
static func add_lane(w: SimWorld, bunker: int, name: String, words: String, with_iris := true) -> bool:
	if not on(w) or not w.entities.has(bunker) or tube_of(w, bunker).get("lanes", {}).has(name):
		return false
	_record(w, bunker).lanes[name] = Plan.new_lane(words, with_iris)
	return true


## Damage to a floor's own tube: {segment: true} for what nothing may enter now (its builder keeps the hp), and its iris jammed or not.
static func set_lane_broken(w: SimWorld, bunker: int, name: String, broken: Dictionary, jam := false) -> void:
	var lane: Dictionary = tube_of(w, bunker).get("lanes", {}).get(name, {})
	if lane.is_empty() or name in [CENTRAL, PAD_LANE]:
		return
	lane.own_broken = broken.duplicate()
	_set_iris(lane, w.tick, "jam", jam)


static func drop_lane(w: SimWorld, bunker: int, name: String) -> void:
	var tube := tube_of(w, bunker)
	if tube.get("lanes", {}).has(name):
		_lose_rows(w, tube, name, true)
		tube.lanes.erase(name)


## The pad (board fact s5.tube): an aircraft that stays on it, to load or because the lift is out, takes it; nobody else lands until pad_free.
static func pad_take(w: SimWorld, bunker: int, who: int) -> bool:
	var tube := tube_of(w, bunker)
	if pad_error(w, bunker) != "" or int(tube.on) >= 0 and int(tube.on) != who:
		return false
	tube.on = who
	_reshut(w, tube)
	return true


static func pad_free(w: SimWorld, bunker: int, who: int) -> void:
	var tube := tube_of(w, bunker)
	if int(tube.get("on", -1)) == who and who >= 0:
		tube.on = -1
		_reshut(w, tube)


## "" when an aircraft may land on the pad and stand there (its lift may still be out: lift_error).
static func pad_error(w: SimWorld, bunker: int) -> String:
	var tube := tube_of(w, bunker)
	if tube.is_empty() or not w.entities.has(int(tube.pad)):
		return "Build the aircraft pad first."
	if not _holds(w, tube):
		return "Not your bunker."
	if tube.get("raid13", {}).has(int(tube.pad)):
		return "Raiders hold the aircraft pad."   # DEF-07
	return "The aircraft pad is damaged: crews are repairing it." if bool(tube.pad_low) else ""


static func lift_error(w: SimWorld, bunker: int) -> String:
	var err := pad_error(w, bunker)
	return err if err != "" or not bool(tube_of(w, bunker).lift_down) else "The pad lift is damaged: crews are repairing it."


## "" when the central tube serves this floor now; else why not. For a floor's own launch button.
static func tube_error(w: SimWorld, bunker: int, floor: int) -> String:
	var tube := tube_of(w, bunker)
	if tube.is_empty() or int(tube.bottom) < 0:
		return NO_TUBE
	if floor > int(tube.bottom):
		return "Extend the launch tube to B%d first." % (floor + 1)
	if not _holds(w, tube):
		return "Not your bunker."
	if not w.entities.has(int(tube.portal)):
		return "The launch portal is not built."
	if tube.shut.has(floor):
		return tube.shut[floor]
	return Plan.block(tube.lanes[CENTRAL], {"rel": Plan.launch(floor)})


static func _row_shut(tube: Dictionary, lane: Dictionary, floor: int, who: int) -> String:
	if lane == tube.lanes.get(PAD_LANE) and int(tube.on) >= 0 and int(tube.on) != who:
		return "Another aircraft stands on the pad."
	return tube.shut.get(floor, "")


## Gates shut or open again: the rows of those floors lose or get their times.
static func _reshut(w: SimWorld, tube: Dictionary) -> void:
	for name in _sorted(tube.lanes):
		var lane: Dictionary = tube.lanes[name]
		var changed := false
		for id in Plan.sorted_ids(lane):
			var row: Dictionary = lane.rows[id]
			var why := _row_shut(tube, lane, int(row.floor), int(row.who))
			if row.state == "wait" and why != String(row.get("shut", "")):
				changed = true
				if why == "":
					row.erase("shut")
				else:
					row.shut = why
		if changed:
			Plan.replan(lane, w.tick)


## What flew in a lane is lost with it; `all`: those still waiting too.
static func _lose_rows(w: SimWorld, tube: Dictionary, name: String, all: bool) -> void:
	var lane: Dictionary = tube.lanes.get(name, {})
	if lane.is_empty():
		return
	for id in Plan.sorted_ids(lane):
		var row: Dictionary = lane.rows[id]
		if row.state == "run" or all and row.state == "wait":
			_emit(w, "AirBookingLost", tube, {"booking": id, "lane": name, "kind": row.kind, "who": row.who, "floor": row.floor, "flying": row.state == "run"})
			lane.rows.erase(id)
	Plan.replan(lane, w.tick)


# ---------------------------------------------------------------- orders
static func _entrance_of(w: SimWorld, cmd: Dictionary) -> int:
	var id := int(cmd.get("building_id", -1))
	var tube := tube_with(w, id)
	return int(tube.bunker) if not tube.is_empty() else id


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	for field in ID_FIELDS:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return NOT_VALID
	var bunker := _entrance_of(w, cmd)
	var err: String = SimWorld.Network13.common_error(w, {"issuer": int(cmd.get("issuer", -1)), "building_id": bunker})
	if err != "":
		return err
	var tube := tube_of(w, bunker)
	if not tube.is_empty() and int(tube.owner) != int(cmd.issuer):
		return "This launch tube was built by another side: it does not work for you."
	match String(cmd.type):
		"air_tube":
			return build_error(w, bunker, int(cmd.get("floor_id", -1)), cmd.get("cell"))
		"air_pad":
			return build_pad_error(w, bunker, cmd.get("cell"))
		"air_floor":
			return NOT_VALID if typeof(cmd.get("floor_type")) != TYPE_STRING else floor_error(w, bunker, int(cmd.get("floor_id", -1)), String(cmd.floor_type))
		"air_cancel":
			return "" if not tube.is_empty() and not (tube.job as Dictionary).is_empty() else "Nothing is being built on the launch tube."
	if tube.is_empty() or int(tube.bottom) < 0:
		return NO_TUBE
	match String(cmd.type):
		"air_portal":
			if not w.entities.has(int(tube.portal)):
				return "The launch portal is not built."
			return _mode_error(cmd.get("mode"), ["auto", "shut", "open"], String(tube.lanes[CENTRAL].iris.mode))
		"air_guns":
			if not w.entities.has(int(tube.portal)):
				return "The launch portal is not built."
			return _mode_error(cmd.get("mode"), ["auto", "hold"], String(tube.guns.mode))
		"air_repair":
			return _mode_error(cmd.get("part"), PARTS, String(tube.first))
	return NOT_VALID


static func _mode_error(mode: Variant, all: Array, now: String) -> String:
	if typeof(mode) != TYPE_STRING or not all.has(mode):
		return NOT_VALID
	return "This order already stands." if mode == now else ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var bunker := _entrance_of(w, cmd)
	var tube := tube_of(w, bunker)
	match String(cmd.type):
		"air_tube":
			_start_tube(w, bunker, int(cmd.floor_id), cmd.get("cell"))
		"air_pad":
			_start_pad(w, bunker, cmd.get("cell"))
		"air_floor":
			_start_floor(w, bunker, int(cmd.floor_id), String(cmd.floor_type))
		"air_cancel":
			_cancel_job(w, tube)
		"air_portal":
			_set_iris(tube.lanes[CENTRAL], w.tick, "mode", String(cmd.mode))
		"air_guns":
			tube.guns.mode = String(cmd.mode)
		"air_repair":
			tube.first = String(cmd.part)


static func _set_iris(lane: Dictionary, now: int, key: String, value: Variant) -> void:
	if not lane.iris.is_empty() and lane.iris[key] != value:
		lane.iris[key] = value
		Plan.replan(lane, now)


# ---------------------------------------------------------------- building the tube, portal and pad (AIR-01)
static func _base_error(w: SimWorld, entrance: Dictionary) -> String:
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < C5.STAGE:
		return "Reach Stage %d first." % C5.STAGE
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	return ""


## What an air_tube order builds: the floors still to dig down to `floor_id` (floor indices) and whether the portal is missing.
static func _missing(w: SimWorld, bunker: int, floor_id: int) -> Dictionary:
	var tube := tube_of(w, bunker)
	var to := Floor11.floor_index(w.entities[bunker], floor_id)
	return {"to": to, "from": int(tube.get("bottom", -1)) + 1, "portal": not w.entities.has(int(tube.get("portal", -1)))}


static func tube_cost(w: SimWorld, bunker: int, floor_id: int) -> Dictionary:
	var m := _missing(w, bunker, floor_id)
	return _add_cost(C5.part("portal").cost if bool(m.portal) else {}, C5.part("section").cost, maxi(0, int(m.to) - int(m.from) + 1))


static func build_error(w: SimWorld, bunker: int, floor_id: int, cell: Variant = null) -> String:
	var entrance: Dictionary = w.entities[bunker]
	var tube := tube_of(w, bunker)
	if U._floor(entrance, floor_id).is_empty():
		return "Choose the deepest floor the launch tube shall reach."
	var err := _base_error(w, entrance)
	if err != "":
		return err
	if not tube.is_empty() and not (tube.job as Dictionary).is_empty():
		return "Crews are already building here."
	var m := _missing(w, bunker, floor_id)
	if int(m.to) < int(m.from) and not bool(m.portal):
		return "The launch tube already reaches B%d." % (int(m.to) + 1)
	for i in range(int(m.from), int(m.to) + 1):
		err = _cut_error(entrance, i)
		if err != "":
			return err
	err = FloorTypes13.shaft_clash(FloorTypes13.TYPES, FloorTypes13.bunker_view(w, entrance), FloorTypes13.new_shaft("central_tube", int(m.from), int(m.to), _tube_floors(entrance)))
	if err != "":
		return err
	if bool(m.portal) and _site(w, entrance, C5.PORTAL, cell) == Vector2i.MAX:
		return _site_words(C5.PORTAL)
	return SimWorld.Network13.Stock13.can_spend_at(w, entrance, tube_cost(w, bunker, floor_id))


static func build_pad_error(w: SimWorld, bunker: int, cell: Variant = null) -> String:
	var entrance: Dictionary = w.entities[bunker]
	var tube := tube_of(w, bunker)
	if tube.is_empty() or int(tube.bottom) < 0 or not w.entities.has(int(tube.portal)):
		return "Build the launch tube and its portal first: the pad stands beside it."
	if w.entities.has(int(tube.pad)):
		return "This bunker already has an aircraft pad."
	if not (tube.job as Dictionary).is_empty():
		return "Crews are already building here."
	var err := _base_error(w, entrance)
	if err != "":
		return err
	if _site(w, entrance, C5.PAD, cell) == Vector2i.MAX:
		return _site_words(C5.PAD)
	return SimWorld.Network13.Stock13.can_spend_at(w, entrance, C5.part("pad").cost)


## Floors that open onto the central tube: they hold it themselves.
static func _tube_floors(entrance: Dictionary) -> Array:
	var out: Array = []
	for i in (entrance.understrike_floors as Array).size():
		var room: Dictionary = entrance.understrike_floors[i].get("room", {})
		if bool(FloorTypes13.TYPES.get(String(room.get("full13", room.get("type", ""))), {}).get("tube", false)):
			out.append(i)
	return out


static func _in_tube(c: Vector2i) -> bool:
	return FloorTypes13.overlaps([float(c.x), float(c.y), 1.0, 1.0], FloorTypes13.SHAFTS.central_tube.rect)


## A wing, tunnel or stairway on floor `i` that stands where the tube is dug.
static func _cut_error(entrance: Dictionary, i: int) -> String:
	for work in entrance.understrike_floors[i].get("works", []):
		if (work.get("cells", []) as Array).any(func(c): return _in_tube(Vector2i(c))):
			return "The launch tube would cut the %s on B%d: fill it in first." % [SimWorld.FullFloor13.work_name(work), i + 1]
	return ""


## UnderstrikeWorks11, for every plan: nothing is dug where the tube stands or is being dug. A stairway digs on the floor below too.
static func plan_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, p: Dictionary) -> String:
	var tube := tube_of(w, int(entrance.id))
	if tube.is_empty():
		return ""
	var bottom := maxi(int(tube.bottom), int(tube.job.get("to", -1)))
	var index := Floor11.floor_index(entrance, int(floor.id))
	for i in [index, index + 1]:
		var cells: Array = p.cells if i == index else p.lower.get("cells", [])
		if i <= bottom and cells.any(func(c): return _in_tube(Vector2i(c))):
			return "The launch tube runs here."
	return ""


static func _size(def_id: String) -> int:
	return int(Content.building(def_id).size)


static func _site_words(def_id: String) -> String:
	return "Clear %d x %d tiles of level ground beside the %s." % [_size(def_id), _size(def_id), "bunker entrance" if def_id == C5.PORTAL else "launch portal"]


## Where a building goes: the player's own cell when it is free and near enough, else the free place nearest to where the tube really comes up (its place on
## the floor plan, west of the lift); the pad, nearest to the portal's south side. Vector2i.MAX: none.
static func _site(w: SimWorld, entrance: Dictionary, def_id: String, cell: Variant) -> Vector2i:
	var size := _size(def_id)
	var reach := int(C5.part("portal" if def_id == C5.PORTAL else "pad").reach)
	var home := Vector2i(entrance.cell) + Vector2i(-15, -1)
	if def_id == C5.PAD:
		var portal: Dictionary = w.entities[int(tube_of(w, int(entrance.id)).portal)]
		home = Vector2i(portal.cell) + Vector2i((int(portal.size) - size) / 2, int(portal.size) + 1)
	if cell != null and not cell is Vector2i:
		return Vector2i.MAX
	var key := [w.tick, w.next_id, w.entities.size(), int(entrance.id), def_id, cell]
	var hit = w.cache.get("air13_site")
	if hit != null and hit[0] == key:
		return hit[1]
	var best := Vector2i.MAX
	var taken := _taken(w, home - Vector2i(reach, reach), 2 * reach + size)
	if cell != null:
		if maxi(absi(cell.x - home.x), absi(cell.y - home.y)) <= reach and _free(taken, cell - home + Vector2i(reach, reach), size, 2 * reach + size):
			best = cell
	else:
		var near := 0x7fffffff
		for y in 2 * reach + 1:
			for x in 2 * reach + 1:
				var d := (x - reach) * (x - reach) + (y - reach) * (y - reach)
				if d < near and _free(taken, Vector2i(x, y), size, 2 * reach + size):
					near = d
					best = home + Vector2i(x - reach, y - reach)
	w.cache["air13_site"] = [key, best]
	return best


## Prefix sums of the tiles nothing can be built on, over a square of `n` tiles.
static func _taken(w: SimWorld, at: Vector2i, n: int) -> PackedInt32Array:
	var bad := PackedByteArray()
	bad.resize(n * n)
	for y in n:
		for x in n:
			var c := at + Vector2i(x, y)
			bad[y * n + x] = 0 if w.in_bounds(c) and Terrain.buildable(w.terrain_at(c)) else 1
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if e.kind == "building":
			var from := Vector2i(e.cell) - at
			var wh := Foot13.of(e)   # slice 8: not every building is square
			for y in range(maxi(0, from.y), mini(n, from.y + wh.y)):
				for x in range(maxi(0, from.x), mini(n, from.x + wh.x)):
					bad[y * n + x] = 1
		elif e.kind == "resource":
			var r := w.cell_of(e.pos) - at
			if r.x >= 0 and r.y >= 0 and r.x < n and r.y < n:
				bad[r.y * n + r.x] = 1
	var sums := PackedInt32Array()
	sums.resize((n + 1) * (n + 1))
	for y in n:
		var line := 0
		for x in n:
			line += bad[y * n + x]
			sums[(y + 1) * (n + 1) + x + 1] = sums[y * (n + 1) + x + 1] + line
	return sums


static func _free(sums: PackedInt32Array, at: Vector2i, size: int, n: int) -> bool:
	var a := at.y * (n + 1)
	var b := (at.y + size) * (n + 1)
	return sums[b + at.x + size] - sums[b + at.x] - sums[a + at.x + size] + sums[a + at.x] == 0


static func _start_tube(w: SimWorld, bunker: int, floor_id: int, cell: Variant) -> void:
	var entrance: Dictionary = w.entities[bunker]
	var m := _missing(w, bunker, floor_id)
	var at := _site(w, entrance, C5.PORTAL, cell) if bool(m.portal) else Vector2i.MAX
	var cost := tube_cost(w, bunker, floor_id)
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, cost, "air_tube"):
		return
	var tube := _record(w, bunker)
	tube.job = {"what": "tube", "step": "section" if int(m.from) <= int(m.to) else "portal", "to": maxi(int(m.to), int(tube.bottom)), "ticks": 0, "total": 0, "cell": at, "site": -1, "paid": cost, "pause": ""}
	if bool(m.portal):
		tube.job.site = _foundation(w, C5.PORTAL, int(tube.owner), at)
	_job_time(w, tube)
	_emit(w, "AirTubeStarted", tube, {"floor_id": floor_id, "to": int(tube.job.to)})


static func _start_pad(w: SimWorld, bunker: int, cell: Variant) -> void:
	var entrance: Dictionary = w.entities[bunker]
	var at := _site(w, entrance, C5.PAD, cell)
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, C5.part("pad").cost, "air_pad"):
		return
	var tube := _record(w, bunker)
	tube.job = {"what": "pad", "step": "pad", "to": int(tube.bottom), "ticks": 0, "total": 0, "cell": at, "site": _foundation(w, C5.PAD, int(tube.owner), at), "paid": C5.part("pad").cost.duplicate(), "pause": ""}
	_job_time(w, tube)
	_emit(w, "AirTubeStarted", tube, {"pad": true})


## The building site on the map: it can be seen, shot at and selected from the first day. Its price is the job's, so it refunds nothing itself.
static func _foundation(w: SimWorld, def_id: String, owner: int, at: Vector2i) -> int:
	var id := w.spawn_building(def_id, owner, at, false)
	w.entities[id].paid = {}
	return id


static func _job_time(w: SimWorld, tube: Dictionary) -> void:
	tube.job.total = 1 if SimWorld.Construction.instant(w) else int(C5.part(String(tube.job.step)).ticks)
	tube.job.ticks = tube.job.total


static func _tick_job(w: SimWorld, tube: Dictionary) -> void:
	var job: Dictionary = tube.job
	var why := ""
	if int(job.site) >= 0 and not w.entities.has(int(job.site)):
		tube.job = {}   # the site was destroyed: what was paid is lost, dug sections stay
		_emit(w, "AirBuildLost", tube, {"what": String(job.what)})
		return
	if not U.bunker_has_power(w, w.entities[int(tube.bunker)]):
		why = "Paused: no bunker power."
	if why != String(job.pause):
		job.pause = why
		if why != "":
			_emit(w, "AirTubePaused", tube, {"reason": why})
	if why != "":
		return
	job.ticks = int(job.ticks) - 1
	if int(job.site) >= 0 and String(job.step) != "section":
		var site: Dictionary = w.entities[int(job.site)]
		if not bool(site.built):
			site.progress = 1.0 - float(job.ticks) / float(job.total)
			site.hp = minf(float(site.max_hp), float(site.hp) + float(site.max_hp) * 0.9 / float(job.total))
	if int(job.ticks) <= 0:
		_step_done(w, tube)


static func _step_done(w: SimWorld, tube: Dictionary) -> void:
	var job: Dictionary = tube.job
	match String(job.step):
		"section":
			tube.bottom = int(tube.bottom) + 1
			tube.sects.append(int(C5.part("section").hp))
			_sync_shaft(w, tube)
			_emit(w, "AirTubeStep", tube, {"floor": int(tube.bottom), "to": int(job.to)})
			if int(tube.bottom) < int(job.to):
				_job_time(w, tube)
			elif int(job.site) >= 0:
				job.step = "portal"
				_job_time(w, tube)
			else:
				tube.job = {}
				_emit(w, "AirTubeBuilt", tube, {"floor": int(tube.bottom)})
		"portal":
			tube.portal = _finish_site(w, tube)
			w.entities[int(tube.portal)].camo_net = int(tube.portal)   # the key every target search asks about (Fieldworks.camo_visible -> seen_by)
			tube.hp = int(w.entities[int(tube.portal)].hp)
			tube.portal_low = false
			for fid in watchers(w, int(tube.owner), int(tube.portal)):
				mark_found(w, fid, int(tube.bunker))
			tube.guns.merge({"up": 0, "target": -1, "air": -1}, true)
			if not tube.lanes.has(CENTRAL):
				tube.lanes[CENTRAL] = Plan.new_lane("launch tube", true)
			_set_iris(tube.lanes[CENTRAL], w.tick, "jam", false)
			_emit(w, "AirTubeBuilt", tube, {"floor": int(tube.bottom), "portal": int(tube.portal)})
		"pad":
			tube.pad = _finish_site(w, tube)
			tube.pad_low = false
			tube.lift = int(C5.part("pad").lift_hp)
			tube.lift_down = false
			if not tube.lanes.has(PAD_LANE):
				tube.lanes[PAD_LANE] = Plan.new_lane("pad lift", false)
			_emit(w, "AirPadBuilt", tube, {"pad": int(tube.pad)})


static func _finish_site(w: SimWorld, tube: Dictionary) -> int:
	var id := int(tube.job.site)
	var site: Dictionary = w.entities[id]
	site.built = true
	site.progress = 1.0
	tube.job = {}
	return id


## The tube in the bunker's shaft list, which every later floor and station is checked against.
static func _sync_shaft(w: SimWorld, tube: Dictionary) -> void:
	var rec: Dictionary = w.sys_state.network13.bunkers.get(int(tube.bunker), {})
	if not rec.has("shafts"):
		return
	rec.shafts = (rec.shafts as Array).filter(func(s): return String(s.name) != String(FloorTypes13.SHAFTS.central_tube.name))
	if int(tube.bottom) >= 0:
		rec.shafts.append(FloorTypes13.new_shaft("central_tube", 0, int(tube.bottom), _tube_floors(w.entities[int(tube.bunker)])))


## A site that is given up never stood: no wreck of it stays (as Construction does at cancel_building).
static func _drop_site(w: SimWorld, site: int, cause: String) -> void:
	if not w.entities.has(site):
		return
	w.destroy(site, cause)
	var wreck: Dictionary = w.entities.get(w.next_id - 1, {})
	if wreck.get("kind", "") == "wreck" and int(wreck.tick) == w.tick:
		w.entities.erase(int(wreck.id))


## What Stop Building pays back: nothing for the sections that are done, half of the step in work, all of what has not begun. Counted from what is still
## to do, not from the job's price: so it holds for a job saved in its middle too. Never more than was paid.
static func back_of(tube: Dictionary) -> Dictionary:
	var job: Dictionary = tube.job
	var todo: Array = []
	if String(job.step) == "section":
		for i in maxi(0, int(job.to) - int(tube.bottom)):
			todo.append("section")
		if int(job.site) >= 0:
			todo.append("portal")
	else:
		todo.append(String(job.step))
	var back := {}
	for k in job.paid:
		var n := 0
		for i in todo.size():
			var price := int(C5.part(todo[i]).cost.get(k, 0))
			n += price / 2 if i == 0 else price
		back[k] = mini(n, int(job.paid[k]))
	return back


static func _cancel_job(w: SimWorld, tube: Dictionary) -> void:
	var job: Dictionary = tube.job
	var back := back_of(tube)
	tube.job = {}
	_drop_site(w, int(job.site), "cancelled")
	w.credit(int(tube.owner), back, "air_cancel")
	_emit(w, "AirBuildCancelled", tube, {"what": String(job.what)})


## Tests and the practice builder: tube down to `floor_index`, portal, and pad, all at once. False when there is no room.
static func build_now(w: SimWorld, entrance: Dictionary, floor_index: int, with_pad := true) -> bool:
	var tube := _record(w, int(entrance.id))
	if not w.entities.has(int(tube.portal)) and _site(w, entrance, C5.PORTAL, null) == Vector2i.MAX:
		return false
	while int(tube.bottom) < floor_index:
		tube.bottom = int(tube.bottom) + 1
		tube.sects.append(int(C5.part("section").hp))
	_sync_shaft(w, tube)
	for what in ["portal", "pad"]:
		if what == "pad" and not with_pad or w.entities.has(int(tube[what])):
			continue
		var def_id := C5.PORTAL if what == "portal" else C5.PAD
		var at := _site(w, entrance, def_id, null)
		if at == Vector2i.MAX:
			return false
		tube.job = {"what": what, "step": what, "to": floor_index, "ticks": 1, "total": 1, "cell": at, "site": w.spawn_building(def_id, int(tube.owner), at, true), "paid": {}, "pause": ""}
		_step_done(w, tube)
	return true


# ---------------------------------------------------------------- the seven air floors (floor types, content13_s5)
## An air floor takes a whole empty floor, like the transport hub. AIR-10 (unlock chains) adds its research check where marked.
static func floor_error(w: SimWorld, bunker: int, floor_id: int, type: String) -> String:
	var entrance: Dictionary = w.entities[bunker]
	var floor := U._floor(entrance, floor_id)
	if floor.is_empty():
		return "Select an excavated floor."
	if not C5.FLOORS.has(type):
		return "Choose an air wing floor."
	var def: Dictionary = C5.FLOORS[type]
	var err := _base_error(w, entrance)
	if err != "":
		return err
	err = SimWorld.Network13.AirWing13.unlock_error(w, int(entrance.owner), type)   # AIR-10: the aircraft's three research unlocks
	if err != "":
		return err
	if floor.has("room"):
		return "The %s floor needs a whole floor: this one already has a room." % def.name
	if floor.has("raid") or not U.sector_operational(floor):
		return "Secure this sector first: it is raided, held or damaged."
	if not (floor.get("vehicles", []) as Array).is_empty() or Floor11.reserved_bays(floor) > 0:
		return "Move the vehicles off this floor first: the %s floor has no parking." % def.name
	if SimWorld.Network13.Rail13.Works.unfinished(floor).size() > 0:
		return "Let crews finish digging on this floor first."
	var index := Floor11.floor_index(entrance, floor_id)
	if bool(def.get("tube", false)) and int(tube_of(w, bunker).get("bottom", -1)) < index:
		return "Bring the launch tube down to B%d first." % (index + 1)
	err = order_error(entrance, index, type)
	if err != "":
		return err
	var view: Dictionary = FloorTypes13.bunker_view(w, entrance)
	view.floor_types = _types_in(entrance)
	if bool(def.get("tube", false)):
		for s in view.shafts:
			if String(s.name) == String(FloorTypes13.SHAFTS.central_tube.name):
				s.own.append(index)
	for work in floor.get("works", []):
		for c in work.get("cells", []):
			var room := FloorTypes13.back_room_at(type, Vector2i(c))
			if room != "":
				return "This floor's %s would stand in the %s: fill it in first." % [room, SimWorld.FullFloor13.work_name(work)]
	err = FloorTypes13.clash(FloorTypes13.TYPES, view, index, type)
	return err if err != "" else SimWorld.Network13.Stock13.can_spend_at(w, entrance, def.cost)


## Full floors of the bunker, those being fitted out too: {floor index: type}.
static func _types_in(entrance: Dictionary) -> Dictionary:
	var out := {}
	for i in (entrance.understrike_floors as Array).size():
		var room: Dictionary = entrance.understrike_floors[i].get("room", {})
		var type := String(room.get("full13", room.get("up13", {}).get("type", room.get("type", "") if C5.FLOORS.has(String(room.get("type", ""))) else "")))
		if type != "":
			out[i] = type
	return out


## The owner's order of the air floors, shallow to deep (docs/g13/maglev/stack_fit.json: the one that fits).
static func order_error(entrance: Dictionary, index: int, type: String) -> String:
	var types := _types_in(entrance)
	for i in _sorted(types):
		var other := C5.rank(types[i])
		if other < 0 or i == index:
			continue
		if i < index and other > C5.rank(type) or i > index and other < C5.rank(type):
			return "The %s floor goes %s the %s floor." % [C5.FLOORS[type].name, "above" if i < index else "below", C5.FLOORS[types[i]].name]
	return ""


static func _start_floor(w: SimWorld, bunker: int, floor_id: int, type: String) -> void:
	var entrance: Dictionary = w.entities[bunker]
	var def: Dictionary = C5.FLOORS[type]
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, def.cost, "air_floor"):
		return
	U._floor(entrance, floor_id).room = {"id": w._new_id(), "type": type, "remaining_ticks": 1 if SimWorld.Construction.instant(w) else int(def.ticks)}
	U._track(w, entrance)   # Understrike11 counts the fitting down, with power, as for any room
	_emit(w, "AirFloorStarted", _record(w, bunker), {"floor_id": floor_id, "floor_type": type})


## Tests and the practice builder.
static func build_floor_now(w: SimWorld, entrance: Dictionary, floor: Dictionary, type: String) -> void:
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
	_finish_floor(w, entrance, floor, type)


static func _finish_floor(w: SimWorld, entrance: Dictionary, floor: Dictionary, type: String) -> void:
	floor.room.full13 = type
	var tube := _record(w, int(entrance.id))
	var index := Floor11.floor_index(entrance, int(floor.id))
	_sync_shaft(w, tube)
	var rec: Dictionary = w.sys_state.network13.bunkers.get(int(entrance.id), {})
	for sid in C5.FLOORS[type].get("rises", []):
		if rec.has("shafts"):
			rec.shafts.append(FloorTypes13.new_shaft(sid, 0, index, [index]))
	_emit(w, "AirFloorBuilt", tube, {"floor_id": int(floor.id), "floor_type": type})


## Once a second, over bunker records only: floors whose fitting has run out are opened.
static func _tick_floors(w: SimWorld) -> void:
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			var room: Dictionary = floor.get("room", {})
			if C5.FLOORS.has(String(room.get("type", ""))) and int(room.get("remaining_ticks", 0)) == 0 and not room.has("full13") and SimWorld.Network13.plays(w, int(entrance.owner)):
				_finish_floor(w, entrance, floor, String(room.type))


## Why a floor's gate to its tube is shut, or "". A floor with raiders shuts its own gate only: the tube goes on past it.
static func gate_error(entrance: Dictionary, index: int) -> String:
	var floor: Dictionary = entrance.understrike_floors[index]
	if floor_works(floor):
		return ""
	if floor.has("raid") or floor.has("occupied_by"):
		return "Raiders are on B%d: its launch gate is shut." % (index + 1)
	if not U.sector_operational(floor):
		return "Crews are repairing B%d." % (index + 1)
	return "The B%d floor is switched off." % (index + 1)


## Neither raided nor held, whole and switched on. Asked for every floor in every tick: one call, no words.
static func floor_works(floor: Dictionary) -> bool:
	if floor.has("raid") or floor.has("occupied_by") or int(floor.get("repair_ticks", 0)) != 0:
		return false
	return not floor.has("room") or not floor.room.has("full13") or not SimWorld.Stock13.floor_off(floor.room)


## What the gates found in this tick: {tick, bunker: {floor id: true} of those that work}. Written here only, never by somebody who asks.
static func _found_now(w: SimWorld, bunker: int, works: Dictionary) -> void:
	var known: Dictionary = w.cache.get("air13_works", {})
	if int(known.get("tick", -1)) != w.tick:
		known = {"tick": w.tick}
		w.cache["air13_works"] = known
	known[bunker] = works


## All floors of a bunker that work, for the same use: {floor id: true}.
static func found_now(w: SimWorld, bunker: int) -> Dictionary:
	var known: Variant = w.cache.get("air13_works")
	return known[bunker] if known != null and known.tick == w.tick and known.has(bunker) else {}


## For the wing's own tick, right after the gates: this floor works. False also when nobody looked at its bunker in this tick: then ask the floor itself.
static func works_now(w: SimWorld, bunker: int, floor_id: int) -> bool:
	var known: Variant = w.cache.get("air13_works")
	return known != null and known.tick == w.tick and known.has(bunker) and known[bunker].has(floor_id)


# ---------------------------------------------------------------- tick (Network13.tick, last)
static func tick(w: SimWorld) -> void:
	var look := w.tick % LOOK_TICKS == 0
	if look:
		_tick_floors(w)
	var tubes: Dictionary = state(w).tubes
	for id in _sorted(tubes):
		var tube: Dictionary = tubes[id]
		if not _holds(w, tube):
			_foreign(w, tube)
			continue
		if not (tube.job as Dictionary).is_empty():
			_tick_job(w, tube)
		_tick_gates(w, tube)
		_tick_portal(w, tube)
		_tick_pad(w, tube)
		if look:
			_repair(w, tube)
			_look(w, tube)
		_tick_lanes(w, tube)
		_tick_guns(w, tube)


## Another side holds the bunker: nothing of the tube works for it, and what flew in it is lost. It wakes when its builder takes the bunker back.
static func _foreign(w: SimWorld, tube: Dictionary) -> void:
	if not (tube.job as Dictionary).is_empty():
		_drop_site(w, int(tube.job.site), "abandoned")
		tube.job = {}
	for name in _sorted(tube.lanes):
		_lose_rows(w, tube, name, true)
		if not tube.lanes[name].iris.is_empty():
			tube.lanes[name].iris.pos = 0
	tube.guns.up = 0
	tube.on = -1


static func _tick_gates(w: SimWorld, tube: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(tube.bunker)]
	var floors: Array = entrance.understrike_floors
	var shut := {}
	var works := {}
	for i in floors.size():
		var floor: Dictionary = floors[i]
		var plain: bool = not (floor.has("raid") or floor.has("occupied_by") or floor.has("repair_ticks")) and not (floor.has("room") and (floor.room.has("off13") or floor.room.has("enabled")))
		if plain or floor_works(floor):   # plain: nothing on it that floor_works could find
			works[int(floor.id)] = true
		else:
			shut[i] = gate_error(entrance, i)
	_found_now(w, int(tube.bunker), works)
	if shut != tube.shut:
		tube.shut = shut
		_reshut(w, tube)


## The portal's hp says what still works; hysteresis, so that crews free it once and not at every blow.
static func _tick_portal(w: SimWorld, tube: Dictionary) -> void:
	if int(tube.portal) < 0:
		return
	var portal: Dictionary = w.entities.get(int(tube.portal), {})
	if not portal.is_empty() and int(portal.hp) == int(tube.hp):
		return   # as in nearly every tick
	var P := C5.part("portal")
	var lane: Dictionary = tube.lanes[CENTRAL]
	if portal.is_empty():
		tube.portal = -1
		tube.portal_low = false
		tube.guns.merge({"up": 0, "target": -1, "air": -1}, true)
		lane.iris.pos = 0
		_lose_rows(w, tube, CENTRAL, false)   # what flew in the tube goes with it; those still on their floors wait for a new portal
		_set_iris(lane, w.tick, "jam", true)
		_emit(w, "AirPortalLost", tube)
		return
	var hp := int(portal.hp)
	var was := _guns_left(portal, int(tube.hp))
	var full := int(portal.max_hp)
	var edge := full * int(P.collar_percent) / 100
	if hp < int(tube.hp) and hp < edge:
		if int(tube.hp) >= edge:
			_emit(w, "AirCollarLost", tube)
		damage_part(w, int(tube.bunker), 0, (mini(int(tube.hp), edge) - hp) / 2)   # the collar is broken: the blast goes on down
	tube.hp = hp
	if _guns_left(portal, hp) < was:
		_emit(w, "AirGunLost", tube, {"left": _guns_left(portal, hp)})
	var low := _percent(portal) < int(P.free_percent if bool(tube.portal_low) else P.jam_percent)
	if low != bool(tube.portal_low):
		tube.portal_low = low
		_set_iris(lane, w.tick, "jam", low)
		_emit(w, "AirPortalJammed" if low else "AirPortalFreed", tube)


static func _guns_left(portal: Dictionary, hp: int) -> int:
	return clampi(ceili(hp * 5.0 / float(portal.max_hp)) - 1, 0, int(C5.part("portal").guns))


static func _tick_pad(w: SimWorld, tube: Dictionary) -> void:
	if int(tube.pad) < 0:
		return
	var pad: Dictionary = w.entities.get(int(tube.pad), {})
	if pad.is_empty():
		tube.pad = -1
		tube.on = -1
		_lose_rows(w, tube, PAD_LANE, true)
		tube.lanes.erase(PAD_LANE)
		_emit(w, "AirPadLost", tube)
		return
	var low := _percent(pad) < int(C5.part("pad").free_percent if bool(tube.pad_low) else C5.part("pad").shut_percent)
	if low != bool(tube.pad_low):
		tube.pad_low = low
		_emit(w, "AirPadShut" if low else "AirPadFreed", tube)


static func _tick_lanes(w: SimWorld, tube: Dictionary) -> void:
	var slow: bool = not SimWorld.Network13.AirWing13.power(w, int(tube.bunker))
	for name in _sorted(tube.lanes):
		var lane: Dictionary = tube.lanes[name]
		var broken: Dictionary
		if name == CENTRAL:
			broken = _broken(tube)
		elif name == PAD_LANE and (bool(tube.lift_down) or bool(tube.pad_low)):
			broken = {Plan.PORTAL: true}
		else:
			broken = lane.get("own_broken", NONE)
		var iris: Dictionary = lane.iris
		if not iris.is_empty() and iris.slow != slow:
			_set_iris(lane, w.tick, "slow", slow)   # a power cut slows the iris (owner: it never stops a floor)
		if Plan.quiet(lane, broken):
			continue
		var out := Plan.tick(lane, w.tick, broken)
		for id in out.began:
			_emit(w, "AirBookingBegan", tube, {"booking": id, "lane": name, "kind": lane.rows[id].kind, "who": lane.rows[id].who, "floor": lane.rows[id].floor})
		for id in out.ended:
			var row: Dictionary = lane.rows.get(id, {})
			_emit(w, "AirBookingEnded", tube, {"booking": id, "lane": name, "kind": row.get("kind", ""), "who": row.get("who", -1), "floor": row.get("floor", -1)})
		if out.opened:
			_emit(w, "AirPortalOpened", tube, {"lane": name})
		if out.shut:
			_emit(w, "AirPortalShut", tube, {"lane": name})


## Broken tube sections: nothing passes them, so every floor at or below one waits.
static func _broken(tube: Dictionary) -> Dictionary:
	var mend: Dictionary = tube.get("mend", NONE)
	var sects: Array = tube.sects
	if mend.is_empty() and (sects.is_empty() or sects.min() > 0):
		return NONE
	var out := {}
	for i in sects.size():
		if sects[i] <= 0 or mend.has(i):
			out[i] = true
	return out


# ---------------------------------------------------------------- damage and repair (entry points for DEF-07)
## `part`: a tube section (floor index) or "lift". Portal and pad are buildings: they take damage as any building does. True when this blow broke it.
static func damage_part(w: SimWorld, bunker: int, part: Variant, amount: int, by := -1) -> bool:
	var tube := tube_of(w, bunker)
	if tube.is_empty() or amount <= 0:
		return false
	if part is String:
		if part != "lift" or int(tube.pad) < 0 or int(tube.lift) <= 0:
			return false
		tube.lift = maxi(0, int(tube.lift) - amount)
		if int(tube.lift) > 0:
			return false
		tube.lift_down = true
		_emit(w, "AirLiftLost", tube, {"by": by})
		return true
	var i := int(part)
	if i < 0 or i >= (tube.sects as Array).size() or int(tube.sects[i]) <= 0:
		return false
	tube.sects[i] = maxi(0, int(tube.sects[i]) - amount)
	if int(tube.sects[i]) > 0:
		return false
	if not tube.has("mend"):
		tube.mend = {}
	tube.mend[i] = true
	_emit(w, "AirSectionLost", tube, {"floor": i, "by": by})
	return true


## Raiders set charges at this building, or hold this floor: no crew works there. Otherwise a small party would never break anything (its charges and the mending
## are worth about the same).
static func raided(tube: Dictionary, building: int) -> bool:
	return tube.get("raid13", {}).has(building)


static func held(entrance: Dictionary, floor: int) -> bool:
	var floors: Array = entrance.get("understrike_floors", [])
	return floor >= 0 and floor < floors.size() and (floors[floor] as Dictionary).has("air_held13")


## Crews mend one part at a time: the player's first, else sections from the top, portal, lift, pad. A broken section or lift works again at half its hp.
static func _repair(w: SimWorld, tube: Dictionary) -> void:
	var R := C5.part("repair")
	var part := next_repair(w, tube)
	if part == "" or not U.bunker_has_power(w, w.entities[int(tube.bunker)]) and w.tick % (2 * LOOK_TICKS) != 0:
		return
	match part:
		"tube":
			var i := _worst_section(w, tube)
			var full := int(C5.part("section").hp)
			tube.sects[i] = mini(full, int(tube.sects[i]) + int(R.section))
			if tube.get("mend", {}).has(i) and int(tube.sects[i]) * 2 >= full:
				tube.mend.erase(i)
				_emit(w, "AirSectionRepaired", tube, {"floor": i})
		"lift":
			tube.lift = mini(int(C5.part("pad").lift_hp), int(tube.lift) + int(R.lift))
			if bool(tube.lift_down) and int(tube.lift) * 2 >= int(C5.part("pad").lift_hp):
				tube.lift_down = false
				_emit(w, "AirLiftRepaired", tube)
		"portal", "pad":
			var b: Dictionary = w.entities[int(tube[part])]
			b.hp = minf(float(b.max_hp), float(b.hp) + float(R[part]))


## A broken section first, the topmost; then the topmost with any damage; -1 none.
static func _worst_section(w: SimWorld, tube: Dictionary) -> int:
	var hurt := -1
	for i in (tube.sects as Array).size():
		if i == 0 and raided(tube, int(tube.portal)) or held(w.entities[int(tube.bunker)], i):
			continue
		if tube.get("mend", {}).has(i):
			return i
		if hurt < 0 and int(tube.sects[i]) < int(C5.part("section").hp):
			hurt = i
	return hurt


static func _hurt(w: SimWorld, tube: Dictionary, part: String) -> bool:
	match part:
		"tube":
			return _worst_section(w, tube) >= 0
		"lift":
			return int(tube.pad) >= 0 and int(tube.lift) < int(C5.part("pad").lift_hp) and not raided(tube, int(tube.pad))
		"portal", "pad":
			var b: Dictionary = w.entities.get(int(tube[part]), {})
			return not b.is_empty() and float(b.hp) < float(b.max_hp) and not raided(tube, int(b.id))
	return false


static func next_repair(w: SimWorld, tube: Dictionary) -> String:
	for part in [String(tube.first), "tube", "portal", "lift", "pad"]:
		if part != "" and _hurt(w, tube, part):
			return part
	return ""


# ---------------------------------------------------------------- undiscovered while shut (DEF-04), and the guns
## Fieldworks.camo_visible: side fid (never the owner or its ally) knows this portal.
static func seen_by(w: SimWorld, fid: int, building: Dictionary) -> bool:
	if String(building.def) in [C5.RAMP, C5.CRADLE]:
		return found_by(w, fid, int(building.id))   # found on its own
	var tube := tube_with(w, int(building.id))
	return tube.is_empty() or found_by(w, fid, int(tube.bunker))


## Enemy sides that saw this portal while it was being built: they know the place (Fog wrote it down).
static func watchers(w: SimWorld, owner: int, building: int) -> Array:
	return _sorted(w.memory).filter(func(fid): return w.is_enemy(int(fid), owner) and w.memory[fid].has(building))


static func found_by(w: SimWorld, fid: int, bunker: int) -> bool:
	var found: Dictionary = w.sys_state.get(KEY, {}).get("found", {})
	for side in _sorted(found):
		if (side == fid or w.is_ally(fid, side)) and found[side].has(bunker):
			return true
	return false


static func mark_found(w: SimWorld, fid: int, bunker: int) -> void:
	var found: Dictionary = state(w).found
	if not found.has(fid):
		found[fid] = {}
	if not found[fid].has(bunker):
		found[fid][bunker] = w.tick
		_emit(w, "AirPortalFound", tube_of(w, bunker), {"by": fid})


static func is_open(tube: Dictionary) -> bool:
	return int(tube.portal) >= 0 and int(tube.lanes[CENTRAL].iris.pos) > 0


## Once a second: who finds the portal, and what its guns aim at.
static func _look(w: SimWorld, tube: Dictionary) -> void:
	var portal: Dictionary = w.entities.get(int(tube.portal), {})
	var bunker := int(tube.bunker)
	if portal.is_empty():
		var site: Dictionary = w.entities.get(int(tube.job.get("site", -1)), {})
		if String(site.get("def", "")) == C5.PORTAL:   # who watches it being built knows where it is
			for fid in _sorted(w.factions):
				if w.is_enemy(fid, int(tube.owner)) and SimWorld.Fog.entity_visible(w, fid, site):
					mark_found(w, fid, bunker)
		return
	var entrance: Dictionary = w.entities[bunker]
	for i in mini((entrance.understrike_floors as Array).size(), int(tube.bottom) + 1):
		var floor: Dictionary = entrance.understrike_floors[i]
		var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
		if by >= 0 and w.is_enemy(by, int(tube.owner)):
			mark_found(w, by, bunker)
	var P := C5.part("portal")
	var guns: Dictionary = tube.guns
	guns.target = -1
	guns.air = -1
	var near := INF
	var near_air := INF
	var by_owner: Dictionary = SimWorld.SimIndex.units_by_owner(w)
	for fid in _sorted(by_owner):
		if not w.is_enemy(int(fid), int(tube.owner)):
			continue
		if not found_by(w, fid, bunker) and (is_open(tube) or int(guns.up) > 0) and SimWorld.Fog._entity_visible0(w, fid, portal):
			mark_found(w, fid, bunker)
		var known := found_by(w, fid, bunker)
		for unit in by_owner[fid]:
			var d: float = (unit.pos as Vector2).distance_to(portal.pos)
			if d > 24.0 or not w.entities.has(int(unit.id)):
				continue
			var flies := bool(Content.unit(String(unit.def)).get("is_air", false)) and not bool(unit.get("air_landed", false))
			if not known and not flies and SimWorld.Construction.footprint_dist(unit.pos, portal.cell, int(portal.size)) <= float(P.scout):
				mark_found(w, fid, bunker)
				known = true
			var reach := float(P.aa_range if flies else P.gun_range) + int(portal.size) * 0.5
			if d > reach or d >= (near_air if flies else near) or not SimWorld.Fog.entity_visible(w, int(tube.owner), unit):
				continue
			if flies:
				near_air = d
				guns.air = int(unit.id)
			elif known or is_open(tube):   # guns under a shut portal nobody knows stay down: they would give it away
				near = d
				guns.target = int(unit.id)


## The turrets rise from the rim against ground troops; the point defence fires at aircraft and drones while the iris is open (missiles: the def's ciws).
static func _tick_guns(w: SimWorld, tube: Dictionary) -> void:
	var guns: Dictionary = tube.guns
	if int(tube.portal) < 0 or int(guns.up) == 0 and int(guns.target) < 0 and int(guns.air) < 0:
		return
	var portal: Dictionary = w.entities.get(int(tube.portal), {})
	if portal.is_empty():
		return
	var P := C5.part("portal")
	var left := _guns_left(portal, int(portal.hp))
	var want: bool = String(guns.mode) == "auto" and left > 0 and w.entities.has(int(guns.target))
	guns.up = clampi(int(guns.up) + (1 if want else -1), 0, C5.ticks("gun_rise"))
	guns.cd = maxi(0, int(guns.cd) - 1)
	guns.aa = maxi(0, int(guns.aa) - 1)
	if want and int(guns.up) == C5.ticks("gun_rise") and int(guns.cd) == 0:
		guns.cd = int(P.gun_ticks)
		_shoot(w, tube, portal, w.entities[int(guns.target)], String(P.gun_weapon), int(P.gun_damage) * left)
	if is_open(tube) and String(guns.mode) == "auto" and int(guns.aa) == 0 and w.entities.has(int(guns.air)):
		guns.aa = int(P.aa_ticks)
		_shoot(w, tube, portal, w.entities[int(guns.air)], String(P.aa_weapon), int(P.aa_damage))


static func _shoot(w: SimWorld, tube: Dictionary, portal: Dictionary, target: Dictionary, weapon: String, damage: int) -> void:
	SimWorld.HotState.touch(w, int(target.id))
	SimWorld.Combat.Damage.apply_hit(w, portal, target, {"weapon": weapon, "damage": float(damage), "cls": String(Content.weapon(weapon).get("class", "autocannon")), "splash": 0.0}, true)
	_emit(w, "AirGunsFired", tube, {"target": int(target.id), "weapon": weapon})


## Airdef.source_active: the portal's defence against missiles and drones works while the iris is open and the guns are free to fire.
static func guards(w: SimWorld, building: Dictionary) -> bool:
	var tube := tube_with(w, int(building.id))
	return not tube.is_empty() and int(tube.portal) == int(building.id) and _holds(w, tube) and is_open(tube) and String(tube.guns.mode) == "auto"


# ---------------------------------------------------------------- losses
## Network13.on_entrance_destroyed: the tube goes with its bunker, and everything in it.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var tube := tube_of(w, int(entrance.id))
	if tube.is_empty():
		return
	for name in _sorted(tube.lanes):
		_lose_rows(w, tube, name, true)
	for id in [int(tube.portal), int(tube.pad), int(tube.job.get("site", -1))]:
		if w.entities.has(id):
			w.destroy(id, "bunker_lost", killer)
	state(w).tubes.erase(int(entrance.id))
	for side in _sorted(state(w).found):
		state(w).found[side].erase(int(entrance.id))


# ---------------------------------------------------------------- read side (pure)
## What each loss stops now, in plain lines, [] when all works.
static func stops(w: SimWorld, tube: Dictionary) -> Array:
	var out: Array = []
	if int(tube.bottom) < 0:
		return out
	if not w.entities.has(int(tube.portal)):
		out.append("The launch portal is gone: nothing leaves or returns by the tube.")
	elif bool(tube.portal_low):
		out.append("The portal is jammed: nothing leaves or returns by the tube.")
	var broken := _broken(tube)
	if not broken.is_empty():
		out.append("The tube is broken at B%d: floors from there down cannot launch." % (int(broken.keys().min()) + 1))
	if w.entities.has(int(tube.portal)) and _percent(w.entities[int(tube.portal)]) < int(C5.part("portal").collar_percent):
		out.append("The blast collar is broken: hits on the portal reach the tube.")
	if bool(tube.pad_low):
		out.append("The pad is damaged: nothing lands on it.")
	elif bool(tube.lift_down):
		out.append("The pad lift is out: aircraft on the pad stay up there.")
	for i in _sorted(tube.shut):
		if i <= int(tube.bottom) and _types_in(w.entities[int(tube.bunker)]).has(i):
			out.append(tube.shut[i])
	return out


## The launch card of a bunker, or of the tube a portal or pad belongs to; {} for a side without the air wing. orders: {order: "" or why not}.
static func page(w: SimWorld, building: int, fid: int) -> Dictionary:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return {}
	var tube := tube_with(w, building)
	var bunker := int(tube.get("bunker", building))
	var entrance: Dictionary = w.entities.get(bunker, {})
	if String(entrance.get("def", "")) != U.ENTRANCE or int(entrance.owner) != fid:
		return {}
	tube = tube_of(w, bunker)
	var deepest := int(entrance.understrike_floors[-1].id)
	var orders := {}
	for cmd in [["tube", {"type": "air_tube", "floor_id": deepest}], ["pad", {"type": "air_pad"}], ["cancel", {"type": "air_cancel"}],
			["open", {"type": "air_portal", "mode": "open"}], ["shut", {"type": "air_portal", "mode": "shut"}], ["auto", {"type": "air_portal", "mode": "auto"}],
			["guns_auto", {"type": "air_guns", "mode": "auto"}], ["guns_hold", {"type": "air_guns", "mode": "hold"}]]:
		orders[cmd[0]] = validate_command(w, {"issuer": fid, "building_id": bunker}.merged(cmd[1]))
	var out := {"bunker": bunker, "orders": orders, "tube_cost": tube_cost(w, bunker, deepest), "pad_cost": C5.part("pad").cost, "bottom": int(tube.get("bottom", -1)), "job": tube.get("job", {}).duplicate(),
		"stops": [], "bookings": []}
	if tube.is_empty() or int(tube.bottom) < 0:
		return out
	var portal: Dictionary = w.entities.get(int(tube.portal), {})
	var iris: Dictionary = tube.lanes.get(CENTRAL, {}).get("iris", {})
	out.merge({"stops": stops(w, tube), "portal": int(tube.portal), "pad": int(tube.pad), "portal_percent": _percent(portal) if not portal.is_empty() else 0,
		"iris": int(iris.get("pos", 0)) * 100 / int(iris.get("full", 1)), "mode": String(iris.get("mode", "auto")), "guns": String(tube.guns.mode), "guns_left": _guns_left(portal, int(portal.hp)) if not portal.is_empty() else 0,
		"guns_up": int(tube.guns.up) * 100 / C5.ticks("gun_rise"), "sections": (tube.sects as Array).duplicate(), "lift": int(tube.lift), "repair": next_repair(w, tube), "first": String(tube.first), "on": int(tube.on)}, true)
	for name in _sorted(tube.lanes):
		for id in Plan.sorted_ids(tube.lanes[name]):
			out.bookings.append(booking(w, bunker, id))
	return out


## DEF-07: the tube works of `victim` that side fid may aim at: [{what, id, bunker, cells}].
static func targets(w: SimWorld, fid: int, victim: int) -> Array:
	var out: Array = []
	for id in _sorted(w.sys_state.get(KEY, {}).get("tubes", {})):
		var tube: Dictionary = state(w).tubes[id]
		if int(tube.owner) != victim:
			continue
		for part in ["portal", "pad"]:
			if w.entities.has(int(tube[part])) and (part == "pad" or found_by(w, fid, id)):
				out.append({"what": part, "id": int(tube[part]), "bunker": id, "cells": [w.entities[int(tube[part])].cell]})
	return out


## Broken books in plain words, [] when all is well (joined into Network13.count_check).
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	for id in _sorted(state(w).tubes):
		var tube: Dictionary = state(w).tubes[id]
		for name in _sorted(tube.lanes):
			errors.append_array(Plan.check(tube.lanes[name]))
		if (tube.sects as Array).size() != int(tube.bottom) + 1:
			errors.append("The tube of bunker %d reaches B%d and has %d sections." % [id, int(tube.bottom) + 1, (tube.sects as Array).size()])
	return errors
