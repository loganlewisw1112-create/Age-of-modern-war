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
##   floor.rear_up   the same stairwell seen from the floor below it: ticks left on it (0 = open). Kept in step
##                   with the floor above every tick, so the lower floor shows and blocks its up stairs too.
##   floor.lockdown  the module room's blast doors are sealed (manual, or automatic with a Security module)
##   entrance.understrike_transfer  {unit_ids, from, to, ticks}: units riding the lift between floors
##   entrance.understrike_transfer_queue  [{id, from, to, emergency}]: waiting for the lift (vehicles by weight plus
##                    eight infantry a trip; emergency reinforcements board first)
##   entrance.auto_reinforce  idle reserves on other floors answer a raid by themselves
## Dug corridors, wings and stairways (understrike_works11.gd) extend the walkable map behind the two back walls.
## Floor layout constants are shared with the renderer (presentation/view/under_floor_view.gd).

const U = preload("res://sim/systems/understrike11.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")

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
const REAR_LANDING := Vector2(16.4, 3.5)    # head of the rear stairway, on the floor that built it
const REAR_FOOT := Vector2(18.0, 5.6)       # its foot on the floor below, where the flight rises toward the back wall
const RAID_ENTRY := Vector2(6.2, 4.2)       # raiders come off the lift landing
const REAR_HEAD := [Vector2i(15, 3), Vector2i(16, 3), Vector2i(15, 4), Vector2i(16, 4)]   # G13 civil13: the tiles a unit steps off a rear stairway onto (REAR_LANDING, spread by _landing)
const STAIR_COST := {"credits": 120, "ore": 30}
const STAIR_TICKS := 120
const TRANSFER_TICKS := 60                  # per floor travelled
const LIFT_VEHICLES := 2
const LIFT_INFANTRY := 8                    # two four-person squads
const LIFT_LOAD := 6                        # vehicle weight a trip carries: three light (2 each) or two heavy (3 each)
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
	if floor.has("rear_stair") or floor.has("rear_up"):
		for y in range(REAR.position.y, REAR.end.y):
			for x in range(REAR.position.x, REAR.end.x):
				out[Vector2i(x, y)] = true
	var room: Dictionary = floor.get("room", {})
	var full := ""
	if room.has("full13") or room.has("up13"):
		full = SimWorld.FullFloor13.hall_type(floor)   # G13 slice 2: a full floor (or one being fitted out) has its own hall props
	if full != "":
		for c in SimWorld.FullFloor13.hall_blocked(full):
			out[c] = true
		for c in SimWorld.FullFloor13.stair_aisle(full):   # A48c: the walkway beside the main stairs is open (on foot only, _grid)
			if not _stair_cell(c):
				out.erase(c)
	elif SimWorld.Life13.C3.open_hall(room) != "":
		if SimWorld.Life13.stage(room) != "dig":   # G13 civil13: a whole civil floor's machines, from the fitting-out on
			for c in SimWorld.Life13.C3.blocked_cells(String(room.type)):
				if not (floor.has("rear_stair") and REAR_HEAD.has(c)):   # the head of a rear stairway stays open
					out[c] = true
	elif not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0:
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
		if unit.has("ufp") and sealed_in(floor, unit.ufp) and not unit.has("ustair"):
			out.append(unit)
	return out


## Whether a lockdown of this floor seals point p in: the module room on a G12 floor; on a full floor (A48b: the G12
## partitions are gone) a back room of the floor's layout (FloorTypes13 back_rooms), whose doors to the hall close.
static func sealed_in(floor: Dictionary, p: Vector2) -> bool:
	var full := _full_type(floor)
	if full == "":
		return in_room(p)
	return SimWorld.FullFloor13.FloorTypes13.back_room_at(full, Vector2i(floori(p.x), floori(p.y))) != ""


## A48b: a step between the hall and a back room of a full floor of `type` (the door a lockdown closes).
static func _back_door(type: String, a: Vector2i, b: Vector2i) -> bool:
	if Works.is_hall(a) == Works.is_hall(b):
		return false
	var FT13 = SimWorld.FullFloor13.FloorTypes13
	return FT13.back_room_at(type, b if Works.is_hall(a) else a) != ""


## The hall type of a full floor (or one being fitted out) or of a civil floor with its own picture, "" otherwise (G12 partitions apply).
static func _full_type(floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	return SimWorld.FullFloor13.hall_type(floor) if room.has("full13") or room.has("up13") else SimWorld.Life13.C3.open_hall(room)


## The walkable map of a floor: the fixed hall plus what the works have dug behind the back walls.
##   blocked  cells nothing can stand on (shaft, stairwells, module and wing props)
##   open     dug rock cells
##   doors    dug cells that open through a hall wall
##   foot     dug cells too narrow for vehicles (everything but a wing with a vehicle door)
static func _grid(floor: Dictionary) -> Dictionary:
	var g := {"blocked": _blocked_cells(floor), "open": {}, "doors": {}, "foot": {}}
	var full := _full_type(floor)
	if full != "":
		g.hall13 = full   # G13 slice 2: one open hall, no G12 partitions; a lockdown closes the back-room doors (_cross)
		for c in SimWorld.FullFloor13.stair_aisle(full):   # the walkway the art shows beside the main stairs: on foot only
			if not _stair_cell(c):
				g.foot[c] = true
		for c in SimWorld.Life13.C3.foot_cells(full):   # G13 civil13: the medicine lab's clean rooms
			g.foot[c] = true
	for work in floor.get("works", []):
		var cells: Array = work.cells
		var rect := Works.rect_of(work)
		var wide: bool = String(work.kind) == "wing" and bool(Works.template_def(String(work.template)).vehicles)
		var gallery: bool = String(work.kind) == "gallery"   # G12: a vehicle-width corridor
		for i in mini(int(work.done), cells.size()):
			g.open[cells[i]] = true
			if not gallery and not (wide and rect.has_point(cells[i])):
				g.foot[cells[i]] = true
		for c in work.get("doors", []):
			g.doors[c] = true
		var well := Works.well_of(work)
		for y in range(well.position.y, well.end.y):
			for x in range(well.position.x, well.end.x):
				g.blocked[Vector2i(x, y)] = true
		if String(work.kind) == "wing" and String(work.state) == "done":
			for prop in Works.template_def(String(work.template)).props:
				for y in int(prop[4]):
					for x in int(prop[3]):
						g.blocked[rect.position + Vector2i(int(prop[1]) + x, int(prop[2]) + y)] = true
	return g


static func _stair_cell(c: Vector2i) -> bool:
	return STAIRS.has_point(c) or LIFT.has_point(c)


static func _enter(g: Dictionary, c: Vector2i, vehicle: bool) -> bool:
	if not (Works.is_hall(c) or g.open.has(c)) or g.blocked.has(c):
		return false
	return not (vehicle and g.foot.has(c))


## Stepping between two neighbouring cells: the module room's partitions, and the hall walls (open only at a door).
static func _cross(g: Dictionary, a: Vector2i, b: Vector2i, lk: bool) -> bool:
	if g.has("hall13"):
		if lk and _back_door(String(g.hall13), a, b):
			return false
	elif not _edge_open(a, b, lk):
		return false
	if Works.is_hall(a) == Works.is_hall(b):
		return true
	return g.doors.has(b if Works.is_hall(a) else a)


static func _cell(g: Dictionary, p: Vector2) -> Vector2i:
	var c := Vector2i(floori(p.x), floori(p.y))
	if g.open.has(c):
		return c
	return Vector2i(clampi(c.x, 0, W - 1), clampi(c.y, 0, D - 1))


static func walkable(floor: Dictionary, c: Vector2i) -> bool:
	return _enter(_grid(floor), c, false)


## Breadth-first path over tile cells (8-neighbour, no corner cutting). Returns waypoints (cell centres) ending at
## `to`, or [] when unreachable. Deterministic: fixed neighbour order. Vehicles keep out of foot-only passages.
static func find_path(floor: Dictionary, from: Vector2, to: Vector2, vehicle := false) -> Array:
	var g := _grid(floor)
	if g.has("hall13"):   # B-352: from inside the wash bay (an older save) straight out of its front first
		var out := SimWorld.FullFloor13.FloorTypes13.way_out(String(g.hall13), from)
		if out != Vector2.INF:
			var rest := find_path(floor, out, to, vehicle)
			return [out] + rest if not rest.is_empty() else []
	var lk := locked(floor)
	var start := _cell(g, from)
	var goal := Vector2i(floori(to.x), floori(to.y))
	if not _enter(g, goal, vehicle):
		# a blocked tile, undug rock or (for a vehicle) a foot passage: stop at the nearest tile that can be stood on
		var near := _nearest_open(g, goal, vehicle)
		goal = near if _enter(g, near, vehicle) else _nearest_open(g, _cell(g, to), vehicle)
		to = Vector2(goal) + Vector2(0.5, 0.5)
	var first: Array = []
	if g.blocked.has(start) and SimWorld.Life13.C3.open_hall(floor.get("room", {})) != "":   # G13 civil13: it stood here before the machines did
		start = _nearest_open(g, start, vehicle)
		first = [Vector2(start) + Vector2(0.5, 0.5)]
	if start == goal:
		return first + [to]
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
			if prev.has(n) or not _enter(g, n, vehicle):
				continue
			if vehicle and g.has("hall13") and SimWorld.FullFloor13.FloorTypes13.bay_edge(g.hall13, c, n):
				continue   # B-353
			if d.x != 0 and d.y != 0:
				var a := c + Vector2i(d.x, 0)
				var b := c + Vector2i(0, d.y)
				if not _enter(g, a, vehicle) or not _enter(g, b, vehicle) or not _cross(g, c, a, lk) \
						or not _cross(g, c, b, lk) or not _cross(g, a, n, lk) or not _cross(g, b, n, lk):
					continue
			elif not _cross(g, c, n, lk):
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
	var out: Array = first
	for i in cells.size() - 1:
		out.append(Vector2(cells[i]) + Vector2(0.5, 0.5))
	out.append(to)
	return out


static func _nearest_open(g: Dictionary, c: Vector2i, vehicle: bool) -> Vector2i:
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if _enter(g, n, vehicle):
					return n
	return c


# ---------------------------------------------------------------- default positions
static func _home(entrance: Dictionary, floor: Dictionary, unit: Dictionary, index: int, net13 := false) -> Vector2:
	if is_vehicle(entrance, unit):
		var i: int = (floor.get("vehicles", []) as Array).find(unit)
		if floor.get("room", {}).has("full13") and SimWorld.FullFloor13.bay_of(floor, unit) >= 0:
			return SimWorld.FullFloor13.bay_spot(floor, unit)   # G13 (D11): its own bays, a 2-bay vehicle across both
		var points := bay_points(floor)
		if net13:   # G13 (B-251): the bays a two-bay vehicle before it takes are skipped
			i = _slot13(floor, i, points.size())
		if i >= points.size():   # the third space is a Workshop Wing's service bay
			for work in floor.get("works", []):
				if String(work.kind) == "wing" and String(work.template) == "workshop" and String(work.state) == "done":
					return Vector2(Works.rect_of(work).position) + (Works.TEMPLATES.workshop.bay as Vector2)
		if points.is_empty():   # G13 full Storage: no bays (D11); a vehicle passing through waits at the lift
			return lift_at(floor)
		return (points[maxi(0, i) % points.size()] as Vector2) + Vector2(0, float(maxi(0, i) / points.size()) * 1.2)
	var room: Dictionary = floor.get("room", {})
	if room.get("type", "") == "barracks" and int(room.get("remaining_ticks", 0)) == 0:
		return Vector2(8.6 + (index % 8) * 1.1, 10.2 + float(index / 8) * 0.9)
	return Vector2(3.2 + (index % 3) * 0.7, 6.4 + float(index / 3) * 0.75)


## G13 (B-251, FULL_FLOORS.md: a Leviathan takes two bays side by side): the space index of the vehicle at `i` on `floor` (`n` hall bays): the
## bays the vehicles before it take, a two-bay vehicle two, when that leaves it a space (a hall bay, or a finished Workshop Wing's service bay);
## else `i`, as G12 counts. G13 only (_home's net13).
static func _slot13(floor: Dictionary, i: int, n: int) -> int:
	var vehicles: Array = floor.get("vehicles", [])
	var slot := 0
	for k in maxi(0, i):
		slot += int(Content.unit(String(vehicles[k].def)).get("understrike_bays", 1))
	if slot < n:
		return slot
	for work in floor.get("works", []):
		if String(work.kind) == "wing" and String(work.template) == "workshop" and String(work.state) == "done":
			return slot
	return i


## G13 slice 2 (D11): the vehicle bay centres of a floor. Every position or count of hall bays reads this, never BAYS:
## a floor without room.full13 (G12, G13 off, a small module) keeps BAYS; a full floor asks FullFloor13.
static func bay_points(floor: Dictionary) -> Array:
	if floor.get("room", {}).has("full13"):
		return SimWorld.FullFloor13.bay_points(floor)
	return BAYS


static func _bay_count(floor: Dictionary) -> int:
	if SimWorld.Life13.floor_type(floor) != "":
		return 0   # G13 civil13: a whole civil floor parks nothing
	if floor.get("room", {}).has("full13"):
		return SimWorld.FullFloor13.bays(floor)
	return bay_points(floor).size()


## Vehicle spaces on a floor: the two bays, plus the service bay of a finished Workshop Wing.
static func vehicle_capacity(floor: Dictionary) -> int:
	return _bay_count(floor) + (1 if U.wing_online(floor, "workshop") else 0)


## G13 (C8): the bays a new or arriving vehicle may take (the two hall bays; the service bay is not one).
static func arrival_bays(floor: Dictionary) -> int:
	return _bay_count(floor)


## G13: bays held on this floor for vehicles on their way from another bunker (floor.net13_reserved); 0 when G13 is off.
static func reserved_bays(floor: Dictionary) -> int:
	if not floor.has("net13_reserved"):
		return 0
	var n := 0
	for id in floor.net13_reserved:
		n += int(floor.net13_reserved[id])
	return n


## G13: arrival bays still free, never below 0 (validators and display; hard-coded sites use the unclamped sum).
static func arrival_free(floor: Dictionary) -> int:
	return maxi(0, arrival_bays(floor) - U.bays_used(floor) - reserved_bays(floor))


## Lift weight of a vehicle: heavy armour takes half the deck (3), anything lighter a third (2).
static func _weight(unit: Dictionary) -> int:
	var def := Content.unit(String(unit.def))
	return 3 if String(def.get("armor", "light")) in ["heavy", "superheavy"] or float(unit.max_hp) >= 700.0 else 2


static func _ensure_positions(entrance: Dictionary, net13 := false) -> void:   # net13: G13 on (B-251, _home)
	var nobody: bool = U.bunked_infantry(entrance).is_empty()
	var there := {}   # floor id -> its infantry, in roster order
	for unit in U.bunked_infantry(entrance):
		var on := U.infantry_floor(entrance, unit)
		if there.has(on):
			there[on].append(unit)
		else:
			there[on] = [unit]
	for floor in entrance.get("understrike_floors", []):
		if nobody and (floor.get("vehicles", []) as Array).is_empty():
			continue
		var fid := int(floor.id)
		var i := 0
		for unit in floor.get("vehicles", []):
			if not unit.has("ufp") or int(unit.get("ufloor", fid)) != fid:
				unit.ufp = _home(entrance, floor, unit, i, net13)
				unit.ufloor = fid
			i += 1
		var j := 0
		for unit in there.get(fid, []):
			if not unit.has("ufp"):
				unit.ufp = _home(entrance, floor, unit, j)
				unit.ufloor = fid
			elif int(unit.get("ufloor", fid)) != fid:   # arrived by a G11 stair march
				unit.ufp = _landing(unit, "main")
				unit.ufloor = fid
			j += 1


## B-352 (G13): where vehicles wait for / leave the lift on `floor`: a full floor's own landing (FloorTypes13 landing: the lift's aisle side), else
## LIFT_LANDING, which on a full Workshop stands in the wall of the wash bay and on a full Storage in the skip hopper.
static func lift_at(floor: Dictionary) -> Vector2:
	return lift_of(_full_type(floor))


## A civil floor with its own picture (content13_s3 HALL_BLOCKS) has machines beside LIFT_LANDING: its landing is the open aisle south of the lift.
static func lift_of(full: String) -> Vector2:
	if full == "":
		return LIFT_LANDING
	var FT13 = SimWorld.FullFloor13.FloorTypes13
	return FT13.TYPES[full].landing if FT13.TYPES.has(full) else FT13.AISLE_LANDING


## Where a unit steps off the main stairs, the rear stairway or the lift of `floor` (spread a little by id).
static func _landing(unit: Dictionary, route: String, floor := {}) -> Vector2:
	var k := int(unit.id)
	match route:
		"rear": return REAR_LANDING + Vector2(-(k % 3) * 0.4, (k % 2) * 0.4)
		"lift": return lift_at(floor) + Vector2((k % 3) * 0.4, (k % 2) * 0.5 if _full_type(floor) == "" else 0.0)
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
	if cmd.type == "understrike_auto_reinforce":
		return ""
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
	if w.sys_state.has("retrofit13") and SimWorld.Retrofit13.held_error(w, entrance, cmd) != "":
		return SimWorld.Retrofit13.held_error(w, entrance, cmd)   # G13 slice 7
	var incoming := 0
	for id in ids:
		var unit := find_unit(entrance, int(id))
		if unit.is_empty():
			return "Those units are no longer in the bunker."
		if order in ["move", "attack_move", "hold"] and SimWorld.Network13.Trips13.kneeling(w, int(unit.id)):   # B-154 (A56)
			return "This carrier is kneeling to load or unload at the portal: wait until it has risen."
		if order in ["move", "attack_move"] and way_error(w, entrance, unit, dest) != "":   # G13 slice 6 (review F-2)
			return way_error(w, entrance, unit, dest)
		if order in ["move", "attack_move"] and is_vehicle(entrance, unit) and floor_of(entrance, unit) != dest:
			incoming += 1
	if incoming > 0:
		for id in ids:
			var mover := find_unit(entrance, int(id))
			if is_vehicle(entrance, mover) and floor_of(entrance, mover) != dest and bool(Content.unit(String(mover.def)).get("understrike_no_lift", false)):
				return "This machine is too big for the lift. It stays on the floor it was assembled on."
		var free := vehicle_capacity(dest) - U.bays_used(dest) - reserved_bays(dest)
		if incoming > free:
			return "B%d has %d free vehicle bay%s." % [floor_index(entrance, int(dest.id)) + 1, maxi(0, free), "" if free == 1 else "s"]
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	SimWorld.Network13.Trips13.player_command(w, cmd)   # B-303 (orch round22): first, for every bunker floor order (G13 only)
	apply_order(w, cmd)


## dbg41 (determinism review S2-fix23, B-303 ruling): the apply of a floor order, also for an order the sim gives itself (FullFloor13 moving
## vehicles off a floor or out of its queue): that is no player command, so it never ends a park wait (Trips13.player_command).
static func apply_order(w: SimWorld, cmd: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(cmd.building_id)]
	_ensure_positions(entrance, w.sys_state.has("network13"))
	if cmd.type == "understrike_auto_reinforce":
		entrance.auto_reinforce = not bool(entrance.get("auto_reinforce", false))
		if not bool(entrance.auto_reinforce):
			entrance.erase("auto_reinforce")
		return
	if cmd.type == "understrike_build_stairway":
		var floor := U._floor(entrance, int(cmd.floor_id))
		if w.spend(int(cmd.issuer), STAIR_COST, "understrike_stairway"):
			floor.rear_stair = {"remaining_ticks": 1 if SimWorld.Construction.instant(w) else STAIR_TICKS}   # G12 editor "Instant build": opens on the next pass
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
	var net13 := w.sys_state.has("network13")
	var group := 0   # B-311 (orch round24): the vehicles this order moves; one alone gets no slot offset (G13 only: G12 keeps its offset)
	for id in ids:
		var u := find_unit(entrance, int(id))
		if not u.is_empty() and not u.has("understrike_march"):
			group += 1
	for id in ids:
		var unit := find_unit(entrance, int(id))
		if unit.is_empty() or unit.has("understrike_march"):
			continue
		_dequeue(entrance, int(unit.id))
		var aboard := net13 and in_cabin(entrance, int(unit.id))   # B-278/B-279 (G13): a new order never takes a unit out of the lift cabin
		match order:
			"stop":
				unit.erase("uorder")
			"hold":
				unit.uorder = {"type": "hold"}
			_:
				# spread the group around the destination (rows of four, 0.8 tile apart)
				var offset := Vector2((slot % 4) * 0.8 - 1.2, float(slot / 4) * 0.8)
				if net13 and group == 1:
					offset = Vector2.ZERO   # B-311: one vehicle drives to the spot clicked
				slot += 1
				unit.uorder = {"type": order, "floor_id": int(cmd.floor_id), "target": target + offset,
					"path": [], "phase": "lift" if aboard else "plan"}
		if aboard and unit.has("uorder"):   # B-277: its reason now goes on the order (Trips13._note_lift_block)
			unit.erase(SimWorld.Network13.Trips13.CABIN_WHY)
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
		var net13 := w.sys_state.has("network13")
		_ensure_positions(entrance, net13)
		var parked := false   # any vehicle on any floor
		var powered := U.bunker_has_power(w, entrance)
		for floor in entrance.understrike_floors:
			if floor.has("rear_stair") and powered and int(floor.rear_stair.remaining_ticks) > 0:
				floor.rear_stair.remaining_ticks = int(floor.rear_stair.remaining_ticks) - 1
				if int(floor.rear_stair.remaining_ticks) == 0:
					w.emit("UnderstrikeStairwayOpened", {"building_id": entrance.id, "floor_id": floor.id})
			# Most floors have no works, no raid and no blocked stairs: what would find nothing to do is not called (G13 slice 9 NET-06, 15 floors in each of ten bunkers)
			if floor.has("works") or floor.has("blockage"):
				Works.tick_floor(w, entrance, floor, powered)
				_tick_wings(w, entrance, floor, powered)
			if floor.has("raid") or floor.has("occupied_by") or floor.has("lock_seen"):
				_tick_lockdown(w, entrance, floor, powered)
			if floor.has("raid") or floor.has("occupied_by") or floor.has("raiders"):
				_tick_raiders(w, floor)
			parked = parked or not (floor.get("vehicles", []) as Array).is_empty()
		var levels: Array = entrance.understrike_floors
		for i in levels.size():   # a rear stairway comes up through the floor below it
			if i > 0 and levels[i - 1].has("rear_stair"):
				levels[i].rear_up = int(levels[i - 1].rear_stair.get("remaining_ticks", 0))
			elif levels[i].has("rear_up"):
				levels[i].erase("rear_up")
		if bool(entrance.get("auto_reinforce", false)) and w.tick % 20 == int(entrance.id) % 20:
			_auto_reinforce(w, entrance)
		if net13 and parked:   # B-285 (G13 only): an overlapped carrier keeps a not-deeper floor only for a hull overlapping it now
			SimWorld.Network13.Trips13.prune_overlaps(w, entrance)
			SimWorld.Network13.Trips13.retry_parks(w, entrance)   # dbg35 (B-288.tests): a vehicle waiting for a clear spot tries again
		_tick_transfer(w, entrance)
		var fight: bool = entrance.understrike_floors.any(func(f): return not (f.get("raiders", []) as Array).is_empty())
		for unit in bunker_units(entrance):
			if fight or unit.has("ustair") or not (unit.get("uorder", {}) as Dictionary).is_empty():   # who has no order, no stairs and no enemy only stands there
				_tick_unit(w, entrance, unit)


## Finished wings at work: a Workshop Wing repairs the vehicle parked in its service bay, a Barracks Wing rests the
## infantry standing in it.
static func _tick_wings(w: SimWorld, entrance: Dictionary, floor: Dictionary, powered: bool) -> void:
	if not powered or not U.sector_operational(floor):
		return
	for work in floor.get("works", []):
		if String(work.kind) != "wing" or String(work.state) != "done":
			continue
		var r := Rect2(Works.rect_of(work))
		match String(work.template):
			"workshop":
				for unit in floor.get("vehicles", []):
					if unit.has("ufp") and r.has_point(unit.ufp) and (float(unit.hp) < float(unit.max_hp) or unit.has("parts13")) \
							and SimWorld.Network13.Signature13.repair_hold(w, unit) == "":
						unit.hp = minf(float(unit.max_hp), float(unit.hp) + U.repair_per_tick(unit, false))
						SimWorld.Network13.BorerParts13.repair(unit, U.repair_per_tick(unit, false))   # G13 slice 4 DEF-05
			"barracks":
				for unit in U.infantry_on_floor(entrance, int(floor.id)):
					if unit.has("ufp") and not unit.has("ustair") and r.has_point(unit.ufp) and float(unit.hp) < float(unit.max_hp):
						unit.hp = minf(float(unit.max_hp), float(unit.hp) + 0.25)


## Auto Reinforce: idle reserves on quiet floors attack-move to the shallowest floor under attack. Squads with an
## order (including Hold) and squads on a floor that is itself under attack stay where they are.
static func _auto_reinforce(w: SimWorld, entrance: Dictionary) -> void:
	var target := {}
	for floor in entrance.understrike_floors:
		if (floor.has("raid") or floor.has("occupied_by")) and nobody_comes(w, entrance, floor) == "":
			target = floor
			break
	if target.is_empty():
		return
	var sent := 0
	for unit in U.bunked_infantry(entrance):
		if unit.has("uorder") or unit.has("ustair") or unit.has("understrike_march") or not unit.has("ufp") or unit.has("force13"):   # G13 slice 4: the command post sends its own
			continue
		var home := floor_of(entrance, unit)
		if home.is_empty() or home == target or home.has("raid") or home.has("occupied_by") or way_error(w, entrance, unit, target) != "":
			continue
		unit.uorder = {"type": "attack_move", "floor_id": int(target.id), "path": [], "phase": "plan", "reinforce": true,
			"target": Vector2(7.6 + (sent % 4) * 0.8, 5.0 + float(sent / 4) * 0.8)}
		sent += 1
	if sent > 0:
		U._track(w, entrance)
		w.emit("UnderstrikeReinforce", {"building_id": entrance.id, "floor_id": target.id, "count": sent})


## Automatic lockdown: with a Security module online the blast doors seal when a raid reaches the floor and reopen
## when it is secure. A manual toggle during the raid overrides it until the next raid.
static func _tick_lockdown(w: SimWorld, entrance: Dictionary, floor: Dictionary, powered: bool) -> void:
	var hostile := floor.has("raid") or floor.has("occupied_by")
	if hostile and not floor.has("lock_seen"):
		floor.lock_seen = true
		if powered and not locked(floor) and (U.room_online(entrance, "security") or U.wing_online(floor, "security")):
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
		_tick_stair(w, entrance, unit, order)
		return
	if String(order.get("phase", "")) == "lift":
		return   # waiting for or riding the lift (_tick_transfer)
	if w.sys_state.has("network13") and in_cabin(entrance, int(unit.id)):
		return   # B-279 (G13): in the cabin with no order, or a Hold: it stands in the cabin, never on the floor it left
	var speed := float(Content.unit(String(unit.def)).get("speed", 2.0)) * SimWorld.DT
	# local defense: defend on contact (not while marching or holding still for a move)
	var raiders: Array = floor.get("raiders", [])
	var threat := _nearest(raiders, unit.ufp)
	var careful: bool = not threat.is_empty() and w.sys_state.has("network13") and SimWorld.Network13.Trips13.defends_careful(w, entrance, unit)   # B-327 (G13)
	var engaged := false
	if not threat.is_empty() and w.sys_state.has("network13") and SimWorld.Network13.Command13.behind_gate(entrance, floor, unit):
		threat = {}   # G13 slice 4: the shut gate lies between them
	if not threat.is_empty() and String(order.get("type", "")) != "move":
		var dist: float = (threat.pos as Vector2).distance_to(unit.ufp)
		if dist <= ENGAGE + 1.5:
			engaged = true
			var aim: float = ((threat.pos as Vector2) - unit.ufp).angle()
			if not careful or SimWorld.Network13.Trips13.pose_clear(w, floor, unit, unit.ufp, aim):
				unit.ufacing = aim
			if w.tick % FIRE_EVERY == int(unit.id) % FIRE_EVERY:
				unit.ufire = w.tick
		elif dist <= SIGHT and String(order.get("type", "")) != "hold" and not unit.has("understrike_march") and not unit.has("refit13") \
				and (order.is_empty() or int(order.get("floor_id", floor.id)) == int(floor.id)):
			var to: Vector2 = (threat.pos as Vector2).move_toward(unit.ufp, ENGAGE)
			if not careful or SimWorld.Network13.Trips13.pose_clear(w, floor, unit, (unit.ufp as Vector2).move_toward(to, speed), (to - unit.ufp).angle()):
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
	var g := _grid(floor)
	var a := Vector2i(floori(p.x), floori(p.y))
	var b := Vector2i(floori(n.x), floori(n.y))
	if a == b or (_enter(g, b, false) and _cross(g, a, b, locked(floor))):
		unit.ufacing = (to - p).angle()
		unit.ufp = n


## Stairways between floor `index` and the floor below it: [{kind: main | rear | custom, pos, foot}]. `pos` is the
## landing on the upper floor and `foot` the one on the lower floor (the same spot when `foot` is absent). The main
## flight drops out while it is collapsed (floor.blockage).
static func links(entrance: Dictionary, index: int) -> Array:
	var floors: Array = entrance.get("understrike_floors", [])
	var out: Array = []
	if index < 0 or index >= floors.size() - 1:
		return out
	var top: Dictionary = floors[index]
	if not top.has("blockage"):
		out.append({"kind": "main", "pos": STAIR_LANDING})
	if rear_stair_ready(top):
		out.append({"kind": "rear", "pos": REAR_LANDING, "foot": REAR_FOOT})
	for work in top.get("works", []):
		if String(work.kind) == "stair" and bool(work.get("linked", false)):
			out.append({"kind": "custom", "pos": Works.landing_of(work)})
	return out


## The way an infantry unit takes for its next hop from floor `here` toward `there`: {kind, pos, land}: `pos` is
## where it steps on, on its own floor, and `land` where it steps off on the next.
##   main    the next floor is clear, or it is the destination and there is no other way in (fight in, as in G11)
##   rear / custom  the next floor is contested, or the main flight has collapsed, and a second stairway links to it
##   lift    no stairway serves: ride the lift straight to the destination
##   {}      no route (lift unpowered or the destination sector is lost): hold at the last safe position
static func stair_link(w: SimWorld, entrance: Dictionary, here: int, there: int) -> Dictionary:
	var floors: Array = entrance.understrike_floors
	var ni := here + signi(there - here)
	var next: Dictionary = floors[ni]
	var ways := links(entrance, mini(here, ni))
	var main := ways.filter(func(l): return String(l.kind) == "main")
	var side := ways.filter(func(l): return String(l.kind) != "main")
	var down := ni > here
	if not (next.has("raid") or next.has("occupied_by")):
		if not main.is_empty():
			return _oriented(main[0], down)
		if not side.is_empty():
			return _oriented(side[0], down)
	else:
		if not side.is_empty():
			return _oriented(side[0], down)
		if ni == there and not main.is_empty():
			return _oriented(main[0], down)
	if U.bunker_has_power(w, entrance) and U.sector_operational(floors[there]):
		return {"kind": "lift", "pos": lift_at(floors[here])}
	return {}


## A stair link as travelled: stepping on at its head and off at its foot going down, the other way going up.
static func _oriented(l: Dictionary, down: bool) -> Dictionary:
	var head: Vector2 = l.pos
	var foot: Vector2 = l.get("foot", l.pos)
	return {"kind": l.kind, "pos": head if down else foot, "land": foot if down else head}


static func stair_route(w: SimWorld, entrance: Dictionary, here: int, there: int) -> String:
	return String(stair_link(w, entrance, here, there).get("kind", ""))


# ---------------------------------------------------------------- G13 slice 6 (review F-2): the way to a floor raiders hold
## Why `unit` can never get to `dest`, a floor raiders hold, and what to do instead; "" when it can, or when it only has to wait (a stairway is being
## cleared, dug or built). To every other floor the lift goes. G13 off: always "".
static func way_error(w: SimWorld, entrance: Dictionary, unit: Dictionary, dest: Dictionary) -> String:
	if not w.sys_state.has("network13") or not dest.has("occupied_by"):
		return ""
	var floors: Array = entrance.understrike_floors
	var at := floor_index(entrance, int(floor_of(entrance, unit).get("id", -1)))
	var to := floor_index(entrance, int(dest.id))
	if at < 0 or at == to:
		return ""
	if is_vehicle(entrance, unit):
		return "Raiders hold B%d: the lift does not stop there. Send infantry to take it back first." % (to + 1)
	while at != to:
		var next := at + signi(to - at)
		var top := mini(at, next)
		var ways := links(entrance, top)
		if next != to and floors[next].has("occupied_by") and not ways.any(func(l): return String(l.kind) != "main"):
			return "Raiders hold B%d on the way there: take that floor back first." % (next + 1)
		if ways.is_empty() and not _opens(floors[top]):
			if next > at and floors[top].has("occupied_by"):
				return "The stairs from B%d down have collapsed: secure B%d first, then reopen them." % [top + 1, top + 1]
			return stairs_text(floors, top)
		at = next
	return ""


## True when a way down from this floor opens by itself: its stairs are being cleared, or a rear stairway or a bypass is under way.
static func _opens(top: Dictionary) -> bool:
	var b: Dictionary = top.get("blockage", {})
	return b.has("clearing") or top.has("rear_stair") or (b.has("bypass") and not top.has("occupied_by"))


## What to do about the collapsed stairs between floor `top` and the one below it.
static func stairs_text(floors: Array, top: int) -> String:
	if floors[top].has("occupied_by"):
		return "The stairs from B%d up to B%d have collapsed: station infantry on B%d and order Reopen Stairs there." % [top + 2, top + 1, top + 2]
	return "The stairs from B%d down to B%d have collapsed: order Reopen Stairs on B%d first." % [top + 1, top + 2, top + 1]


## "" when infantry of this bunker can walk to the held floor `dest` or stands there, else why none can. G13 off: "".
static func nobody_comes(w: SimWorld, entrance: Dictionary, dest: Dictionary) -> String:
	if not w.sys_state.has("network13") or not dest.has("occupied_by"):
		return ""
	var why := ""
	for unit in U.bunked_infantry(entrance):
		var no := way_error(w, entrance, unit, dest)
		if no == "":
			return ""
		why = no if why == "" else why
	var top := floor_index(entrance, int(dest.id))
	if why == "" and dest.has("blockage") and links(entrance, top).is_empty() and not _opens(dest):
		return stairs_text(entrance.understrike_floors, top)
	return why


## Has this unit a weapon? The screens offer Attack Move to nobody else.
static func armed(unit: Dictionary) -> bool:
	var def := Content.unit(String(unit.def))
	return String(def.get("weapon", "")) != "" or not (def.get("weapons", []) as Array).is_empty()


## Raiders have taken a floor of this bunker: orders and marches that can no longer be carried out end, told once a floor. Orders that G13 wrote itself
## and the reaction force's are looked after by their own systems, and what rides in the cabin stays there.
static func on_floor_lost(w: SimWorld, entrance: Dictionary) -> void:
	var ended := {}
	for unit in bunker_units(entrance):
		var order: Dictionary = unit.get("understrike_march", unit.get("uorder", {}))
		if not order.has("floor_id") or order.has("force13") or SimWorld.Network13.Trips13.g13_drive(order) or in_cabin(entrance, int(unit.id)):
			continue
		if int(unit.get("ustair", {}).get("to", -1)) == int(order.floor_id):
			continue   # on the last stairs already: it gets there and fights (review R2-6)
		if way_error(w, entrance, unit, U._floor(entrance, int(order.floor_id))) == "":
			continue
		_dequeue(entrance, int(unit.id))
		unit.erase("uorder")
		unit.erase("understrike_march")
		ended[int(order.floor_id)] = int(ended.get(int(order.floor_id), 0)) + 1
	for floor in entrance.understrike_floors:
		if ended.has(int(floor.id)):
			w.emit("UnderstrikeOrdersEnded", {"building_id": entrance.id, "floor_id": floor.id, "count": ended[int(floor.id)]})


static func _tick_stair(w: SimWorld, entrance: Dictionary, unit: Dictionary, order: Dictionary) -> void:
	var st: Dictionary = unit.ustair
	if w.tick < int(st.at):
		return
	unit.understrike_floor_id = int(st.to)
	unit.ufloor = int(st.to)
	var via := String(st.get("via", ""))
	if via == "custom" or (via == "rear" and st.has("land") and not (st.land as Vector2).is_equal_approx(REAR_LANDING)):
		var k := int(unit.id)
		unit.ufp = (st.land as Vector2) + Vector2((k % 3) * 0.3 - 0.3, (k % 2) * 0.4 - 0.2)
	else:
		unit.ufp = _landing(unit, "rear" if bool(st.rear) else "main")
	unit.erase("ustair")
	if not order.is_empty():
		order.phase = "plan"
		if int(order.get("floor_id", -1)) == int(st.to):
			U.come_to_fight(w, U._floor(entrance, int(st.to)))


static func _follow(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, order: Dictionary, speed: float) -> void:
	if unit.has("understrike_march"):
		return   # a G11 card march owns the unit until it arrives
	if order.has("stay13"):
		return   # s2-dbg52 (G13 only): it stepped aside and stands there until the one it did it for is through (Jam13)
	var here := floor_index(entrance, int(floor.id))
	var there := floor_index(entrance, int(order.floor_id))
	if there < 0:
		unit.erase("uorder")
		return
	if order.phase == "blocked" and w.tick % 20 != int(unit.id) % 20:
		return   # re-check a blocked route once a second
	var vehicle := is_vehicle(entrance, unit)
	if here != there:
		# leave this floor: vehicles by the lift, infantry by a stairway (or the lift when no stairway serves)
		var link: Dictionary = {"kind": "lift", "pos": lift_at(floor)} if vehicle else stair_link(w, entrance, here, there)
		if link.is_empty():
			order.phase = "blocked"
			return
		var route := String(link.kind)
		if order.phase != "exit" or String(order.get("route", "")) != route or order.get("exit_pos") != link.pos:
			order.path = SimWorld.Network13.Trips13.floor_way(floor, unit, unit.ufp, link.pos, w) if vehicle else find_path(floor, unit.ufp, link.pos)
			order.route = route
			order.exit_pos = link.pos
			order.phase = "exit"
			if (order.path as Array).is_empty():
				order.phase = "blocked"   # sealed in by a lockdown
				return
		if _walk_clear(w, floor, unit, order, speed):
			if route == "lift":
				_queue_transfer(entrance, unit, int(floor.id), int(order.floor_id))
				order.phase = "lift"
			else:
				var next: Dictionary = entrance.understrike_floors[here + signi(there - here)]
				unit.ustair = {"to": int(next.id), "at": w.tick + U.INFANTRY_STAIR_TICKS, "rear": route == "rear",
					"via": route, "land": link.get("land", link.pos)}
				order.stair = route
				order.phase = "stairs"
				U._track(w, entrance)
		return
	if order.phase != "final":
		order.path = SimWorld.Network13.Trips13.floor_way(floor, unit, unit.ufp, order.target, w) if vehicle else find_path(floor, unit.ufp, order.target)
		order.phase = "final"
		if (order.path as Array).is_empty():
			unit.erase("uorder")   # no route: hold at the last safe position
			return
	if _walk_clear(w, floor, unit, order, speed):
		if order.has("then13"):   # s2-dbg52 (G13 only): one that stepped aside keeps its own order for afterwards (Jam13)
			order.stay13 = true
			order.erase("way13")
			return
		unit.erase("uorder")


## B-241 (A58): `_walk`, but with G13 on a carrier on a trip does not take a step that would bring its hull into a vehicle that came to rest
## after the last trips pass (a Hold given this tick, an order that ended): it stands this tick, and the trips pass stops it or finds a way round
## (Trips13.step_blocked). B-263: a carrier with no trip, under a plain order, gets the same step check. s2-dbg42 (round24): so does every
## order G13 itself wrote (Trips13.g13_drive: any trip vehicle, a G13 park order, a borer sent to the eye). s2-dbg53: and every other vehicle, the
## player's own order too. G13 off: `_walk` itself.
static func _walk_clear(w: SimWorld, floor: Dictionary, unit: Dictionary, order: Dictionary, speed: float) -> bool:
	if w.sys_state.has("network13") and (floor.get("vehicles", []) as Array).any(func(v): return is_same(v, unit)) \
			and SimWorld.Network13.Trips13.step_blocked(w, floor, unit, order, speed):
		return false
	return _walk(unit, order, speed)


## Advance along order.path; true when the last waypoint is reached.
static func _walk(unit: Dictionary, order: Dictionary, speed: float) -> bool:
	var path: Array = order.get("path", [])
	var budget := speed
	while not path.is_empty() and budget > 0.0:
		var p: Vector2 = unit.ufp
		var wp: Vector2 = path[0]
		var d := p.distance_to(wp)
		if d > 0.001:
			unit.ufacing = (wp - p).angle() if not order.has("back13") else (p - wp).angle()   # s2-dbg53 (G13 only): the first leg of one that backs out (Jam13)
		if d <= budget:
			unit.ufp = wp
			budget -= d
			path.pop_front()
			order.erase("back13")
		else:
			unit.ufp = p.move_toward(wp, budget)
			budget = 0.0
	return path.is_empty()


# ---------------------------------------------------------------- lift transfers between floors
static func lift_busy(entrance: Dictionary) -> bool:
	return entrance.has("understrike_lift") or entrance.has("understrike_transfer")


## Join the lift queue. Emergency reinforcements (Auto Reinforce) go ahead of everything but other reinforcements.
static func _queue_transfer(entrance: Dictionary, unit: Dictionary, from_floor: int, to_floor: int) -> void:
	if not entrance.has("understrike_transfer_queue"):
		entrance.understrike_transfer_queue = []
	var queue: Array = entrance.understrike_transfer_queue
	var entry := {"id": int(unit.id), "from": from_floor, "to": to_floor}
	if bool(unit.get("uorder", {}).get("reinforce", false)):
		entry.emergency = true
		var at := 0
		while at < queue.size() and bool(queue[at].get("emergency", false)):
			at += 1
		queue.insert(at, entry)
	else:
		queue.append(entry)


static func _dequeue(entrance: Dictionary, id: int) -> void:
	var queue: Array = entrance.get("understrike_transfer_queue", [])
	for q in queue.duplicate():
		if int(q.id) == id:
			queue.erase(q)
	if queue.is_empty():
		entrance.erase("understrike_transfer_queue")


## B-278 (G13): true while unit `id` is in the lift cabin (riding, or held at a landing).
static func in_cabin(entrance: Dictionary, id: int) -> bool:
	return (entrance.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(id)


static func waiting_for_lift(entrance: Dictionary, id: int) -> bool:
	return (entrance.get("understrike_transfer_queue", []) as Array).any(func(q): return int(q.id) == id)


static func _tick_transfer(w: SimWorld, entrance: Dictionary) -> void:
	var powered := U.bunker_has_power(w, entrance)
	var t: Dictionary = entrance.get("understrike_transfer", {})
	if t.is_empty():
		var queue: Array = entrance.get("understrike_transfer_queue", [])
		if queue.is_empty() or entrance.has("understrike_lift") or not powered:
			return   # new trips wait for power
		# one trip: everything waiting on the first group's floor for the same destination, vehicles up to the deck's
		# weight (three light or two heavy) and the destination's free spaces, plus eight infantry; the rest stays queued
		var first: Dictionary = queue[0]
		var dest := U._floor(entrance, int(first.to))
		if dest.is_empty():
			queue.pop_front()
			return
		if not U.sector_operational(dest):
			if w.sys_state.has("network13"):   # B-354 (G13): those for another floor go first meanwhile
				queue.erase(first)
				queue.append(first)
			return   # the destination sector is lost: hold until it is restored
		var free := vehicle_capacity(dest) - U.bays_used(dest) - reserved_bays(dest)
		var net13 := w.sys_state.has("network13")   # G13 lane rule: a vehicle passing through to its portal or reserved bay
		var vehicles := 0
		var weight := 0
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
				var passing := net13 and SimWorld.Network13.passing_to(w, unit, dest)
				if (vehicles >= free and not passing) or weight + _weight(unit) > LIFT_LOAD:
					continue
				if not passing:
					vehicles += 1
				weight += _weight(unit)
			else:
				if infantry >= LIFT_INFANTRY:
					continue
				infantry += 1
			board.append(int(q.id))
			queue.erase(q)
		if board.is_empty():   # no space free at the destination: let the next group go first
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
	if powered:
		t.erase("outage")
	elif not bool(t.get("reserve", false)):
		t.outage = int(t.get("outage", 0)) + 1   # the cabin stops; the reserve engages if power stays out
		if int(t.outage) < U.RESERVE_DELAY or not _engage_reserve(entrance, t):
			return   # (nowhere to unload: it waits in the shaft for power)
	t.ticks = maxi(0, int(t.ticks) - 1)
	if int(t.ticks) > 0:
		return
	var dest := U._floor(entrance, int(t.to))
	if not dest.is_empty() and not U.sector_operational(dest):
		var away: Array = SimWorld.Network13.Trips13.takes_along(w, entrance, t.unit_ids, int(t.to)) if powered and w.sys_state.has("network13") else []
		if not away.is_empty():   # B-354 (G13): one ordered elsewhere meanwhile rides there, the others along
			t.erase("reserve")
			_take_on(w, entrance, t, int(away.min()))
		return   # hold at the landing until the sector is restored
	var net13 := w.sys_state.has("network13")   # B-219/B-235 (A58): a G13 carrier steps off clear of parked hulls and of its cabin's
	var landed := int(t.to)
	var spots := {}                              # riders, its spot decided before anyone gets off; with none it stays in the cabin
	var onward: Array = []   # B-278 (G13 only): carriers given an order to another floor in the cabin: never set down here, the cabin takes them on
	if net13 and not dest.is_empty():
		var landing: Array = []
		for id in t.unit_ids:
			if not bool(t.get("reserve", false)) and SimWorld.Network13.Trips13.rides_on(w, entrance, int(id), int(t.to)):
				onward.append(int(id))
			else:
				landing.append(int(id))
		spots = SimWorld.Network13.Trips13.lift_spots(w, entrance, dest, landing)
		var shut: Array = landing.filter(func(i): return spots.get(i) == Vector2.INF)
		var away: Array = SimWorld.Network13.Trips13.takes_along(w, entrance, shut, int(t.to)) if not bool(t.get("reserve", false)) else []
		if away.size() == shut.size():   # B-354: so does any other vehicle ordered elsewhere that finds no clear spot here, when nobody aboard waits for one
			for id in away:
				SimWorld.Network13.Trips13._note_lift_block(w, dest, find_unit(entrance, id), [], false)
				onward.append(id)
	var held: Array = []
	var blocked: Array = []   # held for want of a clear spot here
	var stranded := 0
	for id in t.unit_ids:
		var unit := find_unit(entrance, int(id))
		var src := floor_of(entrance, unit)
		if unit.is_empty() or src.is_empty() or dest.is_empty():
			continue
		if onward.has(int(id)):
			SimWorld.Network13.Trips13.lift_wait(w, unit, false)
			held.append(int(id))
			continue
		if spots.has(int(id)):
			var spot: Vector2 = spots[int(id)]
			SimWorld.Network13.Trips13.lift_wait(w, unit, spot == Vector2.INF)
			if spot == Vector2.INF:
				held.append(int(id))
				blocked.append(int(id))
				continue
		if is_vehicle(entrance, unit):
			(src.vehicles as Array).erase(unit)
			if not dest.has("vehicles"):
				dest.vehicles = []
			dest.vehicles.append(unit)
		else:
			unit.understrike_floor_id = int(dest.id)
		if spots.has(int(id)):
			unit.ufp = spots[int(id)]
		else:
			unit.ufp = _landing(unit, "lift", dest)
		unit.ufloor = int(dest.id)
		var order: Dictionary = unit.get("uorder", {})
		if not order.is_empty():
			order.phase = "plan"   # units keep their orders and re-plan from where they were set down
			if is_vehicle(entrance, unit) and int(order.get("floor_id", dest.id)) != int(dest.id):
				stranded += 1
		elif net13 and is_vehicle(entrance, unit):   # B-288 (G13): with no order it drives off the landing to its own spot, clear of it
			SimWorld.Network13.Trips13.clear_landing(w, entrance, dest, unit)
	if net13 and not dest.is_empty():   # B-271: lift users queued behind a held carrier say why (cleared once none is held)
		SimWorld.Network13.Trips13.cabin_wait(w, entrance, dest, blocked, onward)
		SimWorld.Network13.Trips13.make_landing_way(w, entrance, dest, blocked)   # dbg35 (B-288.tests): a vehicle that can make way clears the landing
	var count := (t.unit_ids as Array).size() - held.size()
	if not held.is_empty():   # B-235: the held carriers stay in the cabin at the landing; the next tick tries them again
		t.unit_ids = held
		if not onward.is_empty() and blocked.is_empty():   # B-278: the cabin takes the first re-ordered carrier (ascending id) to its floor,
			# everyone held riding along; never while a rider bound here waits for this landing (no ping-pong between two held floors)
			_take_on(w, entrance, t, int(onward.min()))
		if count == 0:
			return
	else:
		entrance.erase("understrike_transfer")
	if bool(t.get("reserve", false)):
		w.emit("UnderstrikeLiftEmergency", {"building_id": entrance.id, "floor_id": landed,
			"count": count, "stranded": stranded})
	else:
		w.emit("UnderstrikeLiftTransfer", {"building_id": entrance.id, "floor_id": landed, "count": count})


## B-278 (G13): the cabin `t` at a landing sets off for the floor unit `id` aboard is ordered to.
static func _take_on(w: SimWorld, entrance: Dictionary, t: Dictionary, id: int) -> void:
	var next := int(find_unit(entrance, id).uorder.floor_id)
	var hops := maxi(1, absi(floor_index(entrance, next) - floor_index(entrance, int(t.to))))
	t.from = int(t.to)
	t.to = next
	t.ticks = TRANSFER_TICKS * hops
	t.total = TRANSFER_TICKS * hops
	U._track(w, entrance)


## Power failed with the cabin between floors: its emergency reserve carries it to the nearest landing it can unload
## at (a working floor on its way with space for the vehicles aboard; the floor it left always has). Backup power
## (a Power module) never gets here: the trip simply completes.
static func _engage_reserve(entrance: Dictionary, t: Dictionary) -> bool:
	var floors: Array = entrance.understrike_floors
	var fi := floor_index(entrance, int(t.from))
	var ti := floor_index(entrance, int(t.to))
	if fi < 0 or ti < 0:
		return false
	var pos := lerpf(float(fi), float(ti), 1.0 - float(t.ticks) / maxf(1.0, float(t.total)))
	var vehicles := 0
	var trips: Array = []   # G13 (B-002): trips of the vehicles on board; their own reservations do not count against them
	for id in t.unit_ids:
		var unit := find_unit(entrance, int(id))
		if not unit.is_empty() and is_vehicle(entrance, unit):
			vehicles += 1
			if unit.get("uorder", {}).has("net13_trip"):
				trips.append(int(unit.uorder.net13_trip))
	var best := -1
	var best_gap := INF
	for i in range(mini(fi, ti), maxi(fi, ti) + 1):
		var level: Dictionary = floors[i]
		if not U.sector_operational(level):
			continue
		var own := 0
		for tid in trips:
			own += int(level.get("net13_reserved", {}).get(tid, 0))
		if i != fi and vehicle_capacity(level) - U.bays_used(level) - (reserved_bays(level) - own) < vehicles:
			continue
		if absf(float(i) - pos) < best_gap:
			best = i
			best_gap = absf(float(i) - pos)
	if best < 0:
		return false
	t.reserve = true
	t.to = int(floors[best].id)
	t.ticks = maxi(1, ceili(best_gap * TRANSFER_TICKS))
	return true
