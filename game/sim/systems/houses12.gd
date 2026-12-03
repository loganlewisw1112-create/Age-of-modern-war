extends RefCounted
## G12 slice 8 follow-up: town houses can be entered (docs/g12/MAPS_AND_MODES.md).
## A town house is map decor (map.decor id "town_house", a solid 2 x 2 block). Foot soldiers ordered into one walk to
## it; when the first arrives the house becomes a "Fortified House" building of that side (def s_town_house12, four
## garrison slots) and the soldier goes inside through the ordinary garrison rules: half damage, hidden until it
## fires, fires from the windows, leaves on any other order. More soldiers of that side can follow with the same order
## or the normal Garrison order. The enemy can shoot the house down or clear it room by room (clear_building).
## When the last soldier has left, the building is taken away again and the house is plain decor that either side
## can take. A house that is destroyed while held stays rubble and cannot be entered again.
##
## Command (world.gd COMMANDS):  occupy12 {issuer, unit_ids, cell}   cell = any cell of the house
## State (w.sys_state.houses12, created by the first order, so a match without one hashes as before):
##   {go: [{u, i}] ascending u, held: [{i, bid, o, t}] ascending i, ruined: [i]}   i = index into map.decor
## Events: HouseOccupied {index, cell, building, owner}, HouseLeft {index, cell, owner}, HouseRuined {index, cell}.

const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Garrison = preload("res://sim/systems/garrison.gd")
const HotState = preload("res://sim/hot_state.gd")

const KEY := "houses12"
const DEF := "s_town_house12"
const DECOR := "town_house"
const REACH := 1.3
const GRACE := 40          # ticks an empty held house waits for soldiers still on their way


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Index into map.decor of the house covering `cell`, or -1.
static func house_at(w: SimWorld, cell: Vector2i) -> int:
	var list: Array = w.map.get("decor", [])
	for i in list.size():
		var d: Dictionary = list[i]
		if String(d.get("id", "")) != DECOR:
			continue
		var o := Vector2i(d.cell)
		var sz := Vector2i(d.get("size", Vector2i(2, 2)))
		if cell.x >= o.x and cell.y >= o.y and cell.x < o.x + sz.x and cell.y < o.y + sz.y:
			return i
	return -1


static func _cell_of(cmd: Dictionary) -> Vector2i:
	var c = cmd.get("cell", [-1, -1])
	if c is Vector2i:
		return c
	if c is Array and (c as Array).size() >= 2:
		return Vector2i(int(c[0]), int(c[1]))
	return Vector2i(-1, -1)


static func _held(w: SimWorld, i: int):
	if not on(w):
		return null
	for h in w.sys_state[KEY].held:
		if int(h.i) == i:
			return h
	return null


## The building standing in for house i while it is held, or null.
static func building_of(w: SimWorld, i: int):
	var h = _held(w, i)
	return w.entities.get(int(h.bid)) if h != null else null


## -1 = nobody, else the side holding house i.
static func holder(w: SimWorld, i: int) -> int:
	var h = _held(w, i)
	return int(h.o) if h != null else -1


static func ruined(w: SimWorld, i: int) -> bool:
	return on(w) and (w.sys_state[KEY].ruined as Array).has(i)


static func _entrants(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	for raw in cmd.get("unit_ids", []):
		var e = w.entities.get(int(raw))
		if e != null and e.kind == "unit" and int(e.owner) == int(cmd.get("issuer", -2)) and Garrison.admits(DEF, String(e.def)):
			out.append(e)
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if String(cmd.get("type", "")) != "occupy12":
		return "Unknown house command."
	var i := house_at(w, _cell_of(cmd))
	if i < 0:
		return "Click a town house."
	if ruined(w, i):
		return "That house is rubble."
	var who := holder(w, i)
	if who >= 0 and who != int(cmd.get("issuer", -2)):
		return "The enemy holds that house. Clear it first."
	if _entrants(w, cmd).is_empty():
		return "Only infantry squads can go into a house."
	if who >= 0:
		var b = building_of(w, i)
		if b != null and Garrison.free_slots(w, b) <= 0:
			return "The house is full."
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var i := house_at(w, _cell_of(cmd))
	if i < 0:
		return
	if not on(w):
		w.sys_state[KEY] = {"go": [], "held": [], "ruined": []}
	var st: Dictionary = w.sys_state[KEY]
	var d: Dictionary = w.map.decor[i]
	var o := Vector2i(d.cell)
	var size := int(Vector2i(d.get("size", Vector2i(2, 2))).x)
	for e in _entrants(w, cmd):
		if e.has("garrisoned_in"):
			Garrison._leave(w, e, "regarrison")
		var best := Vector2(o) + Vector2(size, size) * 0.5
		var bd := INF
		for c in Construction.ring_cells(o, size, 1):
			var p := Vector2(c) + Vector2(0.5, 0.5)
			if Movement.is_passable(w, c, "foot") and p.distance_to(e.pos) < bd:
				bd = p.distance_to(e.pos)
				best = p
		e.erase("patrol")
		e.erase("guard")
		e.target = -1
		e.order = {"type": "move", "target": best, "h12": i}
		if not Movement.order_path(w, e, best):
			e.order = {"type": "idle"}
			continue
		HotState.touch(w, int(e.id))
		var have := false
		for g in st.go:
			if int(g.u) == int(e.id):
				g.i = i
				have = true
		if not have:
			st.go.append({"u": int(e.id), "i": i})
	st.go.sort_custom(func(a, b): return int(a.u) < int(b.u))


## Any other order to a soldier on the way to a house ends the walk there (world.gd, after every applied command).
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	if String(cmd.get("type", "")) == "occupy12" or (w.sys_state[KEY].go as Array).is_empty():
		return
	var ids := {}
	for raw in cmd.get("unit_ids", []):
		ids[int(raw)] = true
	if cmd.has("unit_id"):
		ids[int(cmd.unit_id)] = true
	if ids.is_empty():
		return
	var still: Array = []
	for g in w.sys_state[KEY].go:
		if not ids.has(int(g.u)):
			still.append(g)
	w.sys_state[KEY].go = still


static func on_tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if not (st.go as Array).is_empty():
		var still: Array = []
		for g in st.go:
			var e = w.entities.get(int(g.u))
			if e == null:
				continue
			if _arrive(w, st, e, int(g.i)):
				still.append(g)
		st.go = still
	if (st.held as Array).is_empty():
		return
	var keep: Array = []
	for h in st.held:
		var b = w.entities.get(int(h.bid))
		var d: Dictionary = w.map.decor[int(h.i)]
		if b == null or b.kind != "building" or String(b.def) != DEF:
			st.ruined.append(int(h.i))
			st.ruined.sort()
			w.emit("HouseRuined", {"index": int(h.i), "cell": Vector2i(d.cell)})
			continue
		var coming := false
		for g in st.go:
			if int(g.i) == int(h.i):
				coming = true
		if Garrison.occupants(w, int(h.bid)).is_empty() and not coming and w.tick - int(h.t) > GRACE and not _being_cleared(w, int(h.bid)):
			w.entities.erase(int(h.bid))
			Movement.on_footprint_changed(w, Vector2i(b.cell), int(b.size), false)
			w.cache.erase("sim_index")
			w.cache.erase("unit_subsets")
			w.emit("EntityRemoved", {"id": int(h.bid), "kind": "building", "def": DEF, "owner": int(h.o), "pos": b.pos})
			w.emit("HouseLeft", {"index": int(h.i), "cell": Vector2i(d.cell), "owner": int(h.o)})
			continue
		keep.append(h)
	st.held = keep


static func _being_cleared(w: SimWorld, bid: int) -> bool:
	for c in (w.sys_state.get("garrison", {}) as Dictionary).get("clears", []):
		if int(c.bid) == bid:
			return true
	return false


## One step of a soldier on the way to house i. True while still on the way.
static func _arrive(w: SimWorld, st: Dictionary, e: Dictionary, i: int) -> bool:
	var d: Dictionary = w.map.decor[i]
	var o := Vector2i(d.cell)
	var size := int(Vector2i(d.get("size", Vector2i(2, 2))).x)
	if Construction.footprint_dist(e.pos, o, size) > REACH:
		if bool(e.moving):
			return true
		Construction.make_idle(e)     # could not get there
		return false
	if (st.ruined as Array).has(i):
		Construction.make_idle(e)
		return false
	var h = _held(w, i)
	if h == null:
		var bid := w.spawn_building(DEF, int(e.owner), o, true)
		if bid < 0:
			Construction.make_idle(e)
			return false
		h = {"i": i, "bid": bid, "o": int(e.owner), "t": int(w.tick)}
		st.held.append(h)
		st.held.sort_custom(func(a, b): return int(a.i) < int(b.i))
		w.emit("HouseOccupied", {"index": i, "cell": o, "building": bid, "owner": int(e.owner)})
	if int(h.o) != int(e.owner):
		Construction.make_idle(e)     # the other side got there first
		return false
	Construction.make_idle(e)
	if Garrison.place_inside(w, int(h.bid), int(e.id)) == "":
		h.t = int(w.tick)
	return false


## Lines for a house building's info card.
static func info(w: SimWorld, b: Dictionary) -> Array:
	if String(b.get("def", "")) != DEF:
		return []
	return ["Held town house: %d of %d inside. It is given up when the last soldier leaves." % [
		Garrison.occupants(w, int(b.id)).size(), Garrison.cap_of(b)]]
