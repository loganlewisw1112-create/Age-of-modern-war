extends "res://tests/test_base.gd"
## G13 slice 3 POP-02: the pure read of who is on a floor and what they do, over a whole day and during an evacuation.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Day13 = preload("res://sim/systems/day13.gd")

const ON := {"network13": true, "civil13": true, "land": true, "practice13": true, "practice13_s3": true}


func _made() -> Array:
	var w := make_world(ON.duplicate())
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.sys_state.food12.sides[0].food = 100000
	w.run_ticks(C3.PEOPLE_TICKS)
	return [w, w.entities[ids[1]], w.entities[ids[0]]]


func _floor_of(b: Dictionary, type: String) -> int:
	for floor in b.understrike_floors:
		if Life13.floor_type(floor) == type:
			return int(floor.id)
	return -1


func test_workers_are_the_filled_posts_of_each_floor_all_day() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var hash := w.state_hash()
	var mods := Life13.modules(w, b, People13.record(w, id))
	var checked := 0
	for floor in b.understrike_floors:
		var posts := 0
		for mod in mods:
			if mod.floor_id == int(floor.id):
				posts += int(mod.filled)
		for t in range(0, C3.DAY_TICKS, 100):
			var v := Day13.floor_view(w, 0, id, int(floor.id), t)
			if posts > 0:
				check_eq(int(v.filled), posts, "floor %d posts" % int(floor.id))
			check_eq((v.workers as Array).size(), int(v.filled), "as many workers")
			var working: Array = v.residents.filter(func(r): return r.activity == "work")
			check_eq(working.size(), int(v.filled) if v.activity == "work" else 0, "at their posts at %d" % t)
			check(working.all(func(r): return (v.workers as Array).has(r.id)), "the same people")
			checked += 1
	check(checked > 100 and mods.any(func(mod): return int(mod.filled) > 0), "something was checked")
	check_eq(w.state_hash(), hash, "reading changes nothing")


func test_the_day_and_the_places() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var commons := _floor_of(b, "commons")
	var plant := _floor_of(b, "water_plant")
	var rec := People13.record(w, id)
	var worker: int = rec.cohorts["adult:water_chemist"][0]
	var home := int(rec.home[worker])
	var want := [[0, "sleep", home], [1300, "meal", commons], [1400, "way", home], [1599, "way", plant], [1600, "work", plant],
		[3599, "work", plant], [3700, "meal", commons], [4700, "sleep", home]]
	for row in want:
		var found: Array = Day13.floor_view(w, 0, id, row[2], row[0]).residents.filter(func(r): return r.id == worker)
		check(found.size() == 1 and found[0].activity == row[1], "tick %d: %s on %d, got %s" % [row[0], row[1], row[2], str(found)])
		if not found.is_empty():
			check_eq([found[0].name, found[0].home, found[0].work, found[0].job, found[0].health],
				[People13.resident_name(worker), home, plant, "water_chemist", int(rec.health)], "stable")
	var child: int = rec.cohorts["child:none"][0]
	check(Day13.floor_view(w, 0, id, commons, 2000).residents.all(func(r): return r.band != "child" or r.activity == "free"),
		"children do not work")
	check_eq(Day13._day(w, b, 2000).filter(func(r): return r.id == child)[0].activity, "free", "free at work time")
	check_eq(Day13.floor_view(w, 1, id, plant, 0), {}, "not the other side's")


func test_sixty_in_the_open_and_the_rest_counted() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var rec := People13.record(w, id)
	Xeno.place_arrive(rec, "adult", "idle", 900)
	People13._house(b, rec)
	var total := 0
	var floors := 0
	for floor in b.understrike_floors:
		var v := Day13.floor_view(w, 0, id, int(floor.id), 0)
		var counted := 0
		for k in v.rest:
			counted += int(v.rest[k])
		check(v.residents.size() <= C3.DAY_OPEN and v.residents.size() + counted == int(v.total), "cap %d" % int(floor.id))
		total += int(v.total)
		floors += int(counted > 0)
	check_eq(total, Xeno.place_total(rec), "everybody is somewhere, once")
	check(floors > 0, "some were counted")
	var t0 := Time.get_ticks_usec()
	Day13.floor_view(w, 0, id, int(b.understrike_floors[1].id), 2000)
	print("    day13: %d residents, floor_view %d us" % [total, Time.get_ticks_usec() - t0])


func test_the_leaving_group_walks_portal_link_arriving() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var a: Dictionary = m[2]
	var id := int(b.id)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "evac13_start", "from": id, "to": a.id, "count": "all"})), "", "ordered")
	var job: Dictionary = w.sys_state.evac13[id]
	var seen := {}
	var group: Array = []
	var due := int(job.next)
	while w.tick < due:
		var e := Day13.evacuation(w, 0, id)
		group = e.ids
		if not seen.has(e.phase):
			seen[e.phase] = true
			var at := int(e.from_floor) if e.phase == "portal" else (int(e.to_floor) if e.phase == "arriving" else -1)
			if at >= 0:
				var where := id if e.phase == "portal" else int(a.id)
				var shown: Array = Day13.floor_view(w, 0, where, at).residents.filter(func(r): return r.activity == "evacuate")
				check_eq(shown.map(func(r): return r.id), group, "%s: the group on the portal floor" % e.phase)
		w.step()
	check_eq(seen.keys(), ["portal", "link", "arriving"], "in order")
	var there := People13.record(w, int(a.id))
	check(group.size() > 0 and group.all(func(rid): return Life13._cohort_of(there, rid) != ""), "they are the ones who arrived")
	w.sys_state.network13.links.values()[0].state = "collapsed"
	w.run_ticks(int(job.next) - w.tick + 1)
	if w.sys_state.has("evac13"):
		check_eq(Day13.evacuation(w, 0, id).phase, "waiting", "cut route")


func test_twin_floors_have_different_workers() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var first := _floor_of(b, "water_plant")
	var second := _floor_of(b, "commons")
	for floor in b.understrike_floors:
		if int(floor.id) == second:
			floor.room = {"id": w._new_id(), "type": "water_plant", "remaining_ticks": 0}
	Xeno.place_arrive(People13.record(w, id), "adult", "idle", 20)
	w.run_ticks(C3.PEOPLE_TICKS)
	var a: Array = Day13.floor_view(w, 0, id, first, 2000).workers
	var c: Array = Day13.floor_view(w, 0, id, second, 2000).workers
	check_eq([a.size(), c.size()], [5, 5], "both crewed")
	check(a.all(func(r): return not c.has(r)), "nobody holds two posts: %s %s" % [str(a), str(c)])
