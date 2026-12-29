extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05f, the heavy strip: an Anvil goes below by the heavy train, is served on the transporter and comes up by the big tube; a Juggernaut uses the heavy lift.
## After every tick: count_check and Stock13.check, and every craft and every soldier in it exactly once.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mod = preload("res://sim/systems/mag_modules13.gd")
const Heavy = preload("res://sim/systems/mag_heavy13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Ops = preload("res://sim/systems/ops_missions.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")

const NOT_VALID := "This order is not valid."
const CHOOSE := "Choose an Anvil or a Juggernaut of yours that stands in the open."
const YARD := "a_anvil_drop_facility"
const JUGG := "a_juggernaut"

var keep: Array = []     # ids that must be there exactly once on every tick
var every := 5           # count_check of the whole match on every such tick (random play: 1)


# ---------------------------------------------------------------- the fixture
func _hw(overrides := {}) -> SimWorld:
	keep = []
	every = 5
	var w := _world({"maglev13": true, "airwing13": true, "strike13": true, "practice13_s8": true, "victory": "endless"}.merged(overrides, true))
	for id in w.entities.keys():
		if w.entities[id].kind != "building":
			w.destroy(id, "test")
	Movement.on_terrain_changed(w)
	for fid in w.factions:
		w.factions[fid].stage = 10
		w.factions[fid].pop_cap_floor = 200
	w.credit(0, {"credits": 100000, "salvage": 50000, "ore": 50000, "fuel": 50000, "ammo": 50000}, "test")
	return w


## Free ground of this size, nearest to `near`.
func _free(w: SimWorld, size: Vector2i, near: Vector2i) -> Vector2i:
	for r in range(0, 90):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := near + Vector2i(x, y)
				var g := Rect2i(c - Vector2i.ONE, size + Vector2i(2, 2))
				if maxi(absi(x), absi(y)) != r or not Rect2i(2, 2, int(w.map.w) - 4, int(w.map.h) - 4).encloses(g):
					continue
				if w.entities.values().all(func(o): return o.kind != "building" or not g.intersects(Rect2i(o.cell, Vector2i(16, 11) if o.def == YARD else Vector2i.ONE * int(o.size)))):
					return c
	check(false, "free ground")
	return Vector2i.ZERO


## [w, entrance, T, H]: a bunker of five floors, the terminal lowest, with a heavy strip.
func _strip(overrides := {}) -> Array:
	var w := _hw(overrides)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := _bunker(w, _free(w, Vector2i(22, 22), hq.cell) + Vector2i(9, 9))
	var T := _term(w, e)
	w.run_ticks(2)
	return [w, e, T, T.heavy]


func _term(w: SimWorld, e: Dictionary) -> Dictionary:
	while (e.understrike_floors as Array).size() < 5:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []
	var T: Dictionary = Maglev13.build_now(w, e, e.understrike_floors[-1])
	Mod.finish(w, T, "heavy")
	return T


## The Drop Facility with its two ships, powered: its yard record.
func _yard(w: SimWorld) -> Dictionary:
	for i in 3:
		w.spawn_building("generator", 0, _free(w, Vector2i(2, 2), Vector2i(8, 8)), true)
	var b: Dictionary = w.entities[w.spawn_building(YARD, 0, _free(w, Vector2i(16, 11), Vector2i(20, 20)), true)]
	w.run_ticks(2)
	var row: Dictionary = w.sys_state.anvil13.yards[int(b.id)]
	keep.append_array(row.ships)
	return row


func _jugg(w: SimWorld, H: Dictionary, crew := 0, off := Vector2(0, 7)) -> Dictionary:
	var j: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Heavy.pad_pos(H, "lift") + off)]
	keep.append(int(j.id))
	for i in crew:
		var s: Dictionary = w.entities[w.spawn_unit("rifleman", 0, j.pos + Vector2(1.5, 0))]
		check(SimWorld.Transport.load_now(w, j, s), "a soldier climbs in")
		keep.append(int(s.id))
	w.run_ticks(12)
	return j


func _order(e: Dictionary, act: String, id: int, issuer := 0) -> Dictionary:
	return {"type": "maglev13_heavy", "issuer": issuer, "building_id": int(e.id), "act": act, "unit_id": id}


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var was := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), was, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	if not check(done.call(), "%s within %d ticks" % [what, n]):
		for T in w.sys_state.maglev13.terminals.values():
			print("STUCK ", what, " calls ", T.heavy.calls, " go ", T.heavy.go)
		for e in w.entities.values():
			if e.has("anvil13"):
				print("STUCK ship %d at %s fuel %s order %s %s" % [int(e.id), e.pos, e.fuel, e.order, e.anvil13])
	return evs


## Where a craft is: a machine of the strip, or "above".
func _at(H: Dictionary, id: int) -> String:
	var at := Heavy.place_of(H, id)
	return at if at != "" else "above"


func _rests(H: Dictionary, id: int) -> bool:
	return String(H.spmt.st) == "idle" and int(H.spmt.load.get("id", -1)) == id or int(H.lift.load.get("id", -1)) == id and int(H.lift.t) == 0


func _down(w: SimWorld, e: Dictionary, id: int) -> void:
	_ok(w, _order(e, "auto", id), "down")
	var H: Dictionary = Maglev13.terminal(w, int(e.id)).heavy
	_until(w, "it stands below", 9000, func(): return _rests(H, id))


func _up(w: SimWorld, e: Dictionary, id: int) -> void:
	_ok(w, _order(e, "auto", id), "up")
	_until(w, "it is above", 9000, func(): return w.entities.has(id))


func _tally(unit: Dictionary, seen: Dictionary) -> void:
	seen[int(unit.id)] = int(seen.get(int(unit.id), 0)) + 1
	if unit.get("cargo", []) is Array:
		for u in unit.get("cargo", []):
			_tally(u, seen)


func _check_books(w: SimWorld) -> void:
	if w.tick % every == 0:
		super(w)
	if first_error != "":
		return
	var seen := {}
	for id in w.entities:
		if w.entities[id].kind == "unit":
			_tally(w.entities[id], seen)
	for r in Rail13.riders(w):
		_tally(r.unit, seen)
	for id in keep:
		if int(seen.get(int(id), 0)) != 1:
			first_error = "tick %d: unit %d is there %d times" % [w.tick, int(id), int(seen.get(int(id), 0))]


func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func _pop(w: SimWorld) -> int:
	SimWorld.Economy.tick(w)
	return int(w.factions[0].pop)


func _is(o: Dictionary) -> Array:   # what must not change below
	var a: Dictionary = o.get("anvil13", o.get("jugg13", {}))
	return [int(o.id), String(o.def), int(o.owner), int(a.get("k", -1)), int(a.get("home", -1)), int(a.get("era", -1)), int(a.get("sm", -1)), (o.get("cargo", []) as Array).map(func(u): return int(u.id))]


# ---------------------------------------------------------------- the whole way
func test_an_anvil_down_and_up_again() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s: Dictionary = w.entities[int(row.ships[0])]
	var id := int(s.id)
	var other := int(row.ships[1])
	var pop := _pop(w)
	var ships: Array = row.ships.duplicate()
	s.hp = 1000.0
	s.ammo = 7
	s.anvil13.m = 1
	var same := _is(s)
	_ok(w, _order(f[1], "auto", id), "down")
	_refused(w, _order(f[1], "auto", id), "It is on its way already.", "twice")
	var way: Array = []
	var acts: Array = []
	var pops := {}
	for i in 6000:
		for ev in _run(w, 1):
			if ev.type == "Mag13Heavy":
				acts.append(ev.act)
				check_eq([ev.owners, ev.unit_id], [[0], id], "the event")
		var at := _at(H, id)
		if way.is_empty() or way[-1] != at:
			way.append(at)
			if at != "above":
				check(not w.entities.has(id) and not w.sys_state.anvil13.ids.has(id), "off the map: %s" % at)
				check_eq(row.ships, ships, "its yard keeps the place: %s" % at)
		pops[_pop(w)] = true
		if _rests(H, id):
			break
	check_eq(way, ["above", "trough", "gantry", "spmt"], "the way down")
	check_eq(acts, ["taken", "down", "transporter"], "and what was told")
	check_eq(pops.keys(), [pop], "one population all the way")
	_until(w, "served", 4000, func(): return float(H.spmt.load.hp) == float(H.spmt.load.max_hp) and int(H.spmt.load.ammo) == int(Content.unit(s.def).ammo_max) and int(H.spmt.load.anvil13.m) == int(SimWorld.Anvil13.rule().bay.missiles))
	check(float(H.spmt.load.fuel) > float(Content.unit(s.def).fuel_max) - 1.0, "full of fuel")
	_ok(w, _order(f[1], "tube", id), "up")
	_refused(w, _order(f[1], "tube", id), "It is on its way up already.", "twice")
	way = []
	for i in 6000:
		_run(w, 1)
		var at := _at(H, id)
		if way.is_empty() or way[-1] != at:
			way.append(at)
		pops[_pop(w)] = true
		if at == "above":
			break
	check_eq(way, ["spmt", "tube", "above"], "the way up")
	check_eq(pops.keys(), [pop], "one population all the way")
	var u: Dictionary = w.entities[id]
	check_eq(_is(u), same, "the same ship")
	check(w.sys_state.anvil13.ids.has(id), "it flies again")
	_until(w, "it flies home", 4000, func(): return u.anvil13.ph == "pad")
	check_eq([int(row.ships[0]), int(row.ships[1]), row.ord], [id, other, [{}, {}]], "no new ship was ordered")
	_books_ok()


func test_a_juggernaut_with_soldiers_down_and_up() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var j := _jugg(w, H, 2, Vector2(9, 9))
	var id := int(j.id)
	j.hp = float(j.max_hp) - 500.0
	j.jugg13.era = 1
	j.ammo = 3
	j.fuel = 20.0
	var pop := _pop(w)
	var same := _is(j)
	_ok(w, _order(f[1], "lift", id), "down")
	var pops := {}
	var way: Array = []
	for i in 6000:
		_run(w, 1)
		pops[_pop(w)] = true
		var at := "%s %d" % [_at(H, id), 0 if int(H.lift.t) == 0 else 1]
		if way.is_empty() or way[-1] != at:
			way.append(at)
		if _rests(H, id):
			break
	check_eq(way, ["above 1", "lift 1", "lift 0"], "the way down")
	check_eq(int(H.lift.at), 0, "the deck is below")
	_until(w, "fuel and shells", 6000, func(): return int(H.lift.load.ammo) == int(Content.unit(JUGG).ammo_max) and float(H.lift.load.fuel) >= float(Content.unit(JUGG).fuel_max) - 1.0)
	check_eq([float(H.lift.load.hp), int(H.lift.load.jugg13.era)], [float(j.max_hp) - 500.0, 1], "hull and tiles only in its hangar")
	check_eq(Heavy.row(w, f[2]).machines[3].get("note", ""), "Only the Juggernaut R&D Hangar repairs it.", "and the row says so")
	check_eq(int(Heavy.row(w, f[2]).machines[3].riders), 2, "two soldiers in it")
	_ok(w, _order(f[1], "lift", id), "up")
	for i in 6000:
		_run(w, 1)
		pops[_pop(w)] = true
		if w.entities.has(id):
			break
	check_eq(pops.keys(), [pop], "one population all the way")
	var u: Dictionary = w.entities[id]
	check_eq(_is(u), same, "the same Juggernaut and the same soldiers")
	check(SimWorld.Transport.in_cargo(w, int(u.cargo[0].id)), "the transport books know them")
	_run(w, 200)
	check(u.pos.distance_to(Heavy.pad_pos(H, "lift")) > 3.0, "it walked off the pad")
	var sid := int(u.cargo[0].id)
	_ok(w, {"type": "unload", "issuer": 0, "carrier": id}, "out with them")
	_until(w, "a soldier can climb out", 800, func(): return w.entities.has(sid))
	_books_ok()


func test_the_transporter_makes_room_on_the_lift() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var a := int(_jugg(w, H, 1).id)
	var b := int(_jugg(w, H, 0, Vector2(7, 7)).id)
	_down(w, f[1], a)
	_refused(w, _order(f[1], "auto", b), "Another Juggernaut stands on the heavy lift: send it up, or onto the transporter, first.", "taken")
	_refused(w, _order(f[1], "spmt", b), "Take it below first.", "from above")
	_ok(w, _order(f[1], "spmt", a), "aside")
	_refused(w, _order(f[1], "spmt", a), "It is on its way already.", "twice")
	_ok(w, _order(f[1], "auto", b), "now the other")
	_until(w, "both below", 6000, func(): return _at(H, a) == "spmt" and _rests(H, b))
	_refused(w, _order(f[1], "spmt", a), "It stands on the transporter already.", "it does")
	_refused(w, _order(f[1], "spmt", b), "The Juggernaut has the transporter: send it up first.", "no change of places")
	_refused(w, _order(f[1], "auto", a), "Another Juggernaut has the heavy lift: send it up first.", "no way out")
	_ok(w, _order(f[1], "auto", b), "b up")
	_ok(w, _order(f[1], "auto", a), "a after it")
	_until(w, "both above", 9000, func(): return w.entities.has(a) and w.entities.has(b))
	_until(w, "the deck is the pad again", 900, func(): return int(H.lift.at) == 1 and int(H.lift.t) == int(H.lift.total))
	check(H.go.is_empty() and H.calls.is_empty(), "no orders left")
	_books_ok()


func test_two_ships_two_orders() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var a := int(row.ships[0])
	var b := int(row.ships[1])
	_ok(w, _order(f[1], "gantry", a), "a")
	_ok(w, _order(f[1], "auto", b), "b")
	_run(w, 5)
	check_eq(String(H.calls[b].why), "Waiting: the heavy train is busy with another ship.", "b says why it waits")
	_until(w, "a on the transporter, b on the train", 9000, func(): return _rests(H, a) and String(H.trough.st) == "stand" and _at(H, b) == "trough")
	_run(w, 2)
	check_eq(String(H.trough.why), "Waiting for the transporter: the Anvil Dropship 1 stands on it.", "and there")
	_refused(w, _order(f[1], "tube", b), "The Anvil Dropship 1 stands on the transporter: send it up first.", "b cannot pass")
	_refused(w, _order(f[1], "gantry", b), "It is on its way already.", "the gantry comes by itself")
	_ok(w, _order(f[1], "tube", a), "a up")
	_ok(w, _order(f[1], "tube", b), "b up, straight through")
	_until(w, "both above", 12000, func(): return w.entities.has(a) and w.entities.has(b))
	_until(w, "both home", 4000, func(): return w.entities[a].anvil13.ph == "pad" and w.entities[b].anvil13.ph == "pad")
	_ok(w, _order(f[1], "auto", a), "a again")
	_until(w, "a below", 9000, func(): return _rests(H, a))
	_ok(w, _order(f[1], "auto", a), "a up ...")
	_ok(w, _order(f[1], "auto", b), "... while b comes in")
	_until(w, "they pass each other", 12000, func(): return w.entities.has(a) and _rests(H, b))
	_books_ok()


## Own, allied and enemy units on a pad: neither lift nor tube starts or opens under them, and it says so.
func test_nobody_is_lifted_or_crushed() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, H).id)
	for owner in [0, 1]:
		var man: Dictionary = w.entities[w.spawn_unit("mbt", owner, Heavy.pad_pos(H, "lift"))]
		man.cd_ticks = 100000
		_quiet(w)
		_ok(w, _order(f[1], "auto", j), "down")
		_until(w, "it waits at the pad", 900, func(): return H.calls.has(j) and String(H.calls[j].why) == "Waiting: units are standing on the pad of the heavy lift.")
		_run(w, 200)
		check(w.entities.has(j) and int(H.lift.at) == 1, "side %d: nothing moves" % owner)
		w.destroy(int(man.id), "test")
		_until(w, "below", 900, func(): return _rests(H, j))
		man = w.entities[w.spawn_unit("mbt", owner, Heavy.pad_pos(H, "lift"))]
		_quiet(w)
		_ok(w, _order(f[1], "auto", j), "up")
		_run(w, 100)
		check_eq([int(H.lift.t), String(H.lift.why)], [0, "Waiting: units are standing on the pad of the heavy lift."], "side %d: it does not start" % owner)
		w.destroy(int(man.id), "test")
		_run(w, 100)
		check(int(H.lift.t) > 50, "now it starts")
		man = w.entities[w.spawn_unit("mbt", owner, Heavy.pad_pos(H, "lift"))]
		_quiet(w)
		_run(w, int(H.lift.total) + 100)
		check_eq([int(H.lift.t), String(H.lift.why)], [int(H.lift.total) - 1, "Waiting: units are standing on the pad of the heavy lift."], "side %d: it does not open under it" % owner)
		w.destroy(int(man.id), "test")
		_until(w, "above", 200, func(): return w.entities.has(j))
		_until(w, "off the pad", 400, func(): return w.entities[j].order.type == "idle")
	_down(w, f[1], s)
	for owner in [0, 1]:
		var man: Dictionary = w.entities[w.spawn_unit("mbt", owner, Heavy.pad_pos(H, "ship"))]
		_quiet(w)
		if owner == 0:
			_ok(w, _order(f[1], "auto", s), "up")
		_until(w, "it waits in the cradle", 2000, func(): return _at(H, s) == "tube" and String(H.tube.why) == "Waiting: units are standing on the launch pad.")
		_run(w, 100)
		check_eq(String(H.tube.st), "wait", "side %d: it is not booked" % owner)
		w.destroy(int(man.id), "test")
	_until(w, "it is in the tube", 400, func(): return int(H.tube.end) >= 0)
	var late: Dictionary = w.entities[w.spawn_unit("mbt", 1, Heavy.pad_pos(H, "ship"))]
	_quiet(w)
	_until(w, "it waits under the iris", 1500, func(): return String(H.tube.st) == "top" and String(H.tube.why) == "Waiting: units are standing on the launch pad.")
	w.destroy(int(late.id), "test")
	_until(w, "above", 100, func(): return w.entities.has(s))
	_books_ok()


func _quiet(w: SimWorld) -> void:   # nobody shoots or walks away: the test is about who stands there
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if e.kind == "unit" and e.def == "mbt":
			e.hp = 1000000.0
			e.max_hp = 1000000.0
			e.order = {"type": "hold"}


## Any other order takes a craft off its way, in every phase of the approach; the machines are free again.
func test_other_orders_on_the_way() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var j := int(_jugg(w, H, 0, Vector2(10, 10)).id)
	var foe := w.spawn_unit("mbt", 1, Heavy.pad_pos(H, "lift") + Vector2(9, 4))   # seen all the way
	w.entities[foe].ammo = 0
	_quiet(w)
	w.run_ticks(5)
	var start := Vector2(w.entities[j].pos)
	var far := start + Vector2(4, 0)
	for cmd in [{"type": "move", "target": far}, {"type": "attack_move", "target": far}, {"type": "attack", "target_id": foe}, {"type": "stop"}, {"type": "hold"}, {"type": "patrol", "points": [far, far + Vector2(3, 0)]}, {"type": "jugg_brace"}]:
		for wait in [1, 40]:
			var gone: Array = w.events.filter(func(ev): return ev.type == "EntityDestroyed").map(func(ev): return ev.id)
			if not check(w.entities.has(j), "%s %d: it is still above: it is %s, calls %s, destroyed %s" % [cmd.type, wait, _at(H, j), H.calls, gone]):
				return
			do_cmd(w, 0, {"type": "move", "unit_ids": [j], "target": start})
			_until(w, "back at the start", 1500, func(): return not w.entities.has(j) or w.entities[j].order.type != "move" and w.entities[j].jugg13.po == "" and w.entities[j].jugg13.w == "")
			_ok(w, _order(f[1], "auto", j), "called")
			_run(w, wait)
			check(H.calls.has(j), "on its way")
			check_eq(w.preview_command(cmd.merged({"issuer": 0, "unit_ids": [j]})), "", String(cmd.type))
			var evs: Array = do_cmd(w, 0, cmd.merged({"issuer": 0, "unit_ids": [j]}))
			evs.append_array(_run(w, 60))
			for ev in evs:
				if ev.type == "EntityDestroyed":
					print("lost: ", ev)
			check(not H.calls.has(j) and int(H.lift.who) == -1, "%s after %d ticks: off the list" % [cmd.type, wait])
			check(evs.any(func(ev): return ev.type == "Mag13Heavy" and ev.act == "called_off" and ev.reason != ""), "%s: told" % cmd.type)
	_books_ok()


func test_other_orders_to_a_ship_on_the_way() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, H, 0, Vector2(10, 10)).id)
	var foe := w.spawn_unit("mbt", 1, Vector2(w.entities[j].pos) + Vector2(5, 5))   # an enemy beside the landing places
	w.entities[foe].ammo = 0
	_quiet(w)
	var far := Vector2(w.entities[j].pos) + Vector2(4, 0)
	for cmd in [{"type": "move", "target": far}, {"type": "attack_move", "target": far}, {"type": "stop"}, {"type": "hold"}, {"type": "anvil_land", "target": far}, {"type": "anvil_home"}]:
		for wait in [1, 90, 400]:
			if w.entities[s].anvil13.ph == "pad" and cmd.type in ["stop", "hold", "anvil_home"] and wait == 1:
				continue
			w.entities[s].fuel = 500.0
			_ok(w, _order(f[1], "auto", s), "called")
			_run(w, wait)
			if not H.calls.has(s):
				check(wait == 400 and _at(H, s) != "above", "it was quicker")
				_until(w, "down", 3000, func(): return _rests(H, s))
				_up(w, f[1], s)
				if not check(w.entities[s].anvil13.ph != "down" or w.entities[s].anvil13.has("job"), "it sets out for home"):
					return
				_until(w, "home", 3000, func(): return w.entities[s].anvil13.ph == "pad")
				continue
			do_cmd(w, 0, cmd.merged({"issuer": 0, "unit_ids": [s]}))
			_run(w, 3)
			check(not H.calls.has(s) and int(H.trough.who) == -1 and not w.entities[s].anvil13.has("hv"), "%s after %d ticks: off the list" % [cmd.type, wait])
			_run(w, 60)
			check(not (w.entities[s].anvil13.get("job", {}) as Dictionary).has("hvy13"), "and it no longer comes")
	_until(w, "it hangs still", 3000, func(): return w.entities[s].anvil13.ph in ["air", "pad", "down"])
	_ok(w, _order(f[1], "auto", s), "called")
	_ok(w, _order(f[1], "stay", s), "called off")
	_refused(w, _order(f[1], "stay", s), "There is nothing to call off.", "once")
	_run(w, 5)
	check(H.calls.is_empty(), "nobody comes")
	_down(w, f[1], j)
	_ok(w, _order(f[1], "auto", j), "up")
	_run(w, 100)
	_ok(w, _order(f[1], "stay", j), "stay below")
	_until(w, "down again", 400, func(): return _rests(H, j))
	_refused(w, {"type": "move", "issuer": 0, "unit_ids": [j], "target": far}, "The Juggernaut is below, on the heavy strip of Bunker 1: bring it up first.", "an order to one below")
	_ok(w, _order(f[1], "auto", j), "and up after all")
	_until(w, "above", 900, func(): return w.entities.has(j))
	_books_ok()


## In a pose it gets up first; without legs, in a storm, with a load on the hook: refused.
func test_refusals_in_plain_words() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var jd := _jugg(w, H)
	var j := int(jd.id)
	_refused(w, _order(e, "gantry", j), "The Juggernaut goes by the heavy lift: the gantry is for the Anvil.", "gantry")
	_refused(w, _order(e, "tube", j), "The Juggernaut goes by the heavy lift: the launch tube is for the Anvil.", "tube")
	_refused(w, _order(e, "lift", s), "The Anvil comes up by the launch tube: the heavy lift is for the Juggernaut.", "lift")
	_refused(w, _order(e, "tube", s), "It is above already: the heavy train brings it below.", "tube above")
	_refused(w, _order(e, "spmt", s), "Take it below first.", "spmt above")
	_refused(w, _order(e, "stay", s), "There is nothing to call off.", "stay")
	_refused(w, _order(e, "fly", s), NOT_VALID, "an unknown act")
	var none := _order(e, "auto", s)
	none.erase("unit_id")
	_refused(w, none, "Choose an Anvil or a Juggernaut.", "nobody named")
	var tank := w.spawn_unit("mbt", 0, jd.pos + Vector2(3, 3))
	var foe := w.spawn_unit(JUGG, 1, Vector2(w.map.w - 6, w.map.h - 6))
	for id in [tank, foe, 424242, -1, int(e.id)]:
		_refused(w, _order(e, "auto", id), CHOOSE, "unit %d" % id)
	jd.comp.mobility = 0
	_refused(w, _order(e, "auto", j), "It cannot walk: have an Anvil Dropship carry it.", "no legs")
	jd.comp.mobility = 100
	_ok(w, {"type": "anvil_carry", "issuer": 0, "unit_ids": [s], "target_id": tank}, "lift a tank")
	_until(w, "on the hook", 2000, func(): return SimWorld.Anvil13.load_of(w.entities[s]) != null)
	_refused(w, _order(e, "auto", s), "Set the load down first.", "laden")
	_ok(w, _order(e, "auto", int(row.ships[1])), "the other ship")
	_until(w, "below", 6000, func(): return _rests(H, int(row.ships[1])))
	_refused(w, _order(e, "gantry", int(row.ships[1])), "It is off the train already.", "gantry")
	_refused(w, _order(e, "spmt", int(row.ships[1])), "It stands on the transporter already.", "spmt")
	_down(w, e, j)
	_refused(w, _order(e, "spmt", j), "The Anvil Dropship 2 has the transporter: send it up first.", "the ship is on it")
	for row13 in [["on", false, "The heavy strip is switched off."], ["down", true, "The heavy strip is damaged: crews are repairing it."]]:
		var was = T.mods.heavy[row13[0]]
		T.mods.heavy[row13[0]] = row13[1]
		_refused(w, _order(e, "auto", j), row13[2], row13[0])
		T.mods.heavy[row13[0]] = was
	jd = H.lift.load
	_up(w, e, j)
	w.sys_state.maglev13.terminals[int(e.id)].heavy = {}
	_refused(w, _order(e, "auto", j), "Build the heavy strip first.", "not built")
	w.sys_state.maglev13.terminals[int(e.id)].heavy = H
	w.factions[0].stage = 9
	_refused(w, _order(e, "auto", j), C9.NEEDS_STAGE, "stage 9")
	w.factions[0].stage = 10
	SimWorld.Jugg13._want(w, w.entities[j], w.entities[j].jugg13, "brace")
	_run(w, 40)
	check_eq(SimWorld.Jugg13.settled(w.entities[j]), "brace", "it stands braced")
	_down(w, e, j)
	_books_ok()


func test_orders_of_the_module() -> void:
	var w := _hw()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := _bunker(w, _free(w, Vector2i(22, 22), hq.cell) + Vector2i(9, 9))
	_term(w, e)
	var T := Maglev13.terminal(w, int(e.id))
	T.mods.erase("heavy")
	T.heavy = {}
	AirTube13.drop_lane(w, int(e.id), Mod.BIG)
	check_eq(int(Mod.rows(w, T)[4].cost.credits), 3200, "the price is shown")
	_ok(w, {"type": "maglev13_module", "issuer": 0, "building_id": int(e.id), "module": "heavy"}, "build it")
	_until(w, "it is built", int(C9.MODULES.heavy.ticks) + 5, func(): return T.mods.has("heavy"))
	check(not T.heavy.is_empty() and AirTube13.tube_of(w, int(e.id)).lanes.has(Mod.BIG), "machines and tube")
	check(Mod.rows(w, T)[4].machines.size() == 5, "five machines in its row")
	check(Heavy.pad_pos(T.heavy, "lift").distance_to(Heavy.pad_pos(T.heavy, "ship")) >= 6.0, "two pads apart")
	_books_ok()


# ---------------------------------------------------------------- power, raiders, damage, loss
## Strips the machines of what they need in every phase: everything stands still with its reason, nobody is lost, and it goes on.
func test_held_up_in_every_phase() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var T: Dictionary = f[2]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, H, 1).id)
	var floor := Maglev13.floor_of(w, T)
	var ways := [["cut", func(): floor.room.cut13 = true, func(): floor.room.erase("cut13")], ["held", func(): T.held_by = 1, func(): T.held_by = -1],
		["raid", func(): floor.merge({"occupied_by": 1, "occupation_strength": 500}, true), func(): floor.erase("occupied_by"); floor.erase("occupation_strength")], ["off", func(): T.mods.heavy.on = false, func(): T.mods.heavy.on = true],
		["down", func(): Mod.damage(w, T, "heavy", 10000), func(): T.mods.heavy.merge({"hp": 600, "down": false}, true)]]
	var seen := {}
	every = 1000000   # a raid by hand has no raiders the match's books could find
	_ok(w, _order(f[1], "auto", s), "down")
	_ok(w, _order(f[1], "auto", j), "down")
	var k := 0
	var turned := false
	for i in 14000:
		_run(w, 1)
		if not turned and _rests(H, s) and _rests(H, j):
			turned = true
			_ok(w, _order(f[1], "auto", s), "up")
			_ok(w, _order(f[1], "auto", j), "up")
		var now := "%s%s %s%s%s" % [_at(H, s), H[_at(H, s)].st if _at(H, s) != "above" else "", _at(H, j), "~" if int(H.lift.t) > 0 and int(H.lift.t) < int(H.lift.total) else "", H.go.size()]
		if not seen.has(now):
			seen[now] = true
			_run(w, 7)
			var way: Array = ways[k % ways.size()]
			k += 1
			way[1].call()
			_run(w, 2)
			var was := [H.trough.t, H.gantry.t, H.spmt.t, H.lift.t, _at(H, s), _at(H, j), H.trough.st, H.spmt.st]
			_run(w, 60)
			check(String(H.why) != "", "%s in %s: it says why" % [way[0], now])
			check_eq([H.trough.t, H.gantry.t, H.spmt.t, H.lift.t, _at(H, s), _at(H, j), H.trough.st, H.spmt.st], was, "%s in %s: nothing moves" % [way[0], now])
			for m in Heavy.row(w, T).machines:
				check(m.why == H.why, "the row says it too")
			way[2].call()
			_run(w, 2)
		if turned and w.entities.has(s) and w.entities.has(j):
			break
	check(turned and w.entities.has(s) and w.entities.has(j), "both came through: %s" % str(seen.keys()))
	check(seen.size() >= 12, "%d phases" % seen.size())
	print("held up in: ", seen.keys())
	_books_ok()


## The terminal is lost in every phase: what is in it dies once, with the soldiers inside; who was still above lives.
func test_lost_in_every_phase() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := _jugg(w, f[3], 2)
	var men: Array = j.cargo.map(func(u): return int(u.id))
	var e_id := int(f[1].id)
	var bare := _saved(w)                                          # what a bunker without guests costs
	bare.destroy(e_id, "test", 1)
	var own := int(bare.factions[0].stats.lost) - int(w.factions[0].stats.lost)
	_ok(w, _order(f[1], "auto", s), "down")
	_ok(w, _order(f[1], "auto", int(j.id)), "down")
	var seen := {}
	var turned := false
	for i in 9000:
		_run(w, 1)
		var H: Dictionary = f[3]
		if not turned and _rests(H, s) and _rests(H, int(j.id)):
			turned = true
			_ok(w, _order(f[1], "auto", s), "up")
			_ok(w, _order(f[1], "auto", int(j.id)), "up")
		var now := "%s %s" % [_at(H, s), _at(H, int(j.id))]
		if not seen.has(now):
			seen[now] = true
			for how in ["terminal", "bunker"]:
				var o := _saved(w)
				var lost0 := int(o.factions[0].stats.lost)
				if how == "terminal":
					Maglev13.floor_of(o, Maglev13.terminal(o, e_id)).erase("room")
					Maglev13.lose_terminal(o, e_id, 1, "Test.")
				else:
					o.destroy(e_id, "test", 1)
				var inside: Array = ([s] if _at(H, s) != "above" else []) + ([int(j.id)] + men if _at(H, int(j.id)) != "above" else [])
				for id in inside:
					check_eq(o.events.filter(func(ev): return ev.type == "EntityDestroyed" and int(ev.id) == int(id)).size(), 1, "%s in %s: unit %d dies once" % [how, now, id])
					check(not o.entities.has(int(id)), "and is gone")
				check_eq(int(o.factions[0].stats.lost) - lost0, inside.size() + (own if how == "bunker" else 0), "%s in %s: the losses" % [how, now])
				if _at(H, s) == "above":
					check(o.entities.has(s) and not o.entities[s].anvil13.has("hv"), "the ship above is free")
				if _at(H, int(j.id)) == "above":
					check(o.entities.has(int(j.id)) and not o.entities[int(j.id)].order.has("hvy13"), "the Juggernaut above is free")
				o.run_ticks(45)
				check_eq(Network13.count_check(o), [], "%s in %s: the books" % [how, now])
				var yard: Dictionary = o.sys_state.anvil13.yards[o.sys_state.anvil13.yards.keys()[0]]
				check_eq(int(yard.ships[0]), -1 if inside.has(s) else s, "%s in %s: its yard knows" % [how, now])
				check(AirTube13.tube_of(o, e_id).get("lanes", {}).get(Mod.BIG, {}).is_empty(), "the big tube is gone")
		if turned and w.entities.has(s) and w.entities.has(int(j.id)):
			break
	check(seen.size() >= 6, "phases: %s" % str(seen.keys()))
	_books_ok()


func test_captured_and_taken_back() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, H, 1).id)
	_down(w, e, j)
	_ok(w, _order(e, "auto", s), "called")
	_run(w, 5)
	_ok(w, _order(e, "auto", j), "up")
	_run(w, 100)
	e.owner = 1
	every = 1000000   # the match's own books are not made for a bunker that changes hands by hand
	_refused(w, _order(e, "auto", j, 1), Mod.NOT_YOURS, "the captor")
	_refused(w, _order(e, "auto", j), "Not your building.", "the old owner")
	check(not var_to_str(Maglev13.page(w, 1)).contains("Juggernaut"), "his page does not list it")
	var t := int(H.lift.t)
	_run(w, 100)
	check_eq(int(H.lift.t), t, "the lift stands")
	check(H.calls.is_empty() and not w.entities[s].anvil13.has("hv"), "the ship above is free again")
	check(String(H.why).ends_with("is in enemy hands."), "why: %s" % H.why)
	e.owner = 0
	every = 5
	_until(w, "ours again: it comes up", 900, func(): return w.entities.has(j))
	check_eq((w.entities[j].cargo as Array).size(), 1, "with its soldier")
	_books_ok()


## An officer does not take a craft that is called to the strip for his own plans.
func test_an_officer_leaves_a_called_craft_alone() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, f[3], 0, Vector2(10, 10)).id)
	var g := {"members": [s, j]}
	check_eq(Ops.controlled(w, g).size(), 2, "both are his")
	_ok(w, _order(f[1], "auto", s), "called")
	_ok(w, _order(f[1], "auto", j), "called")
	check_eq(Ops.controlled(w, g), [], "none now")
	_run(w, 40)
	check_eq(Ops.controlled(w, g), [], "nor on the way")
	_ok(w, _order(f[1], "stay", s), "called off")
	_ok(w, _order(f[1], "stay", j), "called off")
	check_eq(Ops.controlled(w, g).size(), 2, "his again")
	_books_ok()


## In a storm no ship lands or is called; one that comes up stays landed. A craft that is being moved onto another machine is not stopped half way.
func test_storm_and_a_craft_in_the_middle_of_a_move() -> void:
	var f := _strip({"env": {"season": "summer"}})
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var a := int(row.ships[0])
	var b := int(row.ships[1])
	var env: Dictionary = w.sys_state.env12
	env.storm_until = 0
	_down(w, f[1], a)
	_ok(w, _order(f[1], "auto", b), "b is called")
	env.storm_until = w.tick + 100000
	_refused(w, _order(f[1], "auto", b), "It is on its way already.", "b again")
	_ok(w, _order(f[1], "stay", b), "b stays")
	_refused(w, _order(f[1], "auto", b), "Grounded by the storm.", "b in the storm")
	_ok(w, _order(f[1], "auto", a), "a comes up")
	_until(w, "it is handed over", 1500, func(): return String(H.spmt.st) == "hand")
	_refused(w, _order(f[1], "stay", a), "It is being moved right now.", "not half way")
	_until(w, "above", 3000, func(): return w.entities.has(a))
	_run(w, 50)
	check_eq(String(w.entities[a].anvil13.ph), "down", "it waits out the storm where it stands")
	_books_ok()


## A ship that waits for the train and gets another order is forgotten; a ride in the tube is broken off when the power goes; a tank that drives onto the open deck in the last moment keeps the Juggernaut below.
func test_three_moments_in_between() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var a := int(row.ships[0])
	var b := int(row.ships[1])
	var j := int(_jugg(w, H).id)
	_ok(w, _order(f[1], "auto", a), "a")
	_until(w, "a is on the train", 3000, func(): return String(H.trough.st) == "in")
	_ok(w, _order(f[1], "auto", b), "b")
	_run(w, 5)
	check_eq(String(H.calls[b].st), "wait", "b waits for the train")
	do_cmd(w, 0, {"type": "move", "unit_ids": [b], "target": Vector2(w.entities[b].pos) + Vector2(8, 8)})
	_run(w, 3)
	check(not H.calls.has(b), "another order: b is off the list")
	_until(w, "a stands below", 3000, func(): return _rests(H, a))
	_ok(w, _order(f[1], "auto", a), "a up")
	_until(w, "it is booked", 3000, func(): return int(H.tube.book) >= 0)
	Maglev13.floor_of(w, f[2]).room.cut13 = true
	_run(w, 3)
	check_eq([int(H.tube.book), String(H.tube.st)], [-1, "wait"], "no power: it hangs in the cradle again")
	Maglev13.floor_of(w, f[2]).room.erase("cut13")
	_until(w, "a above", 3000, func(): return w.entities.has(a))
	_down(w, f[1], j)
	_ok(w, _order(f[1], "auto", j), "j up")
	_until(w, "the deck is on the surface", 900, func(): return int(H.lift.t) == int(H.lift.total))
	var man: Dictionary = w.entities[w.spawn_unit("mbt", 1, Heavy.pad_pos(H, "lift"))]
	man.ammo = 0
	_quiet(w)
	_run(w, 60)
	check(not w.entities.has(j) and String(H.lift.why) == Heavy.R_PAD.lift, "it does not step onto the tank: %s" % H.lift.why)
	w.destroy(int(man.id), "test")
	_until(w, "j above", 60, func(): return w.entities.has(j))
	_books_ok()


## What the Drop Facility does while a ship of its is below.
func test_the_yard_while_a_ship_is_below() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var row := _yard(w)
	var s := int(row.ships[0])
	var bid: int = w.sys_state.anvil13.yards.keys()[0]
	_down(w, f[1], s)
	_run(w, 100)
	check_eq(int(row.ships[0]), s, "its place is kept")
	_refused(w, {"type": "anvil_order", "issuer": 0, "building_id": bid, "ship": 1}, "Anvil Dropship 1 is below in a heavy strip: only a lost ship is replaced.", "no second one")
	check(String(SimWorld.Anvil13.yard_info(w, w.entities[bid]).ships[0].text).begins_with("Below, in the heavy strip of "), "the yard says where it is")
	w.destroy(bid, "test", 1)
	_run(w, 30)
	_ok(w, _order(f[1], "auto", s), "up without a yard")
	_until(w, "above", 6000, func(): return w.entities.has(s))
	_run(w, 100)
	check_eq(String(w.entities[s].anvil13.ph), "down", "no pad of its own: it stays landed")
	_books_ok()


func test_service_waits_for_stock() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var row := _yard(w)
	var s := int(row.ships[0])
	_down(w, f[1], s)
	var u: Dictionary = f[3].spmt.load
	_until(w, "served", 6000, func(): return int(u.ammo) == int(Content.unit(u.def).ammo_max) and float(u.fuel) > 499.0 and int(u.anvil13.m) == int(SimWorld.Anvil13.rule().bay.missiles))
	u.hp = 1000.0
	var had := int(w.factions[0].stock.salvage)
	_run(w, 20)
	check_eq(float(u.hp), 1040.0, "40 hull a second")
	check_eq(had - int(w.factions[0].stock.salvage), ceili(40.0 * float(Content.rules().repair.salvage_per_100hp) / 100.0), "for the price of the pad's gantry")
	w.factions[0].stock.salvage = 0
	for b in w.sys_state.network13.bunkers.values():
		if b.has("stock"):
			b.stock.salvage = 0
	_run(w, 40)
	check_eq(float(u.hp), 1040.0, "nothing left, nothing done")
	check(String(f[3].spmt.why).begins_with("Service waits: "), "and it says so: %s" % f[3].spmt.why)


## A pad that is built over moves; the one on its way follows.
func test_a_pad_built_over_moves() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var j := int(_jugg(w, H, 0, Vector2(12, 12)).id)
	var was: Array = H.pads.lift.duplicate()
	_ok(w, _order(f[1], "auto", j), "called")
	_run(w, 30)
	w.spawn_building("generator", 0, Vector2i(int(was[0]), int(was[1])), true)
	_run(w, Heavy.LOOK + 5)
	check(H.pads.lift != was and not (H.pads.lift as Array).is_empty(), "the pad is somewhere else")
	_until(w, "it still comes down", 6000, func(): return _rests(H, j))
	for y in range(0, int(w.map.h)):
		for x in range(0, int(w.map.w)):
			w.map.terrain[y * int(w.map.w) + x] = Terrain.WATER
	H.pads.lift = []
	_refused(w, _order(f[1], "auto", j), "There is no open ground near the entrance for the pad of the heavy lift.", "no ground")


# ---------------------------------------------------------------- rules
func test_wrong_types_in_every_field() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var j := int(_jugg(w, f[3]).id)
	var good := _order(f[1], "auto", j)
	check_eq(w.preview_command(good), "", "the good one")
	var was := w.state_hash()
	for field in ["act", "unit_id"]:
		for v in [null, true, false, 1.5, NAN, INF, -INF, -1, "", "x", "auto ", [], [1], {}, {"a": 1}, Vector2(1, 2), 1 << 40]:
			var no := w.preview_command(good.merged({field: v}, true))
			check(no in [NOT_VALID, CHOOSE], "%s = %s: '%s'" % [field, str(v), no])
	check_eq(w.preview_command(good.merged({"unit_id": float(j)}, true)), "", "a whole number written as 7.0")
	check_eq(w.state_hash(), was, "a look changes nothing")


func test_foreign_and_other_factions() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var j := int(_jugg(w, f[3]).id)
	_refused(w, _order(f[1], "auto", j, 1), "Not your building.", "my strip, their order")
	var theirs := _bunker(w, _free(w, Vector2i(22, 22), w.buildings_of(1, "hq")[0].cell) + Vector2i(9, 9), 1)
	_term(w, theirs)
	check_eq(w.preview_command(_order(theirs, "auto", j, 1)), w.preview_command(_order(theirs, "auto", 424242, 1)), "they learn nothing of my Juggernaut")
	_down(w, f[1], j)
	check_eq(w.preview_command(_order(theirs, "auto", j, 1)), w.preview_command(_order(theirs, "auto", 424242, 1)), "nor below")
	var second := _bunker(w, _free(w, Vector2i(22, 22), Vector2i(60, 60)) + Vector2i(9, 9))
	_term(w, second)
	_refused(w, _order(second, "auto", j), "The Serpent Line runs inside one bunker only.", "in my other bunker")


func test_without_the_other_rules() -> void:
	var w := _hw({"strike13": false, "practice13_s8": false})
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := _bunker(w, _free(w, Vector2i(22, 22), hq.cell) + Vector2i(9, 9))
	_term(w, e)
	_refused(w, _order(e, "auto", 5), Strike13.NOT_ON, "no strike group")
	_run(w, 200)
	_books_ok()
	var f := _strip({"airwing13": false})
	w = f[0]
	var row := _yard(w)
	_refused(w, _order(f[1], "auto", int(row.ships[0])), "The air wing is not on in this match.", "no tube, no ship")
	var j := int(_jugg(w, f[3]).id)
	_down(w, f[1], j)
	_up(w, f[1], j)
	_books_ok()


# ---------------------------------------------------------------- saves
func test_saved_in_every_phase() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var H: Dictionary = f[3]
	var row := _yard(w)
	var s := int(row.ships[0])
	var j := int(_jugg(w, H, 1).id)
	_ok(w, _order(f[1], "auto", s), "down")
	_ok(w, _order(f[1], "auto", j), "down")
	var seen := {}
	var turned := false
	for i in 9000:
		_run(w, 1)
		if not turned and _rests(H, s) and _rests(H, j):
			turned = true
			_ok(w, _order(f[1], "auto", s), "up")
			_ok(w, _order(f[1], "auto", j), "up")
		var call: Dictionary = H.calls.get(s, H.calls.get(j, {}))
		var now := "%s %s %s %s %s %s %s" % [call.get("st", ""), H.trough.st, H.gantry.st, H.spmt.st, H.tube.st, _at(H, j), "rides" if int(H.lift.t) > 0 and int(H.lift.t) < int(H.lift.total) else ""]
		if not seen.has(now):
			seen[now] = true
			var o := _saved(w)
			check_eq(o.state_hash(), w.state_hash(), "the save is the match (%s)" % now)
			for k in 70:
				_run(w, 1)
			o.run_ticks(70)
			check_eq(o.state_hash(), w.state_hash(), "and goes on as the match itself (%s)" % now)
		if turned and w.entities.has(s) and w.entities.has(j) and w.entities[s].anvil13.ph == "pad":
			break
	print("saved in: ", seen.keys())
	check(seen.size() >= 10, "%d states" % seen.size())
	_books_ok()


# ---------------------------------------------------------------- random play
func test_random_play_1() -> void:
	_play(1)


func test_random_play_2() -> void:
	_play(2)


func test_random_play_3() -> void:
	_play(3)


func test_random_play_4() -> void:
	_play(4)


## Two strips, two ships, three Juggernauts with soldiers; orders of every kind, blocked pads, power cuts, damage, holds; in the end one terminal is destroyed.
func _play(seed_no: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + seed_no
	var f := _strip()
	var w: SimWorld = f[0]
	var second := _bunker(w, _free(w, Vector2i(22, 22), Vector2i(60, 60)) + Vector2i(9, 9))
	_term(w, second)
	var bs := [f[1], second]
	var row := _yard(w)
	var crafts: Array = row.ships.duplicate()
	for i in 3:
		crafts.append(int(_jugg(w, Maglev13.terminal(w, int(bs[i % 2].id)).heavy, i, Vector2(8 + 2 * i, 8)).id))
	every = 1
	var pop := _pop(w)
	var sent := {}
	var why := {}
	var been := {}
	var mend: Array = []
	var block := -1
	for i in 9000:
		for m in mend.filter(func(m): return int(m[0]) <= i):
			m[1].call()
		mend = mend.filter(func(m): return int(m[0]) > i)
		if i % 25 == 3:
			var e: Dictionary = bs[rng.randi_range(0, 1)]
			var T := Maglev13.terminal(w, int(e.id))
			var id: int = crafts[rng.randi_range(0, 4)]
			for b in bs:
				if Heavy.place_of(Maglev13.terminal(w, int(b.id)).heavy, id) != "" and rng.randi_range(0, 9) > 0:
					e = b
					T = Maglev13.terminal(w, int(b.id))
			var what := rng.randi_range(0, 15)
			var cmd := {}
			if what < 9:
				cmd = _order(e, Heavy.ACTS[[0, 0, 0, 1, 2, 3, 4, 4, 5][what]], id)
			elif what == 9:
				cmd = {"type": ["move", "attack_move", "stop", "hold"][rng.randi_range(0, 3)], "issuer": 0, "unit_ids": [id], "target": Vector2(rng.randi_range(20, 90), rng.randi_range(20, 90))}
			elif what == 10 and T.mods.heavy.on:
				T.mods.heavy.on = false
				mend.append([i + rng.randi_range(20, 300), func(): T.mods.heavy.on = true])
			elif what == 11 and not Maglev13.floor_of(w, T).room.has("cut13"):
				var fl := Maglev13.floor_of(w, T)
				fl.room.cut13 = true
				mend.append([i + rng.randi_range(20, 300), func(): fl.room.erase("cut13")])
			elif what == 12:
				Mod.damage(w, T, "heavy", rng.randi_range(100, 700))
			elif what == 13 and not w.entities.has(block):
				block = w.spawn_unit("rifleman", 0, Heavy.pad_pos(T.heavy, ["lift", "ship"][rng.randi_range(0, 1)]))
				pop = _pop(w)
				var gone := block
				mend.append([i + rng.randi_range(20, 300), func(): w.destroy(gone, "test"); w.set_meta("pop", 1)])
			elif what == 14 and int(T.held_by) < 0:
				T.held_by = 1
				mend.append([i + rng.randi_range(20, 200), func(): T.held_by = -1])
			elif what == 15:
				var o := _saved(w)
				if o.state_hash() != w.state_hash():
					first_error = "tick %d: the save is not the match" % w.tick
			if not cmd.is_empty():
				var no := w.preview_command(cmd)
				var key: String = String(cmd.type) + " " + String(cmd.get("act", ""))
				if no == "":
					for ev in do_cmd(w, 0, cmd):
						if ev.type == "Mag13Heavy":
							been[ev.act] = int(been.get(ev.act, 0)) + 1
					sent[key] = int(sent.get(key, 0)) + 1
				else:
					why[no] = int(why.get(no, 0)) + 1
			for id2 in row.ships:
				if w.entities.has(int(id2)):
					w.entities[int(id2)].fuel = 500.0
		for ev in _run(w, 1):
			if ev.type == "Mag13Heavy":
				been[ev.act] = int(been.get(ev.act, 0)) + 1
		if w.has_meta("pop"):
			w.remove_meta("pop")
			pop = _pop(w)
		elif _pop(w) != pop and first_error == "":
			first_error = "tick %d: population %d, not %d" % [w.tick, int(w.factions[0].pop), pop]
		if first_error == "" and row.ships != crafts.slice(0, 2):
			first_error = "tick %d: the yard lost a ship: %s" % [w.tick, row.ships]
		if first_error != "":
			break
	check_eq(first_error, "", "seed %d: the books" % seed_no)
	for m in mend:
		m[1].call()
	print("play %d: %s\nhappened %s\nrefused %s" % [seed_no, sent, been, why])
	for act in ["taken", "down", "transporter", "surface", "called_off"]:
		check(int(been.get(act, 0)) >= 1, "seed %d: %s" % [seed_no, act])
	for e in bs:   # calm in the end: everybody can come up
		Maglev13.terminal(w, int(e.id)).mods.heavy.merge({"hp": 600, "down": false}, true)
		for id in Maglev13.terminal(w, int(e.id)).heavy.calls.keys():
			do_cmd(w, 0, _order(e, "stay", int(id)))
	for i in 9000:
		if i % 50 == 0:
			for e in bs:
				var H: Dictionary = Maglev13.terminal(w, int(e.id)).heavy
				for u in Heavy.units_in(Maglev13.terminal(w, int(e.id))):
					if w.preview_command(_order(e, "auto", int(u.id))) == "":
						do_cmd(w, 0, _order(e, "auto", int(u.id)))
		_run(w, 1)
		if first_error != "" or crafts.all(func(id): return w.entities.has(int(id))):
			break
	check(crafts.all(func(id): return w.entities.has(int(id))), "seed %d: all came up: %s" % [seed_no, bs.map(func(e): return JSON.stringify(Heavy.row(w, Maglev13.terminal(w, int(e.id)))))])
	do_cmd(w, 0, _order(bs[0], "auto", crafts[2]))
	do_cmd(w, 0, _order(bs[0], "auto", crafts[0]))
	_run(w, rng.randi_range(50, 1200))
	keep = []
	Maglev13.floor_of(w, Maglev13.terminal(w, int(bs[0].id))).erase("room")
	Maglev13.lose_terminal(w, int(bs[0].id), 1, "Test.")
	_run(w, 100)
	_books_ok()


## What a strip costs a tick: not built, at rest, at work.
func test_cost_of_a_tick() -> void:
	var f := _strip()
	var w: SimWorld = f[0]
	var row := _yard(w)
	var j := int(_jugg(w, f[3]).id)
	var spent := {}
	for part in ["rest", "work", "row"]:
		if part == "work":
			do_cmd(w, 0, _order(f[1], "auto", int(row.ships[0])))
			do_cmd(w, 0, _order(f[1], "auto", int(row.ships[1])))
			do_cmd(w, 0, _order(f[1], "auto", j))
		var n := 0
		for i in 1000:
			w.step()
			var t := Time.get_ticks_usec()
			if part == "row":
				Heavy.row(w, f[2])
			else:
				Heavy.step(w, f[2])
			n += Time.get_ticks_usec() - t
		spent[part] = n / 1000.0
	print("COST13 heavy strip: at rest %.1f us, at work %.1f us a tick, its row %.1f us" % [spent.rest, spent.work, spent.row])
	check(spent.rest < 200.0 and spent.work < 400.0, "a tick of the strip: %s" % str(spent))
