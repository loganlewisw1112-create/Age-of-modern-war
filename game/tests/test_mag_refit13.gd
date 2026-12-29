extends "res://tests/mag13_base.gd"
## G13, slice 7 meets slice 9: a vehicle whose refit is at work, waits or is its company's is taken by no maglev order; the reaction force neither; packages stay on a vehicle
## through a trip, a cell, the service point and a save, and count in its size; a company refit leaves a member that rides alone; a blueprint of a bunker with a terminal.

const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const Companies := preload("res://sim/systems/companies.gd")
const ENGINE := {"drive": "engine"}
const ALL := ["storage", "service"]


func _w7(mods: Array = ALL, n := 2) -> Array:
	return _row(n, mods, [], {"design13": true})


## Every way the maglev takes a vehicle: [name, order].
func _ways(from: Dictionary, to: Dictionary, id: int) -> Array:
	return [["send", _send(from, to, {"vehicles": [id]})], ["one vehicle", _cmd("network13_send_vehicle", from, {"vehicle_id": id, "to_bunker": int(to.id), "by": "maglev"})],
		["store", _order("maglev13_module", from, {"module": "storage", "act": "in", "unit_id": id})], ["service", _order("maglev13_service", from, {"unit_id": id})]]


func _refit(w: SimWorld, e: Dictionary, u: Dictionary, packs := ENGINE) -> void:
	_ok(w, {"type": "retrofit13_order", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(u.id), "packs": packs}, "refit")


func _phase(w: SimWorld, id: int) -> String:
	return String(w.sys_state.get("retrofit13", {}).get("jobs", {}).get(id, {}).get("phase", ""))


func _did(w: SimWorld, packs := ENGINE) -> int:
	_ok(w, {"type": "design13_save", "issuer": 0, "name": "Fast", "base": "ifv", "packs": packs}, "design saved")
	return int(w.sys_state.design13.next) - 1


## In line, on its way to the Workshop and at work: every order says so, and the refit goes on to its end.
func test_a_refit_keeps_its_vehicle() -> void:
	var X := _w7()
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	var u := _mine(w, a, "ifv", 1)
	u.hp = float(u.max_hp) - 20.0
	Mag.add(w, int(a.id), ["mag_vehicle"])
	w.run_ticks(2)
	for way in _ways(a, b, int(u.id)):
		check_eq(w.preview_command(way[1]), "", "before the refit: " + way[0])
	_refit(w, a, u)
	var waits := "The %s waits for its refit. Cancel the refit first." % Content.unit("ifv").name
	check_eq(_phase(w, int(u.id)), "wait", "in line")
	for way in _ways(a, b, int(u.id)):
		_refused(w, way[1], waits, "in line: " + way[0])
	_until(w, "it drives to the Workshop", 60, func(): return u.has("uorder"))
	for way in _ways(a, b, int(u.id)):
		_refused(w, way[1], waits, "on its way: " + way[0])
	_until(w, "at work", 3000, func(): return _phase(w, int(u.id)) == "work")
	for way in _ways(a, b, int(u.id)):
		_refused(w, way[1], R.HELD % Content.unit("ifv").name, "at work: " + way[0])
	_until(w, "finished", 3000, func(): return _phase(w, int(u.id)) == "")
	check_eq(D.packs_of(u), ENGINE, "it has its package")
	check_eq(w.preview_command(_send(a, b, {"vehicles": [int(u.id)]})), "", "then it may go")
	_books_ok()


## The other way round: it waits for a train or for the hall when the refit is ordered. The newest order counts, nothing is taken twice.
func test_a_refit_ordered_while_it_waits_for_the_maglev() -> void:
	for how in 4:
		var X := _w7()
		var w: SimWorld = X[0]
		var a: Dictionary = X[1][0]
		var u := _mine(w, a, "ifv", 1)
		u.hp = float(u.max_hp) - 20.0
		var id := Mag.add(w, int(a.id), ["mag_vehicle"])
		w.run_ticks(2)
		var way: Array = _ways(a, X[1][1], int(u.id))[how]
		_ok(w, way[1], way[0])
		if how < 2:                                                   # slice 7: one that waits for a train is called off first
			_refused(w, {"type": "retrofit13_order", "issuer": 0, "building_id": int(a.id), "vehicle_id": int(u.id), "packs": ENGINE}, R.ON_TRIP % Content.unit("ifv").name, way[0])
			_ok(w, _train_order(id, "recall"), "called back")
		else:
			_until(w, "it drives to the hall", 100, func(): return u.has("uorder"))
		_refit(w, a, u)
		_until(w, "%s: refitted" % way[0], 6000, func(): return D.packs_of(u) == ENGINE)
		_run(w, 400)
		check(_on_floor(a, int(u.id)) >= 0 and not u.has("rail13_board"), "%s: it stayed" % way[0])
		check_eq([_t(w, id).state, _T(w, a).get("errands", {})], ["idle", {}], "%s: nobody waits for it" % way[0])
		_books_ok()


## Any order that leaves its drive as it is (here: into the reaction force) takes it off the hall's list too: it comes to rest in a bay, not for ever at the lift.
func test_let_go_it_comes_to_rest() -> void:
	for how in 4:
		var X := _row(2, ALL)
		var w: SimWorld = X[0]
		var a: Dictionary = X[1][0]
		Command13.build_now(w, a)
		var u := _mine(w, a, "ifv", 1)
		u.hp = float(u.max_hp) - 20.0
		var id := Mag.add(w, int(a.id), ["mag_vehicle"])
		_run(w, 5)
		var way: Array = _ways(a, X[1][1], int(u.id))[how]
		_ok(w, way[1], way[0])
		_until(w, "it drives to the hall", 200, func(): return u.has("uorder"))
		_ok(w, _cmd("command13_force", a, {"bunker_unit_ids": [int(u.id)], "on": true}), "into the force")
		_until(w, "%s: at rest" % way[0], 1200, func(): return _parked(a, int(u.id)))
		_run(w, 1500)
		check(_parked(a, int(u.id)) and u.has("force13"), "%s: it stays, in the force" % way[0])
		check_eq([_t(w, id).state, _T(w, a).get("errands", {})], ["idle", {}], "%s: nobody waits for it" % way[0])
		_books_ok()


func test_the_reaction_force_stays() -> void:
	var X := _row(2, ALL)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	for e in [a, b]:
		Command13.build_now(w, e)
	var u := _mine(w, a, "ifv")
	u.hp = float(u.max_hp) - 20.0
	Mag.add(w, int(a.id), ["mag_vehicle"])
	_run(w, 5)
	_ok(w, _cmd("command13_force", a, {"bunker_unit_ids": [int(u.id)], "on": true}), "in the force")
	for way in _ways(a, b, int(u.id)):
		_refused(w, way[1], Command13.IN_FORCE % Content.unit("ifv").name, "in the force: " + way[0])
	_ok(w, _cmd("command13_force", a, {"bunker_unit_ids": [int(u.id)], "on": false}), "taken off")
	for way in _ways(a, b, int(u.id)):
		check_eq(w.preview_command(way[1]), "", "taken off: " + way[0])
	_books_ok()


func _company(w: SimWorld, e: Dictionary, n: int) -> Array:
	var at: Vector2i = e.cell + Vector2i(10, 0)
	var cid := Companies.spawn_company_at(w, 0, {"name": "T", "slots": [{"def": "ifv", "count": n}]}, "company", at, Vector2(at) + Vector2(3, 3))
	var c: Dictionary = w.sys_state.companies.companies[cid]
	var ids: Array = Companies.units_of(w, c).filter(func(i): return String(w.entities[i].def) == "ifv")
	return [c, ids]


func _below(w: SimWorld, e: Dictionary, uid: int, floor := 0) -> Dictionary:
	var unit: Dictionary = w.entities[uid]
	unit.order = {"type": "idle"}
	w.entities.erase(uid)
	e.understrike_floors[floor].vehicles.append(unit)
	Understrike.Transport._invalidate(w)
	w.cache.erase("transport")
	Understrike._track(w, e)
	return unit


## One member rides when its company is refitted: it is left out with the reason, the others go through, and it arrives.
func test_a_company_refit_with_a_member_on_a_train() -> void:
	var X := _w7([], 2)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	var c := _company(w, a, 2)
	keep.append_array(c[1])
	var rides := _below(w, a, c[1][0])
	var stays := _below(w, a, c[1][1], 1)
	var id := Mag.add(w, int(a.id), ["mag_vehicle"])
	var did := _did(w)
	_run(w, 5)
	_ok(w, _send(a, b, {"vehicles": [int(rides.id)]}), "it is sent")
	_until(w, "in the tunnel", 4000, func(): return int(_t(w, id).lk) >= 0)
	var lost := int(c[0].losses)
	var offer: Dictionary = G.offer(w, 0, int(c[0].id), int(a.id), did)
	var row: Dictionary = offer.members.filter(func(m): return int(m.id) == int(rides.id))[0]
	check_eq([offer.error, offer.go, row.why], ["", 1, G.AWAY % Content.unit("ifv").name], "the page: one goes, the other is under way")
	_ok(w, {"type": "reorg13_refit", "issuer": 0, "company_id": int(c[0].id), "building_id": int(a.id), "design_id": did, "back": false}, "company refit")
	for way in _ways(a, b, int(stays.id)).slice(0, 2):
		check(w.preview_command(way[1]).contains("refit"), "the member in line: %s: %s" % [way[0], w.preview_command(way[1])])
	_until(w, "refitted", 6000, func(): return D.packs_of(stays) == ENGINE)
	_until(w, "arrived", 6000, func(): return _parked(b, int(rides.id)))
	_run(w, 200)
	check_eq([D.packs_of(rides), int(c[0].losses), G.people(w, c[0]).has(int(rides.id))], [{}, lost, true], "it is as it was and still serves")
	check(w.sys_state.get("reorg13", {}).get("jobs", {}).is_empty(), "the company refit is over")
	_books_ok()


## A member that is to come up for a refit elsewhere has no job of its own yet: the train does not take it either.
func test_a_member_called_to_another_bunker() -> void:
	var X := _w7(ALL, 2)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	var c := _company(w, a, 2)
	keep.append_array(c[1])
	_below(w, a, c[1][0], 1)
	var u := _below(w, a, c[1][1])
	u.hp = float(u.max_hp) - 20.0
	Mag.add(w, int(a.id), ["mag_vehicle"])
	var did := _did(w)
	_run(w, 5)
	_ok(w, {"type": "reorg13_refit", "issuer": 0, "company_id": int(c[0].id), "building_id": int(b.id), "design_id": did, "back": false}, "refit in the other bunker")
	check_eq(String(w.sys_state.reorg13.jobs.values()[0].members[int(u.id)]), "up", "it is called up")
	for way in _ways(a, b, int(u.id)):
		_refused(w, way[1], "The %s is in its company's refit. Cancel that refit first." % Content.unit("ifv").name, "called up: " + way[0])
	_books_ok()


## Packages and the design's name ride along: by train, in a cell, at the service point, each saved half way and beside its twin.
func test_packages_stay_on() -> void:
	var X := _w7()
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	var u := _mine(w, a, "ifv")
	Mag.add(w, int(a.id), ["mag_vehicle"])
	var packs := {"drive": "engine", "armour": "plates"}
	var did := _did(w, packs)
	D.fit(w, u, packs, "Fast", did, D.price("ifv", packs))
	var id := int(u.id)
	var design: Dictionary = u.design13.duplicate(true)
	var max_hp := float(u.max_hp)
	_run(w, 5)
	var steps := [["trip", _send(a, b, {"vehicles": [id]}), b, func(x): return int(x.sys_state.rail13.trains.values()[0].lk) >= 0],
		["cell", _order("maglev13_module", b, {"module": "storage", "act": "in", "unit_id": id}), b, func(x): return Mod.stored(_T(x, b)).size() == 1],
		["service", _order("maglev13_service", b, {"unit_id": id}), b, func(x): return _T(x, b).actors.values().any(func(q): return String(q.at) == "SV0")]]
	for step in steps:
		if step[0] == "service":
			Floor11.find_unit(b, id).hp = max_hp - 60.0
			_run(w, 5)
		_ok(w, step[1], step[0])
		_until(w, step[0] + ": half way", 6000, func(): return step[3].call(w))
		var twin := _saved(w)
		if step[0] == "cell":
			for x in [w, twin]:
				do_cmd(x, 0, _order("maglev13_module", b, {"module": "storage", "act": "out", "unit_id": id}))
		_until(w, step[0] + ": back on a floor", 9000, func(): return _parked(b, id))
		while twin.tick < w.tick:
			twin.step()
		check_eq(twin.state_hash(), w.state_hash(), step[0] + ": the loaded match goes on like this one")
		var now := Floor11.find_unit(b, id)
		check_eq([now.get("design13", {}), float(now.get("max_hp", 0.0))], [design, max_hp], step[0] + ": packages, name and price are on it")
	_books_ok()


## A slat cage makes an IFV 3.88 m wide: too wide for a car (3.70 m), with the measure it has now.
func test_packages_count_in_its_size() -> void:
	var X := _w7()
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var u := _mine(w, a, "ifv")
	Mag.add(w, int(a.id), ["mag_vehicle"])
	_run(w, 5)
	D.fit(w, u, {"armour": "slat"}, "", -1, D.price("ifv", {"armour": "slat"}))
	var name: String = Content.unit("ifv").name
	_refused(w, _send(a, X[1][1], {"vehicles": [int(u.id)]}), "%s The %s is 3.9 m wide, a car takes 3.7 m." % [C9.TOO_WIDE, name], "with the cage")
	D.fit(w, u, {}, "", -1, {})
	check_eq(w.preview_command(_send(a, X[1][1], {"vehicles": [int(u.id)]})), "", "without it")


## A bunker with a terminal, a track and modules is copied and built elsewhere: the terminal is left out with its reason, nothing is paid for it, and the rest is built.
func test_a_blueprint_of_a_bunker_with_a_terminal() -> void:
	var w := _mw({"design13": true})
	var bs := _bunkers(w, 3)
	_term(w, bs[0], ALL)
	_term(w, bs[1])
	_maglev(w, bs[0], bs[1])
	_ok(w, {"type": "blueprint13_copy", "issuer": 0, "building_id": int(bs[0].id), "name": "Hub"}, "copied")
	var bid := int(w.sys_state.blueprint13.next) - 1
	var bp := B.blueprint(w, 0, bid)
	var part: Dictionary = bp.parts.filter(func(p): return String(p.get("type", "")) == C9.TERMINAL)[0]
	var plan := B.check(w, bs[2], bp, [])
	var row: Dictionary = plan.parts[int(part.n) - 1]
	check_eq([row.state, row.why, row.cost], ["no", "The maglev terminal, its modules and its tracks are built by hand.", {}], "the terminal")
	check(String(row.words).contains("Maglev terminal"), "its name is on the list: %s" % row.words)
	check_eq(plan.parts.filter(func(p): return p.state == "no").size(), 1, "nothing else is left out")
	var total := {}
	for p in plan.parts:
		for k in p.cost:
			total[k] = int(total.get(k, 0)) + int(p.cost[k])
	check_eq(plan.cost, total, "the price is that of the parts it builds")
	w.cfg.instant_build = true
	_ok(w, {"type": "blueprint13_go", "issuer": 0, "building_id": int(bs[2].id), "blueprint_id": bid, "skip": [], "now": true}, "go")
	var evs: Array = []
	for i in 12:                                                    # hard rock costs more than the page could know: the player accepts it
		evs.append_array(_run(w, 20000, func(): return B.job_of(w, int(bs[2].id)).is_empty() or String(B.job_of(w, int(bs[2].id)).why).contains("Accept it")))
		if B.job_of(w, int(bs[2].id)).is_empty():
			break
		do_cmd(w, 0, {"type": "blueprint13_change", "issuer": 0, "building_id": int(bs[2].id), "skip": [], "now": true})
	var done: Array = evs.filter(func(ev): return String(ev.type) == "Blueprint13Done")
	check_eq(done.map(func(ev): return ev.skipped), [1], "it says that one was left out (%s)" % B.job_of(w, int(bs[2].id)).get("why", ""))
	if not check_eq(bs[2].understrike_floors.size(), 5, "every floor is dug"):
		return
	check(Maglev13.terminal(w, int(bs[2].id)).is_empty() and not bs[2].understrike_floors[4].has("room"), "B5 is empty")
	check_eq(w.preview_command(_order("maglev13_build", bs[2], {"floor_id": int(bs[2].understrike_floors[4].id)})), "", "the terminal can be built there by hand")
	_books_ok()
