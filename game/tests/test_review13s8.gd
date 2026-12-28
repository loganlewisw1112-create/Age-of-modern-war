extends "res://tests/test_base.gd"
## G13 slice 8, the faults of the code review of 2026-12-25: the second click of Carry while the ship is over the vehicle or chains it
## up; an Anvil refuelled in the field; drones on the bunker lift, in a link or left by a lost Works in the fleet count; alert words.

const ATest = preload("res://tests/test_anvil13.gd")
const BTest = preload("res://tests/test_ugv_bay13.gd")
const TTest = preload("res://tests/test_trips13.gd")
const HTest = preload("res://tests/test_strike_hud13.gd")
const SHud = preload("res://presentation/hud/strike13_hud.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Anvil13 = preload("res://sim/systems/anvil13.gd")
const U = preload("res://sim/systems/understrike11.gd")

const PLACE := Vector2(50.5, 44.5)
const M := "a_ugv_m_picket"
const LB := "a_ugv_l_breaker"


func _take(t) -> void:
	failures.append_array(t.failures)
	t.failures.clear()


func _near(e: Dictionary, p: Vector2, d := 1.0) -> bool:
	return Vector2(e.pos).distance_to(p) < d


# ================================================================ the second click of Carry
## [ATest, world, facility, Anvil 1, Anvil 2, tank]: Anvil 1 was asked for the tank and is now in phase ph.
func _asked(ph: String, dead := false, args := {}) -> Array:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(30.5, 44.5))]
	if dead:
		t.comp.mobility = 0
	w.run_ticks(2)
	check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(g[2].id)], "target_id": int(t.id)}.merged(args)), "", "asked for the tank")
	check(a._until(w, func(): return g[2].anvil13.ph == ph, 3000), "phase " + ph)
	w.run_ticks(3)
	return [a, w, g[1], g[2], g[3], t]


func test_place_click_in_every_phase() -> void:
	for ph in ["air", "over", "clamp", "up"]:
		for dead in [false, true]:
			var g := _asked(ph, dead)
			var a = g[0]
			var w: SimWorld = g[1]
			var e: Dictionary = g[3]
			var what := "%s, %s tank" % [ph, "dead" if dead else "live"]
			var left := int(e.anvil13.t)
			check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": int(g[5].id), "target": PLACE}), "", what + ": the click counts")
			if ph in ["over", "clamp"]:
				check_eq([e.anvil13.ph, int(e.anvil13.t)], [ph, left - 1], what + ": it goes on with what it does")
			a._same(w, 40, what)
			var fails := []
			check(a._until(w, func():
				fails.append_array(w.events.filter(func(ev): return ev.type == "AnvilOrderFailed"))
				return w.entities.has(int(g[5].id)) and _near(g[5], PLACE), 3000), what + ": the tank reached the place")
			check_eq(fails, [], what + ": no false message")
			_take(a)


func test_second_click_without_a_place_or_to_the_apron() -> void:
	var g := _asked("clamp")
	var a = g[0]
	var w: SimWorld = g[1]
	var e: Dictionary = g[3]
	var u := {"unit_ids": [int(e.id)], "target_id": int(g[5].id)}
	check_eq(a._do(w, "anvil_carry", u), "", "a second right click on the same tank")
	check(a._until(w, func(): return Anvil13.load_of(e) != null and e.anvil13.ph == "air"), "on the hook")
	_take(a)
	# to the apron, then to open ground while it chains up: the bay is free again
	g = _asked("clamp")
	a = g[0]
	w = g[1]
	e = g[3]
	u = {"unit_ids": [int(e.id)], "target_id": int(g[5].id)}
	var apron: Array = w.sys_state.anvil13.yards[int(g[2].id)].apron
	check_eq(a._do(w, "anvil_carry", u.merged({"building_id": int(g[2].id)})), "", "to the apron")
	check_eq(apron.count(int(g[5].id)), 1, "a bay is kept")
	check_eq(a._do(w, "anvil_carry", u.merged({"target": PLACE})), "", "no, over there")
	check_eq(apron.count(int(g[5].id)), 0, "the bay is given back at once")
	check(a._until(w, func(): return w.entities.has(int(g[5].id)) and _near(g[5], PLACE), 3000), "over there")
	_take(a)


## The tank was hooked up between the click and the order: the place still counts.
func test_place_click_just_too_late() -> void:
	var g := _asked("up")
	var w: SimWorld = g[1]
	check(Anvil13.load_of(g[3]) != null, "it hangs")
	check(w.preview_command({"type": "anvil_carry", "issuer": 0, "unit_ids": [int(g[3].id)], "target_id": int(g[5].id)}) != "", "Carry alone has nothing left to do")
	check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [int(g[3].id)], "target_id": int(g[5].id), "target": Vector2(-3, 4)}), "That is outside the map.", "the place is checked")


func test_another_order_while_chaining_up() -> void:
	for what in ["other", "home", "land"]:
		var g := _asked("clamp")
		var a = g[0]
		var w: SimWorld = g[1]
		var e: Dictionary = g[3]
		var t2: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(38.5, 48.5))]
		var u := {"unit_ids": [int(e.id)]}
		if what == "other":
			check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(t2.id), "target": PLACE})), "", "another tank")
			check(a._until(w, func(): return w.entities.has(int(t2.id)) and _near(t2, PLACE), 3000), "that one is carried")
		elif what == "home":
			check_eq(a._do(w, "anvil_home", u), "", "home")
			check(a._until(w, func(): return e.anvil13.ph == "pad", 3000), "on its pad")
		else:
			check_eq(a._do(w, "anvil_land", u.merged({"target": Vector2(44.5, 48.5)})), "", "land")
			check(a._until(w, func(): return e.anvil13.ph == "down", 3000), "landed")
		check(Anvil13.load_of(e) == null, what + ": nothing hangs on the ship")
		check(_near(g[5], Vector2(30.5, 44.5)), what + ": the first tank stands where it stood")
		_take(a)


## Two ships selected, the other one is nearer when the place is clicked: the one that has the job keeps it.
func test_two_ships_one_job() -> void:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(30.5, 44.5))]
	a._do(w, "move", {"unit_ids": [int(g[3].id)], "target": Vector2(31.5, 45.5)})
	check(a._until(w, func(): return _near(g[3], Vector2(31.5, 45.5), 1.0)), "Anvil 2 hovers beside the tank")
	check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(g[2].id)], "target_id": int(t.id)}), "", "Anvil 1 is asked")
	w.run_ticks(3)
	check(Vector2(g[2].pos).distance_to(t.pos) > 5.0, "and still far away")
	check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(g[2].id), int(g[3].id)], "target_id": int(t.id), "target": PLACE}), "", "the place, with both selected")
	check(g[2].anvil13.has("job") and not g[3].anvil13.has("job"), "Anvil 1 has the job")
	check(a._until(w, func(): return w.entities.has(int(t.id)) and _near(t, PLACE), 3000), "done")
	_take(a)


# ================================================================ fuel
## [ATest, world, facility, Anvil 1] hovering far from the yard.
func _out(far := Vector2(50.5, 40.5)) -> Array:
	var a := ATest.new()
	var g := a._yard()
	a._do(g[0], "move", {"unit_ids": [int(g[2].id)], "target": far})
	check(a._until(g[0], func(): return _near(g[2], far, 0.6)), "out there")
	return [a, g[0], g[1], g[2]]


## Until ph or a crash; the low fuel events on the way.
func _low_events(w: SimWorld, e: Dictionary, ph: String, most := 6000) -> Array:
	var out := []
	for i in most:
		w.step()
		for ev in w.events:
			if ev.type == "AnvilLowFuel":
				out.append(ev.duplicate())
			check(ev.type != "AircraftCrashed", "no crash (fuel %s, phase %s)" % [e.fuel, e.anvil13.ph])
		if e.anvil13.ph == ph or not w.entities.has(int(e.id)):
			break
	check_eq(e.anvil13.ph, ph, "reaches " + ph)
	return out


func test_field_refuel_starts_anew() -> void:
	for how in ["robot", "truck", "part"]:
		var g := _out()
		var a = g[0]
		var w: SimWorld = g[1]
		var e: Dictionary = g[3]
		e.anvil13.low = "home"
		e.fuel = 24.0
		var evs := _low_events(w, e, "down", 400)
		check_eq(evs.map(func(ev): return ev.to), ["ground"], how + ": one alert, and it says the ground")
		a._same(w, 40, how + ": down in the field")
		var bot := {"unit_ids": [int(w.sys_state.anvil13.yards[int(g[2].id)].crew[0])], "target_id": int(e.id)}
		if how == "robot":
			check_eq(a._do(w, "anvil_refuel", bot), "", "the robot")
		elif how == "truck":
			w.spawn_unit("logistics_truck", 0, Vector2(e.pos) + Vector2(3, 3))
		else:
			e.fuel = 60.0   # the stock ran out: a little over the last reserve
		check(a._until(w, func(): return float(e.fuel) >= (450.0 if how != "part" else 60.0), 9000), "%s: refuelled (%s)" % [how, e.fuel])
		a._do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(46.5, 46.5)})
		if how != "part":
			check(a._until(w, func(): return _near(e, Vector2(46.5, 46.5), 0.6)), "flies again")
			check(not e.anvil13.has("low"), "the mark is gone")
			a._same(w, 40, how + ": refuelled")
			e.fuel = 101.0
		evs = _low_events(w, e, "pad")
		check_eq(evs.map(func(ev): return ev.to), ["home"], how + ": at a fifth it flies home as the first time")
		_take(a)


## A match saved with the old mark on a full ship.
func test_an_old_mark_heals() -> void:
	var g := _out()
	g[3].anvil13.low = "out"
	g[3].fuel = 480.0
	var z: SimWorld = g[0]._again(g[1])
	z.run_ticks(2)
	var e: Dictionary = z.entities[int(g[3].id)]
	check(not e.anvil13.has("low"), "cleared")
	e.fuel = 99.0
	z.run_ticks(2)
	check_eq(e.anvil13.get("job", {}).get("t", ""), "home", "flies home")
	_take(g[0])


## The player calls the trip home off: he has the ship until a tenth is left, then it flies home once more; called off again, it lands
## at the last reserve.
func test_trip_home_called_off() -> void:
	var g := _out()
	var a = g[0]
	var w: SimWorld = g[1]
	var e: Dictionary = g[3]
	var there := {"unit_ids": [int(e.id)], "target": Vector2(52.5, 44.5)}
	e.fuel = 99.0
	w.run_ticks(2)
	check_eq(e.anvil13.job.t, "home", "first trip")
	a._do(w, "move", there)
	w.run_ticks(400)
	check(_near(e, there.target, 0.6) and not e.anvil13.has("job"), "stays with the player")
	a._same(w, 40, "called off")
	e.fuel = 50.5
	var evs := []
	for i in 30:
		w.step()
		evs.append_array(w.events.filter(func(ev): return ev.type == "AnvilLowFuel").map(func(ev): return ev.to))
	check_eq([e.anvil13.get("job", {}).get("t", ""), evs], ["home", ["home"]], "second trip at a tenth, said once")
	a._same(w, 40, "second trip")
	a._do(w, "move", there)
	w.run_ticks(200)
	check(not e.anvil13.has("job"), "called off again")
	e.fuel = 25.5
	check_eq(_low_events(w, e, "down").map(func(ev): return ev.to), ["ground"], "lands")
	check(float(e.fuel) > 0.0, "with fuel left")
	# the last drops: it may go where it can get to, nowhere else
	e.fuel = 20.0
	var from := Vector2(e.pos)
	a._do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(4.5, 4.5)})
	_low_events(w, e, "air")
	_low_events(w, e, "down")
	check(_near(e, from, 12.0), "too far: down again near by")
	e.fuel = 24.0
	check_eq(a._do(w, "anvil_home", {"unit_ids": [int(e.id)]}), "", "home is in reach")
	check_eq(_low_events(w, e, "pad"), [], "flies there")
	_take(a)


func test_empty_with_a_load() -> void:
	var g := _asked("up")
	var a = g[0]
	var w: SimWorld = g[1]
	var e: Dictionary = g[3]
	check(a._until(w, func(): return e.anvil13.ph == "air"), "it hangs")
	for x in range(-4, 5, 2):   # no open ground below: it has to fly some way to set down
		for y in range(-4, 5, 2):
			w.spawn_building("generator", 0, w.cell_of(e.pos) + Vector2i(x, y), true)
	e.anvil13.low = "out"   # was down before; refuelled to a little over the reserve
	e.fuel = 26.0
	var evs := _low_events(w, e, "open")
	a._same(w, 40, "setting the load down")
	evs.append_array(_low_events(w, e, "pad"))
	check_eq([evs[0].to, evs[0].load], ["home", true], "says what it does")
	check_eq(evs.size(), 1, "once, and it stays with its plan")
	check(w.entities.has(int(g[5].id)), "the tank stands on the ground")
	_take(a)


func test_low_fuel_words_and_robot_name() -> void:
	var h := HTest.new()
	var g := h._base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var bot := int(w.sys_state.anvil13.yards[int(g[1].id)].crew[0])
	for r in [[{"to": "home"}, "Anvil 1 is low on fuel and flies home."], [{"to": "ground"}, "Anvil 1 is low on fuel and lands on open ground"],
			[{"to": "ground", "load": true}, "Anvil 1 is low on fuel, sets its load down and lands on open ground"],
			[{"type": "AnvilOrderFailed", "id": bot, "reason": "The way to the vehicle is blocked."}, "Anvil Fuel Robot: The way to the vehicle is blocked."],
			[{"type": "AnvilOrderFailed", "id": int(g[3].id), "reason": "No."}, "Anvil 2: No."]]:
		SHud.on_event(hud, w, 0, {"type": "AnvilLowFuel", "id": int(g[2].id), "owner": 0}.merged(r[0], true))
		check(String(hud._alerts.back().text).begins_with(r[1]), "%s: %s" % [r[1], hud._alerts.back().text])
	h._end()
	_take(h)


# ================================================================ fleet count
## [world, {a, b, ...} two linked bunkers, Works, its row, a drone parked in bunker A], target 1.
func _fleet() -> Array:
	var tt := TTest.new()
	var w: SimWorld = make_world({"network13": true, "strike13": true})
	w.credit(0, {"credits": 100000, "salvage": 100000, "ore": 100000, "fuel": 100000, "ammo": 100000}, "test")
	w.factions[0].pop_cap_floor = 200
	var p := tt._pair(w)
	for i in 6:
		w.spawn_building("generator", 0, Vector2i(2 + 3 * i, 2), true)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var spot := Vector2i(-1, -1)
	for r in range(5, 26):
		for c in SimWorld.Construction.ring_cells(hq.cell, int(hq.size), r):
			if spot.x < 0 and SimWorld.Foot13.tiles_at(c - Vector2i.ONE, Vector2i(12, 7)).all(func(q): return w.in_bounds(q) and Terrain.buildable(w.terrain_at(q)) and not SimWorld.Construction.building_at_cell(w, q)):
				spot = c
	var works: Dictionary = w.entities[w.spawn_building("a_ugv_works", 0, spot, true)]
	w.run_ticks(20)
	var row: Dictionary = w.sys_state.ugv13.works[int(works.id)]
	row.lvl = 3
	row.ln = [{}, {}]
	var v := U.park_practice_vehicle(w, p.a, p.a.understrike_floors[0], M)
	v.ugv13 = {"home": int(works.id), "ln": true}
	p.a.understrike_floors[0].vehicles = [v]
	w.submit({"type": "ugv_target", "issuer": 0, "building_id": int(works.id), "item": M, "count": 1})
	w.run_ticks(60)
	return [w, p, works, row, v]


## Runs n ticks: the count is 1 and no line starts, whatever happens to the drone.
func _one_all_along(g: Array, n: int, what: String, saw: Callable) -> bool:
	var w: SimWorld = g[0]
	var seen := false
	for i in n:
		w.step()
		if not seen and saw.call():
			seen = true
			var a := ATest.new()
			a._same(w, 40, what + ", saved on the way")
			_take(a)
		if Ugv13.fleet_count(w, w.sys_state.ugv13, g[2], g[3], M) != 1 or g[3].ln.any(func(l): return not l.is_empty()):
			check(false, "%s: counted %d, lines %s at tick %d" % [what, Ugv13.fleet_count(w, w.sys_state.ugv13, g[2], g[3], M), g[3].ln, i])
			return seen
	check(seen, what + ": it really rode")
	return seen


func test_a_drone_on_the_lift_counts() -> void:
	var g := _fleet()
	var w: SimWorld = g[0]
	w.submit({"type": "understrike_lift", "issuer": 0, "building_id": int(g[1].a.id), "floor_id": int(g[1].a.understrike_floors[0].id), "up": true})
	_one_all_along(g, 2500, "lift", func(): return not g[1].a.get("understrike_lift", {}).get("units", []).is_empty())
	check(w.entities.has(int(g[4].id)), "it is up")
	check_eq(w.units_of(0).filter(func(e): return e.def == M).size(), 1, "one drone")


func test_a_drone_in_a_link_counts() -> void:
	var g := _fleet()
	var w: SimWorld = g[0]
	var c := TTest.new()._send(w, g[1].a, g[4], g[1].b)
	check_eq(w.preview_command(c), "", "sent")
	w.submit(c)
	_one_all_along(g, 3000, "link", func(): return w.sys_state.network13.trips.values().any(func(t): return not t.get("unit", {}).is_empty()))
	check(g[1].b.understrike_floors.any(func(f): return f.get("vehicles", []).any(func(x): return int(x.id) == int(g[4].id))), "parked in the other bunker")


## In a vehicle that is itself parked, on a lift, in a link or on the hook; and back on the map before the next look.
func test_a_drone_in_a_vehicle_away_counts() -> void:
	var g := _fleet()
	var w: SimWorld = g[0]
	var n := func() -> int: return Ugv13.fleet_count(w, w.sys_state.ugv13, g[2], g[3], M)
	var fl: Dictionary = g[1].a.understrike_floors[0]
	fl.vehicles = []
	check_eq(n.call(), 0, "taken out: none")
	fl.vehicles = [{"id": 900001, "def": "a_packhorse", "owner": 0, "cargo": [g[4]]}]
	check_eq(n.call(), 1, "in a carrier on a floor")
	fl.vehicles = [{"id": 900001, "def": "a_packhorse", "owner": 0, "cargo": {"vehicle": g[4], "goods": {}}}]
	check_eq(n.call(), 1, "a bunker carrier's passenger")
	fl.vehicles = [{"id": 900001, "def": "a_packhorse", "owner": 0, "cargo": {"goods": {"ore": 5}}}]
	check_eq(n.call(), 0, "goods only")
	fl.vehicles = []
	var ship: Dictionary = w.entities[w.spawn_unit("a_apc", 0, Vector2(30.5, 30.5))]
	ship.cargo = [{"id": 900002, "def": "a_apc", "owner": 0, "cargo": [g[4]]}]
	check_eq(n.call(), 1, "in a vehicle in a carrier")
	ship.cargo = []
	g[4].pos = Vector2(34.5, 30.5)
	SimWorld.Transport._reinsert(w, [g[4]])
	check(not w.sys_state.ugv13.ids.has(int(g[4].id)), "back, the next look has not come yet")
	check_eq(n.call(), 1, "it counts at once")


## The Works is lost, a new one stands: the drones in the Bay are its own.
func test_stored_drones_go_over_to_the_next_works() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var ids := bt._fill(w, g[2], g[3], M, 2)
	w.run_ticks(12)
	for e in g[3].g:
		check_eq(int(e.ugv13.home), int(g[1].id), "belongs to the Works")
	w.destroy(int(g[1].id), "test")
	var b: Dictionary = w.entities[w.spawn_building("a_ugv_works", 0, Vector2i(30, 44), true)]
	w.run_ticks(12)
	var row: Dictionary = w.sys_state.ugv13.works[int(b.id)]
	row.lvl = 3
	check_eq(bt._do(w, "ugv_target", {"building_id": int(b.id), "item": M, "count": 2}), "", "two of them")
	w.run_ticks(40)
	check_eq(row.ln.filter(func(l): return not l.is_empty()).size(), 0, "nothing to build")
	check_eq(g[3].g.map(func(e): return int(e.id)), ids, "both are in the Bay")
	bt._same_after_reload(w, 60, "after the change")
	_take(bt)


## The number on the buttons is every drone of the Works, those in the Bay too, with a target or without, reached or not. A line whose
## drone is one too many because of the Bay can be cancelled.
func test_the_number_counts_the_bay() -> void:
	const UHud = preload("res://presentation/hud/ugv13_hud.gd")
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var bid := int(g[1].id)
	var row: Dictionary = w.sys_state.ugv13.works[bid]
	bt._fill(w, g[2], g[3], M, 1)
	bt._unit(w, M, 0, Vector2(50.5, 40.5))
	w.run_ticks(12)
	for tgt in [0, 1, 2, 3]:
		row.off = 1   # nothing is built meanwhile
		row.tgt[M] = tgt
		w.run_ticks(1)
		check_eq([Ugv13.fleet_count(w, w.sys_state.ugv13, g[1], row, M), UHud._count(w, bid, M)], [2, 2], "two, target %d" % tgt)
	check_eq([UHud._count(w, bid, LB), UHud._count(w, -5, M)], [0, 0], "none of another kind, none of another building")
	bt._unit(w, LB, 0, Vector2(52.5, 40.5))
	w.run_ticks(12)
	check_eq([UHud._count(w, bid, M), UHud._count(w, bid, LB)], [2, 1], "a new one shows")
	var two := w.spawn_building("a_ugv_works", 0, Vector2i(30, 18), true)   # a second Works: each counts its own
	w.run_ticks(12)
	bt._unit(w, M, 0, Vector2(50.5, 38.5)).ugv13 = {"home": two, "ln": true}
	w.run_ticks(1)
	check_eq([UHud._count(w, bid, M), UHud._count(w, two, M), UHud._count(w, bid, M)], [2, 1, 2], "two here, one there, asked in the same tick")
	check_eq(Ugv13.fleet(w, g[1], row), {M: 2, LB: 1}, "the first Works' own")
	row.ln = [{"item": M, "left": 100, "total": 252, "paid": {}, "auto": true}, {}]
	var c := {"type": "ugv_cancel", "issuer": 0, "building_id": bid, "line": 0}
	row.tgt[M] = 3
	check(w.preview_command(c) != "", "it replaces a loss: not to be cancelled")
	row.tgt[M] = 2
	check_eq(w.preview_command(c), "", "one on the map, one in the Bay, two wanted: the line's one is too many")
	_take(bt)


# ================================================================ paving after a camera turn
class StripMV extends RefCounted:
	var _ally_fids := []
	var terrain_layer = null


## The picture files of a field: [apron and landing pad, runway].
func _pics(bid: int, af: Dictionary) -> Array:
	const G5 = preload("res://presentation/art/g5_art.gd")
	const G6 = preload("res://presentation/art/g6_vis.gd")
	var out := []
	for l in [G6.apron_tiles(af), G5.strip_tiles(bid, af)]:
		out.append(l.map(func(t): return t[1]))
	return out


## The runway, apron and landing pad of an airfield keep their place on the map in every camera turn, with the pictures of that side.
func test_paving_follows_the_camera() -> void:
	const EL = preload("res://presentation/view/entity_layer.gd")
	const VU = preload("res://presentation/view/view_util.gd")
	const G5Art = preload("res://presentation/art/g5_art.gd")
	const G6Vis = preload("res://presentation/art/g6_vis.gd")
	var was = VU.view_facing
	var w := make_world({})
	var bid := w.spawn_building("a_airfield", 0, Vector2i(20, 20), true)
	w.run_ticks(2)
	const Snap = preload("res://sim/render_snap.gd")
	Snap.build(w)
	var sn: Dictionary = Snap.latest(w)
	var af: Dictionary = sn.get("airfields", {}).get(bid, {})
	if check(not af.is_empty(), "the snapshot has the field"):
		var el = EL.new()
		el.mv = StripMV.new()
		el.art.hd = false
		var files := []
		for f in 4:
			VU.view_facing = f
			var tiles: Array = G6Vis.apron_tiles(af)
			tiles.append_array(G5Art.strip_tiles(bid, af))
			files.append(_pics(bid, af))
			var gc := {"strips": 0}
			el._push_strips(sn, Rect2(-1e6, -1e6, 2e6, 2e6), 0, {}, {}, gc)
			var got: Array = el._strip_cache[bid][1]
			check(got.size() > 0 and got.size() == tiles.size(), "turn %d: every piece is drawn (%d of %d)" % [f, got.size(), tiles.size()])
			for i in mini(got.size(), tiles.size()):
				if Vector2(got[i][0]).distance_to(VU.world_to_screen_h({}, tiles[i][0])) > 0.5:
					check(false, "turn %d: piece %d stands where the camera sees it" % [f, i])
					break
		VU.view_facing = 0
		for f in 4:   # turned camera, or turned field under the first camera: the same side is seen
			var side := posmod(int(af.facing_i) - f, 4)
			var there: Array = _pics(bid, af.merged({"facing_i": side}, true))
			for k in 2:
				check_eq(files[f][k], there[k], "turn %d: %s shows side %d" % [f, ["the apron", "the runway"][k], side])
		for k in 2:
			check(files[0][k] != files[1][k], "%s: another side, another picture" % ["the apron", "the runway"][k])
		el.free()
	VU.view_facing = was
