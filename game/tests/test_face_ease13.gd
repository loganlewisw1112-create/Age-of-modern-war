extends "res://tests/test_base.gd"
## B-096: a vehicle's drawn facing on a bunker floor eases toward the sim's and a short diagonal jog never shows a sprite row for a moment.
## B-093: `_ci` is the view at the start of `_draw`. B-094: `_ff_waited` does not grow for the whole session.
## FACE_EASE_VIEW names another copy of the view (the fail-first run on HEAD).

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


## Drives `u` for `ticks` ticks at facing `face` (0.09 tile a tick up the floor); appends the drawn row per tick to `rows`.
func _drive(v: Node2D, w: SimWorld, u: Dictionary, g13: bool, face: float, ticks: int, rows: Array) -> void:
	for i in ticks:
		u.ufacing = face
		u.ufp = Vector2(u.ufp) + Vector2(0.0, -0.09)
		_step(v, w, g13)
		rows.append(_row(_drawn(v, u)))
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
	_drive(v, w, u, g13, STRAIGHT, 10, rows)
	_drive(v, w, u, g13, JOG, jog_ticks, rows)   # the side step's diagonal (the Leviathan's is about 20 ticks: 1.8 tiles at 0.084 a tick, fx43boring.out)
	_drive(v, w, u, g13, STRAIGHT, 60, rows)
	check(_row(JOG) != start, "%s: the jog heading is another sprite row than the straight one (%d, %d)" % [label, _row(JOG), start])
	check(rows.all(func(r): return r == start), "%s: a short jog never changes the drawn row %s %s" % [label, [start, rows.min(), rows.max()], _trace.slice(8, 60)])
	check(absf(angle_difference(_drawn(v, u), STRAIGHT)) < 0.001, "%s: the drawn facing is the sim's again" % label)
	# a lasting turn: the face reaches the target and every row change holds for several frames
	rows = []
	_drive(v, w, u, g13, 0.0, 300, rows)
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
