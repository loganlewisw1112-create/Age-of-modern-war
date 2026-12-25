extends "res://tests/test_base.gd"
## G13 slice 3 LIFE-01a: people and vehicles walk round the machines of the life floors that have their picture, as they do on a full
## Storage or Workshop: the blocked tiles are the picture's, the lift, stairs, walls and worker posts stay in reach, and no other floor changes.

const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Construction = preload("res://sim/systems/construction.gd")

const TYPES := ["water_plant", "medicine_lab", "hydroponics", "life_support", "commons", "residential"]
## The tile of every worker post (POSTS of tools/art/g13_life_{water,med_crew,hydro}.gd, POSTN of g13_life_{support,commons}.gd).
const POSTS := {
	"water_plant": [[12, 3], [15, 8], [9, 12], [17, 8], [11, 13]],
	"medicine_lab": [[9, 2], [11, 3], [10, 9], [12, 9], [19, 9], [15, 13]],
	"hydroponics": [[10, 13], [5, 10], [7, 4], [18, 12], [4, 12]],
	"life_support": [[15, 3], [14, 3], [14, 10], [16, 10], [6, 12], [8, 12]],
	"commons": [[8, 9], [9, 9], [9, 8], [6, 11], [7, 11], [8, 11], [7, 0], [8, 0]],
	"residential": [],      # nobody works there; its doors, berths and places are checked below
}
## The packer works between the cartoner's belt and the roller line: nobody but the packer fits in there.
const WALLED_IN := {"medicine_lab": [[19, 9]]}


func _floor(type: String, left := 0) -> Dictionary:
	return {"id": 5, "origin": Vector3i(0, -1, 0), "vehicles": [], "room": {"id": 6, "type": type, "remaining_ticks": left, "total13": 900}}


func _manifest_cells(type: String) -> Array:
	var man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_life/%s/manifest.json" % type))
	var out: Array = []
	for c in (man.get("blocked", []) if man is Dictionary else []):
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


## Every tile a unit can get to from the lift.
func _reach(floor: Dictionary, vehicle: bool) -> Dictionary:
	var g := Floor11._grid(floor)
	var start := Vector2i(floori(Floor11.LIFT_LANDING.x), floori(Floor11.LIFT_LANDING.y))
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and Floor11._enter(g, n, vehicle) and Floor11._cross(g, c, n, false):
				seen[n] = true
				queue.append(n)
	return seen


func test_the_blocked_tiles_are_the_pictures() -> void:
	for type in TYPES:
		check(C3.blocked_cells(type).size() > 50, "%s has machines (%d tiles)" % [type, C3.blocked_cells(type).size()])
		check_eq(C3.blocked_cells(type), _manifest_cells(type), "%s: the sim's tiles = the picture's manifest" % type)
		var blocked := Floor11._blocked_cells(_floor(type))
		for c in C3.blocked_cells(type):
			if not blocked.has(c):
				check(false, "%s tile %s is shut" % [type, c])
				break


func test_lift_stairs_walls_and_posts_stay_in_reach() -> void:
	for type in TYPES:
		var floor := _floor(type)
		var foot := _reach(floor, false)
		var drive := _reach(floor, true)
		check(foot.has(Vector2i(3, 10)), "%s: the foot of the main stairs" % type)
		check(foot.has(Vector2i(18, 5)), "%s: the foot of a rear stairway from above" % type)
		for x in range(5, 20):
			check(drive.has(Vector2i(x, 5)) and drive.has(Vector2i(x, 6)), "%s: the drive aisle at %d" % [type, x])
		var shut: Array = []
		for x in 20:   # where a wing, gallery or portal can open
			if not foot.has(Vector2i(x, 0)) and not C3.blocked_cells(type).has(Vector2i(x, 0)):
				shut.append(Vector2i(x, 0))
		for y in 14:
			if not foot.has(Vector2i(0, y)) and not C3.blocked_cells(type).has(Vector2i(0, y)):
				shut.append(Vector2i(0, y))
		check_eq(shut, [], "%s: the free tiles along both walls" % type)
		for p in POSTS[type]:
			var at := Vector2i(p[0], p[1])
			var near: bool = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return foot.has(at + d))
			check_eq(near, not (WALLED_IN.get(type, []) as Array).has(p), "%s: the post at %s" % [type, at])
		floor.rear_stair = {"remaining_ticks": 0}
		var up := _reach(floor, false)
		check(up.has(Vector2i(16, 3)) and up.has(Vector2i(15, 3)), "%s: the head of a rear stairway" % type)
		check(not up.has(Vector2i(17, 3)), "%s: not the stairwell" % type)


## Half walls, glass, counter, tables, planters and hall seats of the commons, thinner than a tile: [x0, y0, x1, y1] (g13_life_commons_parts.gd).
const COMMONS_WALLS := [[5.62, 7.3, 9.6, 7.3], [5.62, 7.3, 5.62, 9.25], [5.62, 9.98, 5.62, 13.65], [5.62, 10.81, 9.0, 10.81], [9.74, 11.02, 9.74, 13.65],
	[9.85, 7.3, 9.85, 11.0], [6.15, 1.0, 6.15, 4.75], [6.15, 4.75, 9.0, 4.75], [10.45, 1.0, 10.45, 4.75],
	[12.1, 4.8, 14.2, 4.8], [14.8, 4.8, 17.65, 4.8], [17.1, 1.7, 19.3, 1.7], [17.1, 2.2, 19.3, 2.2], [14.6, 3.75, 15.3, 3.75], [17.4, 3.5, 18.0, 3.5]]


## Nobody steps through a wall, the counter or a table: every step between two free tiles, straight or diagonal, stays clear of them.
func test_no_step_crosses_a_wall_or_table_of_the_commons() -> void:
	var walls: Array = COMMONS_WALLS.duplicate()
	for c in [12.75, 14.1, 15.45, 16.8, 18.15]:
		for y in [8.05, 9.07, 10.09, 11.11, 12.13, 13.15]:
			walls.append([c - 0.45, y, c + 0.45, y])
	check_eq(_crossings("commons", walls, 5), [], "steps through something")


## The steps [from, to, wall] between two free tiles from column x0 on that cross one of the walls.
func _crossings(type: String, walls: Array, x0: int) -> Array:
	var g := Floor11._grid(_floor(type))
	var bad: Array = []
	for y in 14:
		for x in range(x0, 20):
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var a := Vector2i(x, y)
				if not _in_hall(a + d) or not Floor11._enter(g, a, false) or not Floor11._enter(g, a + d, false):
					continue
				if d.x != 0 and d.y != 0 and not (Floor11._enter(g, a + Vector2i(d.x, 0), false) and Floor11._enter(g, a + Vector2i(0, d.y), false)):
					continue
				var half := Vector2(0.5, 0.5)
				for s in walls:
					if Geometry2D.segment_intersects_segment(Vector2(a) + half, Vector2(a + d) + half, Vector2(s[0], s[1]), Vector2(s[2], s[3])) != null:
						bad.append([a, a + d, s])
	return bad


static func _in_hall(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < 20 and c.y >= 0 and c.y < 14


## Partitions, racks and furniture of the residential floor, thinner than a tile: [x0, y0, x1, y1] (g13_life_residential_parts.gd, _aisle_side, _common_room).
const HOME_WALLS := [[8.95, 7.25, 13.1, 7.25], [8.95, 7.25, 8.95, 9.85], [8.98, 8.87, 12.75, 8.87], [9.45, 8.27, 12.6, 8.27], [8.95, 9.85, 10.55, 9.85], [11.15, 9.85, 13.1, 9.85],
	[13.1, 7.25, 13.1, 8.0], [13.1, 8.6, 13.1, 9.85], [8.95, 10.3, 13.1, 10.3], [8.95, 10.3, 8.95, 13.75], [11.1, 12.35, 12.9, 12.35], [11.1, 12.75, 12.9, 12.75], [11.1, 13.15, 12.9, 13.15],
	[9.75, 12.62, 10.9, 12.62], [11.5, 11.45, 12.5, 11.45], [9.3, 11.46, 9.67, 11.46], [4.05, 8.66, 4.95, 8.66], [5.3, 8.66, 6.3, 8.66], [6.75, 8.96, 8.53, 8.96], [6.9, 10.14, 8.5, 10.14],
	[4.75, 9.36, 5.95, 9.36], [4.46, 9.65, 4.46, 10.85], [5.05, 10.17, 5.65, 10.17], [5.55, 11.88, 6.35, 11.88], [7.27, 12.94, 7.955, 12.94], [14.05, 12.15, 19.5, 12.15],
	[14.3, 13.07, 15.3, 13.07], [15.72, 13.07, 16.72, 13.07], [17.14, 13.07, 18.14, 13.07], [18.72, 12.44, 19.5, 12.44], [14.1, 7.26, 19.5, 7.26]]


## Nobody steps through a partition, a berth rack or a table of the homes. Row y 0 is left out: it stays open for loads from a portal in the north wall
## although the backs of the first cabins reach into it (y 0.35).
func test_no_step_crosses_a_wall_or_rack_of_the_homes() -> void:
	var walls: Array = HOME_WALLS.duplicate()
	for y in [8.12, 9.12, 10.12, 11.12]:
		walls.append([13.95, y, 19.4, y])
	for y in [0.35, 2.15, 3.95]:
		for x0 in [6.75, 13.2]:
			walls.append([x0, y, x0 + 5.85, y])
			for i in 6:
				walls.append([x0 + 1.17 * i, y, x0 + 1.17 * i, y + 1.05])
			for i in 5:      # the front panel left and right of the doorway
				walls.append([x0 + 1.17 * i, y + 1.05, x0 + 1.17 * i + 0.5, y + 1.05])
				walls.append([x0 + 1.17 * i + 0.78, y + 1.05, x0 + 1.17 * (i + 1), y + 1.05])
	var bad := _crossings("residential", walls, 0).filter(func(c): return c[0].y > 0 and c[1].y > 0)
	check_eq(bad, [], "steps through something")
	check(_crossings("residential", walls, 0).size() > 0, "row y 0 does run through the first cabins (known, see above)")


## Every doorway, berth and place of the homes (manifest) has a way point that people can walk to from the lift and from the stairs.
func test_every_door_and_berth_of_the_homes_can_be_reached() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_life/residential/manifest.json"))
	man = man if man is Dictionary else {}
	var foot := _reach(_floor("residential"), false)
	check(foot.has(Vector2i(3, 10)), "the stairs and the lift are joined")
	var want := {"cabin": 30, "washhouse": 2, "laundry": 1, "common room": 2, "store": 1}
	var got := {}
	for d in man.get("doors", []):
		var room: String = "cabin" if String(d[4]).begins_with("cabin") else String(d[4])
		got[room] = int(got.get(room, 0)) + 1
	check_eq(got, want, "doorways")
	var beds: Array = man.get("berths", [])
	check_eq(beds.size(), C3.BEDS_RESIDENTIAL, "a berth for every resident the floor houses")
	check_eq(beds.filter(func(b): return String(b[8]).begins_with("rack")).size(), 120, "half of them in the racks")
	var seen := {}
	for b in beds:
		seen[[b[0], b[1], b[2]]] = true
	check_eq(seen.size(), beds.size(), "no berth twice")
	var shut: Array = []
	for k in [["doors", 2], ["berths", 6], ["places", 3]]:
		check(not (man.get(k[0], []) as Array).is_empty(), "%s are listed" % k[0])
		for s in man.get(k[0], []):
			if not foot.has(Vector2i(floori(s[k[1]]), floori(s[k[1] + 1]))):
				shut.append(s)
	check_eq(shut, [], "without a way")
	for x in range(14, 20):
		check(foot.has(Vector2i(x, 8)) and foot.has(Vector2i(x, 10)), "along the racks at %d" % x)


## A squad's real walk (the sim's own path finder) from the lift and from the stairs to every way point ends on it.
func test_walks_to_the_homes_arrive() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_life/residential/manifest.json"))
	var floor := _floor("residential")
	var ways := {}
	for d in (man.get("doors", []) if man is Dictionary else []):
		ways[Vector2i(floori(d[2]), floori(d[3]))] = d[4]
	for x in range(14, 20):
		ways[Vector2i(x, 8)] = "racks"
		ways[Vector2i(x, 10)] = "racks"
	check(ways.size() > 30, "way points (%d tiles)" % ways.size())
	for from in [Floor11.LIFT_LANDING, Vector2(3.5, 10.5)]:
		for c in ways:
			var to := Vector2(c) + Vector2(0.5, 0.5)
			var path: Array = Floor11.find_path(floor, from, to)
			check(not path.is_empty() and Vector2(path.back()).distance_to(to) < 0.6, "%s -> %s %s" % [from, ways[c], c])
			for p in path:
				if C3.blocked_cells("residential").has(Vector2i(floori(p.x), floori(p.y))):
					check(false, "the way to %s goes through %s" % [c, p])
					break


## Every seat of the commons (manifest "seats": x, y, looks, way x, way y, room) has a way point that people can walk to from the lift; from there
## the line to the seat passes no other chair.
func test_every_seat_of_the_commons_can_be_reached() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_life/commons/manifest.json"))
	var seats: Array = man.get("seats", []) if man is Dictionary else []
	check_eq(seats.filter(func(s): return s[5] == "canteen").size(), 300, "300 places in the canteen")
	check_eq(seats.filter(func(s): return s[5] == "classroom").size(), 30, "30 in the classroom")
	check_eq(seats.filter(func(s): return s[5] == "hall").size(), 24, "24 in the hall")
	var foot := _reach(_floor("commons"), false)
	var shut: Array = []
	var through: Array = []
	for s in seats:
		if not foot.has(Vector2i(floori(s[3]), floori(s[4]))):
			shut.append(s)
		for t in seats:
			if absf(t[1] - s[4]) < 0.1 and t[0] > minf(s[0], s[3]) - 0.06 and t[0] < maxf(s[0], s[3]) + 0.06:
				through.append([s, t])
	check_eq(shut, [], "seats without a way")
	check_eq(through, [], "ways through a chair")


func test_no_vehicle_in_the_clean_rooms() -> void:
	var floor := _floor("medicine_lab")
	check(_reach(floor, false).has(Vector2i(10, 9)), "people go in through the air lock")
	for c in _reach(floor, true):
		if c.x >= 7 and c.y >= 7:
			check(false, "a vehicle gets to %s" % c)
			return
	for c in _reach(_floor("commons"), true):
		if c.y >= 9 and c.x >= 4 or (c.x >= 6 and c.y != 0 and c.y != 5 and c.y != 6):
			check(false, "a vehicle gets to %s among the tables" % c)
			return
	for c in _reach(_floor("residential"), true):
		if c.y >= 9 and c.x >= 4 or (c.x >= 6 and c.y != 0 and c.y != 5 and c.y != 6):
			check(false, "a vehicle gets to %s among the homes" % c)
			return


func test_paths_go_round_the_machines() -> void:
	for type in TYPES:
		var floor := _floor(type)
		for vehicle in [false, true]:
			for to in [Vector2(18.5, 5.5), Vector2(19.5, 0.5), Vector2(3.5, 13.4), Vector2(8.5, 8.5), Vector2(13.0, 10.0)]:
				var path: Array = Floor11.find_path(floor, Floor11.LIFT_LANDING, to, vehicle)
				check(not path.is_empty(), "%s: a way toward %s (vehicle %s)" % [type, to, vehicle])
				for p in path:
					var c := Vector2i(floori(p.x), floori(p.y))
					if C3.blocked_cells(type).has(c):
						check(false, "%s: the way to %s goes through %s" % [type, to, c])
						break


## While the rock is dug nothing stands there; from the fitting-out on the machines do. The hall is open from the start: the picture has no partitions.
func test_machines_block_from_the_fitting_out_on() -> void:
	for type in TYPES:
		check_eq(Floor11._blocked_cells(_floor(type, 301)).size(), 16 + 6, "%s: digging, only the lift and stairs" % type)
		check(Floor11._blocked_cells(_floor(type, 300)).size() > 60, "%s: fitting out" % type)
		check_eq(String(Floor11._grid(_floor(type, 301)).get("hall13", "")), type, "%s: no G12 partitions" % type)


func test_other_floors_are_as_before() -> void:
	for type in Floor11.BLOCKERS:
		var g := Floor11._grid(_floor(type))
		check(not g.has("hall13"), "%s keeps its partitions" % type)
		check((g.foot as Dictionary).is_empty(), "%s has no people-only tiles" % type)
	for type in C3.FLOORS:   # every civil floor has its picture now
		check(TYPES.has(type), "%s has its picture and its tiles" % type)


## A squad and a vehicle left inside a machine by a save from before walk out of it and never back in.
func test_units_of_an_older_save_walk_out() -> void:
	for c in [["water_plant", Vector2(6.5, 10.5)], ["life_support", Vector2(15.5, 1.5)], ["commons", Vector2(15.5, 10.5)],
			["medicine_lab", Vector2(15.5, 1.5)], ["hydroponics", Vector2(8.5, 1.5)], ["residential", Vector2(15.5, 2.5)], ["residential", Vector2(15.5, 9.5)]]:
		check(C3.blocked_cells(c[0]).has(Vector2i(floori(c[1].x), floori(c[1].y))), "%s: it starts inside" % c[0])
		_walks_out(c[0], c[1])


func _walks_out(type: String, from: Vector2) -> void:
	var w := make_world({"network13": true, "civil13": true, "land": true})
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var b := {}
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if b.is_empty() and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				b = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	if b.understrike_floors.is_empty():
		b.understrike_floors.append(U._new_floor(w, b, 1, "soft rock"))
	var floor: Dictionary = b.understrike_floors[0]
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
	var unit := {"id": w._new_id(), "def": "rifleman", "hp": 100.0, "max_hp": 100.0, "owner": 0, "ufp": from, "ufloor": int(floor.id),
		"understrike_floor_id": int(floor.id)}
	b.understrike_infantry = [unit]
	var saved := SimWorld.from_dict(w.to_dict().duplicate(true))
	b = saved.entities[int(b.id)]
	var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(b.id), "bunker_unit_ids": [int(unit.id)], "order": "move",
		"floor_id": int(floor.id), "target_x": 16.5, "target_y": 5.5}
	check_eq(Floor11.validate_command(saved, cmd), "", "%s: the order is taken" % type)
	Floor11.apply_command(saved, cmd)
	unit = b.understrike_infantry[0]
	var out := false
	for i in 1200:
		Floor11.tick(saved)
		var c := Vector2i(floori(unit.ufp.x), floori(unit.ufp.y))
		if not C3.blocked_cells(type).has(c):
			out = true
		elif out:
			check(false, "%s: back in a machine at %s" % [type, c])
			return
		if (unit.ufp as Vector2).distance_to(Vector2(16.5, 5.5)) < 0.4:
			break
	check((unit.ufp as Vector2).distance_to(Vector2(16.5, 5.5)) < 0.6, "%s: it arrives (%s)" % [type, unit.ufp])


# ---------------------------------------------------------------- slice 3 review 1, F1: a civil floor with a link portal
func test_the_lift_landing_of_every_civil_floor_is_open_to_vehicles() -> void:
	for type in TYPES:
		var floor := _floor(type)
		var grid := Floor11._grid(floor)
		var seen := _reach(floor, true)
		for id in 6:   # the spread of the arrivals (Floor11._landing)
			var at := Floor11._landing({"id": id}, "lift", floor)
			var c := Vector2i(floori(at.x), floori(at.y))
			check(Floor11._enter(grid, c, true) and seen.has(c), "%s: a vehicle can stand at %s off the lift" % [type, str(at)])
			check(not Rect2(Floor11.LIFT).has_point(at), "%s: %s is off the lift platform" % [type, str(at)])


func _linked_world() -> SimWorld:
	var c := SimWorld.default_config()
	for i in 2:
		c.sides[i].faction = ["human_a", "machine"][i]
		c.sides[i].stage = 10
		c.sides[i].ai = false
	c.victory = "endless"
	for k in ["land", "network13", "practice13", "practice13_s3", "civil13"]:
		c[k] = true
	var w := SimWorld.new_match(c)
	w.step()
	w.factions[0].credits = 60000
	for k in ["ore", "timber"]:
		w.factions[0].stock[k] = 20000
	return w


func _give(w: SimWorld, cmd: Dictionary) -> String:
	cmd.issuer = 0
	var why := w.preview_command(cmd)
	w.submit(cmd)
	w.step()
	return why


## A pallet travels to a bunker whose portal floor is a civil floor: the carrier changes floors at the landing, never in the hall corner.
func _ship_over(type: String) -> void:
	var w := _linked_world()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[ids[0]]
	var b: Dictionary = w.entities[ids[1]]
	var floor := U._floor(b, preload("res://sim/systems/day13.gd").portal_floor(w, int(b.id), int(a.id)))
	check(not floor.is_empty(), "%s: the bunkers are linked" % type)
	if floor.has("room"):
		check_eq(_give(w, {"type": "network13_clear_module", "building_id": b.id, "floor_id": floor.id}), "", "%s: the portal floor is cleared" % type)
	check_eq(_give(w, {"type": "understrike_build_room", "building_id": b.id, "floor_id": floor.id, "room": type}), "", "%s: built on the portal floor" % type)
	w.run_ticks(2000)
	check_eq(int(floor.room.remaining_ticks), 0, "%s: finished" % type)
	var Stock = SimWorld.Network13.Stock13
	Stock._add(Stock._rec(w, a), "stock", "water", 200)
	Life13.book(w, 0, "made", "water", 200)
	check_eq(_give(w, {"type": "network13_ship", "building_id": a.id, "to_bunker": b.id, "key": "water", "pallets": 1}), "", "%s: the shipment is taken" % type)
	var carrier := String(SimWorld.Network13.Freight13.CARRIER)
	var seen := 0
	var corner := 0
	var took := -1
	for i in 9000:
		w.step()
		for unit in floor.get("vehicles", []):
			if String(unit.def) == carrier and unit.has("ufp"):
				seen += 1
				if (unit.ufp as Vector2).length() < 1.0:
					corner += 1
		if i > 100 and (w.sys_state.network13.get("shipments", {}) as Dictionary).is_empty():
			took = i
			break
	check(took > 0, "%s: the shipment arrives (%d ticks)" % [type, took])
	check(seen > 0, "%s: the carrier uses the civil portal floor" % type)
	check_eq(corner, 0, "%s: it never drives to the hall corner" % type)


func test_a_carrier_ships_over_a_life_support_portal_floor() -> void:
	_ship_over("life_support")


func test_a_carrier_ships_over_a_water_plant_portal_floor() -> void:
	_ship_over("water_plant")


func test_a_carrier_ships_over_a_homes_portal_floor() -> void:
	_ship_over("residential")


func test_a_carrier_ships_over_a_medicine_lab_portal_floor() -> void:
	_ship_over("medicine_lab")


func test_a_carrier_ships_over_a_hydroponics_portal_floor() -> void:
	_ship_over("hydroponics")


func test_a_carrier_ships_over_a_commons_portal_floor() -> void:
	_ship_over("commons")


# ---------------------------------------------------------------- slice 3 review 1, F2: a bunker taken back just before a population step
func test_a_bunker_taken_back_before_a_step_makes_no_goods_from_nothing() -> void:
	var w := _linked_world()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var b: Dictionary = w.entities[ids[1]]
	var Stock = SimWorld.Network13.Stock13
	w.run_ticks(1000)
	b.owner = 1
	w.run_ticks(400 - w.tick % 200 - 5)
	b.owner = 0
	for i in 3:
		w.run_ticks(5 if i == 0 else 200)
		for key in Life13.CIVIL:
			var held := 0
			for id in w.sys_state.network13.bunkers:
				var rec: Dictionary = w.sys_state.network13.bunkers[id]
				held += int(rec.get("stock", {}).get(key, 0)) + int(rec.get("held", {}).get(key, 0))
			for id in w.sys_state.network13.get("shipments", {}):
				held += int(w.sys_state.network13.shipments[id].get("goods", {}).get(key, 0))
			var books := Life13.booked(w, 0, "made", key) - Life13.booked(w, 0, "used", key) - Life13.booked(w, 0, "lost", key)
			check_eq(held + Stock.surface_pool(w, 0, key), books, "%s: what is there = what was made, tick %d" % [key, w.tick])
			check(Stock.surface_pool(w, 0, key) >= 0, "%s: the surface pool is not below zero" % key)
