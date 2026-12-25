extends "res://tests/test_base.gd"
## G13 slice 3 POP-02: the residents drawn on the open floor are the ones the simulation has there, they walk where people can walk, all of them move,
## each can be clicked, never more than 60 together, and drawing them writes nothing.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Life = preload("res://presentation/view/life_view13.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const R = preload("res://presentation/view/residents13.gd")

const ON := {"network13": true, "civil13": true, "land": true, "practice13": true, "practice13_s3": true}
const DT := 0.05
const NEAR := [Vector2.ZERO, Vector2(0.05, 0), Vector2(-0.05, 0), Vector2(0, 0.05), Vector2(0, -0.05)]   # 20 cm: a shoulder past a corner


func _made() -> Array:
	var w := make_world(ON.duplicate())
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.sys_state.food12.sides[0].food = 100000
	w.run_ticks(C3.PEOPLE_TICKS)
	return [w, w.entities[ids[1]], w.entities[ids[0]]]


func _index(b: Dictionary, type: String) -> int:
	for i in b.understrike_floors.size():
		if Life13.floor_type(b.understrike_floors[i]) == type:
			return i
	return 0


func _view(w: SimWorld, b: Dictionary, index: int) -> Node2D:
	R.threaded = false
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.fid = 0
	v.entrance_id = int(b.id)
	v.floor_index = index
	v.content_rect = Rect2(0, 60, 1920, 1020)
	v._update_dig()
	v._update_portals(0.0)
	return v


func _done(v: Node2D) -> void:
	v._residents.leave()
	v.free()
	R.threaded = true


## The next moment of the day (the day plan follows the tick; the rest of the world stands still).
func _go(w: SimWorld, v: Node2D, ticks := 1) -> void:
	for i in ticks:
		w.tick += 1
		v._residents.pulse(v, DT, true)


func _start(w: SimWorld, v: Node2D, day: int) -> void:
	w.tick = (w.tick / C3.DAY_TICKS + 1) * C3.DAY_TICKS + day
	v._residents.pulse(v, 0.0, true)


func test_who_is_drawn_is_who_the_simulation_has_there() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var seen := 0
	var walkers := 0
	var late := 0
	for b in [m[1], m[2]]:
		for index in b.understrike_floors.size():
			var floor: Dictionary = b.understrike_floors[index]
			var v := _view(w, b, index)
			var r = v._residents
			_start(w, v, 1100)
			for k in 38:
				_go(w, v, 20)
				var want: Array = Day13.floor_view(w, 0, int(b.id), int(floor.id)).residents
				var ids: Array = want.map(func(x): return int(x.id))
				var before: Array = Day13.floor_view(w, 0, int(b.id), int(floor.id), w.tick - 10).residents.map(func(x): return int(x.id))
				for id in ids.filter(func(i): return before.has(i)):          # half a second to set out on the stairs
					late += int(not r.people.has(id) and not r.painted.has(id))
					check(r.people.has(id) or r.painted.has(id) or r.people.size() + r.painted.size() >= 58, "floor %d tick %d: resident %d is there" % [index, w.tick, id])
				for id in r.people:
					check(ids.has(id) or r.people[id].extra, "floor %d tick %d: %d is listed or walking in or out" % [index, w.tick, id])
					walkers += int(r.people[id].extra)
				check(r.people.size() + r.painted.keys().filter(func(id): return not r.people.has(id)).size() <= 60, "at most 60: %d" % r.people.size())
				seen += ids.size()
			_done(v)
	check(late * 20 < seen, "only a full floor makes people wait on the stairs: %d of %d" % [late, seen])
	check(seen > 500 and walkers > 50, "people were there: %d, walking in or out %d" % [seen, walkers])


func test_nobody_stands_in_a_wall_or_a_machine_or_on_another() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var steps := 0
	for type in ["commons", "residential", "water_plant", ""]:
		var index := _index(b, type) if type != "" else 0
		var floor: Dictionary = b.understrike_floors[index]
		var v := _view(w, b, index)
		var r = v._residents
		_start(w, v, 1000)
		var blocked := {}
		for c in Life.manifest(type).get("blocked", []) if type != "" else []:
			blocked[Vector2i(c[0], c[1])] = true
		var plan: Image = Image.load_from_file(ProjectSettings.globalize_path(R.DIR + "plan/%s.png" % type)) if type != "" else null
		for t in 700:
			_go(w, v)
			var spots := {}
			for id in r.people:
				var a: Dictionary = r.people[id]
				if not a.spot.is_empty():
					check(not spots.has(a.spot.key), "%s: one person at %s" % [type, a.spot.key])
					spots[a.spot.key] = id
				if a.steps.is_empty() or not a.steps[0].get("open", false):
					continue
				var c := Vector2i((a.at as Vector2).floor())
				var s: Dictionary = a.steps[0]
				if float(s.get("gone", 0.0)) < 0.35 or float(s.len) - float(s.gone) < 0.35:
					continue          # stepping away from a chair or up to one
				steps += 1
				var near := NEAR.map(func(d): return Vector2i(((a.at as Vector2) + d).floor()))
				check(near.any(func(n): return r._grid.has(n) and not blocked.has(n)), "%s tick %d: %d walks on open floor, not %s" % [type, w.tick, id, c])
				if plan != null and c.x >= 0 and c.y >= 0:
					var clear := NEAR.any(func(d): return plan.get_pixelv(Vector2i((((a.at as Vector2) + d) * 8.0).clamp(Vector2.ZERO, Vector2(159, 111)))).r < 0.5)
					check(clear, "%s tick %d: %d walks round the furniture at %s" % [type, w.tick, id, a.at])
		_done(v)
	check(steps > 5000, "people walked: %d" % steps)


func test_nobody_pops_up_jumps_or_stands_frozen() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var came := 0
	var went := 0
	for type in ["commons", "residential", ""]:
		var v := _view(w, b, _index(b, type) if type != "" else 0)
		var r = v._residents
		_start(w, v, 900)
		var last := {}
		var still := {}
		for t in (1800 if type == "commons" else 1100):
			_go(w, v)
			for id in r.people:
				var a: Dictionary = r.people[id]
				if last.has(id):
					var d := (a.at as Vector2).distance_to(last[id][0])
					check(d <= R.RUN_MS / R.TILE_M * DT * 1.6 + 0.0001 or String(a.clip) in ["lie_l", "lie_r", "climb", "sitdn"], "%s: %d moves %.3f tiles in a step (%s)" % [type, id, d, a.clip])
				else:
					came += 1
					check((a.at as Vector2).distance_to(R.STAIR_FOOT) < 0.4 or t == 0 or float(a.fade) < 0.3, "%s: %d comes in by the stairs, not at %s" % [type, id, a.at])
				var now := [a.clip, a.frame, a.at]
				if still.has(id) and still[id][0] == now:
					check(w.tick - still[id][1] < 40, "%s: %d has moved in the last two seconds (%s %d)" % [type, id, a.clip, a.frame])
				else:
					still[id] = [now, w.tick]
			for id in last:
				if not r.people.has(id):
					went += 1
					still.erase(id)
					check((last[id][0] as Vector2).distance_to(R.STAIR_FOOT) < 0.4 or last[id][1] < 0.3, "%s: %d goes out by the stairs, not at %s" % [type, id, last[id][0]])
			last = {}
			for id in r.people:
				last[id] = [r.people[id].at, r.people[id].fade]
		_done(v)
	check(came > 60 and went > 20, "they came %d and went %d" % [came, went])


## A face shows toward the viewer (at least 4 pixels of skin in the head, twice as many as from behind); from behind it is hair or cap.
func test_faces_look_at_the_viewer() -> void:
	const Rig := preload("res://tools/art/g13_life_residents.gd")
	var looks := Rig.looks()
	for look in R.manifest().vehicles:
		var e: Dictionary = R.manifest().vehicles[look]
		var img := Image.load_from_file(ProjectSettings.globalize_path(R.DIR + String(e.file)))
		var x := int(e.start.idle12) * int(e.fw)
		var toward := Rig.skin_seen(img, looks[look], x, 1)
		var away := Rig.skin_seen(img, looks[look], x, 5)
		check(toward >= 4 and toward >= 2 * away, "%s: %d pixels of skin toward the viewer, %d from behind" % [look, toward, away])
	check_eq(R.manifest().vehicles.size(), looks.size(), "every look has its sheet")


## The feet: a walking figure's picture follows the ground covered, one cycle a stride.
func test_the_feet_do_not_slide() -> void:
	var m := _made()
	var v := _view(m[0], m[1], _index(m[1], "commons"))
	var r = v._residents
	for id in [1, 2, 3, 4, 5, 6]:
		var a: Dictionary = r._new({"id": id, "band": ["adult", "elder", "child"][id % 3], "job": "", "activity": "meal", "home": 0, "work": -1})
		a.steps = [{"t": "walk", "pts": [Vector2(6, 6), Vector2(16, 6)]}]
		a.face = 7
		var stride := float(a.art.anim61.motion12.gait.stride_m)
		var x0 := 0.0
		var f0 := -1
		var cycles := 0
		for i in 900:
			r._walk(a, a.steps[0], DT, false) if not a.steps.is_empty() else null
			if String(a.clip) == "move12":
				if f0 > 6 and int(a.frame) < 3:
					if cycles > 0:
						check(absf((a.at.x - x0) * R.TILE_M - stride) < 0.2, "%s: a cycle of steps covers a stride" % a.look)
					x0 = a.at.x
					cycles += 1
				f0 = int(a.frame)
		check(cycles > 5, "it walked")
	_done(v)


func test_each_can_be_clicked_where_it_is_drawn() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var v := _view(w, m[1], _index(m[1], "commons"))
	var r = v._residents
	Life.threaded = false
	_start(w, v, 1250)
	_go(w, v, 100)
	v._fit()
	v._object_items(v.current_floor())
	var got: Array = v.residents_drawn()
	var ids: Array = got.map(func(g): return int(g.id))
	for id in r.people:
		check(ids.has(id), "%d has a rectangle" % id)
		var a: Dictionary = r.people[id]
		var at: Vector2 = v.to_screen(a.at, float(a.z) * R.PX_M) if a.z >= 0.0 else Vector2.INF
		for g in got:
			if int(g.id) == id and a.z >= 0.0:
				check(g.rect is Rect2 and (g.rect as Rect2).grow(6.0 * v._scale).has_point(at), "%d: the rectangle %s is where the feet are, %s" % [id, g.rect, at])
				check(g.rect.size.y >= 6.0 * v._scale and g.rect.size.y <= 34.0 * v._scale and g.rect.size.x <= 30.0 * v._scale, "%d: as big as a person" % id)
	check_eq(ids.size(), r.people.size() + r.painted.keys().filter(func(id): return not r.people.has(id)).size(), "each once")
	var before := -INF
	for g in got:
		if r.people.has(int(g.id)):
			var key: float = r.people[int(g.id)].at.x + r.people[int(g.id)].at.y
			check(floorf(key) >= floorf(before) - 0.001, "back to front")
			before = key
	Life.threaded = true
	_done(v)


## A painted worker stands for the resident at a filled post; no second figure does that work.
func test_no_second_person_at_a_painted_post() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var n := 0
	for type in ["water_plant", "medicine_lab", "hydroponics", "life_support", "commons"]:
		var v := _view(w, b, _index(b, type))
		var r = v._residents
		Life.threaded = false
		Life.pulse(w, b, true)
		_start(w, v, 2500)
		_go(w, v, 20)
		var filled := int(Day13.floor_view(w, 0, int(b.id), int(v.current_floor().id)).filled)
		check(r.painted.size() == filled, "%s: %d painted for %d filled posts" % [type, r.painted.size(), filled])
		n += filled
		for a in r.people.values():
			check(not String(a.clip).begins_with("work"), "%s: nobody else works at a post" % type)
		v._fit()
		v._object_items(v.current_floor())
		for id in r.painted:
			check(v.residents_drawn().any(func(g): return int(g.id) == id and g.rect.size.y > 8.0), "%s: the painted worker %d can be clicked" % [type, id])
		Life.threaded = true
		_done(v)
	check(n > 5, "posts were filled")


func test_the_evacuated_walk_into_the_portal_and_out_of_the_other() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var a: Dictionary = m[2]
	var doors: Array = []
	for bunker in [b, a]:
		for i in bunker.understrike_floors.size():
			if bunker.understrike_floors[i].get("works", []).any(func(x): return x.get("template", "") == "portal"):
				doors.append(i)
				break
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "evac13_start", "from": int(b.id), "to": int(a.id), "count": "all"})), "", "ordered")
	var out := _view(w, b, doors[0])
	var into := _view(w, a, doors[1])
	var bags := {}
	var through := 0
	var arrived := {}
	for t in 700:
		w.step()
		for v in [out, into]:
			var had: Dictionary = {}
			for id in v._residents.people:
				had[id] = v._residents.people[id].at
			v._update_portals(DT)
			v._residents.pulse(v, DT, true)
			for id in v._residents.people:
				var p: Dictionary = v._residents.people[id]
				if String(p.clip) == "bag":
					bags[id] = true
				if v == into and String(p.row.activity) == "evacuate" and p.at.y > -4.5:
					arrived[id] = true
			for id in had:
				if v == out and not v._residents.people.has(id) and had[id].y < -4.0:
					through += 1
	check(bags.size() >= 10, "they carry a bag: %d" % bags.size())
	check(through >= 10, "they go in at the mouth: %d" % through)
	check(arrived.size() >= 10, "they come out of the other mouth: %d" % arrived.size())
	_done(out)
	_done(into)


func test_the_view_writes_nothing_and_g13_off_has_nobody() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var hash := w.state_hash()
	var tick := w.tick
	var v := _view(w, b, _index(b, "commons"))
	_start(w, v, 1250)
	_go(w, v, 300)
	v._object_items(v.current_floor())
	check(v.residents_drawn().size() > 10 and v.material != null, "people were drawn")
	w.tick = tick
	check_eq(w.state_hash(), hash, "the world is as it was")
	v._residents.pulse(v, DT, false)
	v._residents.leave()
	check(v.material == null and v.residents_drawn().is_empty(), "closing leaves nothing behind")
	_done(v)
	var off := make_world({"land": true})
	off.step()
	var plain := _view(off, {"id": -1}, 0)
	plain._residents.pulse(plain, DT, true)
	check(plain._residents.people.is_empty() and plain.material == null, "nobody without the civil rule")
	_done(plain)
