extends "res://tests/test_base.gd"
## G13 slice 3 LIFE-01a: people and vehicles walk round the machines of the water plant, medicine lab and hydroponics floors, as they do on a full
## Storage or Workshop: the blocked tiles are the picture's, the lift, stairs, walls and worker posts stay in reach, and no other floor changes.

const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Construction = preload("res://sim/systems/construction.gd")

const TYPES := ["water_plant", "medicine_lab", "hydroponics"]
## The tile of every worker post (POSTS of tools/art/g13_life_{water,med_crew,hydro}.gd).
const POSTS := {
	"water_plant": [[12, 3], [15, 8], [9, 12], [17, 8], [11, 13]],
	"medicine_lab": [[9, 2], [11, 3], [10, 9], [12, 9], [19, 9], [15, 13]],
	"hydroponics": [[10, 13], [5, 10], [7, 4], [18, 12], [4, 12]],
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


func test_no_vehicle_in_the_clean_rooms() -> void:
	var floor := _floor("medicine_lab")
	check(_reach(floor, false).has(Vector2i(10, 9)), "people go in through the air lock")
	for c in _reach(floor, true):
		if c.x >= 7 and c.y >= 7:
			check(false, "a vehicle gets to %s" % c)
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
	for type in ["life_support", "residential", "commons"]:   # no picture yet: the G12 stand-in with its partitions
		var g := Floor11._grid(_floor(type))
		check(not g.has("hall13"), "%s keeps the stand-in's partitions" % type)
		check_eq((g.blocked as Dictionary).size(), 22, "%s: only the lift and stairs" % type)


## A squad and a vehicle left inside a machine by a save from before walk out of it and never back in.
func test_units_of_an_older_save_walk_out() -> void:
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
	floor.room = {"id": w._new_id(), "type": "water_plant", "remaining_ticks": 0}
	var unit := {"id": w._new_id(), "def": "rifleman", "hp": 100.0, "max_hp": 100.0, "owner": 0, "ufp": Vector2(6.5, 10.5), "ufloor": int(floor.id),
		"understrike_floor_id": int(floor.id)}
	b.understrike_infantry = [unit]
	var saved := SimWorld.from_dict(w.to_dict().duplicate(true))
	b = saved.entities[int(b.id)]
	var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(b.id), "bunker_unit_ids": [int(unit.id)], "order": "move",
		"floor_id": int(floor.id), "target_x": 16.5, "target_y": 5.5}
	check_eq(Floor11.validate_command(saved, cmd), "", "the order is taken")
	Floor11.apply_command(saved, cmd)
	unit = b.understrike_infantry[0]
	var out := false
	for i in 1200:
		Floor11.tick(saved)
		var c := Vector2i(floori(unit.ufp.x), floori(unit.ufp.y))
		if not C3.blocked_cells("water_plant").has(c):
			out = true
		elif out:
			check(false, "back in a machine at %s" % c)
			return
		if (unit.ufp as Vector2).distance_to(Vector2(16.5, 5.5)) < 0.4:
			break
	check((unit.ufp as Vector2).distance_to(Vector2(16.5, 5.5)) < 0.6, "it arrives (%s)" % unit.ufp)
