extends "res://tests/test_base.gd"
## B-118: a vehicle on a link trip that drives its path on a bunker floor (from its bay to the portal, from the eye to its bay) turns its hull with
## the path as any vehicle does (B-102, B-110): never more than SLIDE_MAX tiles more than 45 degrees off its travel, at 1x, 2x and 3x game speed
## (one view update every 1, 2 or 3 ticks). The trip's own facings stay: the turn on the spot at the staging point (no order) turns at the trip's
## rate and ends on the sim's facing, and a vehicle driving out of the ring keeps the trip's facing.
## FACE_EASE_VIEW names another copy of the view (the fail-first run on HEAD).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const VIEW := "res://presentation/view/under_floor_view.gd"
const DEG := PI / 180.0
const SLIDE_MAX := 0.3     # tiles a hull may drive more than 45 degrees off its travel (B-110's requirement)
const IFV_SPEED := 0.216   # tiles a tick (revc9 play-rv8.log trip3: 0.216 a tick)
const ATLAS_SPEED := 0.12  # tiles a tick (revc9 play-rv8.log atlas: 0.119 a tick)
const TRIP_ID := 900


func _view_script():
	var p := OS.get_environment("FACE_EASE_VIEW")
	return load(p if p != "" else VIEW)


## A G13 practice bunker with `def` parked on a floor at `at` facing `face` and on a link trip in `phase`; {w, view, unit}, or {}.
func _fixture(def: String, at: Vector2, face: float, phase: String) -> Dictionary:
	var w := make_world({"network13": true})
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
	unit.ufp = at
	unit.ufacing = face
	if not w.sys_state.has("network13"):
		w.sys_state["network13"] = {}
	if not (w.sys_state.network13 as Dictionary).has("trips"):
		w.sys_state.network13["trips"] = {}
	w.sys_state.network13.trips[TRIP_ID] = {"id": TRIP_ID, "unit_id": int(unit.id), "owner": 0, "phase": phase, "unit": {}}
	var v: Node2D = _view_script().new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.floor_index = index
	var fx := {"w": w, "view": v, "unit": unit}
	_run(fx, 8, 1, 0.0, [])   # seen standing for a while before its order
	return fx


func _drawn(v: Node2D, u: Dictionary) -> float:
	return float(v._faces.get(int(u.id), u.get("ufacing", 0.0)))


## `ticks` ticks of the sim's own walk at `speed` tiles a tick (Floor11._walk: facing = each waypoint's heading), the view updated every `per`
## ticks (game speed: several ticks a frame); appends {drawn, travel (null when it did not move), d} per update to `film`.
func _run(fx: Dictionary, ticks: int, per: int, speed: float, film: Array) -> void:
	var u: Dictionary = fx.unit
	var w: SimWorld = fx.w
	var t := 0
	while t < ticks:
		var before := Vector2(u.ufp)
		for i in per:
			if u.has("uorder") and Floor11._walk(u, u.uorder, speed):
				u.erase("uorder")
		w.tick += per
		t += per
		fx.view._update_faces(w, true)
		var d := before.distance_to(Vector2(u.ufp))
		film.append({"drawn": _drawn(fx.view, u), "travel": (Vector2(u.ufp) - before).angle() if d > 0.0001 else null, "d": d})


## {over45: tiles driven with the drawn face more than 45 degrees off its travel, end: how far off at the last update it moved, log}.
func _off(film: Array) -> Dictionary:
	var out := {"over45": 0.0, "end": 0.0, "log": []}
	for f in film:
		out.log.append("%.2f/%s" % [f.drawn, "-" if f.travel == null else "%.2f" % f.travel])
		if f.travel == null:
			continue
		var off := absf(angle_difference(float(f.drawn), float(f.travel)))
		if off > 45.0 * DEG + 0.001:
			out.over45 += float(f.d)
		out.end = off
	return out


func _drive_check(label: String, def: String, at: Vector2, face: float, phase: String, path: Array, speed: float, ticks: int) -> void:
	for per in [1, 2, 3]:
		var fx := _fixture(def, at, face, phase)
		if not check(not fx.is_empty(), "%s: fixture" % label):
			return
		fx.unit.uorder = {"type": "move", "path": path.duplicate(), "net13_trip": TRIP_ID}
		var film: Array = []
		_run(fx, ticks, per, speed, film)
		var m := _off(film)
		print("B118 %s at %dx: over45=%.2f tile end=%.3f" % [label, per, m.over45, m.end])
		check(float(m.over45) <= SLIDE_MAX, "%s at %dx: more than 45 degrees off its travel for at most %.1f tile (%.2f) %s" % [label, per, SLIDE_MAX,
			m.over45, m.log])
		check(float(m.end) < 0.01, "%s at %dx: the turn is finished while it drives (%.3f)" % [label, per, m.end])
		fx.view.free()


## revc9 r9 t2456-2466: a new Atlas leaves the workshop bay (facing 45 degrees) for trip 1, its path west along the hall (travel -3.04, then 3.14).
func test_b118_an_atlas_leaving_its_bay_on_a_trip_turns_with_its_path() -> void:
	_drive_check("Atlas from its bay", "a_mb_atlas", Vector2(12.26, 2.58), PI * 0.25, "to_portal", [Vector2(11.4, 2.5), Vector2(6.0, 2.5)],
		ATLAS_SPEED, 60)


## revc9 r9 t4237-4250: an IFV back out of the eye (nose out, -42 degrees) drives west along the hall to its bay (travel -3.04, 3.14, then 2.63).
func test_b118_an_ifv_driving_from_the_eye_to_its_bay_turns_with_its_path() -> void:
	_drive_check("IFV eye to bay", "ifv", Vector2(8.07, 2.56), -0.73, "to_bay", [Vector2(7.42, 2.5), Vector2(6.56, 2.5), Vector2(5.6, 3.0)],
		IFV_SPEED, 14)
	_drive_check("IFV 180 to its bay", "ifv", Vector2(8.5, 2.5), 0.0, "to_bay", [Vector2(3.5, 2.5)], IFV_SPEED, 30)


## The turn on the spot at the staging point (stage turn: no order, the sim's facing set at once) stays the trip's: it turns at Trips13.turn_rate,
## never at once, and ends on the sim's facing (the drive into the ring starts only when it is aligned).
func test_b118_the_staging_turn_stays_the_trips() -> void:
	for per in [1, 3]:
		var fx := _fixture("ifv", Vector2(9.1, -2.0), 0.0, "to_portal")
		if not check(not fx.is_empty(), "fixture"):
			return
		fx.unit.uorder = {"type": "move", "path": [Vector2(9.5, -2.0)], "net13_trip": TRIP_ID}
		_run(fx, 4, 1, 0.1, [])
		var start := _drawn(fx.view, fx.unit)
		fx.unit.ufacing = -PI * 0.5
		var film: Array = []
		_run(fx, per, per, 0.0, film)
		var rate: float = Trips13.turn_rate(fx.unit) * SimWorld.DT * per
		check(absf(absf(angle_difference(start, float(film[0].drawn))) - rate) < 0.02, "staging turn at %dx: turns at the trip's rate (%.3f to %.3f, rate %.3f)"
			% [per, start, film[0].drawn, rate])
		_run(fx, 60, per, 0.0, film)
		check(absf(angle_difference(_drawn(fx.view, fx.unit), -PI * 0.5)) < 0.05, "staging turn at %dx: ends on the sim's facing (%.3f)" % [per, _drawn(fx.view, fx.unit)])
		fx.view.free()


## A vehicle driving out of the ring (_ring has it) keeps the trip's rule: it turns toward the sim's facing at the trip's rate, not with a path.
func test_b118_a_vehicle_in_the_ring_keeps_the_trips_facing() -> void:
	var fx := _fixture("ifv", Vector2(9.5, -2.0), PI * 0.5, "to_bay")
	if not check(not fx.is_empty(), "fixture"):
		return
	fx.view._ring[int(fx.unit.id)] = {}
	fx.unit.uorder = {"type": "move", "path": [Vector2(3.5, -2.0)], "net13_trip": TRIP_ID}
	var film: Array = []
	_run(fx, 1, 1, IFV_SPEED, film)
	var rate: float = Trips13.turn_rate(fx.unit) * SimWorld.DT
	check(absf(absf(angle_difference(PI * 0.5, float(film[0].drawn))) - rate) < 0.02, "in the ring: turns at the trip's rate, not with its path (%.3f, rate %.3f)"
		% [film[0].drawn, rate])
	fx.view.free()


## B-123: the drive along `head` then a stop with the order kept (way blocked, a lift or queue wait, a make-way stop), once as a trip vehicle and once
## as a plain one (parked facing 0), the view updated every `per` ticks; the path's second leg turns `turn` from the first `corner` tiles out. {trip, plain}.
func _stop_films(head: float, corner: float, turn: float, per: int, drive: int, stand: int) -> Dictionary:
	var out := {}
	for trip in [true, false]:
		var at := Vector2(4.0, 3.0)
		var fx := _fixture("ifv", at, 0.0, "to_portal")   # parked facing 0: the drive along `head` starts from row 0
		if fx.is_empty():
			return {}
		if not trip:
			fx.w.sys_state.network13.trips.clear()
		var p1 := at + Vector2.from_angle(head) * corner
		fx.unit.uorder = {"type": "move", "path": [p1, p1 + Vector2.from_angle(head + turn) * 4.0], "net13_trip": TRIP_ID}
		var film: Array = []
		_run(fx, drive, per, IFV_SPEED, film)
		var moving := film.size()
		_run(fx, stand, per, 0.0, film)   # stopped, its order kept
		out["trip" if trip else "plain"] = {"film": film, "moving": moving, "sim": float(fx.unit.ufacing), "order": fx.unit.has("uorder")}
		fx.view.free()
	return out


static func _rows(film: Array) -> Array:
	var out := []
	for f in film:
		out.append("%.3f/r%d" % [f.drawn, _face_row(float(f.drawn))])
	return out


static func _face_row(f: float) -> int:
	return posmod(int(roundf(f / (PI * 0.25))), 8)


## reva15's probe (A-code-15 F1): an IFV drives along 0.40 rad (0.0073 inside row 1, less than FACE_ROW_MARGIN), its hull held at the row 0/1 edge,
## then stops mid-path with its order kept. As a trip vehicle it keeps its row, exactly as a plain vehicle does (B-111): no row pop after the stop.
func test_b123_a_trip_vehicle_stopped_with_its_order_keeps_its_row() -> void:
	for per in [1, 2, 3]:
		var f := _stop_films(0.40, 2.5, 0.0, per, 6, 12)
		if not check(not f.is_empty(), "fixture"):
			return
		check(bool(f.trip.order) and bool(f.plain.order), "at %dx: both keep their order while stopped" % per)
		var trip_rows := _rows(f.trip.film)
		var plain_rows := _rows(f.plain.film)
		print("B123 stop at %dx: trip=%s plain=%s" % [per, str(trip_rows), str(plain_rows)])
		check(trip_rows == plain_rows, "at %dx: the stopped trip vehicle is drawn as a plain one %s vs %s" % [per, str(trip_rows), str(plain_rows)])
		var last_row := _face_row(float(f.trip.film[int(f.trip.moving) - 1].drawn))
		for i in range(int(f.trip.moving), f.trip.film.size()):
			check(_face_row(float(f.trip.film[i].drawn)) == last_row, "at %dx: no row change after the stop (update %d: %s)" % [per, i, trip_rows[i]])


## Stopped just past a corner (0 then 1.0 rad, well inside row 1) with its order kept, the hull still on its chord: it eases to the sim's facing (the
## stopped goal), with the dwell and the margin, as a plain vehicle does, and ends on it.
func test_b123_a_trip_vehicle_stopped_past_a_corner_eases_to_the_sim_facing() -> void:
	for per in [1, 2, 3]:
		var f := _stop_films(0.0, 1.0, 1.0, per, 6, 30)
		if not check(not f.is_empty(), "fixture"):
			return
		var trip_rows := _rows(f.trip.film)
		var plain_rows := _rows(f.plain.film)
		print("B123 corner at %dx: trip=%s plain=%s sim=%.3f" % [per, str(trip_rows), str(plain_rows), float(f.trip.sim)])
		check(trip_rows == plain_rows, "at %dx: drawn as a plain vehicle %s vs %s" % [per, str(trip_rows), str(plain_rows)])
		var end := float(f.trip.film.back().drawn)
		check(absf(angle_difference(end, float(f.trip.sim))) < 0.01, "at %dx: ends on the sim's facing (%.3f vs %.3f)" % [per, end, float(f.trip.sim)])


## A-code-15 F4: a to_bay vehicle reaching its bay. The floor walk (UnderstrikeFloor11.tick) runs before Network13.tick in SimWorld.step, so the step
## that ends its order also ends its trip: no view update ever sees it on its trip without its order (which would be the trip's rule, not sticky).
func test_b123_a_trip_ends_in_the_step_its_order_ends() -> void:
	var fx := _fixture("ifv", Vector2(4.0, 3.0), 0.40, "to_bay")
	if not check(not fx.is_empty(), "fixture"):
		return
	var e: Dictionary = fx.w.entities[int(fx.view.entrance_id)]
	var trip: Dictionary = fx.w.sys_state.network13.trips[TRIP_ID]
	trip.to = int(e.id)
	var p := Vector2(4.1, 3.0)
	fx.unit.uorder = {"type": "move", "floor_id": int(Floor11.floor_of(e, fx.unit).id), "target": p, "path": [p], "phase": "final", "net13_trip": TRIP_ID}
	fx.w.step()
	check(not fx.unit.has("uorder"), "the walk ended its order at its bay (%s)" % str(fx.unit.get("uorder", {})))
	check(not (fx.w.sys_state.network13.trips as Dictionary).has(TRIP_ID), "and its trip ended in the same step")
	fx.view.free()
