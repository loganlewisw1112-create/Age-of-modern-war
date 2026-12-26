extends "res://tests/rail13_base.gd"
## G13 slice 4: what the bunker screen and the surface map show of the railway (presentation/view/rail_view13.gd, rail_surface13.gd): the right
## picture for a state, trains and lift that never jump, and a world that is not touched.

const View = preload("res://presentation/view/rail_view13.gd")
const Surface = preload("res://presentation/view/rail_surface13.gd")
const FRAMES := 3                 # pictures a tick (60 a second)
const STEP := 0.16                # tiles a picture: twice a train's 4.8 tiles a second


func _line(floor := 0) -> Dictionary:
	var w := _world()
	var es := _bunkers(w, 3)
	_link(w, es[0], es[1], 40)
	_link(w, es[1], es[2], 40)
	_station(w, es[0], floor)
	_station(w, es[2], 0)
	_hub(w, es[1])
	return {"w": w, "es": es, "train": _train(w, es[0], ["engine", "freight", "vehicle"])}


func test_run_in_joins_the_link_without_a_jump() -> void:
	check_eq(View.run_in(0.0), 0.0, "at the berth")
	var last := 0.0
	for i in range(1, 400):
		var off := View.run_in(i * 0.1)
		check(off > last and off - last <= 0.1001, "moves on, never faster than the train (%.1f)" % (i * 0.1))
		last = off


func test_every_picture_named_is_there() -> void:
	for type in C4.CARS:
		for name in ["idle", "move12_0", "move12_7", "damaged_light", "damaged_heavy"]:
			check(View.car_tex(type, name, 4, Color.BLUE) != null, "%s %s" % [type, name])
	for n in [3, 24]:
		check(View.car_tex("freight", "load_%02d" % n, 4, Color.BLUE) != null and View.car_tex("freight", "loadopen_%02d" % n, 4, Color.BLUE) != null, "load %d" % n)
	for n in 5:
		check(View.car_tex("vehicle", "swing_%d" % n, 4, Color.BLUE) != null, "swing %d" % n)
	for rec in [["station", ["ground", "ground_dark", "ground_damaged", "ground_ruin", "stage_dig", "stage_shell", "stage_fit", "gate_n", "gate_s", "lift_deck", "lift_gate", "door"]],
			["hub", ["ground", "ground_dark", "ground_damaged", "ground_ruin", "stage_prep", "stage_bed", "gate_w", "mouth", "gantry", "shunter"]],
			["shaft", ["inside", "inside_dark", "front"]], ["hatch", ["ground", "leaves"]]]:
		for name in rec[1]:
			var p := View.prop(rec[0], name)
			check(not p.is_empty() and FileAccess.file_exists(View.ROOT + String(p.get("file", "?"))), "%s %s" % [rec[0], name])


func test_look_picks_the_floor_and_the_berth() -> void:
	var s := _line(1)
	var w: SimWorld = s.w
	var a: Dictionary = s.es[0]
	var at := View.look(w, a, 1)
	check_eq(String(at.station.state), "done", "the station's floor")
	check_eq(at.trains.size(), 1, "its train stands there")
	check_eq(String(at.trains[0].place), "home", "on the home track")
	var over := View.look(w, a, 0)
	check(over.station.is_empty() and over.trains.is_empty() and bool(over.shaft), "the floor above shows the lift's shaft only")
	check(not bool(View.look(w, a, 2).shaft), "the floor below shows nothing")
	check_eq(View.wall_gap(a.understrike_floors[1]), range(3, 12), "the station's own wall")
	check_eq(View.wall_gap(s.es[1].understrike_floors[-1]), [6, 7, 8], "the hub's mouth")
	check_eq(View.wall_gap(a.understrike_floors[0]), [], "a plain floor keeps its wall")
	a.understrike_floors[1].room.remaining_ticks = 100   # the power room is out, and so is the grid
	w.factions[0].power_prod = 0
	check(not bool(View.look(w, a, 1).power), "no power is seen")
	a.understrike_floors[1]["repair_ticks"] = 100
	check_eq(String(View.look(w, a, 1).wear), "ruin", "wrecked")
	a.understrike_floors[1]["repair_ticks"] = 30
	check_eq(String(View.look(w, a, 1).wear), "damaged", "half restored")


## Follows a goods run through both stations and the hub on all three floors at 60 pictures a second.
func test_a_train_never_jumps() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var es: Array = s.es
	_fill(w, es[0], "ore", 400)
	_ok(w, _cmd("network13_ship", es[0], {"key": "ore", "pallets": 16, "to_bunker": int(es[2].id)}), "ship")
	var views: Array = []
	for i in 3:
		views.append({"v": View.new(), "e": es[i], "floor": 3 if i == 1 else 0, "last": {}, "worst": 0.0, "seen": 0, "where": ""})
	for n in 1500:
		w.step()
		for f in FRAMES:
			for rec in views:
				rec.v.step(w, rec.e, rec.floor, f == 0, 1.0 / 60.0)
				var now := {}
				for tr in rec.v.data.trains:
					var p: Vector3 = rec.v.car_at(tr, 0)
					var in_sight: bool = (p.x > -2.0 and p.x < 22.0) if String(tr.place) == "hub" else (p.y > -2.0 and p.y < 11.0)
					if in_sight:
						now[int(tr.id)] = p
						rec.seen = int(rec.seen) + 1
						if rec.last.has(int(tr.id)):
							var d := Vector2(p.x, p.y).distance_to(Vector2(rec.last[int(tr.id)].x, rec.last[int(tr.id)].y))
							if d > float(rec.worst):
								rec.worst = d
								rec.where = "tick %d %s %s d %.2f" % [w.tick, tr.place, tr.state, tr.d]
				rec.last = now
		if String(s.train.state) == "idle" and n > 200:
			break
	check_eq(String(s.train.state), "idle", "the run was made")
	for i in 3:
		check(int(views[i].seen) > 60, "bunker %d saw the train (%d pictures)" % [i + 1, views[i].seen])
		check(float(views[i].worst) <= STEP, "bunker %d: the longest step was %.3f tiles (%s)" % [i + 1, views[i].worst, views[i].where])


func test_the_lift_moves_softly_and_its_load_with_it() -> void:
	var s := _line(1)
	var w: SimWorld = s.w
	var a: Dictionary = s.es[0]
	var u := _park(w, a, "a_old_tank", 1)
	_ok(w, _cmd("rail13_lift", a, {"vehicle_ids": [int(u.id)], "to": "surface"}), "ride up")
	var v = View.new()
	var last := INF
	var top := -INF
	var worst := 0.0
	var aboard := false
	for n in 900:
		w.step()
		for f in FRAMES:
			v.step(w, a, 1, f == 0, 1.0 / 60.0)
			var h: float = v.deck_height()
			if last != INF:
				worst = maxf(worst, absf(h - last))
			last = h
			top = maxf(top, h)
			aboard = aboard or not (v.data.lift.units as Array).is_empty()
		if String(w.sys_state.rail13.lifts[int(a.id)].state) == "idle" and n > 30:
			break
	check(aboard, "the tank rode")
	check(top > 14.0, "the deck reached the surface, two floors up (%.1f m)" % top)
	check(worst < 0.35, "no step above 0.35 m a picture (%.3f)" % worst)
	check_eq(View.lift_show(0.0, 120), 0.0, "it starts where it stood")
	check_eq(View.lift_show(1.0, 120), 1.0, "and ends at the door")


func test_surface_lines_trains_and_hatch() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var lid := int(w.sys_state.rail13.tracks.keys()[0])
	Rail13.cut_track(w, lid, [5], "test")
	var l: Dictionary = Surface.lines(w, 0)[0]
	check(l.cut.has(5) and not l.laid.has(5) and l.laid.has(6), "the cut tile is marked, its neighbours stay")
	check_eq(Surface.lines(w, 1), [], "the other side sees nothing")
	var c := Surface.Rail13.Lift13.hatch_cell(w, s.es[0])
	var e: Dictionary = s.es[0]
	check(c != Vector2i(-1, -1), "a place for the hatch")
	check(not Rect2i(c, Vector2i(3, 3)).intersects(Rect2i(e.cell, Vector2i(int(e.size), int(e.size)))), "beside the entrance, not under it")
	check(not Surface.hatch_open({"state": "idle", "up": true, "depth": 0.0}), "shut at rest")
	check(Surface.hatch_open({"state": "leaving", "up": true, "depth": 0.0}), "open for its load")


func test_looking_changes_nothing() -> void:
	var s := _line()
	var w: SimWorld = s.w
	_run(w, 5)
	var before: String = str(w.sys_state.rail13) + str(s.es[0]) + str(s.es[1])
	var v = View.new()
	for e in s.es:
		for i in e.understrike_floors.size():
			v.step(w, e, i, true, 0.05)
	Surface.lines(w, 0)
	Surface.trains(w, 0)
	check_eq(str(w.sys_state.rail13) + str(s.es[0]) + str(s.es[1]), before, "the world is as it was")


func test_the_hatch_is_open_before_its_deck_is_up() -> void:
	# LIFT_FLOOR_TICKS a floor, 20 ticks a second; the leaves take 1.2 s
	var need: float = 1.2 * 20.0 / float(load("res://sim/systems/content13_s4.gd").LIFT_FLOOR_TICKS)
	check(Surface.hatch_open({"state": "moving", "up": true, "depth": need + 0.05}), "it starts to open while there is still time")
	check(not Surface.hatch_open({"state": "moving", "up": true, "depth": 1.5}), "and stays shut while the deck is far below")
