extends "res://tests/test_base.gd"
## G12 last fixes, lane small12z (docs/g12/close12/small12z.md):
## - a helicopter that set down beside its own pad (the pad was taken) moves onto the pad once the pad is free;
## - a wood building's lane is open only while its own timber vehicle drives in or out (smallfix12: also with no
##   driver; a parked vehicle keeps it shut), so no other own vehicle ever drives over a building cell;
## - the yard device never starts a lift from the pile while the log the vehicle let go is still falling or rolling.
## smallfix12 (review fixes): a player order in flight ends a craft's wait for its pad; a craft that gave up on low fuel
## is refuelled beside its pad and hops on; two craft waiting beside one pad both set down and both move on.

const Air = preload("res://sim/systems/air.gd")
const Airfield = preload("res://sim/systems/airfield.gd")
const T12 = preload("res://sim/systems/timber12.gd")
const L = preload("res://sim/systems/land12.gd")
const Movement = preload("res://sim/systems/movement.gd")
const T := 20
const FACS := ["human_a", "human_b", "shadow_coalition"]


# ---------------------------------------------------------------- helicopters
func _air_world() -> SimWorld:
	var w := make_world({"seed": 7, "victory": "endless", "sides": [
		{"faction": "human_a", "stage": 10, "credits": 200000, "ai": false, "name": "A", "team": 0},
		{"faction": "human_b", "stage": 10, "credits": 50000, "ai": false, "name": "B", "team": 1}]})
	w.ai_state = {}
	var t: PackedByteArray = w.map.terrain
	t.fill(Terrain.GRASS)
	w.map.terrain = t
	for k in ["salvage", "ore", "fuel", "ammo"]:
		w.factions[0].stock[k] = 200000
	w.factions[0].pop_cap = 999
	return w


func _free(w: SimWorld, n: int, near: Vector2i) -> Vector2i:
	for r in range(0, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := near + Vector2i(dx, dy)
				var ok := true
				for y in range(-1, n + 1):
					for x in range(-1, n + 1):
						if ok and not Airfield._square_free(w, c + Vector2i(x, y), 1):
							ok = false
				if ok:
					return c
	return near


func _pad(w: SimWorld, near: Vector2i) -> int:
	var id := w.spawn_building("a_helipad", 0, _free(w, int(Content.building("a_helipad").size), near), true)
	w.step()
	return id


func _heli(w: SimWorld, pad: int) -> int:
	var id := w.spawn_unit("a_attack_heli", 0, Vector2(w.entities[pad].pos))
	w.step()
	return id


## Steps until craft id is on the ground and idle (or n ticks); returns the AirPadHop events seen.
func _until_down(w: SimWorld, id: int, n: int) -> int:
	var hops := 0
	for i in n:
		w.step()
		for ev in w.events:
			if String(ev.type) == "AirPadHop" and int(ev.get("id", -1)) == id:
				hops += 1
		if i > 5 and bool(w.entities[id].get("air_landed", false)) and not bool(w.entities[id].get("moving", false)):
			break
	return hops


func test_small12z_heli_moves_onto_its_pad_when_free() -> void:
	var w := _air_world()
	var pad := _pad(w, Vector2i(30, 30))
	var pad2 := _pad(w, Vector2i(52, 30))
	var h1 := _heli(w, pad)
	var h2 := _heli(w, pad2)
	check_eq(int(w.entities[h1].get("air_home", -1)), pad, "h1's home is the first pad")
	check_eq(int(w.entities[h2].get("air_home", -1)), pad2, "h2's home is the second pad")
	var pc: Vector2i = w.entities[pad].cell
	# h1 flies off; h2 lands on h1's pad as a visitor
	do_cmd(w, 0, {"type": "take_off", "unit_ids": [h1]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [h1], "target": Vector2(w.entities[pad].pos) + Vector2(0, 14)})
	w.step()
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h2], "cell": [pc.x, pc.y]})
	_until_down(w, h2, 1500)
	check_eq(int(w.entities[h2].get("air_at", -1)), pad, "the visitor stands on h1's pad")
	# h1 is ordered onto its own pad: no room, it sets down beside it
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h1], "cell": [pc.x, pc.y]})
	_until_down(w, h1, 1500)
	var e1: Dictionary = w.entities[h1]
	check(bool(e1.get("air_landed", false)) and int(e1.get("air_at", -1)) != pad, "h1 set down beside its taken pad (air_at %d)" % int(e1.get("air_at", -1)))
	check(Air.flight(w, h1).has("pad12"), "h1 waits for its pad (pad12)")
	var beside: Vector2 = e1.pos
	# while the visitor stays, h1 stays where it is
	for i in 200:
		w.step()
	check((w.entities[h1].pos as Vector2).distance_to(beside) < 0.01, "h1 does not move while its pad is taken")
	# the visitor leaves: h1 moves onto its pad
	do_cmd(w, 0, {"type": "take_off", "unit_ids": [h2]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [h2], "target": Vector2(w.entities[pad2].pos)})
	var hops := 0
	var on_pad := -1
	for i in 1200:
		w.step()
		for ev in w.events:
			if String(ev.type) == "AirPadHop" and int(ev.get("id", -1)) == h1:
				hops += 1
		if int(w.entities[h1].get("air_at", -1)) == pad and bool(w.entities[h1].get("air_landed", false)):
			on_pad = i
			break
	check_eq(hops, 1, "one hop (AirPadHop) once the pad is free")
	check(on_pad >= 0, "h1 is back on its own pad (%d ticks after the visitor took off)" % on_pad)
	check((w.entities[h1].pos as Vector2).distance_to(Vector2(w.entities[pad].pos)) <= 0.01, "h1 stands centred on its pad (%s)" % str(w.entities[h1].pos))
	check(not Air.flight(w, h1).has("pad12"), "the wait is over")


# ---------------------------------------------------------------- the timber lane
func _match(fac: String) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = fac
	c.sides[1].ai = false
	c.land = true
	return SimWorld.new_match(c)


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


func _site(w: SimWorld, n: int, pad: int) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var c0 := Vector2i(hq.cell) + Vector2i(int(hq.size) / 2, int(hq.size) / 2)
	for r in range(5, 24):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if L.ground_free(w, o - Vector2i(pad, pad), n + 2 * pad):
					return o
	return Vector2i(-1, -1)


func _yard(w: SimWorld) -> int:
	var def := T12.wood_building_for(w, 0)
	var o := _site(w, int(Content.building(def).size), 4)
	check(o.x >= 0, "%s: free ground found" % def)
	var bid := w.spawn_building(def, 0, o, true)
	_steps(w, T + 5)
	return bid


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = 0
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


func _crews(w: SimWorld) -> Array:
	var out: Array = []
	for u in w.units_of(0):
		if T12.is_worker_def(String(u.def)):
			out.append(int(u.id))
	out.sort()
	return out


func _team(w: SimWorld, fid: int) -> int:
	return int((w.factions[fid] as Dictionary).get("team", fid))


func _drive_past(w: SimWorld, r: Rect2i, a: Vector2i, z: Vector2i) -> Array:
	var tm := _team(w, 0)
	var start := Movement.nearest_free_cell(w, a, "vehicle", tm)
	var goal := Movement.nearest_free_cell(w, z, "vehicle", tm)
	var tid := w.spawn_unit("mbt", 0, Vector2(start) + Vector2(0.5, 0.5))
	var e: Dictionary = w.entities[tid]
	e.order = {"type": "move", "target": Vector2(goal) + Vector2(0.5, 0.5)}
	Movement.order_path(w, e, Vector2(goal) + Vector2(0.5, 0.5))
	var inside := 0
	var reached := false
	for i in 1200:
		w.step()
		if not w.entities.has(tid):
			break
		e = w.entities[tid]
		if r.has_point(w.cell_of(e.pos)):
			inside += 1
		if (e.pos as Vector2).distance_to(Vector2(goal) + Vector2(0.5, 0.5)) <= 1.0:
			reached = true
			break
	if w.entities.has(tid):
		w.destroy(tid, "test")
	return [reached, inside]


func test_small12z_lane_is_the_timber_vehicles_own() -> void:
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var r := Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))
		var cells := T12.lane_cells(w, b)
		var mouth: Vector2i = cells[cells.size() - 1]
		var own := _team(w, 0)
		var crews := _crews(w)
		check(crews.size() >= 2, "%s: two work crews" % fac)
		check_eq(_do(w, {"type": "assign12", "unit_ids": [crews[0], crews[1]], "building_id": bid}), "", "%s: two workers sent" % fac)
		var vid := int(T12.yard(w, bid).vehicle)
		var open_far := 0
		var shut := 0
		var opened := 0
		var unloads := 0
		var was_open := T12.lane_open(w, bid)
		var out_at := -1
		for i in 160 * T:
			w.step()
			var v: Dictionary = w.entities[vid]
			var op := T12.lane_open(w, bid)
			if op and not was_open:
				opened += 1
			was_open = op
			if op:
				# open only while the timber vehicle is in its lane or at its porch (it moves up to 3.2 tiles a second)
				if not cells.has(w.cell_of(v.pos)) and (v.pos as Vector2).distance_to(T12.porch(w, b)) > T12.LANE_NEAR + 3.5:
					open_far += 1
			else:
				shut += 1
				if Movement.is_passable(w, mouth, "vehicle", own):
					check(false, "%s: the mouth cell %s is a building cell while the lane is shut" % [fac, str(mouth)])
					break
			if String(v.w12.st) == "unload" and (v.pos as Vector2).distance_to(T12.dock(w, b)) <= 0.5:
				unloads += 1
			if out_at < 0 and unloads > 0 and String(v.w12.st) == "cut":
				out_at = i
				break
		check_eq(open_far, 0, "%s: the lane is never open while the timber vehicle is away from it" % fac)
		check(shut > 0 and opened >= 2, "%s: the lane shuts and opens again (%d ticks shut, opened %d times)" % [fac, shut, opened])
		check(unloads > 0, "%s: the vehicle came home, parked in its lane and unloaded" % fac)
		check(out_at >= 0, "%s: and went out cutting again" % fac)
		# the vehicle stays out (driver taken off): own tanks pass the building and never touch a building cell
		_do(w, {"type": "unassign12", "building_id": bid, "role": "driver"})
		_steps(w, T + 2)
		check(not T12.lane_open(w, bid), "%s: lane shut while the vehicle is away with no driver" % fac)
		var lane_y := int(cells[0].y)
		var west := Vector2i(r.position.x - 3, lane_y)
		var east := Vector2i(r.end.x + 2, lane_y)
		for leg in [[west, east], [east, west]]:
			var res := _drive_past(w, r, leg[0], leg[1])
			check(bool(res[0]), "%s: own tank reaches %s" % [fac, str(leg[1])])
			check_eq(int(res[1]), 0, "%s: own tank never on a building cell (%s to %s)" % [fac, str(leg[0]), str(leg[1])])


# ---------------------------------------------------------------- the log fall and the yard device
func test_small12z_device_waits_for_the_log_to_settle() -> void:
	for fac in ["human_a", "shadow_coalition"]:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var crews := _crews(w)
		_do(w, {"type": "assign12", "unit_ids": [crews[0], crews[1]], "building_id": bid})
		var fn: Array = T12.FALL_N[String(b.def)]
		var bw: Dictionary = b.w12
		var logs0 := int(bw.logs)
		var xf0 := float(bw.xf)
		var rel := -1
		var slot := -1
		var releases := 0
		var lifts := 0
		var early := 0
		var closest := 9999
		for i in 300 * T:
			var vid := int(T12.yard(w, bid).vehicle)
			var vst := String((w.entities[vid].w12 as Dictionary).st) if w.entities.has(vid) else ""
			w.step()
			var logs := int(bw.logs)
			var xf := float(bw.xf)
			if logs == logs0 + 1 and vst == "unload":
				rel = w.tick
				slot = logs - 1
				releases += 1
			if xf0 < 0.0 and xf >= 0.0 and String(bw.src) == "pile":
				lifts += 1
				if rel >= 0:
					var since := w.tick - rel
					var need := int(fn[slot]) * T12.FALL_TICKS
					closest = mini(closest, since - need)
					if since < need:
						early += 1
			logs0 = logs
			xf0 = xf
		check(releases > 0 and lifts > 0, "%s: logs let go (%d) and lifted from the pile (%d)" % [fac, releases, lifts])
		check_eq(early, 0, "%s: no lift starts while the last log is still falling or rolling (closest %d ticks after it settled)" % [fac, closest])


# ---------------------------------------------------------------- Shadow building sizes
## Forward Repair and Patron Office are 3 x 3 (12 m), drawn whole at that size: the bay holds the Recovery Truck and
## the roof deck holds the Patron Office's aircraft (docs/g12/close12/small12z.md).
func test_small12z_shadow_buildings_fit_their_units() -> void:
	var man: Dictionary = ArtCatalog.manifest()
	for id in ["x_forward_repair", "x_patron_office"]:
		check_eq(int(Content.building(id).size), 3, "%s footprint is 3 tiles" % id)
		var spec: Dictionary = (man.get("buildings", {}) as Dictionary).get(id, {})
		check_eq(int(spec.get("size", 0)), 3, "%s picture is drawn for 3 tiles" % id)
		for f in 4:
			for st in ["", "_hidden", "_damaged", "_build_0", "_build_1", "_build_2"]:
				check(not (spec.get("states", {}) as Dictionary).get("rot_%d%s" % [f, st], {}).is_empty(), "%s has rot_%d%s" % [id, f, st])
		check(String((spec.get("g7", {}) as Dictionary).get("art", "")) == "G12 small12z", "%s picture is the small12z model" % id)


# ---------------------------------------------------------------- smallfix12: review fixes
## Steps until the timber vehicle vid stands still within 0.6 of goal (or n ticks); true when it got there.
func _vehicle_at(w: SimWorld, vid: int, goal: Vector2, n: int) -> bool:
	for i in n:
		w.step()
		var v: Dictionary = w.entities[vid]
		if i > 3 and (v.pos as Vector2).distance_to(goal) <= 0.6 and not bool(v.get("moving", false)):
			return true
	return false


func test_smallfix12_fresh_yard_lane_stays_shut() -> void:
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)   # no workers assigned: no driver, the free vehicle parked in its lane
		var b: Dictionary = w.entities[bid]
		var r := Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))
		var cells := T12.lane_cells(w, b)
		var mouth: Vector2i = cells[cells.size() - 1]
		var own := _team(w, 0)
		var vid := int(T12.yard(w, bid).vehicle)
		check((w.entities[vid].pos as Vector2).distance_to(T12.dock(w, b)) <= 0.6, "%s: the free vehicle is parked in its lane" % fac)
		check(not T12.lane_open(w, bid), "%s: the lane of a fresh yard with no driver is shut" % fac)
		if cells.size() > 1:
			check(not Movement.is_passable(w, mouth, "vehicle", own), "%s: the mouth cell %s is a building cell" % [fac, str(mouth)])
		# own tanks drive past the building on the review's legs: never a tick on a building cell
		var lane_y := int(cells[0].y)
		var legs := [[Vector2i(r.position.x - 3, lane_y), Vector2i(r.end.x + 2, lane_y)], [Vector2i(r.end.x + 2, lane_y), Vector2i(r.position.x - 3, lane_y)],
			[Vector2i(r.end.x + 1, r.position.y - 3), Vector2i(r.end.x + 1, r.end.y + 3)], [Vector2i(r.end.x + 3, mouth.y + 3), Vector2i(r.end.x + 3, mouth.y - 9)],
			[Vector2i(r.position.x - 3, r.position.y - 2), Vector2i(r.end.x + 4, r.end.y + 1)], [Vector2i(r.end.x + 4, r.position.y - 2), Vector2i(r.position.x - 3, r.end.y + 1)]]
		for leg in legs:
			var res := _drive_past(w, r, leg[0], leg[1])
			check_eq(int(res[1]), 0, "%s: own tank never on a building cell (%s to %s)" % [fac, str(leg[0]), str(leg[1])])
		check(not T12.lane_open(w, bid), "%s: the lane is still shut after the tanks passed" % fac)
		# an own tank ordered onto the mouth cell stops short of it
		var p := T12.porch(w, b)
		var tid := w.spawn_unit("mbt", 0, Vector2(Movement.nearest_free_cell(w, w.cell_of(p) + Vector2i(3, 3), "vehicle", own)) + Vector2(0.5, 0.5))
		_do(w, {"type": "move", "unit_ids": [tid], "target": Vector2(mouth) + Vector2(0.5, 0.5)})
		var inside := 0
		for i in 15 * T:
			w.step()
			if r.has_point(w.cell_of(w.entities[tid].pos)):
				inside += 1
		check_eq(inside, 0, "%s: a tank ordered onto the mouth cell never enters the building" % fac)
		w.destroy(tid, "test")
		# the player can still drive the parked vehicle with no driver: out of its lane, and back in
		var out := p + (p - T12.dock(w, b)).normalized() * 6.0
		out = Vector2(Movement.nearest_free_cell(w, w.cell_of(out), "vehicle", own)) + Vector2(0.5, 0.5)
		check_eq(_do(w, {"type": "move", "unit_ids": [vid], "target": out}), "", "%s: move order to the vehicle" % fac)
		check(_vehicle_at(w, vid, out, 30 * T), "%s: the vehicle drives out of its lane (at %s, goal %s)" % [fac, str(w.entities[vid].pos), str(out)])
		_steps(w, 2 * T)
		check(not T12.lane_open(w, bid), "%s: the lane shuts behind it" % fac)
		var dk := T12.dock(w, b)
		check_eq(_do(w, {"type": "move", "unit_ids": [vid], "target": dk}), "", "%s: move order back to the park spot" % fac)
		check(_vehicle_at(w, vid, dk, 40 * T), "%s: the vehicle drives back into its lane (at %s, dock %s)" % [fac, str(w.entities[vid].pos), str(dk)])
		_steps(w, 2 * T)
		check(not T12.lane_open(w, bid), "%s: parked again: the lane is shut" % fac)


## h1 (homed on pad) is out; visitor h2 lands on h1's pad; h1 is sent home and has to wait. Returns [pad, pad2, h1, h2].
func _taken_pad(w: SimWorld) -> Array:
	var pad := _pad(w, Vector2i(30, 30))
	var pad2 := _pad(w, Vector2i(52, 30))
	var h1 := _heli(w, pad)
	var h2 := _heli(w, pad2)
	var pc: Vector2i = w.entities[pad].cell
	do_cmd(w, 0, {"type": "take_off", "unit_ids": [h1]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [h1], "target": Vector2(w.entities[pad].pos) + Vector2(0, 14)})
	w.step()
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h2], "cell": [pc.x, pc.y]})
	_until_down(w, h2, 1500)
	check_eq(int(w.entities[h2].get("air_at", -1)), pad, "the visitor stands on h1's pad")
	return [pad, pad2, h1, h2]


## h1 holds over its taken pad on almost no fuel and gives up (AIRFIX71); `redirect` = a player order right then.
## Returns true when it gave up.
func _fuel_give_up(w: SimWorld, h1: int, redirect: Dictionary) -> bool:
	var e1: Dictionary = w.entities[h1]
	Air.rtb71(w, e1, Air.flight(w, h1))
	e1.fuel = float(Air.adef(e1).get("fuel_burn", 1.0)) * Air.g71("burn_mult", 0.34) * 5.0
	var gave := false
	var busy := false
	for i in 3000:
		w.step()
		for ev in w.events:
			if String(ev.type) == "AirPadBusy" and int(ev.get("id", -1)) == h1 and not busy:
				busy = true
				e1.fuel = 0.6
			if String(ev.type) == "AirNoPad" and int(ev.get("id", -1)) == h1 and String(ev.get("reason", "")) == "fuel" and not gave:
				gave = true
				check(Air.flight(w, h1).has("pad12"), "gave up beside its own pad: it waits for it (pad12)")
				if not redirect.is_empty():
					e1.fuel = 300.0
					redirect["unit_ids"] = [h1]
					redirect["issuer"] = 0
					w.submit(redirect)
		if gave and bool(e1.get("air_landed", false)) and not bool(e1.get("moving", false)):
			break
	return gave


func _free_pad(w: SimWorld, h2: int, pad2: int, h1: int, n: int) -> int:
	do_cmd(w, 0, {"type": "take_off", "unit_ids": [h2]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [h2], "target": Vector2(w.entities[pad2].pos)})
	var hops := 0
	for i in n:
		w.step()
		for ev in w.events:
			if String(ev.type) == "AirPadHop" and int(ev.get("id", -1)) == h1:
				hops += 1
	return hops


func test_smallfix12_low_fuel_give_up_is_refuelled_and_hops() -> void:
	var w := _air_world()
	var q := _taken_pad(w)
	var pad: int = q[0]
	var h1: int = q[2]
	check(_fuel_give_up(w, h1, {}), "h1 gave up the wait on low fuel")
	var e1: Dictionary = w.entities[h1]
	check(bool(e1.get("air_landed", false)) and int(e1.get("air_at", -1)) != pad, "h1 set down beside its taken pad")
	_steps(w, 40 * T)
	var fmax := float(Air.adef(e1).get("fuel_max", 0.0))
	check(float(e1.fuel) >= fmax - 0.01, "h1 is refuelled beside its pad (fuel %.2f of %.0f)" % [float(e1.fuel), fmax])
	var hops := _free_pad(w, q[3], q[1], h1, 1500)
	check_eq(hops, 1, "one hop once the pad is free")
	check(int(e1.get("air_at", -1)) == pad and bool(e1.get("air_landed", false)), "h1 is back on its own pad (air_at %d)" % int(e1.get("air_at", -1)))


func test_smallfix12_player_order_in_flight_ends_the_wait() -> void:
	for kind in ["land_at", "move", "attack"]:
		var w := _air_world()
		var q := _taken_pad(w)
		var pad: int = q[0]
		var h1: int = q[2]
		var pc: Vector2i = w.entities[pad].cell
		var lc := Vector2i(pc.x + 12, pc.y + 6)
		var cmd := {"type": "land_at", "cell": [lc.x, lc.y]} if kind == "land_at" else {"type": "move", "target": Vector2(lc) + Vector2(0.5, 0.5)}
		if kind == "attack":
			var foe := w.spawn_unit("mbt", 1, Vector2(pc) + Vector2(0.5, -5.5))   # near the pad: seen, so the order is valid
			w.entities[foe].hp = 1.0e9   # it stays alive: the craft keeps its attack order
			cmd = {"type": "attack", "target_id": foe}
		check(_fuel_give_up(w, h1, cmd), "%s: h1 gave up the wait on low fuel" % kind)
		_steps(w, 4 * T)
		check(not Air.flight(w, h1).has("pad12"), "%s: the player's order ended the wait (no pad12)" % kind)
		if kind == "attack":
			continue   # it flies home by its own rules after the fight; only the wait has to end
		var hops := _free_pad(w, q[3], q[1], h1, 3000)
		check_eq(hops, 0, "%s: no hop back to its pad against the player's order" % kind)
		check(int(w.entities[h1].get("air_at", -1)) != pad, "%s: h1 is not back on its pad" % kind)
		if kind == "land_at":
			check((w.entities[h1].pos as Vector2).distance_to(Vector2(lc) + Vector2(0.5, 0.5)) <= 0.6, "land_at: h1 stays where the player landed it (%s)" % str(w.entities[h1].pos))


func test_smallfix12_two_craft_waiting_for_one_pad() -> void:
	var w := _air_world()
	var pad := _pad(w, Vector2i(30, 30))
	var pad2 := _pad(w, Vector2i(52, 30))
	var hs: Array = []
	for i in 2:
		hs.append(w.spawn_unit("a_g71_wingman", 0, Vector2(w.entities[pad].pos)))
		w.step()
	for h in hs:
		check_eq(int(w.entities[h].get("air_home", -1)), pad, "both small craft are homed on the one pad")
	var h2 := _heli(w, pad2)
	var pc: Vector2i = w.entities[pad].cell
	do_cmd(w, 0, {"type": "take_off", "unit_ids": hs})
	w.submit({"type": "move", "issuer": 0, "unit_ids": hs, "target": Vector2(w.entities[pad].pos) + Vector2(0, 14)})
	w.step()
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h2], "cell": [pc.x, pc.y]})
	_until_down(w, h2, 1500)
	do_cmd(w, 0, {"type": "land_at", "unit_ids": hs, "cell": [pc.x, pc.y]})
	_steps(w, 1500)
	var cells := {}
	for h in hs:
		var e: Dictionary = w.entities[h]
		check(bool(e.get("air_landed", false)), "craft %d set down beside the taken pad (not left hovering)" % h)
		check(Air.flight(w, h).has("pad12"), "craft %d waits for its pad" % h)
		cells[w.cell_of(e.pos)] = true
	check_eq(cells.size(), 2, "the two craft stand on two different cells")
	do_cmd(w, 0, {"type": "take_off", "unit_ids": [h2]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [h2], "target": Vector2(w.entities[pad2].pos)})
	var hops := 0
	for i in 1500:
		w.step()
		for ev in w.events:
			if String(ev.type) == "AirPadHop" and hs.has(int(ev.get("id", -1))):
				hops += 1
	check_eq(hops, 2, "each craft hops once (no repeated take-off and landing)")
	for h in hs:
		check_eq(int(w.entities[h].get("air_at", -1)), pad, "craft %d is on its pad" % h)


# ---------------------------------------------------------------- timberfix12: the timber vehicle's trip home
## timberfix12 (docs/g12/close12/small12z.md): after the lane change Human A sawed 685 timber in 10 minutes, 705 before.
## The vehicle waited up to a second at the porch of its shut lane (the turn-in came at the next one-second decision),
## and the yard device waited for the last craned log to settle before it could lift from the pile. Now the vehicle
## turns in on the tick it comes near and stops on its park cell (so the lane shuts while it unloads), and Human A's
## crane leaves its last log on board for the device. Each part fails here when it is taken out.
func test_timberfix12_trip_home_costs_no_time() -> void:
	var want := {"human_a": 705, "human_b": 597, "shadow_coalition": 557}
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var bw: Dictionary = b.w12
		var crews := _crews(w)
		_do(w, {"type": "assign12", "unit_ids": [crews[0], crews[1]], "building_id": bid})
		var t0 := int((w.factions[0].stock as Dictionary).get("timber", 0))
		var last := ""
		var since := 0
		var drives := []
		var hauls := []
		var open_unload := 0
		var worst_open := 0
		var lasts := 0
		var by_device := 0
		var load0 := 0
		for i in 600 * T:
			w.step()
			var vid := int(T12.yard(w, bid).vehicle)
			if not w.entities.has(vid):
				continue
			var v: Dictionary = w.entities[vid]
			var vw: Dictionary = v.w12
			var st := String(vw.st)
			if st != last:
				if last == "drive" and st == "cut":
					drives.append(w.tick - since)
				if last == "haul" and (st == "unload" or st == "saw"):
					hauls.append(w.tick - since)
				if last == "unload":
					worst_open = maxi(worst_open, open_unload)
				open_unload = 0
				last = st
				since = w.tick
			if st == "unload" and T12.lane_open(w, bid):
				open_unload += 1
			if load0 == 1 and int(vw.load) == 0 and (st == "unload" or st == "saw"):
				lasts += 1
				if String(bw.get("src", "")) == "truck" and float(bw.get("xf", -1.0)) >= 0.0:
					by_device += 1
			load0 = int(vw.load)
		var got := int((w.factions[0].stock as Dictionary).get("timber", 0)) - t0
		check(got >= int(want[fac]), "%s: timber in 10 minutes %d, at least %d" % [fac, got, int(want[fac])])
		check(drives.size() >= 8 and hauls.size() >= 8, "%s: trips seen (%d out, %d home)" % [fac, drives.size(), hauls.size()])
		check(worst_open <= T, "%s: the lane shuts within a second of the vehicle stopping to unload (open %d ticks)" % [fac, worst_open])
		if fac != "human_b":   # Human B may stop at its wait spot on the way home
			var d := 0
			for x in drives:
				d = maxi(d, int(x))
			var slow := 0
			for x in hauls:
				if int(x) > d + 4:
					slow += 1
			check_eq(slow, 0, "%s: no trip home takes longer than the longest trip out (%d ticks) + 4: %s" % [fac, d, str(hauls)])
		if fac == "human_a":
			check(lasts >= 8 and by_device == lasts, "human_a: the last log of each load goes from the vehicle to the saw by the yard device (%d of %d)" % [by_device, lasts])
