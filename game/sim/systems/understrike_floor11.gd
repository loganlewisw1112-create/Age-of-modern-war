extends RefCounted
## G11.1 UNDERSTRIKE floor map: where bunker units stand on each floor, how they move, and what the player sees of a raid.
## Layered on the G11 bunker model (understrike11.gd), which stays authoritative for floors, modules, the surface lift,
## stair marches and raid resolution. This system adds, all deterministic and saved with the entrance:
##   unit.ufp        floor-local position (tiles) of every parked vehicle and stationed soldier
##   unit.uorder     {type: move | attack_move | hold, floor_id, target, path, phase, stair}
##   unit.ufacing    facing (radians) for the renderer; unit.ufire = tick of the last shot (muzzle flash)
##   floor.raiders   visible raiders [{id, pos, facing}] mirroring the G11 raid strength
##   unit.ustair     {to, at, rear}: on a stairway between two floors (one hop at a time)
##   floor.rear_stair  {remaining_ticks}: a second stairway from this floor to the next one down
##   floor.lockdown  the module room's blast doors are sealed (manual, or automatic with a Security module)
##   entrance.understrike_transfer  {unit_ids, from, to, ticks}: units riding the lift between floors
##   entrance.understrike_transfer_queue  [{id, from, to}]: waiting for the lift (two vehicles + eight infantry a trip)
## Floor layout constants are shared with the renderer (presentation/view/under_floor_view.gd).

const U = preload("res://sim/systems/understrike11.gd")
const Movement = preload("res://sim/systems/movement.gd")

const W := 20
const D := 14
const LIFT := Rect2i(1, 1, 4, 4)
const STAIRS := Rect2i(1, 9, 2, 3)
const REAR := Rect2i(17, 2, 2, 3)
const ROOM := Rect2i(7, 7, 13, 7)
const DOOR_X := 11
const DOOR_Y := 9
const BAYS := [Vector2(8.5, 2.6), Vector2(12.5, 2.6)]
const LIFT_LANDING := Vector2(5.6, 3.0)     # where vehicles wait for / leave the lift
const STAIR_LANDING := Vector2(3.5, 10.5)   # foot of the main stairwell
const REAR_LANDING := Vector2(16.4, 3.5)    # foot of the rear stairway
const RAID_ENTRY := Vector2(6.2, 4.2)       # raiders come off the lift landing
const STAIR_COST := {"credits": 120, "ore": 30}
const STAIR_TICKS := 120
const TRANSFER_TICKS := 60                  # per floor travelled
const LIFT_VEHICLES := 2
const LIFT_INFANTRY := 8                    # two four-person squads
const SIGHT := 7.0
const ENGAGE := 3.2
const FIRE_EVERY := 12

## Module props that block movement (footprint origin, size), per module type. Kept in step with the renderer layouts.
const BLOCKERS := {
	"workshop": [[8.2, 7.3, 2, 1], [15.2, 7.3, 2, 1], [18.6, 8.0, 1, 2], [18.6, 10.6, 1, 2]],
	"storage": [[8.0, 8.0, 3, 1], [8.0, 10.0, 3, 1], [8.0, 12.0, 3, 1], [13.0, 8.0, 3, 1], [13.0, 10.0, 3, 1]],
	"barracks": [[8.0, 7.6, 1, 2], [9.6, 7.6, 1, 2], [11.2, 7.6, 1, 2], [13.4, 7.6, 1, 2], [15.0, 7.6, 1, 2], [17.2, 7.4, 2, 1]],
	"power": [[8.0, 7.8, 3, 2], [8.0, 10.9, 3, 2], [12.6, 9.0, 2, 2], [16.4, 7.6, 2, 1], [16.4, 9.2, 2, 1], [16.4, 10.8, 2, 1]],
	"air": [[8.0, 8.4, 3, 3], [12.4, 8.4, 3, 3], [17.2, 7.6, 2, 1], [17.2, 9.4, 2, 1]],
	"security": [[8.4, 8.0, 3, 1], [13.0, 7.4, 2, 1], [13.6, 11.0, 3, 1]],
}


# ---------------------------------------------------------------- lookups
static func bunker_units(entrance: Dictionary) -> Array:
	var out: Array = []
	for floor in entrance.get("understrike_floors", []):
		out.append_array(floor.get("vehicles", []))
	out.append_array(U.bunked_infantry(entrance))
	return out


static func find_unit(entrance: Dictionary, id: int) -> Dictionary:
	for u in bunker_units(entrance):
		if int(u.id) == id:
			return u
	return {}


static func floor_of(entrance: Dictionary, unit: Dictionary) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if (floor.get("vehicles", []) as Array).has(unit):
			return floor
	if U.bunked_infantry(entrance).has(unit):
		return U._floor(entrance, U.infantry_floor(entrance, unit))
	return {}


static func floor_index(entrance: Dictionary, floor_id: int) -> int:
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			return i
	return -1


static func is_vehicle(entrance: Dictionary, unit: Dictionary) -> bool:
	return not U.bunked_infantry(entrance).has(unit)


static func rear_stair_ready(floor: Dictionary) -> bool:
	return floor.has("rear_stair") and int(floor.rear_stair.get("remaining_ticks", 1)) == 0


## A rear stairway links floor i and i + 1 when floor i has a finished one.
static func rear_link(entrance: Dictionary, a: int, b: int) -> bool:
	var floors: Array = entrance.get("understrike_floors", [])
	var top := mini(a, b)
	return top >= 0 and top < floors.size() - 1 and absi(a - b) == 1 and rear_stair_ready(floors[top])


# ---------------------------------------------------------------- walkable grid
static func _blocked_cells(floor: Dictionary) -> Dictionary:
	var out := {}
	for y in range(LIFT.position.y, LIFT.end.y):
		for x in range(LIFT.position.x, LIFT.end.x):
			out[Vector2i(x, y)] = true
	for y in range(STAIRS.position.y, STAIRS.end.y):
		for x in range(STAIRS.position.x, STAIRS.end.x):
			out[Vector2i(x, y)] = true
	if floor.has("rear_stair"):
		for y in range(REAR.position.y, REAR.end.y):
			for x in range(REAR.position.x, REAR.end.x):
				out[Vector2i(x, y)] = true
	var room: Dictionary = floor.get("room", {})
	if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0:
		for b in BLOCKERS.get(String(room.type), []):
			for y in range(int(floorf(float(b[1]))), int(ceilf(float(b[1]) + int(b[3])))):
				for x in range(int(floorf(float(b[0]))), int(ceilf(float(b[0]) + int(b[2])))):
					out[Vector2i(x, y)] = true
	return out


## Partitions: the room's y = 7 wall (door at x 11-12) and x = 7 wall (door at y 9-10).
## `lk`: the blast doors are sealed, so the two door gaps are closed too.
static func _edge_open(a: Vector2i, b: Vector2i, lk := false) -> bool:
	if (a.y < ROOM.position.y) != (b.y < ROOM.position.y):
		var x := maxi(a.x, b.x)
		if x >= ROOM.position.x and (lk or (x != DOOR_X and x != DOOR_X + 1)):
			return false
	if (a.x < ROOM.position.x) != (b.x < ROOM.position.x):
		var y := maxi(a.y, b.y)
		if y >= ROOM.position.y and (lk or (y != DOOR_Y and y != DOOR_Y + 1)):
			return false
	return true


static func in_room(p: Vector2) -> bool:
	return p.x >= ROOM.position.x and p.y >= ROOM.position.y


static func locked(floor: Dictionary) -> bool:
	return bool(floor.get("lockdown", false))


## Player units a lockdown of this floor seals inside the module room.
static func sealed_units(entrance: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	for unit in (floor.get("vehicles", []) as Array) + U.infantry_on_floor(entrance, int(floor.id)):
		if unit.has("ufp") and in_room(unit.ufp) and not unit.has("ustair"):
			out.append(unit)
	return out


static func walkable(floor: Dictionary, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < D and not _blocked_cells(floor).has(c)


## Breadth-first path over tile cells (8-neighbour, no corner cutting). Returns waypoints (cell centres) ending at
## `to`, or [] when unreachable. Deterministic: fixed neighbour order.
static func find_path(floor: Dictionary, from: Vector2, to: Vector2) -> Array:
	var blocked := _blocked_cells(floor)
	var lk := locked(floor)
	var start := Vector2i(clampi(floori(from.x), 0, W - 1), clampi(floori(from.y), 0, D - 1))
	var goal := Vector2i(clampi(floori(to.x), 0, W - 1), clampi(floori(to.y), 0, D - 1))
	if blocked.has(goal):
		goal = _nearest_open(blocked, goal)
		to = Vector2(goal) + Vector2(0.5, 0.5)
	if start == goal:
		return [to]
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var prev := {start: start}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		if c == goal:
			break
		for d in dirs:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= W or n.y >= D or prev.has(n) or blocked.has(n):
				continue
			if d.x != 0 and d.y != 0:
				var a := c + Vector2i(d.x, 0)
				var b := c + Vector2i(0, d.y)
				if blocked.has(a) or blocked.has(b) or not _edge_open(c, a, lk) or not _edge_open(c, b, lk) \
						or not _edge_open(a, n, lk) or not _edge_open(b, n, lk):
					continue
			elif not _edge_open(c, n, lk):
				continue
			prev[n] = c
			queue.append(n)
	if not prev.has(goal):
		return []
	var cells: Array = []
	var cur := goal
	while cur != start:
		cells.push_front(cur)
		cur = prev[cur]
	var out: Array = []
	for i in cells.size() - 1:
		out.append(Vector2(cells[i]) + Vector2(0.5, 0.5))
	out.append(to)
	return out


static func _nearest_open(blocked: Dictionary, c: Vector2i) -> Vector2i:
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if n.x >= 0 and n.y >= 0 and n.x < W and n.y < D and not blocked.has(n):
					return n
	return c


# ---------------------------------------------------------------- default positions
static func _home(entrance: Dictionary, floor: Dictionary, unit: Dictionary, index: int) -> Vector2:
	if is_vehicle(entrance, unit):
		var i: int = (floor.get("vehicles", []) as Array).find(unit)
		return BAYS[maxi(0, i) % BAYS.size()] + Vector2(0, float(maxi(0, i) / BAYS.size()) * 1.2)
	var room: Dictionary = floor.get("room", {})
	if room.get("type", "") == "barracks" and int(room.get("remaining_ticks", 0)) == 0:
		return Vector2(8.6 + (index % 8) * 1.1, 10.2 + float(index / 8) * 0.9)
	return Vector2(3.2 + (index % 3) * 0.7, 6.4 + float(index / 3) * 0.75)


static func _ensure_positions(entrance: Dictionary) -> void:
	for floor in entrance.get("understrike_floors", []):
		var fid := int(floor.id)
		var i := 0
		for unit in floor.get("vehicles", []):
			if not unit.has("ufp") or int(unit.get("ufloor", fid)) != fid:
				unit.ufp = _home(entrance, floor, unit, i)
				unit.ufloor = fid
			i += 1
		var j := 0
		for unit in U.infantry_on_floor(entrance, fid):
			if not unit.has("ufp"):
				unit.ufp = _home(entrance, floor, unit, j)
				unit.ufloor = fid
			elif int(unit.get("ufloor", fid)) != fid:   # arrived by a G11 stair march
				unit.ufp = _landing(unit, "main")
				unit.ufloor = fid
			j += 1


## Where a unit steps off the main stairs, the rear stairway or the lift (spread a little by id).
static func _landing(unit: Dictionary, route: String) -> Vector2:
	var k := int(unit.id)
	match route:
		"rear": return REAR_LANDING + Vector2(-(k % 3) * 0.4, (k % 2) * 0.4)
		"lift": return LIFT_LANDING + Vector2((k % 3) * 0.4, (k % 2) * 0.5)
	return STAIR_LANDING + Vector2((k % 3) * 0.4, (k % 2) * 0.4)


# ---------------------------------------------------------------- commands
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var entrance: Dictionary = w.entities.get(int(cmd.get("building_id", -1)), {})
	if entrance.get("def") != U.ENTRANCE or int(entrance.get("owner", -1)) != fid:
		return "Select a bunker entrance you control."
	var floors: Array = entrance.get("understrike_floors", [])
	if floors.is_empty():
		return "Finish the bunker entrance first."
	if cmd.type == "understrike_build_stairway":
		var floor := U._floor(entrance, int(cmd.get("floor_id", -1)))
		var index := floor_index(entrance, int(cmd.get("floor_id", -1)))
		if floor.is_empty():
			return "Select an excavated floor."
		if index >= floors.size() - 1:
			return "Excavate the floor below first: the rear stairway leads down to it."
		if floor.has("rear_stair"):
			return "This floor already has a rear stairway." if rear_stair_ready(floor) else "Crews are already building the rear stairway."
		if not U.sector_operational(floor) or floor.has("raid"):
			return "Secure this sector before building."
		return w.can_afford(fid, STAIR_COST)
	if cmd.type == "understrike_lockdown":
		var floor := U._floor(entrance, int(cmd.get("floor_id", -1)))
		if floor.is_empty():
			return "Select an excavated floor."
		if not U.bunker_has_power(w, entrance):
			return "Restore bunker power to operate the blast doors."
		return ""
	if cmd.type == "understrike_prioritize_lift":
		var waiting: Array = entrance.get("understrike_transfer_queue", [])
		var picked: Array = cmd.get("bunker_unit_ids", [])
		if not waiting.any(func(q): return picked.has(int(q.id))):
			return "Select units that are waiting for the lift."
		return ""
	# understrike_order
	var ids: Array = cmd.get("bunker_unit_ids", [])
	if ids.is_empty():
		return "Select units in the bunker."
	var dest := U._floor(entrance, int(cmd.get("floor_id", -1)))
	var order := String(cmd.get("order", "move"))
	if not order in ["move", "attack_move", "hold", "stop"]:
		return "Unknown order."
	if order in ["move", "attack_move"] and dest.is_empty():
		return "Choose a destination on an excavated floor."
	var incoming := 0
	for id in ids:
		var unit := find_unit(entrance, int(id))
		if unit.is_empty():
			return "Those units are no longer in the bunker."
		if order in ["move", "attack_move"] and is_vehicle(entrance, unit) and floor_of(entrance, unit) != dest:
			incoming += 1
	if incoming > 0:
		var free := 2 - (dest.get("vehicles", []) as Array).size()
		if incoming > free:
			return "B%d has %d free vehicle bay%s." % [floor_index(entrance, int(dest.id)) + 1, maxi(0, free), "" if free == 1 else "s"]
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(cmd.building_id)]
	_ensure_positions(entrance)
	if cmd.type == "understrike_build_stairway":
		var floor := U._floor(entrance, int(cmd.floor_id))
		if w.spend(int(cmd.issuer), STAIR_COST, "understrike_stairway"):
			floor.rear_stair = {"remaining_ticks": STAIR_TICKS}
			U._track(w, entrance)
			w.emit("UnderstrikeStairwayStarted", {"building_id": entrance.id, "floor_id": floor.id})
		return
	if cmd.type == "understrike_lockdown":
		var floor := U._floor(entrance, int(cmd.floor_id))
		floor.lockdown = not locked(floor)
		floor.erase("lock_auto")   # a manual choice overrides the automatic lockdown for this raid
		if not bool(floor.lockdown):
			floor.erase("lockdown")
		w.emit("UnderstrikeLockdown", {"building_id": entrance.id, "floor_id": floor.id, "locked": locked(floor), "auto": false})
		return
	if cmd.type == "understrike_prioritize_lift":
		var queue: Array = entrance.get("understrike_transfer_queue", [])
		var picked: Array = cmd.bunker_unit_ids
		var front := queue.filter(func(q): return picked.has(int(q.id)))
		var rest := queue.filter(func(q): return not picked.has(int(q.id)))
		entrance.understrike_transfer_queue = front + rest
		w.emit("UnderstrikeLiftPrioritized", {"building_id": entrance.id, "count": front.size()})
		return
	var order := String(cmd.get("order", "move"))
	var ids: Array = cmd.bunker_unit_ids.duplicate()
	ids.sort()
	var target := Vector2(float(cmd.get("target_x", 10.0)), float(cmd.get("target_y", 6.0)))
	var slot := 0
	for id in ids:
		var unit := find_unit(entrance, int(id))
		if unit.is_empty() or unit.has("understrike_march"):
			continue
		_dequeue(entrance, int(unit.id))
		match order:
			"stop":
				unit.erase("uorder")
			"hold":
				unit.uorder = {"type": "hold"}
			_:
				# spread the group around the destination (rows of four, 0.8 tile apart)
				var offset := Vector2((slot % 4) * 0.8 - 1.2, float(slot / 4) * 0.8)
				slot += 1
				unit.uorder = {"type": order, "floor_id": int(cmd.floor_id), "target": target + offset,
					"path": [], "phase": "plan"}
	U._track(w, entrance)
	w.emit("UnderstrikeOrder", {"building_id": entrance.id, "order": order, "count": ids.size(), "floor_id": int(cmd.get("floor_id", -1))})


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld) -> void:
	var ids: Array = w.sys_state.get(U.SECTORS, {}).keys()
	ids.sort()
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.get("def") != U.ENTRANCE or entrance.get("understrike_floors", []).is_empty():
			continue
		_ensure_positions(entrance)
		var powered := U.bunker_has_power(w, entrance)
		for floor in entrance.understrike_floors:
			if floor.has("rear_stair") and powered and int(floor.rear_stair.remaining_ticks) > 0:
				floor.rear_stair.remaining_ticks = int(floor.rear_stair.remaining_ticks) - 1
				if int(floor.rear_stair.remaining_ticks) == 0:
					w.emit("UnderstrikeStairwayOpened", {"building_id": entrance.id, "floor_id": floor.id})
			_tick_lockdown(w, entrance, floor, powered)
			_tick_raiders(w, floor)
		_tick_transfer(w, entrance)
		for unit in bunker_units(entrance):
			_tick_unit(w, entrance, unit)


## Automatic lockdown: with a Security module online the blast doors seal when a raid reaches the floor and reopen
## when it is secure. A manual toggle during the raid overrides it until the next raid.
static func _tick_lockdown(w: SimWorld, entrance: Dictionary, floor: Dictionary, powered: bool) -> void:
	var hostile := floor.has("raid") or floor.has("occupied_by")
	if hostile and not floor.has("lock_seen"):
		floor.lock_seen = true
		if powered and not locked(floor) and U.room_online(entrance, "security"):
			floor.lockdown = true
			floor.lock_auto = true
			w.emit("UnderstrikeLockdown", {"building_id": entrance.id, "floor_id": floor.id, "locked": true, "auto": true})
	elif not hostile and floor.has("lock_seen"):
		floor.erase("lock_seen")
		if floor.has("lock_auto"):
			floor.erase("lock_auto")
			floor.erase("lockdown")
			w.emit("UnderstrikeLockdown", {"building_id": entrance.id, "floor_id": floor.id, "locked": false, "auto": true})


static func _tick_raiders(w: SimWorld, floor: Dictionary) -> void:
	var raid: Dictionary = floor.get("raid", {})
	var hostile := not raid.is_empty() or floor.has("occupied_by")
	if not hostile:
		floor.erase("raiders")
		return
	var strength := clampi(int(raid.get("strength", floor.get("occupation_strength", 2))), 1, 8)
	if not floor.has("raiders"):
		floor.raiders = []
	var raiders: Array = floor.raiders
	while raiders.size() > strength:
		raiders.pop_back()
	while raiders.size() < strength:
		var i := raiders.size()
		raiders.append({"id": -1000 - i, "pos": RAID_ENTRY + Vector2((i % 3) * 0.7, float(i / 3) * 0.7), "facing": PI * 1.25})
	# raiders push from the landing toward the module door as pressure builds; occupiers hold the room
	var push := clampf(float(raid.get("pressure", 0)) / 16.0, 0.0, 1.0)
	var goal := RAID_ENTRY.lerp(Vector2(10.5, 6.2), push)
	if floor.has("occupied_by"):
		goal = Vector2(10.5, 6.2) if locked(floor) else Vector2(11.8, 8.5)   # sealed doors keep them out of the room
	for i in raiders.size():
		var r: Dictionary = raiders[i]
		var want: Vector2 = goal + Vector2((i % 3) * 0.7 - 0.7, float(i / 3) * 0.7)
		var p: Vector2 = r.pos
		var step := want - p
		if step.length() > 0.05:
			r.pos = p + step.limit_length(0.06)
			r.facing = step.angle()


static func _tick_unit(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> void:
	var floor := floor_of(entrance, unit)
	if floor.is_empty():
		return
	var order: Dictionary = unit.get("uorder", {})
	if unit.has("ustair"):
		_tick_stair(w, unit, order)
		return
	if String(order.get("phase", "")) == "lift":
		return   # waiting for or riding the lift (_tick_transfer)
	var speed := float(Content.unit(String(unit.def)).get("speed", 2.0)) * SimWorld.DT
	# local defense: defend on contact (not while marching or holding still for a move)
	var raiders: Array = floor.get("raiders", [])
	var threat := _nearest(raiders, unit.ufp)
	var engaged := false
	if not threat.is_empty() and String(order.get("type", "")) != "move":
		var dist: float = (threat.pos as Vector2).distance_to(unit.ufp)
		if dist <= ENGAGE + 1.5:
			engaged = true
			unit.ufacing = ((threat.pos as Vector2) - unit.ufp).angle()
			if w.tick % FIRE_EVERY == int(unit.id) % FIRE_EVERY:
				unit.ufire = w.tick
		elif dist <= SIGHT and String(order.get("type", "")) != "hold" and not unit.has("understrike_march") \
				and (order.is_empty() or int(order.get("floor_id", floor.id)) == int(floor.id)):
			var to: Vector2 = (threat.pos as Vector2).move_toward(unit.ufp, ENGAGE)
			_step_toward(floor, unit, to, speed)
			return
	if engaged or order.is_empty() or String(order.type) == "hold":
		return
	_follow(w, entrance, floor, unit, order, speed)


static func _nearest(list: Array, p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for r in list:
		var d: float = (r.pos as Vector2).distance_to(p)
		if d < bd:
			bd = d
			best = r
	return best


## Direct step for short engagement moves (no path): stop at walls.
static func _step_toward(floor: Dictionary, unit: Dictionary, to: Vector2, speed: float) -> void:
	var p: Vector2 = unit.ufp
	var n := p.move_toward(to, speed)
	if walkable(floor, Vector2i(floori(n.x), floori(n.y))) and _edge_open(Vector2i(floori(p.x), floori(p.y)), Vector2i(floori(n.x), floori(n.y)), locked(floor)):
		unit.ufacing = (to - p).angle()
		unit.ufp = n


## The stairway an infantry unit takes for its next hop from floor `here` toward `there`:
##   main  the next floor is clear, or it is the destination and there is no other way in (fight in, as in G11)
##   rear  the next floor is contested and a rear stairway links to it
##   lift  a contested floor lies in between with no rear stairway: ride the lift straight to the destination
##   ""    no route (lift unpowered or the destination sector is lost): hold at the last safe position
static func stair_route(w: SimWorld, entrance: Dictionary, here: int, there: int) -> String:
	var floors: Array = entrance.understrike_floors
	var ni := here + signi(there - here)
	var next: Dictionary = floors[ni]
	if not (next.has("raid") or next.has("occupied_by")):
		return "main"
	if rear_link(entrance, here, ni):
		return "rear"
	if ni == there:
		return "main"
	if U.bunker_has_power(w, entrance) and U.sector_operational(floors[there]):
		return "lift"
	return ""


static func _tick_stair(w: SimWorld, unit: Dictionary, order: Dictionary) -> void:
	var st: Dictionary = unit.ustair
	if w.tick < int(st.at):
		return
	unit.understrike_floor_id = int(st.to)
	unit.ufloor = int(st.to)
	unit.ufp = _landing(unit, "rear" if bool(st.rear) else "main")
	unit.erase("ustair")
	if not order.is_empty():
		order.phase = "plan"


static func _follow(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, order: Dictionary, speed: float) -> void:
	if unit.has("understrike_march"):
		return   # a G11 card march owns the unit until it arrives
	var here := floor_index(entrance, int(floor.id))
	var there := floor_index(entrance, int(order.floor_id))
	if there < 0:
		unit.erase("uorder")
		return
	if order.phase == "blocked" and w.tick % 20 != int(unit.id) % 20:
		return   # re-check a blocked route once a second
	if here != there:
		# leave this floor: vehicles by the lift, infantry by a stairway (or the lift past a contested floor)
		var route := "lift" if is_vehicle(entrance, unit) else stair_route(w, entrance, here, there)
		if route == "":
			order.phase = "blocked"
			return
		if order.phase != "exit" or String(order.get("route", "")) != route:
			var exit: Vector2 = {"lift": LIFT_LANDING, "rear": REAR_LANDING, "main": STAIR_LANDING}[route]
			order.path = find_path(floor, unit.ufp, exit)
			order.route = route
			order.phase = "exit"
			if (order.path as Array).is_empty():
				order.phase = "blocked"   # sealed in by a lockdown
				return
		if _walk(unit, order, speed):
			if route == "lift":
				_queue_transfer(entrance, unit, int(floor.id), int(order.floor_id))
				order.phase = "lift"
			else:
				var next: Dictionary = entrance.understrike_floors[here + signi(there - here)]
				unit.ustair = {"to": int(next.id), "at": w.tick + U.INFANTRY_STAIR_TICKS, "rear": route == "rear"}
				order.stair = route
				order.phase = "stairs"
				U._track(w, entrance)
		return
	if order.phase != "final":
		order.path = find_path(floor, unit.ufp, order.target)
		order.phase = "final"
		if (order.path as Array).is_empty():
			unit.erase("uorder")   # no route: hold at the last safe position
			return
	if _walk(unit, order, speed):
		unit.erase("uorder")


## Advance along order.path; true when the last waypoint is reached.
static func _walk(unit: Dictionary, order: Dictionary, speed: float) -> bool:
	var path: Array = order.get("path", [])
	var budget := speed
	while not path.is_empty() and budget > 0.0:
		var p: Vector2 = unit.ufp
		var wp: Vector2 = path[0]
		var d := p.distance_to(wp)
		if d > 0.001:
			unit.ufacing = (wp - p).angle()
		if d <= budget:
			unit.ufp = wp
			budget -= d
			path.pop_front()
		else:
			unit.ufp = p.move_toward(wp, budget)
			budget = 0.0
	return path.is_empty()


# ---------------------------------------------------------------- lift transfers between floors
static func lift_busy(entrance: Dictionary) -> bool:
	return entrance.has("understrike_lift") or entrance.has("understrike_transfer")


static func _queue_transfer(entrance: Dictionary, unit: Dictionary, from_floor: int, to_floor: int) -> void:
	if not entrance.has("understrike_transfer_queue"):
		entrance.understrike_transfer_queue = []
	(entrance.understrike_transfer_queue as Array).append({"id": int(unit.id), "from": from_floor, "to": to_floor})


static func _dequeue(entrance: Dictionary, id: int) -> void:
	var queue: Array = entrance.get("understrike_transfer_queue", [])
	for q in queue.duplicate():
		if int(q.id) == id:
			queue.erase(q)
	if queue.is_empty():
		entrance.erase("understrike_transfer_queue")


static func waiting_for_lift(entrance: Dictionary, id: int) -> bool:
	return (entrance.get("understrike_transfer_queue", []) as Array).any(func(q): return int(q.id) == id)


static func _tick_transfer(w: SimWorld, entrance: Dictionary) -> void:
	var t: Dictionary = entrance.get("understrike_transfer", {})
	if t.is_empty():
		var queue: Array = entrance.get("understrike_transfer_queue", [])
		if queue.is_empty() or entrance.has("understrike_lift") or not U.bunker_has_power(w, entrance):
			return
		# one trip: everything waiting on the first group's floor for the same destination, up to two vehicles
		# (and the destination's free bays) plus eight infantry; the rest stays queued for the next trip
		var first: Dictionary = queue[0]
		var dest := U._floor(entrance, int(first.to))
		if dest.is_empty():
			queue.pop_front()
			return
		if not U.sector_operational(dest):
			return   # the destination sector is lost: hold until it is restored
		var free := LIFT_VEHICLES - (dest.get("vehicles", []) as Array).size()
		var vehicles := 0
		var infantry := 0
		var board: Array = []
		for q in queue.duplicate():
			if int(q.to) != int(first.to) or int(q.from) != int(first.from):
				continue
			var unit := find_unit(entrance, int(q.id))
			if unit.is_empty():
				queue.erase(q)
				continue
			if is_vehicle(entrance, unit):
				if vehicles >= mini(LIFT_VEHICLES, free):
					continue
				vehicles += 1
			else:
				if infantry >= LIFT_INFANTRY:
					continue
				infantry += 1
			board.append(int(q.id))
			queue.erase(q)
		if board.is_empty():   # no bay free at the destination: let the next group go first
			queue.erase(first)
			queue.append(first)
			return
		if queue.is_empty():
			entrance.erase("understrike_transfer_queue")
		var hops := maxi(1, absi(floor_index(entrance, int(first.to)) - floor_index(entrance, int(first.from))))
		entrance.understrike_transfer = {"unit_ids": board, "from": int(first.from), "to": int(first.to),
			"ticks": TRANSFER_TICKS * hops, "total": TRANSFER_TICKS * hops}
		U._track(w, entrance)
		return
	if not U.bunker_has_power(w, entrance):
		return   # the cabin waits for power
	t.ticks = maxi(0, int(t.ticks) - 1)
	if int(t.ticks) > 0:
		return
	var dest := U._floor(entrance, int(t.to))
	if not dest.is_empty() and not U.sector_operational(dest):
		return   # hold at the landing until the sector is restored
	for id in t.unit_ids:
		var unit := find_unit(entrance, int(id))
		var src := floor_of(entrance, unit)
		if unit.is_empty() or src.is_empty() or dest.is_empty():
			continue
		if is_vehicle(entrance, unit):
			(src.vehicles as Array).erase(unit)
			if not dest.has("vehicles"):
				dest.vehicles = []
			dest.vehicles.append(unit)
		else:
			unit.understrike_floor_id = int(dest.id)
		unit.ufp = _landing(unit, "lift")
		unit.ufloor = int(dest.id)
		var order: Dictionary = unit.get("uorder", {})
		if not order.is_empty():
			order.phase = "plan"
	entrance.erase("understrike_transfer")
	w.emit("UnderstrikeLiftTransfer", {"building_id": entrance.id, "floor_id": int(t.to), "count": (t.unit_ids as Array).size()})
