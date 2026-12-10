extends RefCounted
## G12 close-out: timber (docs/g12/WOOD_DESIGNS.md, approved by the owner 2026-12-06). Part of land use: no state and
## no rule here applies unless the match config has `land: true`; Land12.setup calls setup() and Land12.on_tick calls
## on_tick(), so a match without land use hashes as before. Numbers: content/g12/rules_g12_land.json, g12_land.timber.
##
## Timber is its own ledger resource, stock key "timber". The human sides (rules sides: Human A, Human B, Shadow
## Coalition) start with start_stock. Machine never gets or pays timber.
## Costs (cost_of, the one cost function; world.gd cost_of calls it): with land on, a building a human side builds also
##   costs timber, building_frac of its credits. The wood works (rules wood_works: guard tower, sandbags, trench, gun
##   nests, the Shadow tunnel entrance and bunker hatch, whose shafts are shored with timber) cost mostly timber and
##   fewer credits. The three wood buildings cost credits only. Units never cost timber.
## Wood buildings: a_timber_yard (Human A, 4 x 4), b_sawmill (Human B, 4 x 4), x_cutters_camp (Shadow, 3 x 3). Built by
##   the side's builder; refused while land use is off. A finished one gets its gatherer vehicle free (a_timber_harwarder,
##   b_feller_skidder, x_log_truck), parked in its lane inside the building (dock()). A lost vehicle can be rebuilt at
##   its building for credits (production), only while it has none.
## The lane (pass12): the wood building blocks every unit like any building. Only its lane cells (lane_cells(): from
##   the cell the vehicle parks on to the building's open edge, a dead end) are a vehicle-only gate of the owner's team
##   (Movement.set_gate vonly): that side's ground vehicles may drive in, every other unit goes around. Set once a
##   second for every wood building on the map (also while it is being built), removed when it is gone or changes
##   side; remembered in state lanes.
## Workers: only engineer, b_crew and x_cell_sapper. assign12 sends them to a wood building: the first is the driver,
##   the second the yard worker, never more than two. They walk there and go inside (garrison quarters: hidden, they never
##   fire out; any other order brings them out and ends the job). unassign12 brings one out beside the building.
## The cycle, for each wood building (the work is decided once a second; the moving parts advance every tick so the
## art can follow them smoothly, wood12pb 2026-12-06):
##   With a driver the vehicle drives to the nearest woodland it can reach that has timber (land12 regions), cuts logs
##   there one at a time (each log takes one unit of woodland), hauls them home and unloads them onto the log pile with
##   its own crane, one log a cycle (Human A harwarder, Shadow log truck), or drops its whole hitch in the drop lane
##   (Human B feller-skidder; the pile there is one dropped hitch, so a loaded feller-skidder that finds logs still
##   lying there waits at the lane mouth, its driver helping at the saw, until the loader has cleared them).
##   The yard's transfer device (Human A pedestal crane, Human B pedestal log loader, Shadow gantry hoist; unmanned)
##   always delivers to the saw table, one log a cycle: from the parked vehicle's load when a loaded vehicle stands in
##   the lane and the device reaches it (Human A, Human B), otherwise from the pile. It starts early enough to set the
##   next log on the table as the last one is finished; if the saw is slower it waits beside the table with the log
##   (rules hold) and lowers it on once the table is free. Only one transfer runs at a time at a yard (the vehicle's own unloading or the device): they work over the same load and
##   pile, so they take turns.
##   The yard worker saws the log on the table. With a yard worker the driver keeps hauling; when the pile has no room
##   for another load the driver parks and helps (both together saw fastest). With no yard worker the driver saws the
##   pile empty himself while parked, more slowly, then goes out again. No woodland left: park and saw. Driver taken
##   off: the vehicle stops where it is and keeps its load. Vehicle lost: the driver stays inside, helps saw what is on
##   the pile and waits.
##   Yield (owner 2026-12-06, "i want 5-7 timber per log"): each log gives timber_per_log_min..max boards (5, 6 or 7),
##   decided from the building id and the number of logs it has sawn (an integer hash, never the world's random
##   source). Each board is one timber, added to the side's stock as it comes off the saw onto the sawn stack.
##
## Commands (world.gd COMMANDS):
##   assign12   {issuer, unit_ids, building_id}           workers for that wood building (driver first, then yard)
##   unassign12 {issuer, building_id, role: "driver"|"yard"}
## State: w.sys_state.timber12 = {yards: {bid: {v, cut, tries, bed, drv, carry, goal}}, go: [{u, b, role}] ascending u,
##   lanes: [[bid, team, x0, y0, x1, y1, ...]] ascending bid (the lane gates now set; absent until the first one),
##   shut: ascending bids whose lane is shut, pshut: ascending bids whose park cell is closed too (timber12b)}
##   v vehicle id or -1, cut the cell the vehicle cuts from or (-1, -1), tries failed drives, bed 1 while a log lies on
##   the saw table, drv 1 when the one worker sawing is the driver, carry 1 while the vehicle's own crane holds a log,
##   goal 1 home / 2 the lane mouth while hauling. Saved and hashed like every sys_state.
## Entity fields (the art reads them; contract .plan/s12/close12_briefs.md "Shared facts", board fact wood12.contract):
##   vehicle  e.w12 = {st: "park"|"drive"|"cut"|"haul"|"unload"|"saw", load, max, driver: unit id or -1, home: bid or -1,
##            cp: cut progress of the log being cut 0..1 (in "cut", else 0), up: progress of the vehicle's own unload
##            cycle 0..1 (in "unload", else 0)}
##            ("drive" = going out empty, "haul" = coming home loaded, "saw" = parked at its building sawing)
##   building b.w12 = {logs: logs on the pile, max: pile size, driver: id or -1, yard: id or -1, saw: workers sawing now
##            0..2, sp: saw progress of the log on the table 0..1 (0 when none), xf: transfer device phase 0..1 (-1 idle),
##            src: "truck" | "pile" | "" where the device's log comes from, sawn: logs sawn since the building was
##            finished, bd: boards (= timber) the log on the table (or the one the device is bringing) gives, 0 when none}
##   Transfer cycles (vehicle up, device xf) share two phase points (rules pick, drop): the log leaves its source at
##   pick (the source count goes down by one then) and lands at drop (the destination count goes up then; for the
##   device, the table: bd set, sp 0). The Human B hitch drop moves the whole load to the pile at drop.
##   Saw: board j of bd comes off when sp passes (j + 1) / bd; the log is done at sp 1 (sawn + 1).
## Events: TimberYardReady {id, owner, vehicle}, TimberWorkerIn {unit, building, role}, TimberWorkerOut {unit, building,
##   role}, TimberSawn {building, owner, timber} (once a log, timber = its boards).
##
## Public functions for the computer player and the HUD (wood12u):
##   cost_of(w, fid, def_id) -> Dictionary        the cost of building def_id for side fid (world.gd: w.cost_of(fid, def_id))
##   uses_timber(w, fid) -> bool                  land use on and this side uses timber
##   timber(w, fid) -> int                        the side's timber stock
##   wood_building_for(w, fid) -> String          this side's wood building def ("" when none or land use off)
##   is_wood_building(def_id) -> bool, vehicle_for(def_id) -> String, is_worker_def(def_id) -> bool
##   yards_of(w, fid) -> Array                    ids of this side's finished wood buildings, ascending
##   yard(w, bid) -> Dictionary                   {driver, yard, vehicle, logs, max, saw, state, walking: [unit ids]}
##   free_roles(w, bid) -> Array                  roles still open there, in the order they fill: ["driver", "yard"]
##   worker_of(w, uid) -> Dictionary              {building, role} when the unit works (or walks to work) at one, else {}
##   gate_build(w, fid, def_id) -> String         "" or why a wood building cannot be placed (land use off)
##   can_produce(w, b, item) -> String            "" or why building b cannot rebuild that vehicle now
##   info(w, e) -> Array                          lines for the info card of a wood building or a gatherer
##   dock(w, b) -> Vector2, dock_facing(b) -> float   where the vehicle of wood building b parks, and which way it faces
##   Orders: w.submit({"type": "assign12", "issuer": fid, "unit_ids": [...], "building_id": bid}) and
##   {"type": "unassign12", "issuer": fid, "building_id": bid, "role": "driver"}; w.preview_command gives the reason.

const Garrison = preload("res://sim/systems/garrison.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")
const HotState = preload("res://sim/hot_state.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Farm12 = preload("res://sim/systems/farm12.gd")  # G12 farms (farm12s): assign12, unassign12, tick and info routed there for farm buildings

const KEY := "timber12"
const LAND := "land12"
const REGION := 8                     # land12 region size (cells)
const TAKEOVER := ["move", "attack_move", "attack", "stop", "patrol", "guard", "hold", "load", "garrison", "ops12_start",
	"build", "assist_build", "gather", "repair", "occupy12"]
const MAX_TRIES := 6
## Fall frames per pile slot (one frame every 0.1 s, two sim ticks): the log the vehicle's own crane lets go drops under
## real gravity, bounces a little and rolls into its slot (tools/art/g12_wood_bld_models.gd fall_n; the art generator's
## WOOD12B_FALL check fails if these differ). The view draws the fall from this table (wood12_bld_view.gd FALL_N).
## small12z: the yard device does not start a lift from the pile until the last log let go has settled (_settled).
const FALL_N := {"a_timber_yard": [8, 8, 11, 11, 15, 15, 7, 9, 9, 12, 12, 6, 7, 13, 13, 6, 8, 8, 5, 6],
	"x_cutters_camp": [8, 8, 9, 11, 11, 8, 7, 10, 10, 7, 8, 8, 6, 6, 6]}
const FALL_TICKS := 2                 # sim ticks per fall frame (0.1 s)
const FALL_MARGIN := 2                # ticks: the view may date the release up to this late (it works it back from the phase)


static func rules() -> Dictionary:
	return (Content.rules().get("g12_land", {}) as Dictionary).get("timber", {})


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Called by Land12.setup (land use on): the state, and the starting timber of the human sides.
static func setup(w: SimWorld) -> void:
	if w.sys_state.has(KEY):
		return
	var fids: Array = w.factions.keys()
	fids.sort()
	for fid in fids:
		if _side_uses(w, int(fid)):
			w.factions[fid].stock["timber"] = int(rules().get("start_stock", 0))
	w.sys_state[KEY] = {"yards": {}, "go": []}
	Farm12.setup(w)   # G12 farms: the farm buildings' state (land use on only)


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _side_uses(w: SimWorld, fid: int) -> bool:
	if not w.factions.has(fid):
		return false
	return (rules().get("sides", []) as Array).has(String(w.factions[fid].get("faction_def", "")))


# ---------------------------------------------------------------- public: costs and names
static func uses_timber(w: SimWorld, fid: int) -> bool:
	return on(w) and _side_uses(w, fid)


static func timber(w: SimWorld, fid: int) -> int:
	if not w.factions.has(fid):
		return 0
	return int(w.factions[fid].stock.get("timber", 0))


static func is_wood_building(def_id: String) -> bool:
	return (rules().get("buildings", {}) as Dictionary).has(def_id)


static func vehicle_for(def_id: String) -> String:
	return String(((rules().get("buildings", {}) as Dictionary).get(def_id, {}) as Dictionary).get("vehicle", ""))


static func is_worker_def(def_id: String) -> bool:
	return (rules().get("workers", []) as Array).has(def_id)


static func wood_building_for(w: SimWorld, fid: int) -> String:
	if not uses_timber(w, fid):
		return ""
	var fdef := String(w.factions[fid].faction_def)
	var ids: Array = (rules().get("buildings", {}) as Dictionary).keys()
	ids.sort()
	for id in ids:
		if String(Content.building(String(id)).get("faction", "")) == fdef:
			return String(id)
	return ""


## The cost of building def_id for side fid: the def cost, plus timber for the human sides when land use is on.
static func cost_of(w: SimWorld, fid: int, def_id: String) -> Dictionary:
	var base: Dictionary = Content.building(def_id).get("cost", {})
	if not uses_timber(w, fid) or is_wood_building(def_id):
		return base
	var R := rules()
	var cr := int(base.get("credits", 0))
	if cr <= 0:
		return base
	var out := base.duplicate()
	if (R.get("wood_works", []) as Array).has(def_id):
		out["credits"] = int(round(float(cr) * float(R.get("wood_works_credits", 0.3))))
		out["timber"] = int(round(float(cr) * float(R.get("wood_works_timber", 0.7))))
	else:
		var t := int(round(float(cr) * float(R.get("building_frac", 0.25))))
		if t > 0:
			out["timber"] = t
	return out


## "" or why def_id cannot be placed for side fid: the wood buildings need land use.
static func gate_build(w: SimWorld, _fid: int, def_id: String) -> String:
	if Farm12.is_farm_building(def_id):
		return Farm12.gate_build(w, _fid, def_id)   # G12 farms: land use only
	if not is_wood_building(def_id):
		return ""
	if not on(w):
		return "%s needs the Land use option." % String(Content.building(def_id).get("name", def_id))
	return ""


## "" or why wood building b cannot rebuild its vehicle now (production gate).
static func can_produce(w: SimWorld, b: Dictionary, item: String) -> String:
	if not is_wood_building(String(b.get("def", ""))) or vehicle_for(String(b.def)) != item:
		return ""
	if not on(w):
		return "Land use is off in this match"
	if _vehicle(w, int(b.id)) != null:
		return "This building still has its vehicle"
	for q in b.get("queue", []):
		if String((q as Dictionary).get("item", "")) == item:
			return "A vehicle is already on order"
	return ""


## G12 farms: gate_build plus the ground under the footprint at origin (the Field Farm needs fertile ground).
static func gate_place(w: SimWorld, fid: int, def_id: String, origin: Vector2i) -> String:
	if Farm12.is_farm_building(def_id):
		return Farm12.gate_place(w, fid, def_id, origin)
	return gate_build(w, fid, def_id)


# ---------------------------------------------------------------- public: yards and workers
static func yards_of(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w):
		return out
	for bid in _st(w).yards:
		var b = w.entities.get(int(bid))
		if b != null and int(b.owner) == fid:
			out.append(int(bid))
	out.sort()
	return out


static func yard(w: SimWorld, bid: int) -> Dictionary:
	if not on(w) or not (_st(w).yards as Dictionary).has(bid):
		return {}
	var b = w.entities.get(bid)
	if b == null:
		return {}
	var bw: Dictionary = b.get("w12", {})
	var v = _vehicle(w, bid)
	var walking: Array = []
	for g in _st(w).go:
		if int(g.b) == bid:
			walking.append(int(g.u))
	return {"driver": int(bw.get("driver", -1)), "yard": int(bw.get("yard", -1)), "vehicle": int(v.id) if v != null else -1,
		"logs": int(bw.get("logs", 0)), "max": int(bw.get("max", 0)), "saw": int(bw.get("saw", 0)),
		"state": String((v.get("w12", {}) as Dictionary).get("st", "park")) if v != null else "", "walking": walking}


static func free_roles(w: SimWorld, bid: int) -> Array:
	var out: Array = []
	if not on(w) or not (_st(w).yards as Dictionary).has(bid):
		return out
	var bw: Dictionary = w.entities[bid].get("w12", {})
	var taken := {}
	if int(bw.get("driver", -1)) >= 0:
		taken["driver"] = true
	if int(bw.get("yard", -1)) >= 0:
		taken["yard"] = true
	for g in _st(w).go:
		if int(g.b) == bid:
			taken[String(g.role)] = true
	for r in ["driver", "yard"]:
		if not taken.has(r):
			out.append(r)
	return out


static func worker_of(w: SimWorld, uid: int) -> Dictionary:
	if not on(w):
		return {}
	for g in _st(w).go:
		if int(g.u) == uid:
			return {"building": int(g.b), "role": String(g.role)}
	for bid in _st(w).yards:
		var b = w.entities.get(int(bid))
		if b == null:
			continue
		var bw: Dictionary = b.get("w12", {})
		if int(bw.get("driver", -1)) == uid:
			return {"building": int(bid), "role": "driver"}
		if int(bw.get("yard", -1)) == uid:
			return {"building": int(bid), "role": "yard"}
	return {}


# ---------------------------------------------------------------- commands
static func _workers(w: SimWorld, cmd: Dictionary) -> Array:
	var ids: Array = []
	for raw in cmd.get("unit_ids", []):
		ids.append(int(raw))
	ids.sort()
	var out: Array = []
	for id in ids:
		var e = w.entities.get(id)
		if e != null and String(e.kind) == "unit" and int(e.owner) == int(cmd.issuer) and is_worker_def(String(e.def)):
			out.append(e)
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if _is_farm_cmd(w, cmd):
		return Farm12.validate_command(w, cmd)   # G12 farms
	if not on(w):
		return "Land use is off in this match."
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	if b == null or String(b.kind) != "building" or int(b.owner) != int(cmd.issuer) or not is_wood_building(String(b.def)):
		return "Pick one of your wood buildings."
	if not bool(b.get("built", false)) or not (_st(w).yards as Dictionary).has(int(b.id)):
		return "That building is not finished yet."
	match String(cmd.type):
		"assign12":
			if _workers(w, cmd).is_empty():
				return "Only work crews can work there (Work Crew, Works Crew, Cell Sapper)."
			if free_roles(w, int(b.id)).is_empty():
				return "Two workers already work there: a driver and a yard worker."
			return ""
		"unassign12":
			var role := String(cmd.get("role", ""))
			if role != "driver" and role != "yard":
				return "Say which worker: the driver or the yard worker."
			if int((b.get("w12", {}) as Dictionary).get(role, -1)) < 0 and _walking(w, int(b.id), role) < 0:
				return "There is no %s there." % ("driver" if role == "driver" else "yard worker")
			return ""
	return "Unknown order."


## G12 farms: an assign12 / unassign12 whose building is a farm building goes to Farm12.
static func _is_farm_cmd(w: SimWorld, cmd: Dictionary) -> bool:
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	return b != null and Farm12.is_farm_building(String(b.get("def", "")))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if _is_farm_cmd(w, cmd):
		Farm12.apply_command(w, cmd)   # G12 farms
		return
	var bid := int(cmd.building_id)
	var b: Dictionary = w.entities[bid]
	match String(cmd.type):
		"assign12":
			for e in _workers(w, cmd):
				var open := free_roles(w, bid)
				if open.is_empty():
					break
				var was := worker_of(w, int(e.id))
				if not was.is_empty():
					if int(was.building) == bid:
						continue
					_release(w, int(was.building), String(was.role), "reassigned")
				_send(w, e, b, String(open[0]))
		"unassign12":
			_release(w, bid, String(cmd.role), "unassigned")


## Another order to a worker on its way ends the walk (the garrison rules bring a worker inside out on any order).
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	Farm12.on_applied(w, cmd)   # G12 farms: walks to a farm end the same way
	if not on(w):
		return
	var ids: Array = cmd.get("unit_ids", [])
	if not TAKEOVER.has(String(cmd.get("type", ""))):
		if typeof(ids) == TYPE_ARRAY and not ids.is_empty():
			_guard(w, ids)   # timber12b: every order type is kept off a wood building, not only these
		return
	if ids.is_empty():
		return
	_lane_orders(w, ids)
	_guard(w, ids)   # timber12b: after the move-only _keep_out, every other order type the same way
	var keep: Array = []
	for g in _st(w).go:
		if ids.has(int(g.u)):
			w.emit("TimberWorkerOut", {"unit": int(g.u), "building": int(g.b), "role": String(g.role)})
		else:
			keep.append(g)
	_st(w).go = keep


## smallfix12: a player order to a timber vehicle standing in or beside its shut lane opens the lane and plans the move
## again, so the vehicle is not walled in on its park cell. Ascending ids, so the result is deterministic.
static func _lane_orders(w: SimWorld, ids: Array) -> void:
	var s := ids.duplicate()
	s.sort()
	for raw in s:
		var v = w.entities.get(int(raw))
		if not (v is Dictionary) or not v.has("w12"):
			continue
		var b = w.entities.get(int((v.w12 as Dictionary).get("home", -1)))
		if not (b is Dictionary) or String(b.get("kind", "")) != "building" or lane_open(w, int(b.id)):
			continue
		if not _at_lane(w, b, v):
			# timber12b: sent home into its shut lane from afar: its park cell is closed now, so it drives to the porch
			# first (the order keeps its target); _lane_in opens the lane and plans the last part from there
			var o: Dictionary = v.order
			if String(o.get("type", "")) == "move" and o.get("target") is Vector2 and lane_cells(w, b).has(w.cell_of(o.target)):
				v.nav_for = -1
				Movement.order_path(w, v, porch(w, b))
			continue
		_lane_set(w, b, true)
		_repath(w, v)
	_keep_out(w, s)


## smallfix12: the park cell of a lane can lie on the footprint's edge, and it stays open while the lane is shut (the
## parked vehicle stands on it). So an own vehicle ordered onto a wood building whose lane is shut (its target cell
## inside the footprint) would stop on that cell beside the parked vehicle. It is sent to the open cell beside the
## building nearest to it instead. Moves only; the building's own timber vehicle is not touched.
static func _keep_out(w: SimWorld, ids: Array) -> void:
	var lanes: Array = _st(w).get("lanes", [])
	if lanes.is_empty():
		return
	for raw in ids:
		var e = w.entities.get(int(raw))
		if not (e is Dictionary) or String(e.get("kind", "")) != "unit" or e.has("w12"):
			continue
		var o: Dictionary = e.order
		var mc := Movement.move_class(e)
		if String(o.get("type", "")) != "move" or not (o.get("target") is Vector2) or mc == "foot" or Movement.is_air(mc):
			continue
		var tc := w.cell_of(o.target)
		var tm := _team(w, e)
		for ln in lanes:
			var b = w.entities.get(int(ln[0]))
			if not (b is Dictionary) or int(ln[1]) != tm or lane_open(w, int(b.id)):
				continue
			if not Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size))).has_point(tc):
				continue
			var g := _door(w, b, e.pos, mc)
			e.order = {"type": "move", "target": g}
			e.nav_for = -1
			Movement.order_path(w, e, g)
			break


static func _walking(w: SimWorld, bid: int, role: String) -> int:
	for g in _st(w).go:
		if int(g.b) == bid and String(g.role) == role:
			return int(g.u)
	return -1


static func _send(w: SimWorld, e: Dictionary, b: Dictionary, role: String) -> void:
	_st(w).go.append({"u": int(e.id), "b": int(b.id), "role": role})
	_st(w).go.sort_custom(func(x, y): return int(x.u) < int(y.u))
	if e.has("garrisoned_in"):
		Garrison._leave(w, e, "timber12")
	_walk(w, e, b)


static func _walk(w: SimWorld, e: Dictionary, b: Dictionary) -> void:
	var goal := _door(w, b, e.pos, "foot")
	e.erase("patrol")
	e.erase("guard")
	e.target = -1
	e.order = {"type": "move", "target": goal}
	e.nav_for = -1
	Movement.order_path(w, e, goal)


## The worker steps out (or stops walking); a driver's vehicle stops where it is.
static func _release(w: SimWorld, bid: int, role: String, cause: String) -> void:
	var keep: Array = []
	for g in _st(w).go:
		if int(g.b) == bid and String(g.role) == role:
			var u = w.entities.get(int(g.u))
			if u != null:
				Construction.make_idle(u)
			w.emit("TimberWorkerOut", {"unit": int(g.u), "building": bid, "role": role, "cause": cause})
		else:
			keep.append(g)
	_st(w).go = keep
	var b = w.entities.get(bid)
	if b == null:
		return
	var bw: Dictionary = b.get("w12", {})
	var uid := int(bw.get(role, -1))
	if uid < 0:
		return
	bw[role] = -1
	var e = w.entities.get(uid)
	if e != null and int(e.get("garrisoned_in", -1)) == bid:
		Garrison._leave(w, e, "timber12")
		Construction.make_idle(e)
	w.emit("TimberWorkerOut", {"unit": uid, "building": bid, "role": role, "cause": cause})
	if role == "driver":
		var v = _vehicle(w, bid)
		if v != null:
			_stop(v)
			v.w12.st = "park"
			v.w12.driver = -1


# ---------------------------------------------------------------- places
## Where the vehicle of wood building b parks: its lane inside the building (rules lane, tiles from the footprint
## centre at facing 0, turned with the building's facing_i a quarter turn at a time). The lane cells are open to the
## owner's vehicles (lane_cells, _lanes), so the vehicle can stand there.
static func dock(_w: SimWorld, b: Dictionary) -> Vector2:
	var lane: Array = ((rules().get("buildings", {}) as Dictionary).get(String(b.def), {}) as Dictionary).get("lane", [0.0, 0.0])
	var o := Vector2(float(lane[0]), float(lane[1]))
	match posmod(int(b.get("facing_i", 0)), 4):
		1:
			o = Vector2(-o.y, o.x)
		2:
			o = Vector2(-o.x, -o.y)
		3:
			o = Vector2(o.y, -o.x)
	return Vector2(b.cell) + Vector2(int(b.size), int(b.size)) * 0.5 + o


## The way a vehicle parked in its lane faces: nose to the building's open edge (+x at facing 0).
static func dock_facing(b: Dictionary) -> float:
	return snappedf(PI * 0.5 * float(posmod(int(b.get("facing_i", 0)), 4)), 1.0 / 1024.0)


## pass12: the lane cells of wood building b: the cell its vehicle parks on (dock), then each cell toward the open
## edge (+x at facing 0, turned like the lane) up to the footprint's edge. A dead end: it never crosses the building.
static func lane_cells(w: SimWorld, b: Dictionary) -> Array:
	var d := dock(w, b)
	var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var dir: Vector2i = dirs[posmod(int(b.get("facing_i", 0)), 4)]
	var r := Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))
	var c := Vector2i(floori(d.x), floori(d.y))
	var out := []
	while r.has_point(c):
		out.append(c)
		c += dir
	return out


static func _team(w: SimWorld, b: Dictionary) -> int:
	var f = w.factions.get(int(b.owner))
	return int(b.owner) if f == null else int(f.get("team", int(b.owner)))


## pass12: keeps the lane gates in step with the wood buildings on the map (placed, built, gone, changed side).
## Gone first, then new, both in ascending building id, so the result is deterministic.
static func _lanes(w: SimWorld, st: Dictionary) -> void:
	var want := {}
	for b in SimIndex.of(w, "building"):
		if is_wood_building(String(b.def)) and SimIndex.alive(w, b):
			want[int(b.id)] = b
	if want.is_empty() and not st.has("lanes"):
		return
	var keep: Array = []
	var have := {}
	for ln in st.get("lanes", []):
		var bid := int(ln[0])
		var b = want.get(bid)
		if b != null and _team(w, b) == int(ln[1]):
			keep.append(ln)
			have[bid] = true
			continue
		var cells := []
		for k in range(2, (ln as Array).size() - 1, 2):
			cells.append(Vector2i(int(ln[k]), int(ln[k + 1])))
		Movement.set_gate(w, cells, -1, false)
		(st.get("shut", []) as Array).erase(bid)
		(st.get("pshut", []) as Array).erase(bid)
	var ids: Array = want.keys()
	ids.sort()
	for bid in ids:
		if have.has(bid):
			continue
		var b: Dictionary = want[bid]
		var tm := _team(w, b)
		var cells := lane_cells(w, b)
		# small12z: a new lane starts shut; the cells out to the edge open while the timber vehicle drives in or out
		# (_lane_rule). timber12b: its park cell starts closed too; it opens just before the vehicle appears there
		# (_find_new_yards) and whenever the lane opens.
		_shut_add(st, int(bid))
		_shut_add(st, int(bid), "pshut")
		var ln := [int(bid), tm]
		for c in cells:
			ln.append(int(c.x))
			ln.append(int(c.y))
		keep.append(ln)
	keep.sort_custom(func(a, c): return int(a[0]) < int(c[0]))
	st["lanes"] = keep


# ---------------------------------------------------------------- small12z: the lane is the timber vehicle's own
## The lane gate is per team (Movement gates), so while the whole lane is open any own vehicle may clip its mouth cell.
## So the lane is open only while the building's own timber vehicle uses it: it drives in or out, or stands on a lane
## cell short of its park cell (smallfix12: with or without a driver; a player order to a parked vehicle opens the lane
## first, _lane_orders). Otherwise it is shut: only the park cell stays a gate (the parked vehicle stands on an open
## cell; the unit push moves a vehicle off a building cell), the cells out to the edge are building again. A vehicle hauling home drives to the porch (the cell in front of the lane's
## mouth) while the lane is shut; within LANE_NEAR of it the lane opens and it drives in. State: st.shut = ascending ids of the wood buildings whose lane is shut now (saved and hashed).
const LANE_NEAR := 2.5


static func _shut_add(st: Dictionary, bid: int, key := "shut") -> void:
	var s: Array = st.get(key, [])
	if not s.has(bid):
		s.append(bid)
		s.sort()
	st[key] = s


static func lane_open(w: SimWorld, bid: int) -> bool:
	return not (_st(w).get("shut", []) as Array).has(bid)


# ---------------------------------------------------------------- timber12b: the park cell is the vehicle's own too
## The park cell lies on the footprint's edge for some facings. While it was a gate of the owner's team, any own vehicle
## could stand on it (pushed there, or sent there by an order). Now it is closed (no gate: a building cell for every
## unit) while the lane is shut and the timber vehicle is not on it. It opens again just before the vehicle appears
## there, whenever the lane opens (the vehicle drives in or out), and while the vehicle stands on it. It never closes
## while another unit stands on it: that unit is sent out first (_guard), so nobody is walled in.
static func park_closed(w: SimWorld, bid: int) -> bool:
	return (_st(w).get("pshut", []) as Array).has(bid)


static func _park_set(w: SimWorld, b: Dictionary, open: bool) -> void:
	var st := _st(w)
	var bid := int(b.id)
	var ln = null
	for l in st.get("lanes", []):
		if int(l[0]) == bid:
			ln = l
			break
	if ln == null or park_closed(w, bid) != open:
		return
	var c := Vector2i(int(ln[2]), int(ln[3]))
	if open:
		Movement.set_gate(w, [c], int(ln[1]), false, true)
		(st.pshut as Array).erase(bid)
	else:
		Movement.set_gate(w, [c], -1, false)
		_shut_add(st, bid, "pshut")


## True when a ground unit other than vehicle v stands on cell c.
static func _other_on(w: SimWorld, c: Vector2i, v) -> bool:
	var vid := int(v.id) if v != null else -1
	for e in SimIndex.of(w, "unit"):
		if int(e.id) != vid and SimIndex.alive(w, e) and not e.has("garrisoned_in") and w.cell_of(e.pos) == c \
				and not Movement.is_air(Movement.move_class(e)):
			return true
	return false


## timber12b: every ground unit of a lane's team other than that building's own timber vehicle is kept off the
## building: one standing on a lane cell, ordered to a point inside the footprint, or whose path ends inside it is sent
## to the open cell beside the building (an order with a target point keeps its type and gets the new point; any other
## order keeps its target and only the path changes). This covers every order that paths a ground unit, whoever gave
## it (player command, the computer player, patrol legs, guard, attack, the morale retreat) and a unit pushed onto
## the park cell. `ids` = the units of a command just applied (checked at once), or [] for every unit (once a second).
static func _guard(w: SimWorld, ids: Array) -> void:
	var st := _st(w)
	var lanes: Array = st.get("lanes", [])
	if lanes.is_empty():
		return
	var L := []
	for ln in lanes:
		var b = w.entities.get(int(ln[0]))
		if not (b is Dictionary) or String(b.get("kind", "")) != "building":
			continue
		var y = (st.yards as Dictionary).get(int(ln[0]))
		var cells := []
		for k in range(2, (ln as Array).size() - 1, 2):
			cells.append(Vector2i(int(ln[k]), int(ln[k + 1])))
		L.append([b, int(ln[1]), cells, Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size))), int(y.v) if y != null else -1])
	if L.is_empty():
		return
	var units: Array = []
	if ids.is_empty():
		units = SimIndex.of(w, "unit")
	else:
		var s := ids.duplicate()
		s.sort()
		for raw in s:
			var e = w.entities.get(int(raw))
			if e is Dictionary and String(e.get("kind", "")) == "unit":
				units.append(e)
	for e in units:
		if e.has("garrisoned_in") or not SimIndex.alive(w, e):
			continue
		var mc := Movement.move_class(e)
		if mc == "foot" or Movement.is_air(mc):
			continue   # soldiers never pass a lane gate (vehicle only); aircraft are not on the ground grid
		var tm := Movement.team_of(w, e)
		for l in L:
			if int(l[1]) != tm or int(e.id) == int(l[4]):
				continue
			var r: Rect2i = l[3]
			var o: Dictionary = e.order
			var tgt_in: bool = o.get("target") is Vector2 and r.has_point(w.cell_of(o.target))
			var on: bool = (l[2] as Array).has(w.cell_of(e.pos))
			var end_in := false
			var path: Array = e.get("path", [])
			if bool(e.get("moving", false)) and not path.is_empty() and int(e.get("path_i", 0)) < path.size():
				end_in = r.has_point(w.cell_of(path[path.size() - 1]))
			if not (tgt_in or on or end_in):
				continue
			var b: Dictionary = l[0]
			var g := _door(w, b, o.target if tgt_in else e.pos, mc)
			if tgt_in:
				var no := o.duplicate()
				no["target"] = g
				e.order = no
			elif String(o.get("type", "idle")) == "idle":
				e.order = {"type": "move", "target": g}
			e.nav_for = -1
			Movement.order_path(w, e, g)
			break


## Centre of the cell in front of the mouth of building b's lane (outside the footprint).
static func porch(w: SimWorld, b: Dictionary) -> Vector2:
	var cells := lane_cells(w, b)
	var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var last: Vector2i = cells[cells.size() - 1] if not cells.is_empty() else Vector2i(b.cell)
	return Vector2(last + (dirs[posmod(int(b.get("facing_i", 0)), 4)] as Vector2i)) + Vector2(0.5, 0.5)


## Opens (all lane cells a gate of the owner's team) or shuts (the park cell only) building b's lane.
static func _lane_set(w: SimWorld, b: Dictionary, open: bool) -> void:
	var st := _st(w)
	var bid := int(b.id)
	var ln = null
	for l in st.get("lanes", []):
		if int(l[0]) == bid:
			ln = l
			break
	if ln == null or lane_open(w, bid) == open:
		return
	var cells := []
	for k in range(4, (ln as Array).size() - 1, 2):   # every lane cell after the park cell
		cells.append(Vector2i(int(ln[k]), int(ln[k + 1])))
	if open:
		_park_set(w, b, true)   # timber12b: an open lane is open from its park cell out
		Movement.set_gate(w, cells, int(ln[1]), false, true)
		(st.shut as Array).erase(bid)
	else:
		Movement.set_gate(w, cells, -1, false)
		_shut_add(st, bid)


## True when vehicle v stands on a lane cell of b or within LANE_NEAR of its porch.
static func _at_lane(w: SimWorld, b: Dictionary, v: Dictionary) -> bool:
	return lane_cells(w, b).has(w.cell_of(v.pos)) or (v.pos as Vector2).distance_to(porch(w, b)) <= LANE_NEAR


## Once a second, after the vehicle's step: open while the timber vehicle uses the lane, else shut (see above).
static func _lane_rule(w: SimWorld, b: Dictionary, v) -> void:
	var want := false
	if v != null:
		var cells := lane_cells(w, b)
		var vc := w.cell_of(v.pos)
		var in_lane := cells.has(vc)
		var near := (v.pos as Vector2).distance_to(porch(w, b)) <= LANE_NEAR
		var going := bool(v.get("moving", false)) or String((v.order as Dictionary).get("type", "idle")) == "move"
		# smallfix12: the same with or without a driver. A vehicle standing parked with no driver used to keep the lane
		# open, so own tanks clipped its mouth cell. Now the lane opens only while the vehicle moves in or out (a player
		# order opens it first: on_applied), or stands on a lane cell short of its park cell.
		want = (in_lane and (going or vc != cells[0])) or (near and going)
		var was := lane_open(w, int(b.id))
		_lane_set(w, b, want)
		if want and not was and int((v.w12 as Dictionary).get("driver", -1)) < 0:
			_repath(w, v)   # no driver: a player order into the lane was planned while it was shut
		# timber12b: shut lane: the park cell stays open only while the vehicle stands on it
		if not want:
			_park_rule(w, b, vc == cells[0], v)
	else:
		_lane_set(w, b, want)
		_park_rule(w, b, false, null)


## timber12b: with the lane shut, the park cell is open while the vehicle stands on it, else closed, but never closed
## on top of another unit (_guard sends that unit out; the cell closes on a later second, once it has gone).
static func _park_rule(w: SimWorld, b: Dictionary, held: bool, v) -> void:
	if held:
		_park_set(w, b, true)
	elif not park_closed(w, int(b.id)):
		var ln := lane_cells(w, b)
		if ln.is_empty() or not _other_on(w, ln[0], v):
			_park_set(w, b, false)


## timber12b: once a tick: the vehicle under a move order into its own lane while the lane is shut (a player order;
## the haul cycle goes to the porch instead) opens it on the tick it comes within LANE_NEAR of the porch and is re-planned
## onto its park cell, before a path planned while the cell was closed ends short of it.
static func _lane_in(w: SimWorld, b: Dictionary, v) -> void:
	if v == null or lane_open(w, int(b.id)) or not bool(v.get("moving", false)):
		return
	var o: Dictionary = v.order
	if String(o.get("type", "")) != "move" or not (o.get("target") is Vector2) or not lane_cells(w, b).has(w.cell_of(o.target)):
		return
	if (v.pos as Vector2).distance_to(porch(w, b)) > LANE_NEAR:
		return
	_lane_set(w, b, true)
	_repath(w, v)


## smallfix12: re-plans vehicle v's move toward its order target (a Vector2), now that its lane is open.
static func _repath(w: SimWorld, v: Dictionary) -> void:
	var o: Dictionary = v.order
	if String(o.get("type", "idle")) == "move" and o.get("target") is Vector2:
		v.nav_for = -1
		Movement.order_path(w, v, o.target)


## Before the vehicle of a wood building is sent somewhere from in or beside its lane: open the lane, so its path can
## use it (a shut lane leaves the park cell walled in).
static func _lane_touch(w: SimWorld, v: Dictionary) -> void:
	var b = w.entities.get(int((v.get("w12", {}) as Dictionary).get("home", -1)))
	if b is Dictionary and String(b.get("kind", "")) == "building" and _at_lane(w, b, v):
		_lane_set(w, b, true)


## Loaded and heading home to the park spot: straight in while the lane is open or the vehicle is at it; else first to
## the porch (y.goal 3), and in from there.
static func _go_dock(w: SimWorld, b: Dictionary, y: Dictionary, v: Dictionary, home: Vector2) -> void:
	if lane_open(w, int(b.id)) or _at_lane(w, b, v):
		_lane_set(w, b, true)
		y.goal = 1
		_drive(w, v, home)
	else:
		y.goal = 3
		_drive(w, v, porch(w, b))


## The passable cell beside building b nearest `from`.
static func _door(w: SimWorld, b: Dictionary, from: Vector2, mc: String) -> Vector2:
	var best := Vector2(-1, -1)
	var bd := INF
	for c in Construction.ring_cells(Vector2i(b.cell), int(b.size), 1):
		if not w.in_bounds(c) or not Movement.is_passable(w, c, mc):
			continue
		var p := Vector2(c) + Vector2(0.5, 0.5)
		var d := p.distance_to(from)
		if d < bd:
			bd = d
			best = p
	if best.x < 0:
		best = Vector2(Movement.nearest_free_cell(w, Vector2i(b.cell) + Vector2i(0, int(b.size)), mc)) + Vector2(0.5, 0.5)
	return best


static func _vehicle(w: SimWorld, bid: int):
	if not on(w):
		return null
	var y = (_st(w).yards as Dictionary).get(bid)
	if y == null or int(y.v) < 0:
		return null
	var v = w.entities.get(int(y.v))
	if v == null or String(v.kind) != "unit":
		return null
	return v


static func _stop(v: Dictionary) -> void:
	Construction.make_idle(v)


static func _drive(w: SimWorld, v: Dictionary, goal: Vector2) -> void:
	_lane_touch(w, v)   # small12z: leaving from in or beside its lane: open it first
	v.order = {"type": "move", "target": goal}
	v.nav_for = -1
	v.target = -1
	Movement.order_path(w, v, goal)


static func _region_of(land: Dictionary, c: Vector2i) -> int:
	var rx := clampi(c.x / REGION, 0, int(land.cols) - 1)
	var ry := clampi(c.y / REGION, 0, int(land.rows) - 1)
	return ry * int(land.cols) + rx


## The cell the vehicle of building b cuts from: beside a forest cell, in the nearest region with at least one log of
## woodland that the vehicle can reach from its dock. (-1, -1) when there is none.
static func _cut_cell(w: SimWorld, b: Dictionary, from: Vector2) -> Vector2i:
	var land: Dictionary = w.sys_state[LAND]
	# pass12: as the owner's vehicles see the map, so the dock (a lane gate cell) has its own component
	var comp: PackedInt32Array = Movement._comp(w, "vehicle", _team(w, b) if not (w.nav.gates as Dictionary).is_empty() else -1)
	var mw := int(w.map.w)
	var mh := int(w.map.h)
	var fc := Vector2i(int(from.x), int(from.y))
	# small12z: reach as from the porch (the park cell is walled in while the lane is shut; open, they are one component)
	var pc := w.cell_of(porch(w, b))
	if w.in_bounds(pc) and Movement.is_passable(w, pc, "vehicle", _team(w, b)):
		fc = pc
	var home_comp := comp[fc.y * mw + fc.x] if fc.x >= 0 and fc.y >= 0 and fc.x < mw and fc.y < mh and comp.size() == mw * mh else -1
	var order: Array = []
	for i in (land.wood as Array).size():
		if float(land.wood[i]) >= 1.0:
			var cx := (i % int(land.cols)) * REGION + REGION / 2
			var cy := (i / int(land.cols)) * REGION + REGION / 2
			order.append([Vector2(cx, cy).distance_squared_to(from), i])
	order.sort()
	var t: PackedByteArray = w.map.terrain
	for pair in order:
		var i := int(pair[1])
		var rx := (i % int(land.cols)) * REGION
		var ry := (i / int(land.cols)) * REGION
		var best := Vector2i(-1, -1)
		var bd := INF
		for y in range(ry, mini(ry + REGION, mh)):
			for x in range(rx, mini(rx + REGION, mw)):
				var c := Vector2i(x, y)
				if not Movement.is_passable(w, c, "vehicle"):
					continue
				if home_comp >= 0 and comp[y * mw + x] != home_comp:
					continue
				var by_trees := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = c + d
					if n.x >= 0 and n.y >= 0 and n.x < mw and n.y < mh and t[n.y * mw + n.x] == Terrain.FOREST:
						by_trees = true
						break
				if not by_trees:
					continue
				var dd := (Vector2(c) + Vector2(0.5, 0.5)).distance_squared_to(from)
				if dd < bd:
					bd = dd
					best = c
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


# ---------------------------------------------------------------- tick
## Every tick from Land12.on_tick. The decisions run once a second (tick % 20 == 3, with the rest of land use); the
## moving parts (cut, unload, transfer device, saw) advance every tick so the art can follow them smoothly.
static func on_tick(w: SimWorld) -> void:
	if not on(w):
		return
	Farm12.on_tick(w)   # G12 farms: workers, crops, bins and crates (land use on only)
	var st := _st(w)
	var second := w.tick % SimWorld.TICK_RATE == 3
	if second:
		_lanes(w, st)   # pass12: lane gates first, so a new vehicle spawns on an open lane cell
		_find_new_yards(w, st)
		_walkers(w, st)
		_guard(w, [])   # timber12b: no other unit on, or heading into, a wood building
	else:
		# review: a lane whose building is gone opens on that tick, not up to a second later
		for ln in st.get("lanes", []):
			var lb = w.entities.get(int(ln[0]))
			if not (lb is Dictionary) or not SimIndex.alive(w, lb):
				_lanes(w, st)
				break
	var ids: Array = (st.yards as Dictionary).keys()
	ids.sort()
	for bid in ids:
		var b = w.entities.get(int(bid))
		if b == null or String(b.kind) != "building":
			if second:
				_yard_gone(w, st, int(bid))
			continue
		if second:
			_yard(w, st, b, st.yards[bid])
		_flow(w, b, st.yards[bid])
		_lane_in(w, b, _vehicle(w, int(bid)))   # timber12b


## Finished wood buildings not yet in the state: register them and park their free vehicle.
static func _find_new_yards(w: SimWorld, st: Dictionary) -> void:
	for b in SimIndex.of(w, "building"):
		if not bool(b.get("built", false)) or (st.yards as Dictionary).has(int(b.id)) or not is_wood_building(String(b.def)):
			continue
		if not _side_uses(w, int(b.owner)):
			continue
		var bid := int(b.id)
		var deck := int(_brule(String(b.def)).get("deck", 24))
		b.w12 = {"logs": 0, "max": deck, "driver": -1, "yard": -1, "saw": 0, "sp": 0.0, "xf": -1.0, "src": "", "sawn": 0, "bd": 0}
		st.yards[bid] = {"v": -1, "cut": Vector2i(-1, -1), "tries": 0, "bed": 0, "drv": 0, "carry": 0, "goal": 0}
		var vdef := vehicle_for(String(b.def))
		_park_set(w, b, true)   # timber12b: the park cell opens for the vehicle that appears on it
		var vid := w.spawn_unit(vdef, int(b.owner), dock(w, b))
		_bind(w, st.yards[bid], b, w.entities[vid])
		w.emit("TimberYardReady", {"id": bid, "owner": int(b.owner), "vehicle": vid})


static func _brule(def_id: String) -> Dictionary:
	return (rules().get("buildings", {}) as Dictionary).get(def_id, {})


static func _vrule(def_id: String) -> Dictionary:
	return (rules().get("vehicles", {}) as Dictionary).get(def_id, {})


static func _bind(w: SimWorld, y: Dictionary, b: Dictionary, v: Dictionary) -> void:
	y.v = int(v.id)
	y.cut = Vector2i(-1, -1)
	y.tries = 0
	var vr := _vrule(String(v.def))
	v.w12 = {"st": "park", "load": 0, "max": int(vr.get("load", 8)), "driver": int((b.w12 as Dictionary).get("driver", -1)), "home": int(b.id),
		"cp": 0.0, "up": 0.0}
	if (v.pos as Vector2).distance_to(dock(w, b)) <= 1.5:
		v.facing = dock_facing(b)


static func _yard_gone(w: SimWorld, st: Dictionary, bid: int) -> void:
	var y: Dictionary = st.yards[bid]
	var v = w.entities.get(int(y.v))
	if v != null and v.has("w12"):
		_stop(v)
		v.w12.st = "park"
		v.w12.driver = -1
		v.w12.home = -1
		v.w12.cp = 0.0
		v.w12.up = 0.0
	var keep: Array = []
	for g in st.go:
		if int(g.b) != bid:
			keep.append(g)
	st.go = keep
	(st.yards as Dictionary).erase(bid)


## Workers on their way: in reach of the building they go inside.
static func _walkers(w: SimWorld, st: Dictionary) -> void:
	if (st.go as Array).is_empty():
		return
	var reach := float(rules().get("reach", 1.6))
	var keep: Array = []
	for g in st.go:
		var e = w.entities.get(int(g.u))
		var b = w.entities.get(int(g.b))
		if e == null or b == null or not (st.yards as Dictionary).has(int(g.b)):
			continue
		var bw: Dictionary = b.w12
		if int(bw.get(String(g.role), -1)) >= 0:
			Construction.make_idle(e)
			continue
		if Construction.footprint_dist(e.pos, Vector2i(b.cell), int(b.size)) <= reach:
			if Garrison.place_inside(w, int(b.id), int(e.id), 2) == "":
				bw[String(g.role)] = int(e.id)
				if String(g.role) == "driver":
					var v = _vehicle(w, int(b.id))
					if v != null:
						v.w12.driver = int(e.id)
				w.emit("TimberWorkerIn", {"unit": int(e.id), "building": int(b.id), "role": String(g.role)})
			continue
		if String((e.order as Dictionary).get("type", "idle")) == "idle" and not bool(e.get("moving", false)):
			_walk(w, e, b)      # lost its path: try again
		keep.append(g)
	st.go = keep


## Boards (= timber) the n-th log sawn at building bid gives: timber_per_log_min..max, from a small integer hash of
## the two numbers (never the world's random source), so save, load and replays give the same.
static func boards(bid: int, n: int) -> int:
	var R := rules()
	var lo := int(R.get("timber_per_log_min", 5))
	var hi := maxi(lo, int(R.get("timber_per_log_max", 7)))
	var h := (bid * 73856093 + n * 19349663 + 83492791) & 0x7fffffff
	h = ((h >> 13) ^ h) * 1274126177 & 0x7fffffff
	h = (h >> 16) ^ h
	return lo + h % (hi - lo + 1)


## One second of decisions at wood building b: who is still at work, the vehicle's next step, who saws.
static func _yard(w: SimWorld, st: Dictionary, b: Dictionary, y: Dictionary) -> void:
	var R := rules()
	var bw: Dictionary = b.w12
	var bid := int(b.id)
	# a worker who is no longer inside (another order, ungarrison, killed) has left the job
	for role in ["driver", "yard"]:
		var uid := int(bw.get(role, -1))
		if uid >= 0:
			var e = w.entities.get(uid)
			if e == null or int(e.get("garrisoned_in", -1)) != bid:
				bw[role] = -1
				w.emit("TimberWorkerOut", {"unit": uid, "building": bid, "role": role, "cause": "left"})
	var v = _vehicle(w, bid)
	if v == null and int(y.v) >= 0:
		y.v = -1          # the vehicle was lost
	if v == null:
		v = _adopt(w, y, b)
	var driver := int(bw.get("driver", -1))
	var deck := int(bw.get("max", 24))
	var driver_saws := false
	if v != null:
		var vw: Dictionary = v.w12
		vw.driver = driver
		if driver < 0:
			if ["drive", "haul", "cut"].has(String(vw.st)):
				_stop(v)
			if float(vw.get("up", 0.0)) <= 0.0:
				vw.st = "park"
			vw.cp = 0.0
		else:
			driver_saws = _drive_step(w, b, y, v, R, deck)
	elif driver >= 0:
		driver_saws = true   # no vehicle: the driver waits inside and helps with what is on the pile
	_lane_rule(w, b, v)   # small12z: the lane is open only while its own timber vehicle uses it
	# who saws: the yard worker whenever there is wood at the yard, the driver when parked and helping
	var wood := int(y.get("bed", 0)) > 0 or int(bw.get("logs", 0)) > 0 or float(bw.get("xf", -1.0)) >= 0.0 or _truck_load(w, b, y) > 0
	var yard_saws := int(bw.get("yard", -1)) >= 0 and wood
	driver_saws = driver_saws and wood
	bw.saw = (1 if yard_saws else 0) + (1 if driver_saws else 0)
	y.drv = 1 if driver_saws and not yard_saws else 0   # the one worker sawing is the driver (slower)


## Logs on the vehicle standing loaded in building b's lane (the yard device may take them), else 0.
static func _truck_load(w: SimWorld, b: Dictionary, y: Dictionary) -> int:
	var v = w.entities.get(int(y.get("v", -1)))
	if v == null or not v.has("w12") or String(v.kind) != "unit":
		return 0
	if not ["park", "unload", "saw"].has(String(v.w12.st)) or (v.pos as Vector2).distance_to(dock(w, b)) > 1.5:
		return 0
	return int(v.w12.load)


## small12z: true when no log let go onto building b's pile is still falling or rolling into its slot. The last release
## (y.rel, the tick; y.rs, the slot) has settled FALL_N[def][slot] frames later, plus FALL_MARGIN ticks.
static func _settled(w: SimWorld, b: Dictionary, y: Dictionary) -> bool:
	if not y.has("rel"):
		return true
	var n: Array = FALL_N.get(String(b.def), [])
	var s := int(y.get("rs", -1))
	if s < 0 or s >= n.size():
		return true
	return w.tick - int(y.rel) >= int(n[s]) * FALL_TICKS + FALL_MARGIN


## Saw rate in boards a second for the workers sawing now.
static func _saw_rate(bw: Dictionary, y: Dictionary) -> float:
	var S: Dictionary = rules().get("saw", {})
	var n := int(bw.get("saw", 0))
	if n <= 0:
		return 0.0
	if n >= 2:
		return float(S.get("both", 2.4))
	return float(S.get("driver", 0.9)) if int(y.get("drv", 0)) > 0 else float(S.get("yard", 1.5))


## One tick of the moving parts at wood building b: the vehicle cutting, its own unload cycle, the transfer device
## and the saw. Progress values are snapped to 0.001 (saved and hashed as they are).
static func _flow(w: SimWorld, b: Dictionary, y: Dictionary) -> void:
	var R := rules()
	var bw: Dictionary = b.w12
	var tr := float(SimWorld.TICK_RATE)
	var pick := float(R.get("pick", 0.35))
	var drop := float(R.get("drop", 0.75))
	var hold := float(R.get("hold", drop))   # the device waits here (log beside the table) while the table is busy
	var br := _brule(String(b.def))
	var v = _vehicle(w, int(b.id))
	var vw: Dictionary = v.w12 if v != null else {}
	# timberfix12: a loaded vehicle driving to the porch of its shut lane turns in on the tick it comes near, not at
	# the next one-second decision (that wait cost Human A about a second a trip)
	if v != null and String(vw.st) == "haul" and int(y.get("goal", 1)) == 3 and int(vw.driver) >= 0 \
			and (v.pos as Vector2).distance_to(porch(w, b)) <= LANE_NEAR:
		_go_dock(w, b, y, v, dock(w, b))
	# timberfix12: and it stops to unload on the tick it reaches its park cell (it never stops on a lane cell short of
	# it, which would keep the lane open while it unloads)
	elif v != null and String(vw.st) == "haul" and int(y.get("goal", 0)) == 1 and int(vw.driver) >= 0 and _parked(w, b, v):
		_stop(v)
		v.facing = dock_facing(b)
		vw.st = "unload"
	# --- cutting: one log at a time; the log is laid on the load when cp reaches 1
	if v != null and String(vw.st) == "cut" and int(vw.driver) >= 0:
		var cut := Vector2i(y.cut)
		var land: Dictionary = w.sys_state[LAND]
		if cut.x >= 0 and int(vw.load) < int(vw.max) and (v.pos as Vector2).distance_to(Vector2(cut) + Vector2(0.5, 0.5)) <= 2.5:
			var i := _region_of(land, cut)
			if float(land.wood[i]) >= 1.0:
				vw.cp = snappedf(float(vw.cp) + float(_vrule(String(v.def)).get("cut", 1.0)) / tr, 0.001)
				if float(vw.cp) >= 1.0:
					vw.cp = 0.0
					land.wood[i] = snappedf(float(land.wood[i]) - 1.0, 0.01)
					vw.load = int(vw.load) + 1
	var tload := _truck_load(w, b, y)
	var xf := float(bw.get("xf", -1.0))
	var up := float(vw.get("up", 0.0)) if v != null else 0.0
	var bed := int(y.get("bed", 0))
	var rate := _saw_rate(bw, y)
	# --- the transfer device: start a log for the table when it would land as the table comes free
	if xf < 0.0 and up <= 0.0:
		var src := ""
		if bool(br.get("truck", false)) and tload > 0:
			src = "truck"
		elif int(bw.get("logs", 0)) > 0:
			src = "pile"
		var lead := drop * float(br.get("xfer", 2.4))
		# start early (so the log lands as the table comes free) only while the vehicle is not waiting to unload: then
		# the vehicle's own crane gets its turns, and the device goes once the table is empty
		var unloading := v != null and String(vw.st) == "unload" and int(vw.load) > 0 and tload > 0
		var due := bed == 0 or (not unloading and rate > 0.0 and (1.0 - float(bw.sp)) * float(bw.bd) / rate <= lead)
		if src == "pile" and not _settled(w, b, y):
			due = false   # small12z: the top log is still falling or rolling into its slot: the grapple waits for it
		if src != "" and due:
			xf = 0.0
			bw.src = src
			if bed == 0:
				bw.bd = boards(int(b.id), int(bw.sawn))
	if xf >= 0.0:
		var nx := snappedf(xf + 1.0 / (float(br.get("xfer", 2.4)) * tr), 0.001)
		if xf < pick and nx >= pick:   # the log leaves its source
			if String(bw.src) == "truck" and v != null and int(vw.load) > 0 and tload > 0:
				vw.load = int(vw.load) - 1
			elif String(bw.src) == "pile" and int(bw.logs) > 0:
				bw.logs = int(bw.logs) - 1
			else:
				nx = -1.0          # the source is gone (vehicle lost or moved): the device goes back to rest
		if nx >= hold and xf < drop and int(y.get("bed", 0)) > 0:
			nx = maxf(xf, snappedf(hold, 0.001))   # the table is still busy: wait beside it, then lower the log on
		if nx >= drop and xf < drop:
			if int(y.get("bed", 0)) > 0:
				nx = snappedf(drop - 0.001, 0.001)   # the table is still busy: hold over it
			else:
				y.bed = 1                             # the log lands on the table
				bed = 1
				bw.bd = boards(int(b.id), int(bw.sawn))
				bw.sp = 0.0
		if nx >= 1.0 or nx < 0.0:
			nx = -1.0
			bw.src = ""
		xf = nx
		bw.xf = xf
	# --- the vehicle's own unload: one log a cycle onto the pile (crane), or the whole hitch at once (drop)
	if v != null and String(vw.st) == "unload" and xf < 0.0:
		var vr := _vrule(String(v.def))
		var whole := bool(vr.get("drop", false))
		var need := int(vw.load) if whole else 1
		var room := int(bw.max) - int(bw.logs)
		# timberfix12: where the yard device takes logs straight off the vehicle (rules "truck"), the vehicle's own crane
		# leaves its last log on board for the device while someone saws or the table is empty. Craned onto the pile, that
		# log would hold the device until it has settled (_settled), and the saw would wait for it.
		var leave := not whole and bool(br.get("truck", false)) and int(vw.load) == 1 and (bed == 0 or rate > 0.0)
		if up > 0.0 or (int(vw.driver) >= 0 and int(vw.load) > 0 and room >= need and need > 0 and tload > 0 and not leave):
			var nu := snappedf(up + 1.0 / (float(vr.get("unload", 1.6)) * tr), 0.001)
			if up < pick and nu >= pick and not whole:
				vw.load = maxi(0, int(vw.load) - 1)            # the log is in the crane
				y.carry = 1
			if up < drop and nu >= drop:
				if whole:
					bw.logs = mini(int(bw.max), int(bw.logs) + int(vw.load))
					vw.load = 0
				elif int(y.get("carry", 0)) > 0:
					bw.logs = mini(int(bw.max), int(bw.logs) + 1)
					y.rel = w.tick                        # small12z: let go now; it falls into slot logs - 1
					y.rs = int(bw.logs) - 1
				y.carry = 0
			vw.up = 0.0 if nu >= 1.0 else nu
	# --- the saw: the log on the table, board by board
	if int(y.get("bed", 0)) > 0 and rate > 0.0:
		var n := maxi(1, int(bw.bd))
		var sp0 := float(bw.sp)
		var sp1 := minf(1.0, snappedf(sp0 + rate / (float(n) * tr), 0.001))
		var got := int(floor(sp1 * n + 0.0005)) - int(floor(sp0 * n + 0.0005))
		if got > 0:
			w.credit(int(b.owner), {"timber": got}, "timber12_saw")
			SimWorld.Land12.note_earned(w, int(b.owner), "timber", got)
		if sp1 >= 1.0:
			bw.sp = 0.0
			y.bed = 0
			bw.sawn = int(bw.sawn) + 1
			w.emit("TimberSawn", {"building": int(b.id), "owner": int(b.owner), "timber": n})
			if float(bw.xf) < 0.0:
				bw.bd = 0
			else:
				bw.bd = boards(int(b.id), int(bw.sawn))   # the log the device is bringing
		else:
			bw.sp = sp1
	elif int(y.get("bed", 0)) == 0 and float(bw.xf) < 0.0:
		bw.sp = 0.0
		bw.bd = 0


## A yard without a vehicle takes a new one of its kind standing close by (a rebuilt vehicle at its rally point).
static func _adopt(w: SimWorld, y: Dictionary, b: Dictionary):
	var vdef := vehicle_for(String(b.def))
	var best = null
	for u in w.units_of(int(b.owner)):
		if String(u.def) != vdef or (u.pos as Vector2).distance_to(b.pos) > 8.0:
			continue
		var home := int((u.get("w12", {}) as Dictionary).get("home", -1))
		if home >= 0 and (_st(w).yards as Dictionary).has(home) and w.entities.has(home):
			continue
		if best == null or int(u.id) < int(best.id):
			best = u
	if best != null:
		_bind(w, y, b, best)
		w.emit("TimberYardReady", {"id": int(b.id), "owner": int(b.owner), "vehicle": int(best.id)})
	return best


## Where a loaded vehicle waits while the pile it would drop onto still has logs (Human B: the lane mouth, rules
## "wait", tiles from the footprint centre at facing 0, turned like the lane), or Vector2(-1, -1) when it never waits.
static func wait_spot(w: SimWorld, b: Dictionary) -> Vector2:
	var wt: Array = _brule(String(b.def)).get("wait", [])
	if wt.size() < 2:
		return Vector2(-1, -1)
	var o := Vector2(float(wt[0]), float(wt[1]))
	match posmod(int(b.get("facing_i", 0)), 4):
		1:
			o = Vector2(-o.y, o.x)
		2:
			o = Vector2(-o.x, -o.y)
		3:
			o = Vector2(o.y, -o.x)
	var ctr := Vector2(b.cell) + Vector2(int(b.size), int(b.size)) * 0.5
	# G12 review (rev12c): the lane mouth blocked (sandbags, a wreck): wait further out along the lane line, then a
	# cell to either side, never in the drop lane over the dropped logs. Fixed order, so the result is deterministic.
	var side := Vector2(-o.y, o.x).normalized()
	for t in [1.0, 1.5, 2.0, 2.5, 3.0]:
		for s in [0.0, 1.0, -1.0]:
			var p: Vector2 = ctr + o * t + side * s
			var c := Vector2i(int(p.x), int(p.y))
			if w.in_bounds(c) and Movement.is_passable(w, c, "vehicle"):
				return p
	return Vector2(-1, -1)


## The driver's second. Returns true when the driver is sawing at the building this second.
static func _drive_step(w: SimWorld, b: Dictionary, y: Dictionary, v: Dictionary, R: Dictionary, deck: int) -> bool:
	var vw: Dictionary = v.w12
	var bw: Dictionary = b.w12
	var home := dock(w, b)
	var at_home := (v.pos as Vector2).distance_to(home) <= 1.5
	var st := String(vw.st)
	var load := int(vw.load)
	var cap := int(vw.max)
	var whole := bool(_vrule(String(v.def)).get("drop", false))
	var spot := wait_spot(w, b) if whole else Vector2(-1, -1)
	var logs := int(bw.get("logs", 0))
	if st != "cut":
		vw.cp = 0.0
	match st:
		"drive":
			var cs := Vector2(y.cut) + Vector2(0.5, 0.5)
			if Vector2i(y.cut).x < 0:
				_go_out(w, b, y, v, home)
			elif (v.pos as Vector2).distance_to(cs) <= 1.5:
				_stop(v)
				vw.st = "cut"
				y.tries = 0
			elif _lost_path(v):
				y.tries = int(y.tries) + 1
				if int(y.tries) >= MAX_TRIES:
					y.cut = Vector2i(-1, -1)
					y.tries = 0
					_go_out(w, b, y, v, home)
				else:
					_drive(w, v, cs)
			return false
		"cut":
			if Vector2i(y.cut).x < 0 or (v.pos as Vector2).distance_to(Vector2(y.cut) + Vector2(0.5, 0.5)) > 2.5:
				vw.st = "drive"          # moved off its cutting place: back to it (or to a new one)
				vw.cp = 0.0
				if Vector2i(y.cut).x < 0:
					_go_out(w, b, y, v, home)
				else:
					_drive(w, v, Vector2(y.cut) + Vector2(0.5, 0.5))
				return false
			var land: Dictionary = w.sys_state[LAND]
			var i := _region_of(land, Vector2i(y.cut))
			if load >= cap or (float(land.wood[i]) < 1.0 and load > 0):
				vw.cp = 0.0
				_head_home(w, b, y, v, home, spot, logs)
			elif float(land.wood[i]) < 1.0:
				vw.cp = 0.0
				y.cut = Vector2i(-1, -1)
				_go_out(w, b, y, v, home)
			return false
		"haul":
			if whole and logs > 0 and spot.x < 0.0 and load > 0:
				_stop(v)                 # no free cell near the lane mouth: hold here until the drop lane is clear (rev12c)
				return false
			var goal := spot if spot.x >= 0.0 and logs > 0 else home
			if goal == home and (int(y.get("goal", 1)) == 3 or not lane_open(w, int(b.id))):
				# small12z: the lane is shut: to its porch first, then in (_go_dock opens it once the vehicle is there)
				if _at_lane(w, b, v) or int(y.get("goal", 1)) != 3 or _lost_path(v):
					_go_dock(w, b, y, v, home)
				return false
			var gk := 1 if goal == home else 2
			var near := (v.pos as Vector2).distance_to(goal) <= 1.5 and (goal != home or _parked(w, b, v))   # timberfix12
			if near or (_lost_path(v) and (v.pos as Vector2).distance_to(goal) <= 3.0):
				_stop(v)
				v.facing = dock_facing(b)   # in its lane (or at the lane mouth), nose to the open edge (the building art)
				vw.st = "unload" if goal == home else "saw"
			elif _lost_path(v) or int(y.get("goal", gk)) != gk:
				_drive(w, v, goal)
			y.goal = gk
			return false
	# waiting at the lane mouth (Human B): the driver helps at the saw until the drop lane is clear
	if spot.x >= 0.0 and (v.pos as Vector2).distance_to(spot) <= 1.5 and load > 0:
		if logs <= 0:
			vw.st = "haul"
			_go_dock(w, b, y, v, home)   # small12z: (was _drive home)
			return false
		vw.st = "saw"
		return true
	# parked, unloading or sawing
	if not at_home:
		if load > 0:
			_head_home(w, b, y, v, home, spot, logs)
		else:
			_go_out(w, b, y, v, home)
		return false
	if float(vw.get("up", 0.0)) > 0.0:
		vw.st = "unload"         # its own crane is moving a log: finish it first
		return false
	var xf := float(bw.get("xf", -1.0))
	if int(y.get("bed", 0)) > 0 and int(bw.get("yard", -1)) < 0 and xf >= 0.0:
		vw.st = "saw"            # no yard worker and the next log is waiting over the table: the driver saws this one
		return true
	if load > 0:
		var room := deck - logs
		var need := load if whole else 1
		if room < need:
			# the pile has no room: park and help saw (the yard device keeps taking logs off the load where it reaches)
			if st != "saw" or room >= need + (0 if whole else 1):
				vw.st = "saw" if room < need else "unload"
			return String(vw.st) == "saw"
		if load == 1 and not whole and bool(_brule(String(b.def)).get("truck", false)):
			vw.st = "saw"            # timberfix12: the last log stays on board for the yard device (_flow); the driver helps saw
			return true
		vw.st = "unload"
		return false
	if xf >= 0.0 and String(bw.get("src", "")) == "truck" and xf < float(R.get("pick", 0.35)):
		return String(vw.st) == "saw"   # the yard device is reaching for a log on it: stay
	var has_yard := int(bw.get("yard", -1)) >= 0
	if (not has_yard and logs > 0) or (has_yard and not whole and logs + cap > deck):
		vw.st = "saw"
		return true
	_go_out(w, b, y, v, home)
	return String(vw.st) == "saw"


## Loaded: home to the lane, or (Human B, logs still lying in the drop lane) to the lane mouth to wait.
static func _head_home(w: SimWorld, b: Dictionary, y: Dictionary, v: Dictionary, home: Vector2, spot: Vector2, logs: int) -> void:
	v.w12.st = "haul"
	var goal := spot if spot.x >= 0.0 and logs > 0 else home
	if goal == home:
		_go_dock(w, b, y, v, home)   # small12z: through the porch while the lane is shut
		return
	y.goal = 2
	_drive(w, v, goal)


## Out to the woodland, or park and saw when none is left.
static func _go_out(w: SimWorld, b: Dictionary, y: Dictionary, v: Dictionary, home: Vector2) -> void:
	var vw: Dictionary = v.w12
	vw.cp = 0.0
	var cut := Vector2i(y.cut)
	if cut.x >= 0:
		var land: Dictionary = w.sys_state[LAND]
		if float(land.wood[_region_of(land, cut)]) < 1.0:
			cut = Vector2i(-1, -1)
	if cut.x < 0:
		cut = _cut_cell(w, b, home)
	y.cut = cut
	if cut.x < 0:
		var at_home := (v.pos as Vector2).distance_to(home) <= 1.5
		if not at_home:
			vw.st = "haul"
			_go_dock(w, b, y, v, home)   # small12z: (was _drive home)
		else:
			_stop(v)
			vw.st = "saw" if int((b.w12 as Dictionary).get("logs", 0)) > 0 else "park"
		return
	vw.st = "drive"
	_drive(w, v, Vector2(cut) + Vector2(0.5, 0.5))


## timberfix12: vehicle v stands on building b's park cell (the first lane cell), within half a tile of its dock spot.
static func _parked(w: SimWorld, b: Dictionary, v: Dictionary) -> bool:
	var cells := lane_cells(w, b)
	return (cells.is_empty() or w.cell_of(v.pos) == cells[0]) and (v.pos as Vector2).distance_to(dock(w, b)) <= 0.5


## The vehicle is no longer on its way (arrived short of the goal, or the path failed).
static func _lost_path(v: Dictionary) -> bool:
	return String((v.order as Dictionary).get("type", "idle")) != "move"


# ---------------------------------------------------------------- info
static func info(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = Farm12.info(w, e)   # G12 farms: a farm building's line
	if not on(w):
		return out
	if String(e.kind) == "building" and (_st(w).yards as Dictionary).has(int(e.id)):
		var bw: Dictionary = e.w12
		out.append("Log deck: %d of %d logs. Driver: %s. Yard worker: %s. Sawing: %d. Logs sawn: %d." % [int(bw.logs), int(bw.max),
			"yes" if int(bw.driver) >= 0 else "none", "yes" if int(bw.yard) >= 0 else "none", int(bw.saw), int(bw.get("sawn", 0))])
	elif String(e.kind) == "unit" and e.has("w12"):
		var vw: Dictionary = e.w12
		var words := {"park": "parked", "drive": "driving out", "cut": "cutting", "haul": "hauling logs home", "unload": "unloading", "saw": "parked, sawing"}
		out.append("Timber: %s, %d of %d logs on board%s." % [String(words.get(String(vw.st), vw.st)), int(vw.load), int(vw.max),
			"" if int(vw.driver) >= 0 else ", no driver"])
	return out
