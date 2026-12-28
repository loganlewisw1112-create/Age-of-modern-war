extends "res://tests/air13d_base.gd"
## G13 slice 5, owner's design point 11 (AIR_WING_DESIGNS.md, Gryphon): the Extract order brings the wounded along, straight down to the hospital floor.


func _men(w: SimWorld, at: Vector2, n: int) -> Array:
	var ids: Array = []
	for i in n:
		ids.append(w.spawn_unit("rifleman", 0, at + Vector2(i % 5, i / 5) * 0.8))
	return ids


## A bunker with a hospital floor and one Gryphon; the Seraphs stay in: `n` of them would fetch everybody first.
func _lift(w: SimWorld, beds := true) -> Array:
	var e := _medics(w, 0, beds)
	return [e, _craft(w, e, G)]


func _inside(w: SimWorld, e: Dictionary) -> Array:
	var H := _hosp(w, e)
	return [] if H.is_empty() else Hospital13.units_of(H).map(func(u): return int(u.id))


func test_the_wounded_come_along_and_go_to_the_hospital_floor() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 16)
	var fit := _men(w, at + Vector2(3, 0), 3)
	var hurt := _hurt(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "extract")
	var dead := _care(w, fit + hurt, 3000, func(): return String(c.leg) == "board")
	var u: Dictionary = w.entities[int(c.id)]
	for id in hurt:
		check(Vector2(w.entities[id].pos).distance_to(u.pos) > 1.5, "it does not land on a wounded man (%.1f)" % Vector2(w.entities[id].pos).distance_to(u.pos))
	var tail := -Vector2.from_angle(float(u.facing))
	check(tail.dot((Vector2(w.entities[hurt[0]].pos) - Vector2(u.pos)).normalized()) > 0.5, "its ramp is towards them")
	var teams := 0
	var from := []
	for i in 1200:
		if c.has("litters") and not (c.litters as Array).is_empty():
			from = [c.litters[0].from, int(c.litters[0].total)]
		teams = maxi(teams, (c.litters as Array).size() if c.has("litters") else 0)
		dead += _care(w, fit + hurt, 1)
		if c.leg != "board":
			break
	check_eq(teams, 1, "one litter team")
	if check_eq(from.size(), 2, "it walked"):
		check(Vector2(from[0]).distance_to(Vector2(u.pos) + tail * 1.9) < 0.05, "from the foot of the ramp, 7.6 m behind the middle (%s)" % [Vector2(from[0]) - Vector2(u.pos)])
	check_eq(Seraph13.patients(w, c).size(), 2, "both wounded aboard")
	check_eq((Craft13.unit_of(w, c).get("cargo", []) as Array).size(), 3, "and the three fit ones")
	var bed := {}
	dead += _care(w, fit + hurt, 4000, func():
		for id in _inside(w, e):
			bed[id] = true
		return c.state == "stowed" and bed.size() == 2)
	check(hurt.all(func(id): return bed.has(id)), "the wounded are on the hospital floor (%s)" % [bed.keys()])
	check(not fit.any(func(id): return bed.has(id)), "the others are not")
	check_eq(_reserve(e, fit).size(), 3, "they are in the bunker's reserve")
	check_eq(_seen("AirHospitalFull"), 0, "no complaint")
	dead += _care(w, fit + hurt, 6000, func(): return _reserve(e, hurt).size() == 2)
	check_eq(_reserve(e, hurt).size(), 2, "healed, into the reserve")
	check_eq(dead, [], "nobody died")
	_books_ok()


## Somebody in every bed, and nothing to treat them with.
func _fill_wards(w: SimWorld, e: Dictionary) -> void:
	var H := _hosp(w, e)
	H.doses = 0
	H.want = 0
	for i in Hospital13.free_beds(H):
		var id := w.spawn_unit("rifleman", 0, e.pos)
		var u: Dictionary = w.entities[id]
		w.entities.erase(id)
		u.wounded = true
		u.left13 = 500
		Hospital13.admit(w, H, u)
	check_eq(Hospital13.free_beds(H), 0, "every bed is taken")


func test_full_wards_say_so_and_a_free_bed_takes_them() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var H := _hosp(w, e)
	_fill_wards(w, e)
	var at := _spot(w, e, 14)
	var hurt := _hurt(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at}), "an extract for the wounded alone")
	var told := []
	var dead := _care(w, hurt, 6000, func():
		for ev in w.events:
			if ev.type == "AirHospitalFull":
				told.append(ev)
		return c.state == "stowed" and Seraph13.patients(w, c).size() == 2)
	check_eq(told.size(), 1, "one message")
	if told.is_empty():
		return
	check_eq(String(told[0].why), "The hospital floor is full. No hospital on the surface: they stay aboard, stable.", "in plain words")
	check_eq(int(told[0].aboard), 2, "with how many")
	check_eq(AirWing13.craft_page(w, int(c.id), 0).get("note", ""), told[0].why, "its page says it too")
	check_eq((AirWing13.craft_page(w, int(c.id), 0).get("stretchers", []) as Array).size(), 2, "and who lies aboard")
	check_eq(w.preview_command(_fly(c, "move", {"target": at})), "Its stretchers are not unloaded yet.", "it does not leave with them")
	check_eq(w.preview_command(_to(c, "air_unload")), "Its stretchers are not unloaded yet.", "and they are not put into the reserve")
	dead += _care(w, hurt, 1500)
	check_eq(dead, [], "longer than a bleeding man has: nobody died")
	check_eq(_reserve(e, hurt), [], "none of them counts as fit")
	for id in AirWing13._ids(H.pats).slice(0, 2):
		H.pats.erase(id)
	_care(w, hurt, 1500, func(): return hurt.all(func(id): return H.pats.has(id)))
	check(hurt.all(func(id): return H.pats.has(id)), "two beds free: the lift fetches them")
	check(not c.has("note"), "and the message goes")
	check_eq(w.preview_command(_fly(c, "move", {"target": at})), "", "it can fly again")


## There were beds when it set out for home, and none when it got there.
func test_the_wards_fill_while_it_is_on_its_way() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 14)
	var hurt := _hurt(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at}), "extract")
	var dead := _care(w, hurt, 6000, func(): return c.act == "home")
	check(not c.has("note"), "no complaint on the way")
	_fill_wards(w, e)
	var told := []
	dead += _care(w, hurt, 3000, func():
		for ev in w.events:
			if ev.type == "AirHospitalFull":
				told.append(ev)
		return c.state == "stowed")
	check_eq(told.map(func(ev): return [String(ev.why), int(ev.aboard)]), [["The hospital floor is full. They stay aboard, stable.", 2]], "one message when it is home")
	check_eq(AirWing13.craft_page(w, int(c.id), 0).get("note", ""), "The hospital floor is full. They stay aboard, stable.", "its page says it too")
	check_eq(Seraph13.patients(w, c).size(), 2, "both aboard")
	check_eq(dead, [], "nobody died")


func test_full_wards_and_a_hospital_on_the_surface() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	_hosp(w, e).lift.on = false
	var surf: Dictionary = w.entities[w.spawn_building("a_hospital", 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 8), true)]
	var at := _spot(w, e, 12)
	var fit := _men(w, at + Vector2(3, 0), 2)
	var hurt := _hurt(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "extract")
	var told := []
	var dead := _care(w, fit + hurt, 6000, func():
		for ev in w.events:
			if ev.type == "AirHospitalFull":
				told.append(String(ev.why))
		return hurt.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")))
	check_eq(told.size(), 1, "told once")
	check(told.size() == 1 and String(told[0]).begins_with("The medical lifts are stopped by your order. It takes them to the "), "why, and where to: %s" % [told])
	check(hurt.all(func(id): return w.entities.has(id) and Vector2(w.entities[id].pos).distance_to(surf.pos) < 8.0), "healed at that hospital")
	dead += _care(w, fit + hurt, 4000, func(): return c.state == "stowed")
	check_eq(_reserve(e, fit).size(), 2, "the others came home with it")
	check_eq(dead, [], "nobody died")


func test_without_any_hospital_the_wounded_are_left() -> void:
	var w := _air_world()
	var r := _lift(w, false)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 14)
	var fit := _men(w, at + Vector2(3, 0), 2)
	w.spawn_unit("medic", 0, _spot(w, e, 5)) if not Content.unit("medic").is_empty() else 0
	Medical._state(w)
	var hurt := _men(w, at, 1)
	Medical.wound(w, w.entities[hurt[0]])
	check(w.preview_command(_fly(c, "extract", {"target": at})).begins_with("No hospital could take its wounded"), "it says why: %s" % w.preview_command(_fly(c, "extract", {"target": at})))
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "the others can come")
	_until(w, 5000, "they are home", func(): return c.state == "stowed" and _reserve(e, fit).size() == 2)
	check_eq(Seraph13.patients(w, c).size(), 0, "without the wounded man")
	check_eq(w.preview_command(_fly(c, "extract", {"target": at + Vector2(0, 14)})), "Choose the troops it shall pick up.", "nobody at all: as before")


## More than it can carry: what it brought gets off at home and it flies again for the rest, the fit and the wounded.
func test_two_trips() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 14)
	var fit := _men(w, at + Vector2(3, 0), 20)
	var most := 0
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "twenty")
	for i in 60:
		_go(w, 200)
		most = maxi(most, (Craft13.unit_of(w, c).get("cargo", []) as Array).size())
		if _reserve(e, fit).size() == 20:
			break
	check_eq(most, 16, "sixteen at a time")
	check_eq(_reserve(e, fit).size(), 20, "all twenty are home")
	_until(w, 3000, "it rests", func(): return c.state == "stowed" and not bool(c.go))
	var more := _men(w, at + Vector2(3, 0), 14)
	var hurt := _hurt(w, at, 4, 100000)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": more}), "fourteen, and four wounded")
	_care(w, more + hurt, 6000, func(): return c.leg == "up")
	check_eq((Craft13.unit_of(w, c).get("cargo", []) as Array).size() + Seraph13.patients(w, c).size(), 16, "full: who was called has his seat")
	_care(w, more + hurt, 6000, func(): return Craft13.below(c))
	var cars: Array = _hosp(w, e).cars
	var stuck := func():
		for car in cars:
			car.merge({"hp": 0, "down": true}, true)
		return not Craft13.below(c)
	_care(w, more + hurt, 1500, stuck)
	check(Craft13.below(c) and not Seraph13.patients(w, c).is_empty(), "nobody takes them off: it waits below")
	_care(w, more + hurt, 6000, func(): return not Craft13.below(c))
	check_eq(Seraph13.patients(w, c), [], "it goes for the others only when the last stretcher is out")
	var dead := _care(w, more + hurt, 12000, func(): return _reserve(e, more + hurt).size() == 18)
	check_eq(_reserve(e, more + hurt).size(), 18, "the second trip brings the last two")
	check_eq(dead, [], "nobody died")
	_books_ok()


func test_who_was_called_has_his_seat() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 14)
	var called := _men(w, at + Vector2(3, 0), 14)
	var hurt := _hurt(w, at, 6, 100000)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": called}), "extract")
	_until(w, 2000, "it is down", func(): return c.leg == "board")
	for id in called:   # they are slow: the litter team works faster
		w.entities[id].hold13 = w.entities[id].pos
	var most := 0
	for i in 800:
		for id in called:
			if w.entities.has(id):
				w.entities[id].pos = w.entities[id].hold13
		_go(w, 1)
		most = maxi(most, Seraph13.patients(w, c).size())
	check_eq(most, 2, "two seats are free, two wounded are carried in, and the others lie there until the troops are aboard")
	for id in called:
		if w.entities.has(id):
			w.entities[id].erase("hold13")
	_care(w, called + hurt, 3000, func(): return c.leg == "up")
	check_eq((Craft13.unit_of(w, c).get("cargo", []) as Array).size(), 14, "all fourteen have their seat")
	_books_ok()


func test_shot_down_with_wounded_and_troops_aboard() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 16)
	var fit := _men(w, at + Vector2(3, 0), 2)
	var hurt := _hurt(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "extract")
	_care(w, fit + hurt, 6000, func(): return c.act == "home")
	check_eq(Seraph13.patients(w, c).size(), 2, "two wounded aboard")
	w.destroy(int(c.id), "shot", 1)
	_go(w, 1)   # its cargo is settled at the end of the tick in which it falls (Transport.sweep)
	var dead := _care(w, fit + hurt, 2)
	dead.sort()
	check_eq(dead, fit, "the troops die with it, each counted once")
	check(hurt.all(func(id): return _where(w, id) == ["outside"] and not w.entities[id].has("evac_by")), "the wounded lie on the ground, as after any lost ambulance")
	check(not w.sys_state.medical.carriers.has(int(c.id)), "no ghost carrier")
	_books_ok()


func test_saved_with_wounded_aboard_and_on_the_stretcher() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var at := _spot(w, e, 12)
	var fit := _men(w, at + Vector2(3, 0), 2)
	var hurt := _hurt(w, at, 3)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": fit}), "extract")
	for stop in [func(x, k): return k.leg == "board" and Seraph13.patients(x, k).size() == 1, func(x, k): return k.act == "home", func(_x, k): return k.state == "stowed"]:
		_care(w, fit + hurt, 6000, func(): return stop.call(w, c))
		var o := _copy(w)
		w.run_ticks(400)
		o.run_ticks(400)
		check_eq(o.state_hash(), w.state_hash(), "the loaded game goes on the same (%s %s %s)" % [c.state, c.act, c.leg])


func _copy(w: SimWorld) -> SimWorld:
	var path := "user://s5_extract_test.sav"
	SaveSystem.save(w, path)
	var o: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	return o


# ---------------------------------------------------------------- a Field Aid Station on the surface (medical.gd: it heals only the lightly wounded)
const AID := "The Field Aid Station takes only the lightly wounded"
const STOPPED := "The medical lifts are stopped by your order. "


func _aid(w: SimWorld, e: Dictionary) -> Dictionary:
	return w.entities[w.spawn_building("a_field_hospital", 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 8), true)]


## Stowed, empty: this order must launch.
func _next_flies(w: SimWorld, c: Dictionary, at: Vector2, how: String) -> void:
	check_eq((Craft13.unit_of(w, c).get("cargo", []) as Array).size(), 0, "%s: nobody aboard any more" % how)
	var men := _men(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": men}), "%s: the next extract" % how)
	_until(w, 2500, "%s: it is out for them" % how, func(): return c.state == "out" and c.act == "mission")
	check_eq(String((c.mission as Dictionary).get("kind", "")), "extract", "%s: with this order" % how)


## Two light, one who has lain too long: the station heals the two, the third waits aboard until the medical lift runs; then the next order launches.
func test_a_field_station_heals_the_light_ones_and_the_next_order_flies() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	_hosp(w, e).lift.on = false
	var aid := _aid(w, e)
	var at := _spot(w, e, 12)
	var hurt := _hurt(w, at, 2, 9000) + _hurt(w, at + Vector2(0, 1), 1, 100000)
	_ok(w, _fly(c, "extract", {"target": at}), "extract")
	var dead := _care(w, hurt, 3000, func(): return Seraph13.patients(w, c).size() == 3)
	w.sys_state.medical.wounded[hurt[2]] = Medical.light_ticks() - 1
	var notes := {}
	var stood := [false]
	dead += _care(w, hurt, 6000, func():
		notes[String(c.get("note", ""))] = true
		stood[0] = stood[0] or c.leg == "out" and c.goal == "bring"
		return c.state == "stowed")
	check(stood[0], "it stood at the station")
	for id in hurt.slice(0, 2):
		check(w.entities.has(id) and not w.entities[id].has("wounded") and Vector2(w.entities[id].pos).distance_to(aid.pos) < 8.0, "healed there")
	check(notes.has(STOPPED + "It takes them to the Field Aid Station."), "why, and where to (%s)" % [notes.keys()])
	check_eq(String(c.get("note", "")), STOPPED + AID + ": they stay aboard, stable.", "why the third is still aboard")
	check_eq(_where(w, hurt[2]), ["aboard"], "the third")
	var cmd := _fly(c, "extract", {"target": at, "unit_ids": _men(w, at, 1)})
	check_eq(w.preview_command(cmd), "Its stretchers are not unloaded yet.", "no order before he is out, and it says so")
	w.submit(cmd)
	_go(w, 2)
	check_eq(evs.filter(func(ev): return ev.type == "CommandRejected").map(func(ev): return String(ev.reason)), ["Its stretchers are not unloaded yet."], "sent all the same: the player is told")
	_hosp(w, e).lift.on = true
	for o in [_copy(w), w]:   # the loaded game first
		var k := Craft13.craft(o, int(c.id))
		dead += _care(o, hurt, 1500, func(): return Seraph13.patients(o, k).is_empty() and k.state == "stowed")
		check(_inside(o, _entrance(o, e)).has(hurt[2]), "the medical lift has fetched him")
		_next_flies(o, k, at, "loaded" if o != w else "played on")
	check_eq(dead, [], "nobody died")


func _entrance(w: SimWorld, e: Dictionary) -> Dictionary:
	return w.entities[int(e.id)]


## Nobody aboard whom the station takes: it does not go there, no stretcher is carried in, and the note names the cause.
func test_it_does_not_stand_at_a_station_that_takes_nobody() -> void:
	var w := _air_world()
	var r := _lift(w)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	_hosp(w, e).lift.on = false
	_aid(w, e)
	var at := _spot(w, e, 12)
	var hurt := _hurt(w, at, 3, 9000)
	_ok(w, _fly(c, "extract", {"target": at}), "extract")
	var dead := _care(w, hurt, 3000, func(): return Seraph13.patients(w, c).size() == 3)
	for id in hurt:
		w.sys_state.medical.wounded[id] = Medical.light_ticks() - 1
	var stood := [false]
	dead += _care(w, hurt, 6000, func():
		stood[0] = stood[0] or String(c.get("goal", "")) == "bring"
		return c.state == "stowed")
	check(not stood[0], "straight home")
	check_eq(String(c.get("note", "")), STOPPED + AID + ": they stay aboard, stable.", "why")
	check_eq(w.preview_command(_fly(c, "deliver")), AID + ".", "nor by order")
	_hosp(w, e).lift.on = true
	dead += _care(w, hurt, 2500, func(): return Seraph13.patients(w, c).is_empty())
	check_eq(dead, [], "nobody died")
	_next_flies(w, c, at, "after the lift ran")


## Nothing but a station: who has lain too long would block its cabin for good. He is not taken up, the order says so; who is light is healed there.
func test_only_a_field_station() -> void:
	var w := _air_world()
	var r := _lift(w, false)
	var e: Dictionary = r[0]
	var c: Dictionary = r[1]
	var aid := _aid(w, e)
	var at := _spot(w, e, 12)
	var bad := _hurt(w, at, 1, Medical.light_ticks() + 200)[0] as int   # light now, not any more when it could be there
	check_eq(w.preview_command(_fly(c, "extract", {"target": at})), AID + ", and these are not: build a hospital floor in its bunker, or a hospital on the surface.", "refused, and why")
	w.sys_state.medical.wounded[bad] = 3000
	var light := _hurt(w, at + Vector2(1, 0), 2, 9000)
	_ok(w, _fly(c, "extract", {"target": at}), "with light ones it goes")
	_care(w, light, 4000, func(): return c.leg == "board")
	w.sys_state.medical.wounded[bad] = Medical.light_ticks() + 5
	var most := [0]
	_care(w, light, 6000, func():
		most[0] = maxi(most[0], Seraph13.patients(w, c).size())
		return c.state == "stowed")
	check_eq(most[0], 2, "the two light ones")
	for id in light:
		check(w.entities.has(id) and not w.entities[id].has("wounded") and Vector2(w.entities[id].pos).distance_to(aid.pos) < 8.0, "healed at the station")
	check(not c.has("note") or not String(c.note).contains("aboard"), "nobody stays aboard")
	check((c.again as Dictionary).is_empty() and not bool(c.go), "and it does not go out again for the other one")
	var o := _copy(w)
	_next_flies(o, Craft13.craft(o, int(c.id)), at, "loaded")
	_next_flies(w, c, at, "played on")


## Whom it was to fetch is gone before it is up: it turns round and says so.
func test_nobody_waits_there_any_more() -> void:
	var w := _air_world()
	var r := _lift(w)
	var c: Dictionary = r[1]
	var at := _spot(w, r[0], 14)
	var men := _men(w, at, 2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": men}), "extract")
	_until(w, 2500, "on its way up", func(): return c.state == "out" and c.act == "rise")
	for id in men:
		w.destroy(id, "test", 1)
	_until(w, 400, "home at once", func(): return c.act == "home")
	check_eq(String(c.get("note", "")), "Nobody waits there any more.", "and why")


## Owner's design, point 6: it lands where the ground is clear and flat, level from nose to tail.
func test_level_ground_only() -> void:
	var w := _air_world()
	var r := _lift(w)
	var c: Dictionary = r[1]
	var at := w.cell_of(_spot(w, r[0], 14))
	var keep: Dictionary = w.map.duplicate()
	var hill := PackedByteArray()
	hill.resize(int(w.map.w) * int(w.map.h))
	hill.fill(1)
	w.map.height = hill
	w.map.erase("ramps")
	var plain: Vector2i = Craft13.landing_spot(w, c, at, 6)
	check(plain.x >= 0, "level everywhere: it finds a place")
	for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(3, -3)]:
		w.map.height = hill.duplicate()
		w.map.height[(plain.y + d.y) * int(w.map.w) + plain.x + d.x] = 2
		check(Craft13.landing_spot(w, c, plain, 0).x < 0, "a step at %s, under the aircraft: not there" % d)
		check_eq(Craft13.landing_spot(w, c, plain, 0, false), plain, "only when nothing else is left")
		var other: Vector2i = Craft13.landing_spot(w, c, plain, 8)
		check(other.x >= 0 and other != plain, "but beside it")
	w.map.height = hill.duplicate()
	w.map.height[plain.y * int(w.map.w) + plain.x + 4] = 2
	check_eq(Craft13.landing_spot(w, c, plain, 0), plain, "a step beside it does not matter")
	for i in hill.size():
		w.map.height[i] = 1 + i % 2   # not level anywhere
	check(w.preview_command(_fly(c, "land", {"target": Vector2(plain)})) == "There is no open, level ground for it to land there.", "it says so")
	w.map = keep
