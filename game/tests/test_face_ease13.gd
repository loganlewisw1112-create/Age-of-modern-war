extends "res://tests/test_base.gd"
## B-096: a vehicle's drawn facing on a bunker floor eases toward the sim's and a short diagonal jog never shows a sprite row for a moment.
## B-093: `_ci` is the view at the start of `_draw`. B-094: `_ff_waited` does not grow for the whole session.
## B-102: a driving hull turns with its path (films of ad18's IFV legs, a corner, a turn from rest, the Leviathan side step): it is never far off its travel
## for more than a fraction of a tile, waypoint wobble restarts nothing, and no sprite row is shown for less than ROW_TICKS ticks.
## FACE_EASE_VIEW names another copy of the view (the fail-first run on HEAD).

const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const VIEW := "res://presentation/view/under_floor_view.gd"
var _trace: Array = []
const JOG := -0.983
const STRAIGHT := -1.571


func check_near(a: float, b: float, eps: float, msg: String) -> bool:
	return check(absf(a - b) <= eps, "%s (got %f, want %f)" % [msg, a, b])


func _view_script():
	var p := OS.get_environment("FACE_EASE_VIEW")
	return load(p if p != "" else VIEW)


## A practice bunker with a `def` parked on one of its floors; {w, e, view, unit}. `g13` false: a G12 match.
func _fixture(def: String, g13: bool) -> Dictionary:
	var w := make_world({"network13": true} if g13 else {})
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := {}
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if e.is_empty():
		return {}
	Understrike.setup_practice(w, e)
	var unit := {}
	var index := 0
	for i in e.understrike_floors.size():
		if unit.is_empty():
			unit = Understrike.park_practice_vehicle(w, e, e.understrike_floors[i], def)
			index = i
	if unit.is_empty():
		return {}
	var v: Node2D = _view_script().new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.floor_index = index
	return {"w": w, "e": e, "view": v, "unit": unit}


func _step(v: Node2D, w: SimWorld, g13: bool) -> void:
	w.tick += 1
	if v._update_faces.get_argument_count() == 2:
		v._update_faces(w, g13)
	elif g13:
		v._update_faces(w)
	else:
		v._faces.clear()   # what HEAD did for a G12 match


func _drawn(v: Node2D, u: Dictionary) -> float:
	return float(v._faces.get(int(u.id), u.get("ufacing", 0.0)))


func _row(f: float) -> int:
	return ArtCatalog.unit_sheet_row(ArtCatalog.facing_index(f), 8)


## Drives `u` for `ticks` ticks along its order's path with the sim's own walk (Floor11._walk sets the facing to each waypoint's heading and moves `speed`
## tiles a tick), so travel, sim facing and path agree as in play; a unit with no order stands. Appends the drawn row per tick to `rows` and, when
## `film` is given, {drawn, travel (or null when it did not move), d (tiles moved), sim} per tick.
func _drive(v: Node2D, w: SimWorld, u: Dictionary, g13: bool, ticks: int, rows: Array, speed: float = 0.09, film = null) -> void:
	for i in ticks:
		var before := Vector2(u.ufp)
		if u.has("uorder") and Floor11._walk(u, u.uorder, speed):
			u.erase("uorder")
		_step(v, w, g13)
		var d := before.distance_to(Vector2(u.ufp))
		rows.append(_row(_drawn(v, u)))
		if film != null:
			film.append({"drawn": _drawn(v, u), "travel": (Vector2(u.ufp) - before).angle() if d > 0.0001 else null, "d": d, "sim": float(u.ufacing)})
		_trace.append("%.2f/%d/%s" % [_drawn(v, u), rows.back(), str(snappedf(float((v.get("_face_goal") if v.get("_face_goal") != null else {}).get(int(u.id), {}).get("goal", 9.0)), 0.01))])


## Lengths of the runs of equal rows, the last run excluded (it is still going).
func _runs(rows: Array) -> Array:
	var out: Array = []
	var n := 1
	for i in range(1, rows.size()):
		if rows[i] == rows[i - 1]:
			n += 1
		else:
			out.append(n)
			n = 1
	return out


func _jog_check(def: String, g13: bool, label: String, jog_ticks: int) -> void:
	var fx := _fixture(def, g13)
	if not check(not fx.is_empty(), "%s: fixture" % label):
		return
	var v: Node2D = fx.view
	var w: SimWorld = fx.w
	var u: Dictionary = fx.unit
	u.ufp = Vector2(8.5, 2.0)
	u.ufacing = STRAIGHT
	_step(v, w, g13)
	var start := _row(_drawn(v, u))
	var rows: Array = []
	# one path as the sim walks it: 10 ticks straight, the side step's diagonal (the Leviathan's is about 20 ticks: 1.8 tiles at 0.084 a tick,
	# fx43boring.out), 80 ticks straight, then a lasting turn east for 300 ticks
	var p1 := Vector2(u.ufp) + Vector2(0.0, -0.09 * 10)
	var p2 := p1 + Vector2.from_angle(JOG) * 0.09 * jog_ticks
	var p3 := p2 + Vector2(0.0, -0.09 * 80)
	u.uorder = {"type": "move", "path": [p1, p2, p3, p3 + Vector2(0.09 * 300, 0.0)]}
	_drive(v, w, u, g13, 10 + jog_ticks + 60, rows)
	check(_row(JOG) != start, "%s: the jog heading is another sprite row than the straight one (%d, %d)" % [label, _row(JOG), start])
	check(rows.all(func(r): return r == start), "%s: a short jog never changes the drawn row %s %s" % [label, [start, rows.min(), rows.max()], _trace.slice(8, 60)])
	check(absf(angle_difference(_drawn(v, u), STRAIGHT)) < 0.001, "%s: the drawn facing is the sim's again" % label)
	# a lasting turn: the face reaches the target and every row change holds for several frames
	rows = []
	_drive(v, w, u, g13, 20 + 300 + 10, rows)
	check(absf(angle_difference(_drawn(v, u), 0.0)) < 0.001, "%s: a lasting turn reaches its target (%f)" % [label, _drawn(v, u)])
	check(rows.min() != rows.max(), "%s: the lasting turn passes through rows" % label)
	var runs := _runs(rows)
	check(runs.is_empty() or runs.min() >= 4, "%s: each row holds for several frames %s" % [label, runs])
	v.free()


func test_a_short_jog_never_shows_another_row_g13_leviathan() -> void:
	_jog_check("a_mb_leviathan", true, "G13 Leviathan", 20)


func test_a_short_jog_never_shows_another_row_g13_ifv() -> void:
	_jog_check("ifv", true, "G13 IFV", 10)


func test_g12_bunker_vehicles_turn_smoothly_too() -> void:
	_jog_check("ifv", false, "G12 IFV", 10)


# ---------------------------------------------------------------- B-102 films as tests
const ROW_TICKS := 4      # a sprite row once shown is kept at least this many ticks (the view's FACE_ROW_TICKS)
const IFV_SPEED := 0.216  # tiles a tick of an IFV driving on a floor (ad18 ifv_v.out: 0.43 tile every 2 ticks)
const DEG := PI / 180.0


## `def` parked at `at` facing `face`, seen for a while before its order (so its row is not new); the fixture, or {}.
func _parked(def: String, g13: bool, at: Vector2, face: float) -> Dictionary:
	var fx := _fixture(def, g13)
	if fx.is_empty():
		return {}
	fx.unit.ufp = at
	fx.unit.ufacing = face
	_drive(fx.view, fx.w, fx.unit, g13, 2 * ROW_TICKS, [])
	return fx


## Drives fx's unit along `path` for `ticks` ticks; {film, rows}.
func _shoot(fx: Dictionary, g13: bool, path: Array, ticks: int, speed: float) -> Dictionary:
	var film: Array = []
	var rows: Array = []
	fx.unit.uorder = {"type": "move", "path": path}
	_drive(fx.view, fx.w, fx.unit, g13, ticks, rows, speed, film)
	return {"film": film, "rows": rows}


## {over45: tiles driven with the drawn face more than 45 degrees off its travel, to30: tiles driven until it is within 30 degrees for good,
## end: how far off it is at the last tick it moved, log: per tick "drawn/travel"}.
func _off(film: Array) -> Dictionary:
	var out := {"over45": 0.0, "to30": 0.0, "end": 0.0, "log": []}
	var run := 0.0
	for f in film:
		out.log.append("%.2f/%s" % [f.drawn, "-" if f.travel == null else "%.2f" % f.travel])
		if f.travel == null:
			continue
		var off := absf(angle_difference(float(f.drawn), float(f.travel)))
		run += float(f.d)
		if off > 45.0 * DEG + 0.001:
			out.over45 += float(f.d)
		if off > 30.0 * DEG:
			out.to30 = run
		out.end = off
	return out


## Rows shown for fewer than ROW_TICKS ticks (the first run was shown before the film began, the last is still going).
func _short_rows(rows: Array) -> Array:
	return _runs(rows).slice(1).filter(func(n): return n < ROW_TICKS)


func _turn_checks(label: String, shot: Dictionary, after: float) -> void:
	var m := _off(shot.film)
	check(float(m.over45) <= 0.5, "%s: more than 45 degrees off its travel for at most half a tile (%.2f) %s" % [label, m.over45, m.log])
	check(float(m.to30) <= after + 0.6, "%s: within 30 degrees of its travel by 0.6 tile after the turn (%.2f, turn at %.2f) %s" % [label, m.to30, after, m.log])
	check(float(m.end) < 0.01, "%s: the turn is finished while it drives (%.3f)" % [label, m.end])
	check(_short_rows(shot.rows).is_empty(), "%s: every row holds %d ticks %s %s" % [label, ROW_TICKS, _runs(shot.rows), shot.rows])


func test_a_real_turn_turns_the_hull_with_the_path() -> void:
	for g13 in [true, false]:
		var tag := "G13" if g13 else "G12"
		var fx := _parked("ifv", g13, Vector2(4.0, 10.0), 0.0)
		if not check(not fx.is_empty(), "fixture"):
			return
		_turn_checks("%s corner east then south" % tag, _shoot(fx, g13, [Vector2(7.0, 10.0), Vector2(7.0, 13.0)], 40, IFV_SPEED), 3.0)
		fx.view.free()
		fx = _parked("ifv", g13, Vector2(4.0, 10.0), 0.0)
		var shot := _shoot(fx, g13, [Vector2(4.0, 13.0)], 30, IFV_SPEED)
		check(absf(float(shot.film[0].drawn)) > 0.1, "%s from rest: the turn starts at once (%.3f)" % [tag, shot.film[0].drawn])
		_turn_checks("%s 90 degrees from rest" % tag, shot, 0.0)
		fx.view.free()


## ad18's leg 2 (sim headings 1.438, 1.571, 1.951 along a turn south from a stop at 0.559) and leg 3 (west from there).
func test_ad18_legs_waypoint_wobble_restarts_nothing() -> void:
	for g13 in [true, false]:
		var tag := "G13" if g13 else "G12"
		var fx := _parked("ifv", g13, Vector2(12.3, 6.0), 0.559)
		if not check(not fx.is_empty(), "fixture"):
			return
		var shot := _shoot(fx, g13, [Vector2(12.5, 7.5), Vector2(12.5, 8.4), Vector2(12.3, 9.0)], 30, IFV_SPEED)
		var sims := {}
		for f in shot.film:
			sims[snappedf(float(f.sim), 0.001)] = true
		check(sims.size() >= 3, "%s leg 2: the sim heading wobbles along the path %s" % [tag, sims.keys()])
		check(absf(float(shot.film[0].drawn) - 0.559) > 0.1, "%s leg 2: the turn starts at once (%.3f)" % [tag, shot.film[0].drawn])
		var back := 0
		for i in range(1, shot.film.size()):
			if float(shot.film[i].drawn) < float(shot.film[i - 1].drawn) - 0.000001:
				back += 1
		check_eq(back, 0, "%s leg 2: the hull never turns back while the waypoints wobble %s" % [tag, _off(shot.film).log])
		var m := _off(shot.film)
		check(float(m.over45) <= 0.5, "%s leg 2: more than 45 degrees off for at most half a tile (%.2f) %s" % [tag, m.over45, m.log])
		check(float(m.to30) <= 0.6, "%s leg 2: within 30 degrees of its travel by 0.6 tile (%.2f) %s" % [tag, m.to30, m.log])
		check(_short_rows(shot.rows).is_empty(), "%s leg 2: every row holds %d ticks %s" % [tag, ROW_TICKS, _runs(shot.rows)])
		_turn_checks("%s leg 3 west" % tag, _shoot(fx, g13, [Vector2(6.5, 9.0)], 40, IFV_SPEED), 0.0)
		fx.view.free()


## B-096: the Leviathan's side step onto the eye axis (about 20 ticks at 0.084 a tile, 34 degrees off its way) never changes its row; longer side
## steps may turn it, but no row shows for less than ROW_TICKS ticks.
func test_the_b096_leviathan_side_step_shows_no_short_row() -> void:
	for jog in [20, 30, 45]:
		for side in [1.0, -1.0]:
			var fx := _parked("a_mb_leviathan", true, Vector2(8.5, 2.0), STRAIGHT)
			if not check(not fx.is_empty(), "fixture"):
				return
			var p1 := Vector2(8.5, 1.0)
			var p2: Vector2 = p1 + Vector2.from_angle(STRAIGHT + side * (JOG - STRAIGHT)) * 0.084 * jog
			var shot := _shoot(fx, true, [p1, p2, p2 + Vector2(0.0, -4.0)], 12 + jog + 60, 0.084)
			var label := "Leviathan side step %d ticks side %d" % [jog, side]
			check(_short_rows(shot.rows).is_empty(), "%s: every row holds %d ticks %s %s" % [label, ROW_TICKS, _runs(shot.rows), _off(shot.film).log])
			if jog == 20:
				check(shot.rows.all(func(r): return r == _row(STRAIGHT)), "%s: the drawn row never changes %s" % [label, shot.rows])
			check(absf(angle_difference(_drawn(fx.view, fx.unit), STRAIGHT)) < 0.001, "%s: straight again after it" % label)
			fx.view.free()


## A jog of a few ticks while driving (about half a tile to two tiles sideways at 34 degrees): smooth, no row for less than ROW_TICKS ticks.
func test_a_short_jog_stays_smooth() -> void:
	for g13 in [true, false]:
		for jog in [2, 3, 4, 6, 8]:
			for side in [1.0, -1.0]:
				var fx := _parked("ifv", g13, Vector2(8.5, 20.0), STRAIGHT)
				if not check(not fx.is_empty(), "fixture"):
					return
				var p1 := Vector2(8.5, 18.0)
				var p2: Vector2 = p1 + Vector2.from_angle(STRAIGHT + side * (JOG - STRAIGHT)) * IFV_SPEED * jog
				var shot := _shoot(fx, g13, [p1, p2, p2 + Vector2(0.0, -4.0)], 40, IFV_SPEED)
				check(_short_rows(shot.rows).is_empty(), "%s jog %d side %d: every row holds %d ticks %s %s" % ["G13" if g13 else "G12", jog, side, ROW_TICKS,
					_runs(shot.rows), _off(shot.film).log])
				fx.view.free()


func test_first_sight_and_a_placement_show_the_sim_facing_at_once() -> void:
	var fx := _fixture("a_mb_leviathan", true)
	if not check(not fx.is_empty(), "fixture"):
		return
	var v: Node2D = fx.view
	var w: SimWorld = fx.w
	var u: Dictionary = fx.unit
	u.ufp = Vector2(3.0, 3.0)
	u.ufacing = 2.0
	_step(v, w, true)
	check_near(_drawn(v, u), 2.0, 0.0001, "first sight")
	u.ufp = Vector2(14.0, 9.0)   # placed far away (a teleport)
	u.ufacing = -0.7
	_step(v, w, true)
	check_near(_drawn(v, u), -0.7, 0.0001, "after a placement")
	u.ufacing = 0.9   # a driven turn does not snap
	u.ufp = Vector2(14.0, 8.9)
	_step(v, w, true)
	check(absf(angle_difference(_drawn(v, u), 0.9)) > 0.5, "a driven turn does not snap")
	w.tick = 1   # a load
	u.ufacing = 2.5
	_step(v, w, true)
	check_near(_drawn(v, u), 2.5, 0.0001, "after a load")
	v.free()


func test_a_machine_working_the_eye_turns_only_toward_it() -> void:
	var fx := _fixture("a_mb_leviathan", true)
	if not check(not fx.is_empty(), "fixture"):
		return
	var v: Node2D = fx.view
	var w: SimWorld = fx.w
	var u: Dictionary = fx.unit
	v._portals = [{"link": {"bore": {"borer": int(u.id)}}, "boring": false, "origin": Vector2(6, -3), "zone": "n", "eye": Vector2(8.5, -5.2)}]
	u.ufp = Vector2(20.0, 5.0)
	u.ufacing = 0.0
	_step(v, w, true)
	u.ufp = Vector2(8.5, 0.0)   # in the chamber, moving up its lane
	var d := absf(angle_difference(_drawn(v, u), -PI * 0.5))
	var wrong := 0
	for i in 200:
		u.ufp = Vector2(u.ufp) + Vector2(0.0, -0.01)
		u.ufacing = JOG if i % 40 < 20 else STRAIGHT   # the sim's side-step headings
		_step(v, w, true)
		var d2 := absf(angle_difference(_drawn(v, u), -PI * 0.5))
		if d2 > d + 0.0001:
			wrong += 1
		d = d2
	check_eq(wrong, 0, "the drawn facing never turns away from the eye")
	check(d < 0.001, "and faces it (%f)" % d)
	v.free()


func test_ci_is_the_view_at_the_start_of_draw() -> void:
	var v: Node2D = _view_script().new()
	v._ci = Node2D.new()   # an error in a floor helper left it on the layer
	v._draw()
	check(v._ci == v, "_ci is self after the start of _draw")
	v.free()


func test_ff_waited_is_bounded_and_keeps_the_recent_ones() -> void:
	var v: Node2D = _view_script().new()
	var last := -1
	for i in 1500:
		last = WorkerThreadPool.add_task(func(): pass)
		v._ff_tasks[i] = last
		v._ff_wait({"id": i})
	check(v._ff_waited.size() <= 512, "bounded (%d)" % v._ff_waited.size())
	check(v._ff_waited.back() == last, "the latest is kept")
	check(v._ff_tasks.is_empty(), "no task left in the map")
	v.free()
