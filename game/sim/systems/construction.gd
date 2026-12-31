extends RefCounted
## Construction (owner: agent A / sim-econ). Placement rules, foundations, engineers constructing.
## Commands: build, assist_build, cancel_building. Contract: docs/CONTRACTS.md section 4.
## Also hosts small geometry helpers shared with gather.gd / production.gd.
## G3a: builders are units with `can_build`; build time is scaled by w.econ("build_time_mult");
## placement rejects another faction's buildings.

const Movement = preload("res://sim/systems/movement.gd")
const PData = preload("res://sim/systems/progression_data.gd")  # G3b stage/research gating (STG4)
const Naval = preload("res://sim/systems/naval.gd")  # G5 (NAVAL CR): shore placement
const SimIndex = preload("res://sim/systems/sim_index.gd")  # G3b scale (PERF5): per-kind lists
const Foot13 = preload("res://sim/systems/foot13.gd")  # G13 slice 8: footprints that are not square
const Subsets = preload("res://sim/systems/unit_subsets.gd")  # G3b scale (PERF5): builder units
const Companies = preload("res://sim/systems/companies.gd")  # G6 (ARMY6 CR): Company HQ cap (D31)
const MachineG6 = preload("res://sim/systems/machine_g6.gd")  # G6 (MECH6b CR relay_build_range; preloads sim_index + hot_state only)
const WallTurret7 = preload("res://sim/systems/wallturret7.gd")  # G7 WTUR7 CR 3637: facility wall-face placement
const CoalitionTech10 = preload("res://sim/systems/coalition_tech10.gd")  # G10 NEED 164
const Understrike11 = preload("res://sim/systems/understrike11.gd")

const MAX_BUILD_RANGE := 20.0
const BUILD_REACH := 1.0   # engineer must be within this distance of the footprint edge
const REFUND_FULL_BELOW := 0.05


# ================================================================ geometry helpers
## Distance from a world position to the edge of a square footprint (0 if inside).
static func footprint_dist(pos: Vector2, cell: Vector2i, size: int, b = null) -> float:
	if b != null and b.has(Foot13.KEY):   # the building itself, given by a caller that has it: exact for a long footprint
		return Foot13.dist(pos, b)
	var dx := maxf(maxf(float(cell.x) - pos.x, pos.x - float(cell.x + size)), 0.0)
	var dy := maxf(maxf(float(cell.y) - pos.y, pos.y - float(cell.y + size)), 0.0)
	return Vector2(dx, dy).length()


static func building_at_cell(w: SimWorld, cell: Vector2i) -> bool:
	return _occupancy(w).has(cell)


## G3b N1-core-3: footprint cell -> true for every live building, rebuilt lazily whenever the tick,
## next_id or entity count changed (so any spawn, placement or destroy since the last build
## invalidates it). Same answer as scanning every building per query (approach_goal asks 12-20
## ring cells per re-path, production per spawn), at one footprint pass per tick. Runtime cache.
static func _occupancy(w: SimWorld) -> Dictionary:
	var key := [w.tick, int(w.next_id), w.entities.size()]
	var c = w.cache.get("bld_occ")
	if c != null and c.key == key:
		return c.occ
	# G14: the same buildings as last time on the same ground (Movement.on_footprint_changed clears BUCKETS): the same tiles
	var sig := 17
	for b in SimIndex.of(w, "building"):
		if w.entities.has(int(b.id)):
			sig = sig * 31 + int(b.id)
	var known = w.cache.get(SimIndex.BUCKETS)
	if known == null:
		known = {}
		w.cache[SimIndex.BUCKETS] = known
	var kept = known.get("occ")
	if kept != null and int(kept[0]) == sig:
		w.cache["bld_occ"] = {"key": key, "occ": kept[1]}
		return kept[1]
	var occ := {}
	for b in SimIndex.of(w, "building"):
		if not SimIndex.alive(w, b):
			continue
		for t in Foot13.tiles(b):
			occ[t] = true
		for q in Content.rects(String(b.def), b.cell, int(b.size)).slice(1):   # G14: + a building's extra blocks
			for t in Foot13.tiles_at(q[0], Vector2i(int(q[1]), int(q[1]))):
				occ[t] = true
	known["occ"] = [sig, occ]
	w.cache["bld_occ"] = {"key": key, "occ": occ}
	return occ


## Cells forming the square ring `margin` cells outside the footprint (row-major order).
static func ring_cells(cell: Vector2i, size: int, margin: int = 1) -> Array:
	var out := []
	for y in range(cell.y - margin, cell.y + size + margin):
		for x in range(cell.x - margin, cell.x + size + margin):
			var inside := x >= cell.x and x < cell.x + size and y >= cell.y and y < cell.y + size
			if inside:
				continue
			# only the outermost ring of this margin (margin 2 skips the margin-1 ring)
			var ring_x := x == cell.x - margin or x == cell.x + size + margin - 1
			var ring_y := y == cell.y - margin or y == cell.y + size + margin - 1
			if ring_x or ring_y:
				out.append(Vector2i(x, y))
	return out


## World position an engineer should walk to in order to touch building b.
static func approach_goal(w: SimWorld, e: Dictionary, b: Dictionary) -> Vector2:
	var mc: String = String(Content.unit(e.def).get("move_class", "foot"))
	var best := Vector2(b.pos)
	var best_d := INF
	for c in Foot13.ring(b, 1):
		if not w.in_bounds(c) or building_at_cell(w, c):
			continue
		if not Movement.is_passable(w, c, mc):
			continue
		var p := Vector2(c) + Vector2(0.5, 0.5)
		var d: float = (p - Vector2(e.pos)).length_squared()
		if d < best_d:
			best_d = d
			best = p
	if best_d == INF:
		return best
	var free: Vector2i = Movement.nearest_free_cell(w, w.cell_of(best), mc)
	return Vector2(free) + Vector2(0.5, 0.5)


## Keep a unit walking toward a footprint-adjacent goal for building b. Re-paths at most every 10 ticks.
static func approach(w: SimWorld, e: Dictionary, b: Dictionary) -> void:
	var wait := int(e.get("nav_wait", 0))
	var need: bool = int(e.get("nav_for", -1)) != int(b.id) or (not e.moving and wait <= 0)
	if need:
		Movement.order_path(w, e, approach_goal(w, e, b))
		e.nav_for = int(b.id)
		e.nav_wait = 10
	elif wait > 0:
		e.nav_wait = wait - 1


## Keep a unit walking toward an arbitrary point keyed by an entity id. Re-paths at most every 10 ticks.
static func approach_point(w: SimWorld, e: Dictionary, key: int, goal: Vector2) -> void:
	var wait := int(e.get("nav_wait", 0))
	var need: bool = int(e.get("nav_for", -1)) != key or (not e.moving and wait <= 0)
	if need:
		Movement.order_path(w, e, goal)
		e.nav_for = key
		e.nav_wait = 10
	elif wait > 0:
		e.nav_wait = wait - 1


static func make_idle(e: Dictionary) -> void:
	e.order = {"type": "idle"}
	e.moving = false
	e.path = []
	e.path_i = 0
	e.nav_for = -1


static func stop_moving(e: Dictionary) -> void:
	e.moving = false
	e.path = []
	e.path_i = 0


# ================================================================ placement
## Returns "" if def_id can be placed with top-left cell `origin` for faction fid, else a sentence.
static func placement_error(w: SimWorld, fid: int, def_id: String, origin: Vector2i) -> String:
	var d := Content.building(def_id)
	if d.is_empty():
		return "Unknown building '%s'." % def_id
	var strike_gate: String = SimWorld.Strike13.gate_place(w, fid, def_id, origin)   # G13 slice 8
	if strike_gate != "":
		return strike_gate
	if d.has("wt7"):  # G7 WTUR7 CR 3637: wall turrets mount only on a facility wall face
		return WallTurret7.placement_error(w, fid, def_id, origin)
	var nm := String(d.get("name", def_id))
	if not bool(d.get("buildable", false)):
		return "%s cannot be constructed." % nm
	if w.factions.has(fid) and d.has("faction") and String(d.faction) != "shared" and String(d.faction) != String(w.factions[fid].faction_def):  # G6: shared defs
		return "%s belongs to another faction." % nm
	var wood_gate: String = SimWorld.Timber12.gate_place(w, fid, def_id, origin)   # G12 timber and farms: land use only; the Field Farm needs half its ground grass or dirt
	if wood_gate != "":
		return wood_gate
	var gate := PData.unavailable_reason(w, fid, d)  # G3b: "Requires Stage 8" / "Requires research: X"
	if gate != "":
		return "%s: %s." % [nm, gate]
	var hq_gate: String = Companies.can_build(w, fid, def_id)  # G6 (ARMY6 CR): one Company HQ per player
	if hq_gate != "":
		return hq_gate + "."
	for req in d.get("requires", []):
		var ok := false
		for b in w.buildings_of(fid, String(req)):
			if b.built:
				ok = true
				break
		if not ok:
			return "Requires a completed %s first." % String(Content.building(String(req)).get("name", req))
	var wh := Foot13.of_def(d)
	for q in [[origin, wh]] + Content.rects(def_id, origin, int(d.get("size", 1))).slice(1).map(func(r): return [r[0], Vector2i(int(r[1]), int(r[1]))]):   # G14: every footprint block of the building
		var ge := _ground_error(w, fid, def_id, d, q[0], q[1])
		if ge != "":
			return ge
	if _field_buildable(def_id, d):
		return ""   # G6 (MECH6a): fieldworks are dug in the field, no base-range rule
	var center := Vector2(origin) + Vector2(wh) * 0.5
	var reach := MAX_BUILD_RANGE + (maxf(float(wh.x) * 0.5 - 2.0, 0.0) if d.has("g14") else 0.0)
	var near := false
	for b in w.buildings_of(fid):
		if center.distance_to(Vector2(b.pos)) <= reach:
			near = true
			break
	if not near and MachineG6.relay_covers(w, fid, center):
		near = true  # G6 (MECH6b CR): a linked m_relay_lattice extends Machine build range
	if not near:
		return "Too far from your base (build within %d tiles of a friendly building)." % int(MAX_BUILD_RANGE)
	return ""


## The ground under one footprint block: map edge, terrain, shore, other buildings, resources, fog.
static func _ground_error(w: SimWorld, fid: int, def_id: String, d: Dictionary, origin: Vector2i, wh: Vector2i) -> String:
	for dy in wh.y:
		for dx in wh.x:
			var c := origin + Vector2i(dx, dy)
			if not w.in_bounds(c):
				return "Outside the map."
	if not bool(d.get("shore", false)):  # G5 (NAVAL CR): shore footprints are part water
		for dy in wh.y:
			for dx in wh.x:
				var c := origin + Vector2i(dx, dy)
				var t := w.terrain_at(c)
				if not Terrain.buildable(t):
					match t:
						Terrain.WATER:
							return "Cannot build on water."
						Terrain.RIDGE:
							return "Cannot build on a ridge."
						Terrain.FOREST:
							return "Cannot build in dense forest."
						Terrain.ROAD, Terrain.BRIDGE, Terrain.FORD:
							return "Cannot build on a road, bridge or ford."
						_:
							return "Terrain is not buildable here."
	if bool(d.get("shore", false)) or d.has("near_water"):
		var se: String = Naval.shore_error(w, def_id, origin)
		if se != "":
			return se
	for b in SimIndex.of(w, "building"):
		if not SimIndex.alive(w, b):
			continue
		if Foot13.overlaps(b, origin, wh):
			return "Blocked by another building."
		for q in Content.rects(String(b.def), b.cell, int(b.size)).slice(1):   # G14
			if Rect2i(q[0], Vector2i(int(q[1]), int(q[1]))).intersects(Rect2i(origin, wh)):
				return "Blocked by another building."
	for r in SimIndex.of(w, "resource"):
		if not SimIndex.alive(w, r):
			continue
		var rc := w.cell_of(r.pos)
		if Rect2i(origin, wh).has_point(rc):
			return "Blocked by a resource deposit."
	var fg = w.fog.get(fid)
	if fg != null:
		var ex: PackedByteArray = fg.explored
		var mw := int(w.map.w)
		for dy in wh.y:
			for dx in wh.x:
				var c := origin + Vector2i(dx, dy)
				if ex[c.y * mw + c.x] == 0:
					return "That area has not been explored yet."
	return ""


## G6 (MECH6a): field_buildable def flag or rules.g6_ground.fieldworks.defs[id].field_buildable.
static func _field_buildable(def_id: String, d: Dictionary) -> bool:
	if d.has("field_buildable"):
		return bool(d.field_buildable)
	return bool(Content.rules().get("g6_ground", {}).get("fieldworks", {}).get("defs", {}).get(def_id, {}).get("field_buildable", false))


# ================================================================ commands
static func _builders(w: SimWorld, cmd: Dictionary) -> Array:
	var out := []
	for raw in cmd.get("unit_ids", []):
		var e = w.entities.get(int(raw))
		if e != null and e.kind == "unit" and bool(Content.unit(e.def).get("can_build", false)):
			out.append(int(raw))
	return out


## Airfield is loaded lazily: a preload from here would be a cycle (ECON-AIRF6 handoff note).
static var _airfield_script = null


static func _airfield():
	if _airfield_script == null:
		_airfield_script = load("res://sim/systems/airfield.gd")
	return _airfield_script


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"build":
			if _builders(w, cmd).is_empty():
				return "Only work crews (engineers) can construct buildings."
			var def_id := String(cmd.get("def", ""))
			var origin := Vector2i(cmd.get("origin", Vector2i(-1, -1)))
			var err := placement_error(w, fid, def_id, origin)
			if err != "":
				return err
			# G10 NEED 164: Coalition forbidden defs (CN / UNDERSTRIKE / human_a_only).
			var tech_b := CoalitionTech10.gate_build(w, fid, def_id)
			if tech_b != "":
				return tech_b
			if cmd.has("facing_i"):  # G6 (AI7-USE CR build_cmd_facing_i): optional runway facing for air fields
				var fi := int(cmd.facing_i)
				if fi < 0 or fi > 3:
					return "Invalid facing."
				var so: String = _airfield().site_ok(w, def_id, origin, fi)
				if so != "":
					return so
			return w.can_afford(fid, w.cost_of(fid, def_id))   # G12 timber: the side's cost
		"assist_build":
			if _builders(w, cmd).is_empty():
				return "Only work crews (engineers) can assist construction."
			var b = w.entities.get(int(cmd.get("target_id", -1)))
			if b == null or b.kind != "building" or int(b.owner) != fid:
				return "That is not one of your buildings."
			if b.built:
				return "That building is already complete."
			return ""
		"cancel_building":
			var b = w.entities.get(int(cmd.building_id))
			if b.built:
				return "That building is already complete."
			return ""
	return "Unknown construction command."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"build":
			var def_id := String(cmd.def)
			var origin := Vector2i(cmd.origin)
			var cost: Dictionary = w.cost_of(fid, def_id)   # G12 timber
			if not w.spend(fid, cost, "build:" + def_id):
				return
			var bid := w.spawn_building(def_id, fid, origin, false)
			var b: Dictionary = w.entities[bid]
			b.paid = {"credits": int(cost.get("credits", 0)), "salvage": int(cost.get("salvage", 0)), "ore": int(cost.get("ore", 0))}
			if int(cost.get("timber", 0)) > 0:
				b.paid.timber = int(cost.timber)   # G12 timber: refunded like the rest
			if cmd.has("facing_i"):
				b.facing_i = int(cmd.facing_i)  # read by Airfield.layout / strip layout; absent = facing 0 (G5)
			w.emit("ConstructionStarted", {"building_id": bid, "def": def_id, "owner": fid})
			_order_builders(w, cmd, bid)
			if instant(w):   # G12 map editor Test Play "Instant build": done at once
				finish_now(w, b)
		"assist_build":
			_order_builders(w, cmd, int(cmd.target_id))
		"cancel_building":
			var b: Dictionary = w.entities[int(cmd.building_id)]
			var paid: Dictionary = b.get("paid", Content.building(b.def).cost)
			var frac_full: bool = float(b.progress) < REFUND_FULL_BELOW
			var refund := {}
			for k in SimWorld.LEDGER_KEYS:
				var amt := int(paid.get(k, 0))
				refund[k] = amt if frac_full else amt / 2
			w.credit(fid, refund, "cancel_building")
			var bid := int(b.id)
			w.destroy(bid, "cancelled", SimWorld.NEUTRAL)
			# destroy() leaves a wreck; a cancelled foundation never existed, so drop it.
			var wreck = w.entities.get(w.next_id - 1)
			if wreck != null and wreck.kind == "wreck" and int(wreck.tick) == w.tick:
				w.entities.erase(w.next_id - 1)


static func _order_builders(w: SimWorld, cmd: Dictionary, building_id: int) -> void:
	var b: Dictionary = w.entities[building_id]
	for id in _builders(w, cmd):
		var e: Dictionary = w.entities[id]
		e.order = {"type": "build", "building_id": building_id}
		e.nav_for = -1
		e.nav_wait = 0
		if footprint_dist(e.pos, b.cell, int(b.size), b) <= BUILD_REACH:
			stop_moving(e)
		else:
			approach(w, e, b)


# ================================================================ tick
## Only can_build units ever hold a "build" order (validate_command), so walk that subset (PERF5).
static func tick(w: SimWorld) -> void:
	for e in Subsets.units(w, Subsets.BUILDER):
		if e.order.type == "build":
			build_step(w, e)


## One tick of e working on its "build" order (also used by Fieldworks for field builders).
static func build_step(w: SimWorld, e: Dictionary) -> void:
	var o: Dictionary = e.order
	var b = w.entities.get(int(o.get("building_id", -1)))
	if b == null or b.kind != "building" or b.built:
		make_idle(e)
		return
	if footprint_dist(e.pos, b.cell, int(b.size), b) <= BUILD_REACH:
		if e.moving:
			stop_moving(e)
		var bp := float(Content.unit(e.def).get("build_power", 1.0))
		var bt := maxf(float(Content.building(b.def).get("build_time", 1)) * w.econ("build_time_mult"), 0.001)  # G3a profile
		var before := float(b.progress)
		var after := 1.0 if instant(w) else minf(1.0, before + bp * SimWorld.DT / bt)   # G12 editor "Instant build": a placed foundation finishes on the first touch
		b.progress = after
		b.hp = minf(float(b.max_hp), float(b.hp) + (after - before) * float(b.max_hp) * 0.9)
		if after >= 1.0 - 0.000001:
			_finish(w, b)
	else:
		approach(w, e, b)


## G12 map editor Test Play "Instant build" (match cfg instant_build). Every system with its own build steps asks this;
## the key is absent in ordinary matches, so they run exactly as before.
static func instant(w: SimWorld) -> bool:
	return w.cfg.has("instant_build") and bool(w.cfg.instant_build)


## Instant build: building b is complete now, at full health.
static func finish_now(w: SimWorld, b: Dictionary) -> void:
	b.hp = float(b.max_hp)
	_finish(w, b)


## Completes building b (the last build step; G12 "Instant build" calls it as soon as the foundation is placed).
static func _finish(w: SimWorld, b: Dictionary) -> void:
	b.progress = 1.0
	b.built = true
	if b.def == Understrike11.ENTRANCE:
		Understrike11.open_first_floor(w, b)
	if float(b.hp) > float(b.max_hp) - 0.01:
		b.hp = float(b.max_hp)   # absorb float rounding when undamaged
	w.factions[int(b.owner)].stats.built += 1
	if w.sys_state.has("blackline14"):
		SimWorld.Blackline14.on_finished(w, b)
	w.emit("ConstructionCompleted", {"building_id": int(b.id), "def": b.def, "owner": int(b.owner)})
