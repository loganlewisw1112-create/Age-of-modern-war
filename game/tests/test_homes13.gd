extends "res://tests/test_base.gd"
## G13 PLAY-03 P1: a bunk on a working Residential floor comes first; other floors only when those are full.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const People13 = preload("res://sim/systems/people13.gd")


func _floor(id: int, type: String = "") -> Dictionary:
	var f := {"id": id}
	if type != "":
		f.room = {"type": type, "remaining_ticks": 0}
	return f


func _rec(n: int) -> Dictionary:
	var rec := Xeno.place_new(7)
	Xeno.place_arrive(rec, "adult", "idle", n)
	rec.home = {}
	return rec


func _count(rec: Dictionary) -> Dictionary:
	var out := {}
	for id in rec.home:
		out[rec.home[id]] = int(out.get(rec.home[id], 0)) + 1
	return out


func _ids(rec: Dictionary) -> Array:
	var ids: Array = rec.home.keys()
	ids.sort()
	return ids


func test_quarters_first() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2, "commons"), _floor(3, "residential")]}
	var rec := _rec(84)
	People13._house(e, rec)
	check_eq(_count(rec), {3: 84}, "everyone sleeps in the homes")


func test_others_only_when_the_quarters_are_full() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2, "commons"), _floor(3, "residential"), _floor(4)]}
	var rec := _rec(C3.BEDS_RESIDENTIAL + 30)
	People13._house(e, rec)
	check_eq(_count(rec), {1: 15, 3: C3.BEDS_RESIDENTIAL, 4: 15}, "the quarters full, the rest in the plain floors' bunks, none in the commons")


func test_two_quarters_share_and_nobody_shuffles() -> void:
	var e := {"understrike_floors": [_floor(1, "residential"), _floor(2, "residential")]}
	var rec := _rec(300)
	People13._house(e, rec)
	check_eq(_count(rec), {1: 150, 2: 150}, "shared")
	var was: Dictionary = rec.home.duplicate()
	People13._house(e, rec)
	check_eq(rec.home, was, "nothing moves while nothing changes")


func test_a_free_bunk_is_taken() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2, "residential")]}
	var rec := _rec(C3.BEDS_RESIDENTIAL + 10)
	People13._house(e, rec)
	var out: Array = _ids(rec).filter(func(id): return rec.home[id] == 1)
	check_eq(out.size(), 10, "ten outside")
	var gone: Array = _ids(rec).filter(func(id): return rec.home[id] == 2).slice(0, 3)
	for id in gone:
		(rec.cohorts["adult:idle"] as Array).erase(id)
	People13._house(e, rec)
	check_eq(_count(rec), {1: 7, 2: C3.BEDS_RESIDENTIAL}, "three moved in")
	check_eq(out.filter(func(id): return rec.home[id] == 2), out.slice(0, 3), "the lowest ids first")


func test_new_quarters_fill_from_elsewhere() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2, "commons")]}
	var rec := _rec(40)
	People13._house(e, rec)
	check_eq(_count(rec), {1: 40}, "no quarters: the plain floor, crowded, not the commons")
	for id in _ids(rec).slice(0, 5):   # an old save spread them over every floor
		rec.home[id] = 2
	e.understrike_floors.append(_floor(3, "residential"))
	People13._house(e, rec)
	check_eq(_count(rec), {3: 40}, "all move in")


func test_a_lost_floor_is_rehoused() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2, "residential"), _floor(3, "residential")]}
	var rec := _rec(100)
	People13._house(e, rec)
	e.understrike_floors[1].occupied_by = 1
	People13._house(e, rec)
	check_eq(_count(rec), {3: 100}, "into the other quarters")
	e.understrike_floors[2].room.enabled = false
	People13._house(e, rec)
	check_eq(_count(rec), {1: 100}, "switched off: the plain floor, never the lost one")
	e.understrike_floors[2].room.enabled = true
	e.understrike_floors[2].repair_ticks = 10
	People13._house(e, rec)
	check_eq(_count(rec), {1: 100}, "damaged quarters take nobody")


func test_a_thousand_are_quick_and_the_same_every_time() -> void:
	var floors: Array = [_floor(1), _floor(2, "commons")]
	for i in range(3, 16):
		floors.append(_floor(i, "residential" if i < 8 else ""))
	var e := {"understrike_floors": floors}
	var rec := _rec(1500)
	var other := _rec(1500)
	People13._house(e, rec)
	People13._house(e, other)
	check_eq(rec.home, other.home, "deterministic")
	check_eq(rec.home.size(), 1500, "everyone has a home")
	var t := Time.get_ticks_usec()
	for i in 10:
		People13._house(e, rec)
	var ms := float(Time.get_ticks_usec() - t) / 10000.0
	print("homes of 1500: %.2f ms a step" % ms)
	check(ms < 20.0, "cheap: %.2f ms" % ms)


func test_crowded_in_the_quarters_until_a_plain_bunk_is_free() -> void:
	var e := {"understrike_floors": [_floor(1, "residential")]}
	var rec := _rec(C3.BEDS_RESIDENTIAL + 8)
	People13._house(e, rec)
	e.understrike_floors.append(_floor(2))
	People13._house(e, rec)
	check_eq(_count(rec), {1: C3.BEDS_RESIDENTIAL, 2: 8}, "the new floor's bunks are taken")


func test_a_lost_plain_floor_takes_nobody() -> void:
	var e := {"understrike_floors": [_floor(1), _floor(2)]}
	e.understrike_floors[0].occupied_by = 1
	var rec := _rec(40)
	People13._house(e, rec)
	check_eq(_count(rec), {2: 40}, "crowded on the floor that stands")
