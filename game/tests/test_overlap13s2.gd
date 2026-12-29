extends "res://tests/test_base.gd"
## s2-dbg42 (orch round24.overlap_class, hold, B-311): every vehicle G13 itself drives or sets down. (1) a spot is given only when the real
## hull, at the facing it will have when it stops there, is clear of every hull standing now and of every hull promised it; (2) an instant
## set-down tests against where hulls stand now; (3) a G13-driven vehicle never takes a step that deepens its overlap with a hull: it stands
## and names the vehicle in its way. A vehicle on Hold is never moved by G13. One selected vehicle drives to the spot clicked.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Construction = preload("res://sim/systems/construction.gd")


func _world(net13 := true) -> SimWorld:
	return make_world({"network13": true} if net13 else {})


func _bunker(w: SimWorld) -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	return e


func _link(w: SimWorld, pa: int, pb: int, length := 20) -> int:
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in length + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": length, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


func _send(entrance: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(entrance.id), "vehicle_id": int(unit.get("id", -1)),
		"to_bunker": int(to.id)}


## `v` moved onto floor `to` at `at`, standing with no order (facing `face`).
func _put(a: Dictionary, v: Dictionary, to: Dictionary, at: Vector2, face := Trips13.PARKED_FACING) -> void:
	Floor11.floor_of(a, v).vehicles.erase(v)
	if not (to.vehicles as Array).has(v):
		to.vehicles.append(v)
	v.ufloor = int(to.id)
	v.ufp = at
	v.ufacing = face
	v.erase("uorder")


func _gap(u: Dictionary, v: Dictionary) -> float:
	return Trips13._box_gap(u.ufp, float(u.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(u), v.ufp,
		float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v))


## Two bunkers, a portal on B3 of the first linked to the second; B3 emptied; `defs` parked on B2 (moved by the test where it wants them).
func _two(defs: Array) -> Dictionary:
	var w := _world()
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var b3: Dictionary = a.understrike_floors[2]
	var pa := Links13.build_portal_now(w, a, b3, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	b3.vehicles = []
	a.understrike_floors[0].vehicles = []
	var vs: Array = []
	for k in defs.size():
		vs.append(Understrike.park_practice_vehicle(w, a, a.understrike_floors[1 - k % 2], String(defs[k])))
		if (vs[k] as Dictionary).is_empty():
			return {}
	w.step()
	return {"w": w, "a": a, "b": b, "b3": b3, "pa": pa, "vs": vs}


## (3) round24 / B-310 part w: an IFV sent on a trip drives the B3 lane; a tank standing in its way. HEAD: it drove through the tank.
## Its way with nothing in it is recorded first; the tank is then stood on that way, clear of the IFV where it starts.
func test_overlap_a_trip_vehicle_never_drives_into_a_standing_hull() -> void:
	var track: Array = []
	var f := _two(["ifv", "a_old_tank"])
	if not check(not f.is_empty(), "fixture"):
		return
	_put(f.a, f.vs[0], f.b3, Vector2(4.5, 2.6))
	f.w.submit(_send(f.a, f.vs[0], f.b))
	for i in 900:
		f.w.step()
		var trip: Dictionary = Network13Trip(f.w, int(f.vs[0].id))
		if trip.is_empty() or String(trip.get("phase", "")) == "in_link":
			break
		if Floor11.floor_of(f.a, f.vs[0]) == f.b3 and f.vs[0].has("ufp"):
			track.append(f.vs[0].ufp)
	var block := Vector2.INF
	for p in track:
		if (p as Vector2).distance_to(Vector2(4.5, 2.6)) >= 3.5:
			block = p
			break
	if not check(block != Vector2.INF, "fixture: the IFV drives B3 at least 3.5 tiles (%d points)" % track.size()):
		return
	var g := _two(["ifv", "a_old_tank"])
	var ifv: Dictionary = g.vs[0]
	var tank: Dictionary = g.vs[1]
	_put(g.a, ifv, g.b3, Vector2(4.5, 2.6))
	_put(g.a, tank, g.b3, block)
	check(_gap(ifv, tank) >= 0.0, "fixture: the tank stands clear of the IFV (gap %.3f)" % _gap(ifv, tank))
	g.w.submit(_send(g.a, ifv, g.b))
	var worst := INF
	var said := ""
	var through := false
	for i in 1500:
		g.w.step()
		var trip: Dictionary = Network13Trip(g.w, int(ifv.id))
		said = String(trip.get("reason", said)) if String(trip.get("reason", "")) != "" else said
		if String(trip.get("phase", "")) == "in_link":
			through = true
			break
		if Floor11.floor_of(g.a, ifv) == g.b3 and ifv.has("ufp") and tank.has("ufp"):
			worst = minf(worst, _gap(ifv, tank))
	check(worst >= 0.0, "the IFV never drives into the standing tank (least gap %.3f)" % worst)
	check(through or said.contains(String(Trips13._def(tank).get("name", "?"))), "it finds a way round the tank, or stands and names it (%s)" % said)


func Network13Trip(w: SimWorld, id: int) -> Dictionary:
	for t in w.sys_state.network13.trips.values():
		if int(t.unit_id) == id:
			return t
	return {}


## (3) round24: a vehicle G13 parks (a park13 order) drives past a hull standing in its way: it stands and names it, never drives in.
func test_overlap_a_g13_park_drive_never_drives_into_a_standing_hull() -> void:
	var f := _two(["a_old_tank", "a_old_tank"])
	if not check(not f.is_empty(), "fixture"):
		return
	var mover: Dictionary = f.vs[0]
	var tank: Dictionary = f.vs[1]
	_put(f.a, mover, f.b3, Vector2(4.5, 2.6), 0.0)
	_put(f.a, tank, f.b3, Vector2(9.5, 2.6))
	var spot := Vector2(15.5, 2.6)
	var path := Floor11.find_path(f.b3, mover.ufp, spot, true)
	check(Trips13._hull_room([mover.ufp] + path, [tank], mover) < 0.0, "fixture: its way runs through the tank")
	check(Trips13._spot_clear(f.b3, mover, spot, f.w), "fixture: the spot itself is clear")
	Trips13._park_order(int(f.b3.id), mover, spot)
	var worst := INF
	var said := ""
	for i in 400:
		f.w.step()
		if mover.has("ufp") and tank.has("ufp"):
			worst = minf(worst, _gap(mover, tank))
		var o: Dictionary = mover.get("uorder", {})
		if String(o.get("wait13", "")) != "":
			said = String(o.wait13)
	check(worst >= 0.0, "it never drives into the standing tank (least gap %.3f)" % worst)
	check((mover.ufp as Vector2).distance_to(spot) < 0.01 or said.contains(String(Trips13._def(tank).get("name", "?"))), "it finds a way round to its spot, or stands and names the tank (%s, at %s)" % [said, str(mover.ufp)])


## (1) round24 / board warn retry_park_facing: a spot is clear only at the facing the hull really has when it stops there (the way it drives
## in), not at PARKED_FACING. A Leviathan driving along the lane to (10.5, 2.6) ends facing that way, and a tank stands where that hull reaches.
func test_overlap_a_spot_is_tested_at_the_facing_the_hull_stops_at() -> void:
	var f := _two(["a_mb_leviathan", "a_old_tank"])
	if not check(not f.is_empty(), "fixture"):
		return
	var lev: Dictionary = f.vs[0]
	var tank: Dictionary = f.vs[1]
	_put(f.a, lev, f.b3, Vector2(5.5, 2.6), 0.0)
	var spot := Vector2(10.5, 2.6)
	var pts: Array = [lev.ufp] + Floor11.find_path(f.b3, lev.ufp, spot, true)
	var face := 0.0
	for k in range(pts.size() - 1, 0, -1):
		if (pts[k] as Vector2).distance_to(pts[k - 1]) > 0.001:
			face = ((pts[k] as Vector2) - (pts[k - 1] as Vector2)).angle()
			break
	var hl := Trips13._hull_half(lev)
	var ht := Trips13._hull_half(tank)
	var at := Vector2.INF
	for k in 80:
		var x := spot.x + 1.0 + 0.1 * float(k)
		if Trips13._box_gap(spot, Trips13.PARKED_FACING, hl, Vector2(x, 2.6), Trips13.PARKED_FACING, ht) >= 0.05 \
				and Trips13._box_gap(spot, face, hl, Vector2(x, 2.6), Trips13.PARKED_FACING, ht) < -0.2:
			at = Vector2(x, 2.6)
			break
	if not check(at != Vector2.INF, "fixture: a tank spot clear of the hull at PARKED_FACING, under it at its drive facing %.3f" % face):
		return
	_put(f.a, tank, f.b3, at)
	check(not Trips13._spot_clear(f.b3, lev, spot, f.w), "the spot is not clear: the hull there, facing as it drives in, covers the tank")
	Trips13._park_order(int(f.b3.id), lev, spot)
	var worst := INF
	for i in 300:
		f.w.step()
		if lev.has("ufp") and tank.has("ufp"):
			worst = minf(worst, _gap(lev, tank))
	check(worst >= 0.0, "sent there by G13, it never ends on the tank (least gap %.3f)" % worst)


## Hold (orch round24.hold): the dbg41 make-way sequence (an Atlas rides the lift to B3, the Leviathan with no order makes way), and a tank
## put on Hold at the spot the Leviathan was sent to. Nothing G13 does moves the tank, and the Leviathan never drives into it.
func test_overlap_a_vehicle_on_hold_is_never_moved_by_g13() -> void:
	var give := _way(-1)
	if not check(int(give.get("i", -1)) >= 1, "fixture: the Leviathan makes way (%s)" % str(give)):
		return
	for dx in [0.0, 2.0]:
		_hold_case(int(give.i), dx)


func _hold_case(put: int, dx: float) -> void:
	var f := _way(put, dx)
	if not check(not f.is_empty(), "fixture (dx %.1f)" % dx):
		return
	var tank: Dictionary = f.p
	var at: Vector2 = tank.ufp
	var g0 := _gap(f.lev, tank)   # dx 0: put on the spot right next to it, it may already touch (never deeper: round24 (3))
	var moved := false
	var worst := INF
	for i in 600:
		f.w.step()
		moved = moved or not tank.has("ufp") or (tank.ufp as Vector2).distance_to(at) > 0.001
		if tank.has("ufp") and Floor11.floor_of(f.a, f.lev) == f.b3:
			worst = minf(worst, _gap(f.lev, tank))
	check(not moved, "the tank on Hold is never moved (dx %.1f: at %s, put at %s)" % [dx, str(tank.get("ufp")), str(at)])
	check_eq(String(tank.get("uorder", {}).get("type", "")), "hold", "it is still on Hold")
	check(worst >= minf(0.0, g0) - Trips13.OVERLAP_EPS, "the Leviathan never drives into it, never deeper than where it was put (dx %.1f, put gap %.3f, least gap %.3f)" % [dx, g0, worst])


## The make-way fixture: a tank `p` (lower id), a Leviathan on B3, an Atlas on B1 sent to the other bunker. With `put` >= 0, after that many
## steps the tank is put on Hold 2 tiles right of the make-way spot; with -1, the step the Leviathan is sent (and where to) is returned.
func _way(put: int, dx := 2.0) -> Dictionary:
	var w := _world()
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var b3: Dictionary = a.understrike_floors[2]
	var pa := Links13.build_portal_now(w, a, b3, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var p := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "a_old_tank")
	var lev := Understrike.park_practice_vehicle(w, a, b3, "a_mb_leviathan")
	a.understrike_floors[0].vehicles = []
	var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	if p.is_empty() or lev.is_empty() or atlas.is_empty():
		return {}
	w.step()
	w.submit(_send(a, atlas, b))
	var target := Vector2.INF
	for i in 1200:
		w.step()
		var o: Dictionary = lev.get("uorder", {})
		if put < 0 and bool(o.get(Trips13.WAY_KEY, false)):
			return {"i": i, "target": o.target}
		if i == put:
			target = o.target
			_put(a, p, b3, target + Vector2(dx, 0.0))
			p.uorder = {"type": "hold"}
			return {"w": w, "a": a, "b3": b3, "p": p, "lev": lev}
	return {}


## B-311 (orch round24): one selected vehicle sent to a spot drives to that spot; the slot offset is for a group of two or more. With G13
## off the G12 order is as it was (the offset is G12 behaviour, kept there).
func test_b311_one_vehicle_is_sent_to_the_spot_clicked() -> void:
	for net13 in [true, false]:
		var w := _world(net13)
		var a := _bunker(w)
		if not check(not a.is_empty(), "fixture"):
			return
		var b1: Dictionary = a.understrike_floors[0]
		b1.vehicles = []
		var ids: Array = []
		for k in 2:
			ids.append(int(Understrike.park_practice_vehicle(w, a, b1, "a_old_tank").get("id", -1)))
		w.step()
		if not check(ids.size() == 2 and not ids.has(-1), "fixture: two vehicles on B1"):
			return
		var click := Vector2(10.0, 2.6)
		var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "floor_id": int(b1.id), "order": "move",
			"bunker_unit_ids": [ids[0]], "target_x": click.x, "target_y": click.y}
		Floor11.apply_order(w, cmd)
		var one: Vector2 = Floor11.find_unit(a, ids[0]).uorder.target
		if net13:
			check(one.distance_to(click) < 0.001, "G13: one vehicle is sent to the spot clicked (%s)" % str(one))
		else:
			check(one.distance_to(click + Vector2(-1.2, 0.0)) < 0.001, "G13 off: the G12 order as it was (%s)" % str(one))
		cmd.bunker_unit_ids = [ids[0], ids[1]]
		Floor11.apply_order(w, cmd)
		var t0: Vector2 = Floor11.find_unit(a, ids[0]).uorder.target
		var t1: Vector2 = Floor11.find_unit(a, ids[1]).uorder.target
		check(t0.distance_to(click + Vector2(-1.2, 0.0)) < 0.001 and t1.distance_to(click + Vector2(-0.4, 0.0)) < 0.001,
			"a group of two keeps its slots (%s, %s; G13 %s)" % [str(t0), str(t1), str(net13)])


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## Hold (orch round24.hold): FullFloor13._move_off moved every vehicle off a floor in fit-out, one on Hold too (a Hold order names no floor,
## so it read as "staying here"). A vehicle on Hold is never moved by G13: the ones on Hold keep their Hold and their place.
func test_overlap_move_off_never_moves_a_vehicle_on_hold() -> void:
	var w := _world()
	var a := _bunker(w)
	if not check(not a.is_empty(), "fixture"):
		return
	var src: Dictionary = a.understrike_floors[0]
	a.understrike_floors[1].vehicles = []
	w.step()
	var held: Array = []
	for v in src.vehicles:
		v.uorder = {"type": "hold"}
		held.append([v, v.ufp])
	if not check(not held.is_empty(), "fixture: a vehicle on B1"):
		return
	SimWorld.FullFloor13._move_off(w, a, src)
	for h in held:
		var v: Dictionary = h[0]
		check_eq(String(v.get("uorder", {}).get("type", "")), "hold", "%s keeps its Hold" % String(v.def))
	for i in 200:
		w.step()
	for h in held:
		var v: Dictionary = h[0]
		check(Floor11.floor_of(a, v) == src and (v.ufp as Vector2).distance_to(h[1]) < 0.001, "%s on Hold is never moved (at %s)" % [String(v.def), str(v.get("ufp"))])


## Hold (orch round24.hold), the other G13 writers: the one park writer, and a borer sent home when its job is over (Links13._send_home).
func test_overlap_no_g13_park_order_replaces_a_hold() -> void:
	var f := _two(["a_old_tank"])
	if not check(not f.is_empty(), "fixture"):
		return
	var tank: Dictionary = f.vs[0]
	_put(f.a, tank, f.b3, Vector2(8.5, 2.6))
	tank.uorder = {"type": "hold"}
	Links13._send_home(f.w, int(f.pa), int(tank.id))
	check_eq(tank.uorder, {"type": "hold"}, "sent home on Hold: it keeps its Hold")
	Trips13._park_order(int(f.b3.id), tank, Vector2(4.5, 2.6))
	check_eq(tank.uorder, {"type": "hold"}, "a park order never replaces a Hold")
	for i in 100:
		f.w.step()
	check((tank.ufp as Vector2).distance_to(Vector2(8.5, 2.6)) < 0.001, "it never moved (%s)" % str(tank.ufp))


# ---------------------------------------------------------------- s2-dbg43 (orch round25): right of way and liveness
## Two bunkers linked B1 to B1 (portals at column `x0`), every floor empty, goods for a carrier in the first.
func _halls(x0: int) -> Dictionary:
	var w := _world()
	w.factions[0].stock["fuel"] = 500
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], x0)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], x0)
	_link(w, pa, pb)
	for e in [a, b]:
		for floor in e.understrike_floors:
			floor.vehicles = []
	for e in [a, b]:
		preload("res://sim/systems/stock13.gd").put(w, e, "fuel", 100)
	return {"w": w, "a": a, "b": b, "pa": pa, "pb": pb}


## Every tick of `f` until no trip is left (at most `limit`): the ticks used (-1: some trip never ended), the least gap a G13-driven vehicle
## made deeper against one standing (INF: none), and every wait longer than 60 ticks that shows no reason.
func _flow(f: Dictionary, limit: int, tag: String) -> Dictionary:
	var w: SimWorld = f.w
	var out := {"ticks": -1, "deeper": INF, "at": "", "silent": []}
	var was := {}   # unit id -> [floor id, place, driven by G13, still since]
	var gaps := {}
	var hush := {}   # trip id -> ticks it has stood without a reason
	var sends: Array = (f.get("sends", []) as Array).duplicate()
	for i in limit:
		for s in sends.duplicate():
			if w.tick >= int(s.at) and _set_off(w, s):
				sends.erase(s)
		w.step()
		var now := {}
		var trips: Dictionary = w.sys_state.network13.trips
		for e in [f.a, f.b]:
			for floor in e.understrike_floors:
				var there: Array = (floor.vehicles as Array).filter(func(v): return v.has("ufp") and not Trips13._aboard(w).has(int(v.id)))
				for v in there:
					var o: Dictionary = v.get("uorder", {})
					var prev: Array = was.get(int(v.id), [])
					var same: bool = not prev.is_empty() and int(prev[0]) == int(floor.id) and prev[1] == v.ufp
					now[int(v.id)] = [int(floor.id), v.ufp, Trips13.g13_drive(o) or (not prev.is_empty() and bool(prev[4])), int(prev[3]) if same else w.tick, Trips13.g13_drive(o)]
				for x in there.size():
					for y in there.size():
						var u: Dictionary = there[x]
						var v: Dictionary = there[y]
						if x == y:
							continue
						var key := "%d/%d" % [int(u.id), int(v.id)]
						var g := _gap(u, v)
						if bool(now[int(u.id)][2]) and int(now[int(u.id)][3]) == w.tick and int(now[int(v.id)][3]) < w.tick \
								and g < minf(0.0, float(gaps.get(key, INF))) - Trips13.OVERLAP_EPS and g < float(out.deeper):
							out.deeper = g
							out.at = "%s: tick %d %s at %s into %s at %s" % [tag, w.tick, u.def, str(u.ufp), v.def, str(v.ufp)]
						gaps[key] = g
		was = now
		for id in trips:
			var t: Dictionary = trips[id]
			var n: Array = now.get(int(t.unit_id), [])
			var quiet: bool = not n.is_empty() and int(n[3]) < w.tick and String(t.get("reason", "")) == "" and not Floor11.waiting_for_lift(f.a, int(t.unit_id)) and not Floor11.waiting_for_lift(f.b, int(t.unit_id)) \
					and not (t.has("pend") or t.has("kneel") or t.has("stop") or t.has("turn_until"))
			hush[int(id)] = int(hush.get(int(id), 0)) + 1 if quiet else 0
			if int(hush[int(id)]) == 60:
				out.silent.append("%s: tick %d trip %d unit %d %s/%s at %s order %s" % [tag, w.tick, int(id), int(t.unit_id), String(t.phase), String(t.get("stage", "")), str(n[1]), str(Floor11.find_unit(f.a, int(t.unit_id)).get("uorder", Floor11.find_unit(f.b, int(t.unit_id)).get("uorder", {})))])
		if trips.is_empty() and sends.is_empty() and i > 5:
			out.ticks = i
			break
	return out


const FLOW_LIMIT := 3650   # ticks: twice the slowest mix measured (1825: x0 3, "the other way, small ones first"; s2-dbg44, 2026-12-21)

## The mixes of the liveness test: each vehicle as [bunker it leaves, its floor, def, tick it is sent (or as soon after as the send is taken)].
const FLOWS := {
	"Leviathan and carrier out, two in": [["a", 1, "a_g13_carrier", 0], ["b", 0, "ifv", 0], ["b", 0, "a_old_tank", 0], ["a", 0, "a_mb_leviathan", 0]],
	"Leviathan first, two up the lift": [["a", 0, "a_mb_leviathan", 0], ["b", 1, "ifv", 0], ["b", 1, "a_old_tank", 20], ["a", 1, "a_g13_carrier", 60]],
	"Leviathan last, two up the lift": [["b", 1, "a_old_tank", 0], ["a", 1, "a_g13_carrier", 0], ["b", 1, "ifv", 60], ["a", 0, "a_mb_leviathan", 200]],
	"the other way, small ones first": [["a", 0, "a_old_tank", 0], ["a", 0, "ifv", 20], ["b", 0, "a_mb_leviathan", 40], ["b", 1, "a_g13_carrier", 90]],
	"one big and one small each way": [["b", 1, "ifv", 0], ["a", 0, "a_mb_leviathan", 0], ["b", 1, "a_g13_carrier", 30], ["a", 1, "a_old_tank", 60]],
	"Leviathan against an Atlas": [["b", 1, "a_mb_atlas", 0], ["a", 0, "a_mb_leviathan", 10], ["a", 1, "ifv", 30], ["b", 2, "a_g13_carrier", 30]],
}


## Liveness (orch round25): Leviathans, carriers, IFVs and tanks leave and come in through the same portal halls. Every trip ends, no vehicle
## G13 drives goes deeper into a standing one, and nothing waits without a reason.
func test_overlap_mixed_vehicles_both_ways_through_one_hall_all_arrive() -> void:
	var slowest := 0
	for x0 in [3, 8]:
		for mix in FLOWS:
			var tag := "x0 %d, %s" % [x0, mix]
			var f := _halls(x0)
			if not check(not f.is_empty(), "%s: fixture" % tag):
				return
			var w: SimWorld = f.w
			var cars: Array = []
			for p in FLOWS[mix]:
				cars.append(Understrike.park_practice_vehicle(w, f[p[0]], f[p[0]].understrike_floors[int(p[1])], String(p[2])))
			if not check(cars.all(func(v): return not v.is_empty()), "%s: four vehicles parked" % tag):
				return
			w.step()
			f.sends = []
			for k in cars.size():
				var p: Array = FLOWS[mix][k]
				f.sends.append({"at": w.tick + int(p[3]), "from": f[p[0]], "to": f["b" if p[0] == "a" else "a"], "v": cars[k]})
			var r := _flow(f, FLOW_LIMIT, tag)
			print("FLOW %s: %d ticks" % [tag, int(r.ticks)])
			slowest = maxi(slowest, int(r.ticks))
			check(int(r.ticks) >= 0, "%s: every trip ends within %d ticks (%s)" % [tag, FLOW_LIMIT, str(w.sys_state.network13.trips.values().map(func(t): return [t.unit_id, t.phase, t.get("reason", "")]))])
			check(float(r.deeper) == INF, "%s: no G13-driven hull goes deeper into a standing one (%.3f, %s)" % [tag, float(r.deeper), r.at])
			check_eq(r.silent, [], "%s: nothing waits without a reason" % tag)
			for s in f.sends:   # a carrier goes home after its delivery (A54)
				if not Trips13.is_carrier(s.v):
					check(Floor11.floor_of(s.to, s.v).size() > 0, "%s: the %s stands in the bunker it was sent to" % [tag, String(s.v.def)])
	print("FLOW slowest: %d ticks" % slowest)


## The order of one vehicle of a mix: a trip, or for a carrier the shipment that starts it. False while it is refused (a full bunker): the player
## sends it again later.
func _set_off(w: SimWorld, s: Dictionary) -> bool:
	if not Trips13.is_carrier(s.v):
		if w.preview_command(_send(s.from, s.v, s.to)) != "":
			return false
		w.submit(_send(s.from, s.v, s.to))
		return true
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(s.from.id), "to": int(s.to.id), "carrier": int(s.v.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": {"fuel": 60}, "ticks": 0, "reason": ""}
	if Trips13.start_carrier(w, ship) != "":
		return false
	w.sys_state.network13.shipments = {int(ship.id): ship}
	return true


## Round25: an arrival whose way to the lift lies under a Leviathan on Hold waits in the link and names it; the Leviathan never moves. Off its
## Hold, idle, the Leviathan makes way (it says why) and the arrival comes in without touching it.
func test_overlap_an_arrival_waits_in_the_link_for_a_hull_on_hold() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var lev := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_mb_leviathan")
	var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
	w.step()
	lev.uorder = {"type": "hold"}
	var at: Vector2 = lev.ufp
	w.submit(_send(f.b, ifv, f.a))
	for i in 600:
		w.step()
	var trip := Network13Trip(w, int(ifv.id))
	check_eq(String(trip.get("phase", "")), "at_portal", "the IFV waits in the link")
	check_eq(String(trip.get("reason", "")), "Waiting: a parked %s blocks the way to its bay." % String(Trips13._def(lev).name), "and names the Leviathan")
	check_eq([lev.ufp, lev.uorder], [at, {"type": "hold"}], "the Leviathan on Hold never moves")
	lev.erase("uorder")
	var said := ""
	var worst := INF
	var ended := false
	for i in 600:
		w.step()
		said = String(lev.get("uorder", {}).get("wait13", said))
		if Floor11.floor_of(f.a, ifv) == f.a.understrike_floors[0] and ifv.has("ufp"):
			worst = minf(worst, _gap(ifv, lev))
		if Network13Trip(w, int(ifv.id)).is_empty():
			ended = true
			break
	check_eq(said, "Making way: the %s needs to pass." % String(Trips13._def(ifv).name), "the idle Leviathan makes way and says why")
	check(ended and worst >= 0.0, "the IFV comes in and never touches it (least gap %.3f)" % worst)


## Round24 (1): the spot of a bay on another floor is checked before it is given (_to_bay): the first bay below lies under a hull that stands
## off it (its own bay is the other one by count), so the arrival is sent to a clear one.
func test_overlap_a_bay_on_another_floor_is_given_only_when_clear() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b2: Dictionary = f.a.understrike_floors[1]
	var tank := Understrike.park_practice_vehicle(w, f.a, b2, "a_old_tank")
	var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
	w.step()
	var bad := Trips13._bay_spot(b2, 1, ifv)   # the spot by count: one vehicle there, so the second bay
	_put(f.a, tank, b2, bad)
	check(not Trips13._spot_clear(b2, ifv, bad, w), "fixture: the bay by count is covered")
	var got := Trips13._bay_there(w, b2, ifv)
	check(got.distance_to(bad) > 0.01 and Trips13._spot_clear(b2, ifv, got, w), "a clear bay is given (%s, by count %s)" % [str(got), str(bad)])


## Round24 in FullFloor13 (dbg42's checks): a vehicle moved off a floor in fit-out, and the next one of a full Workshop's queue, are never sent
## to a spot a hull covers though its bay counts as free (that vehicle stands off its own bay).
func test_overlap_move_off_never_gives_a_covered_spot() -> void:
	var w := _world()
	var a := _bunker(w)
	if not check(not a.is_empty(), "fixture"):
		return
	var FF = SimWorld.FullFloor13
	var src: Dictionary = a.understrike_floors[0]
	for floor in a.understrike_floors:
		floor.vehicles = []
	var mover := Understrike.park_practice_vehicle(w, a, src, "a_old_tank")
	var other := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "a_old_tank")
	w.step()
	var dest: Dictionary = a.understrike_floors[1]
	var spot: Vector2 = FF._move_spot(a, dest, mover)
	other.ufp = spot + Vector2(0.0, 1.0)   # off its own bay, over the free one
	check(FF._move_spot(a, dest, mover) == spot and not Trips13._spot_clear(dest, mover, spot, w), "fixture: the free bay %s is covered" % str(spot))
	FF._move_off(w, a, src)
	var o: Dictionary = mover.get("uorder", {})
	check(o.is_empty() or int(o.floor_id) != int(dest.id) or (o.target as Vector2).distance_to(spot) > 0.01, "it is not sent to the covered bay (%s)" % str(o))


func test_overlap_a_queued_vehicle_waits_while_its_bay_is_covered() -> void:
	var w := _world()
	var a := _bunker(w)
	if not check(not a.is_empty(), "fixture"):
		return
	var FF = SimWorld.FullFloor13
	var shop: Dictionary = a.understrike_floors[0]
	for floor in a.understrike_floors:
		floor.vehicles = []
	shop.room.full13 = "workshop"
	var four: Array = []
	for i in 4:
		four.append(Understrike.park_practice_vehicle(w, a, shop, "a_old_tank"))
	w.run_ticks(2)
	var fifth := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "a_old_tank")
	fifth.hp = float(fifth.max_hp) * 0.5
	w.run_ticks(2)
	if not check(four.all(func(v): return not v.is_empty()) and FF.queue_repair(w, a, shop, fifth) == 0, "fixture: a full Workshop and one queued"):
		return
	var home: Vector2 = four[2].ufp
	shop.vehicles.erase(four[1])
	var spot: Vector2 = FF._free_spot(shop, 1, a)
	four[2].ufp = spot + (home - spot).normalized() * 1.0
	if not check(FF._free_spot(shop, 1, a) == spot and not Trips13._spot_clear(shop, fifth, spot, w), "fixture: the freed bay %s is covered" % str(spot)):
		return
	Understrike._track(w, a)
	var sent := false
	for i in 200:
		w.step()
		sent = sent or int(fifth.get("uorder", {}).get("floor_id", -1)) == int(shop.id)
	check(not sent and (shop.room.get("queue13", []) as Array).has(int(fifth.id)), "it keeps its place in the queue while the bay is covered")
	four[2].ufp = home
	for i in 3000:
		w.step()
		if FF.in_repair_bay(shop, fifth):
			break
	check(FF.in_repair_bay(shop, fifth), "the bay clear, it drives in and parks")


## s2-dbg44: the way a vehicle is given is its own: two looks at the same hall answer the same after the first one's way was driven (eaten).
func test_overlap_the_way_given_twice_is_the_same_way() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var tank := Understrike.park_practice_vehicle(f.w, f.a, f.a.understrike_floors[0], "a_old_tank")
	var ifv := Understrike.park_practice_vehicle(f.w, f.a, f.a.understrike_floors[1], "ifv")
	f.w.step()
	var b1: Dictionary = f.a.understrike_floors[0]
	var from := Floor11.LIFT_LANDING
	var to := Trips13.approach_point(f.w, int(f.pa), ifv)
	_put(f.a, ifv, b1, from)
	var first := {}
	for k in range(0, 60):   # a tank somewhere on the floor's own way, with a way round it
		_put(f.a, tank, b1, Vector2(5.5 + 0.5 * float(k % 10), -0.5 + 0.5 * float(k / 10)))
		if _gap(ifv, tank) >= 0.2:
			first = Trips13._hull_way(f.w, b1, ifv, from, to, int(f.pa))
			if bool(first.search):
				break
	if not check(bool(first.get("search", false)) and not (first.path as Array).is_empty(), "fixture: a way round the tank is given (%s)" % str(first)):
		return
	var keep: Array = (first.path as Array).duplicate()
	(first.path as Array).clear()
	check_eq(Trips13._hull_way(f.w, b1, ifv, from, to, int(f.pa)).path, keep, "asked again, the same way")


## s2-dbg44, no softlock: an arrival waits in the link for an idle carrier that shuts its way, and names it. The player always has a way out: move the
## carrier, or Cancel Trip (the arrival goes back to the bunker it came from). s2-dbg53 (orch s2.jam_expectations): and when the player does nothing
## ("rule") the idle carrier steps aside by s2.jam_rule and the arrival gets in; before that moment nobody moves it.
func test_overlap_an_arrival_held_by_an_idle_carrier_is_freed_by_the_player() -> void:
	for how in ["move", "cancel", "rule"]:
		var f := _halls(4)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var b1: Dictionary = f.a.understrike_floors[0]
		var car := Understrike.park_practice_vehicle(w, f.a, b1, "a_g13_carrier")
		var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
		w.step()
		var ghost := (ifv as Dictionary).duplicate()
		ghost.ufacing = Trips13.exit_angle(w, int(f.pa))
		var plug := Vector2.INF
		for k in 200:   # in the hall, out of the portal's lane (one in the lane is sent clear), where no way passes it
			var at0 := Vector2(4.5 + 0.5 * float(k % 20), 0.5 + 0.5 * float(k / 20))
			_put(f.a, car, b1, at0, 0.0)
			if at0.y >= Trips13.LANE_ZONE and [Floor11.LIFT_LANDING, Vector2(12.5, 2.6)].all(func(t): return bool(Trips13._hull_way(w, b1, ghost, Links13.eye(w, int(f.pa)), t, int(f.pa)).blocked)):
				plug = at0
				break
		if not check(plug != Vector2.INF, "%s: fixture: a place in the hall that shuts the way" % how):
			return
		var at: Vector2 = car.ufp
		w.submit(_send(f.b, ifv, f.a))
		for i in 900:
			w.step()
			if String(Network13Trip(w, int(ifv.id)).get("phase", "")) == "at_portal":
				break
		w.run_ticks(400)
		var trip := Network13Trip(w, int(ifv.id))
		check_eq(String(trip.get("phase", "")), "at_portal", "%s: the IFV waits in the link" % how)
		check(String(trip.get("reason", "")).contains(String(Trips13._def(car).name)), "%s: it names the carrier (%s)" % [how, String(trip.get("reason", ""))])
		check_eq(car.ufp, at, "%s: G13 leaves the idle carrier where it stands" % how)
		if how == "rule":
			for i in 900:
				w.step()
				if not check(_gap(ifv, car) >= 0.0 or not Floor11.floor_of(f.a, ifv) == b1, "rule: clear of each other (tick %d)" % w.tick):
					return
				if Network13Trip(w, int(ifv.id)).is_empty():
					break
			check(car.ufp != at and Floor11.floor_of(f.a, car) == b1, "rule: the idle carrier stepped aside on its floor")
			check(Network13Trip(w, int(ifv.id)).is_empty() and Floor11.floor_of(f.a, ifv).size() > 0, "rule: the IFV got in without the player (%s)" % String(Network13Trip(w, int(ifv.id)).get("reason", "")))
			continue
		var cmd := {"type": "network13_cancel_trip", "issuer": 0, "building_id": int(f.a.id), "trip_id": int(trip.get("id", -1))}
		if how == "move":
			cmd = {"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "floor_id": int(b1.id), "order": "move",
				"bunker_unit_ids": [int(car.id)], "target_x": 16.5, "target_y": 2.6}
		check_eq(w.preview_command(cmd), "", "%s: the player's order is accepted" % how)
		w.submit(cmd)
		for i in 2000:
			w.step()
			if Network13Trip(w, int(ifv.id)).is_empty():
				break
		check(Network13Trip(w, int(ifv.id)).is_empty() and Floor11.floor_of(f.a, ifv) == b1 and _gap(ifv, car) >= 0.0, "%s: the IFV's trip ends on the floor it waited at, clear of the carrier (%s)" % [how,
			String(Network13Trip(w, int(ifv.id)).get("reason", ""))])
		if how == "cancel":   # it stands at the portal: the player can send it away again
			w.run_ticks(60)
			check_eq(w.preview_command(_send(f.a, ifv, f.b)), "", "cancel: the IFV can be sent back through the tunnel")
			w.submit(_send(f.a, ifv, f.b))
			w.run_ticks(1500)
			check(Floor11.floor_of(f.b, ifv).size() > 0 and Network13Trip(w, int(ifv.id)).is_empty(), "cancel: and gets there (%s)" % String(Network13Trip(w, int(ifv.id)).get("reason", "")))


## Round25 (deadlock B), the back-off of _eye_way: `big` waits at its staging point while `small`, stood on the portal eye, must leave past it.
## The one at the eye has the right of way: `big` backs off to a clear spot, queues again, and both end well without touching.
func _back_off(x0: int, big: String, tag: String) -> void:
	var f := _halls(x0)
	if not check(not f.is_empty(), "%s: fixture" % tag):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var u := Understrike.park_practice_vehicle(w, f.a, b1, big)
	var v := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_old_tank")
	w.step()
	w.submit(_send(f.a, u, f.b))
	for i in 900:
		w.step()
		if String(Network13Trip(w, int(u.id)).get("stage", "")) == "turn":
			break
	_put(f.a, v, b1, Links13.eye(w, int(f.pa)) + Vector2(0.0, 0.3), PI * 0.5)
	if not check(String(Network13Trip(w, int(u.id)).get("stage", "")) == "turn" and _gap(u, v) >= 0.0, "%s: fixture: one stages, one stands at the eye (gap %.3f)" % [tag, _gap(u, v)]):
		return
	var backed := false
	var worst := INF
	var ended := false
	for i in 1500:
		w.step()
		var t := Network13Trip(w, int(u.id))
		ended = t.is_empty()
		if ended:
			break
		backed = backed or (bool(t.get("queued", false)) and (u.get("uorder", {}) as Dictionary).has("net13_way"))
		if u.has("ufp") and v.has("ufp") and Floor11.floor_of(f.a, u) == b1 and not Trips13._aboard(w).has(int(u.id)):
			worst = minf(worst, _gap(u, v))
	check(backed, "%s: the one staging backs off and queues again" % tag)
	check(ended and not Floor11.floor_of(f.b, u).is_empty(), "%s: and still gets to the other bunker" % tag)
	check(worst >= 0.0, "%s: they never touch (least gap %.3f)" % [tag, worst])


func test_overlap_the_one_staging_backs_off_for_the_one_at_the_eye() -> void:
	_back_off(8, "a_mb_atlas", "in its way out")


func test_overlap_the_one_staging_backs_off_when_it_covers_every_way_out() -> void:
	_back_off(9, "a_mb_atlas", "every way out shut")


## s2-dbg44: the answers a query keeps (its asker's own store, B-328; the view asks every frame) never reach the sim: with every one of them made wrong, the
## match runs on tick for tick as it does when nobody asks.
func test_overlap_the_sim_never_reads_a_querys_answers() -> void:
	var hashes := {}
	var asked := 0
	for ask in [false, true]:
		var store := {}
		var f := _halls(4)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var lev := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_mb_leviathan")
		var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
		w.step()
		check(not lev.is_empty(), "fixture: a Leviathan in the hall")
		w.submit(_send(f.b, ifv, f.a))
		hashes[ask] = []
		for i in 900:
			w.step()
			if ask:
				for t in w.sys_state.network13.trips.values():
					Trips13.emerge_block(w, t, store)
				for sig in store:
					asked += 1
					store[sig] = {"path": [], "search": false, "blocked": not bool(store[sig].blocked)}
			hashes[ask].append(w.state_hash())
		check(Network13Trip(w, int(ifv.id)).is_empty(), "the IFV arrives (asked: %s)" % str(ask))
	check(asked > 0, "fixture: the query kept answers (%d)" % asked)
	check(hashes[true] == hashes[false], "equal hashes at every step")


## Round25: a departure whose way to the portal is shut by a vehicle on Hold stays in its bay, queued, and names it; it does not set off and
## stand in the hall. The one on Hold sent away, it goes.
func test_overlap_a_departure_waits_in_its_bay_for_a_hull_on_hold() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var lev := Understrike.park_practice_vehicle(w, f.a, b1, "a_mb_leviathan")
	w.step()
	_put(f.a, ifv, b1, Vector2(6.5, 2.6))
	_put(f.a, lev, b1, Vector2(10.5, 2.6), PI * 0.5)   # nose in the door under the portal
	lev.uorder = {"type": "hold"}
	if not check(_gap(ifv, lev) >= 0.0 and bool(Trips13._hull_way(w, b1, ifv, ifv.ufp, Trips13.approach_point(w, int(f.pa), ifv), int(f.pa)).blocked), "fixture: the Leviathan shuts the way"):
		return
	var at: Vector2 = ifv.ufp
	w.submit(_send(f.a, ifv, f.b))
	w.run_ticks(300)
	var trip := Network13Trip(w, int(ifv.id))
	check(bool(trip.get("queued", false)) and ifv.ufp == at, "it waits in its bay (%s, at %s)" % [str(trip.get("queued", false)), str(ifv.ufp)])
	check(String(trip.get("reason", "")).contains(String(Trips13._def(lev).name)), "and names the Leviathan (%s)" % String(trip.get("reason", "")))
	_put(f.a, lev, f.a.understrike_floors[2], Vector2(10.5, 2.6))
	w.run_ticks(900)
	check(Network13Trip(w, int(ifv.id)).is_empty() and not Floor11.floor_of(f.b, ifv).is_empty(), "the way open, it gets to the other bunker")


## s2-dbg46: the same for one that must ride the lift first: the gate looks at its run on the portal floor too, so it waits in its own bay a floor
## below, not at the lift or on the landing.
func test_overlap_a_lift_rider_waits_in_its_bay_for_a_hull_on_hold_in_the_hall() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var lev := Understrike.park_practice_vehicle(w, f.a, b1, "a_mb_leviathan")
	w.step()
	_put(f.a, lev, b1, Vector2(10.5, 2.6), PI * 0.5)   # nose in the door under the portal
	lev.uorder = {"type": "hold"}
	if not check(bool(Trips13._hull_way(w, b1, ifv, Floor11.LIFT_LANDING, Trips13.approach_point(w, int(f.pa), ifv), int(f.pa)).blocked), "fixture: the Leviathan shuts the way from the lift"):
		return
	var at: Vector2 = ifv.ufp
	w.submit(_send(f.a, ifv, f.b))
	w.run_ticks(300)
	var trip := Network13Trip(w, int(ifv.id))
	check(bool(trip.get("queued", false)) and ifv.ufp == at and Floor11.floor_of(f.a, ifv) == f.a.understrike_floors[1], "it waits in its bay on its own floor (%s, at %s)" % [str(trip.get("queued", false)), str(ifv.ufp)])
	check(String(trip.get("reason", "")).contains(String(Trips13._def(lev).name)), "and names the Leviathan (%s)" % String(trip.get("reason", "")))
	_put(f.a, lev, f.a.understrike_floors[2], Vector2(10.5, 2.6))
	w.run_ticks(1200)
	check(Network13Trip(w, int(ifv.id)).is_empty() and not Floor11.floor_of(f.b, ifv).is_empty(), "the way open, it gets to the other bunker")


## Round25: whatever stands in the hall, the way a vehicle sets off on is clear of it: the way _hull_way gives, or the floor's own when it says
## none need be given. Shut means shut: it says so and gives none.
func test_overlap_the_way_it_sets_off_on_is_clear_of_every_hull() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var lev := Understrike.park_practice_vehicle(w, f.a, b1, "a_mb_leviathan")
	w.step()
	var from := Floor11.LIFT_LANDING
	var to := Trips13.approach_point(w, int(f.pa), ifv)
	_put(f.a, ifv, b1, from)
	var given := 0
	for face in [0.0, PI * 0.5]:
		for k in 15:
			_put(f.a, lev, b1, Vector2(8.5 + float(k % 5), 1.6 + float(k / 5)), face)
			var way := Trips13._hull_way(w, b1, ifv, from, to, int(f.pa))
			if _gap(ifv, lev) < 0.0 or bool(way.blocked):
				continue
			given += 1 if bool(way.search) else 0
			var drive: Array = way.path if bool(way.search) else Floor11.find_path(b1, from, to, true)
			var room := Trips13._hull_room([from] + drive, [lev], ifv)
			check(room >= 0.0, "Leviathan at %s facing %.2f: the way is clear (%.3f, given %s)" % [str(lev.ufp), face, room, str(way.search)])
	check(given > 0, "fixture: some way round was given (%d)" % given)


## Round25: a queued vehicle whose hull keeps an earlier trip waiting goes first (its key sorts just before that trip's), by saved ids only.
func test_overlap_a_queued_blocker_goes_before_the_trip_it_blocks() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var one := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "ifv")
	var two := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_old_tank")
	w.step()
	w.submit(_send(f.a, one, f.b))
	w.submit(_send(f.a, two, f.b))
	w.step()
	var t1 := Network13Trip(w, int(one.id))
	var t2 := Network13Trip(w, int(two.id))
	if not check(not t1.is_empty() and not t2.is_empty() and int(t1.id) < int(t2.id), "fixture: two trips"):
		return
	for t in [t1, t2]:
		t.queued = true
		t.erase("hull13")
	check(Trips13._before(Trips13._queue_key(w, t1, one), Trips13._queue_key(w, t2, two)), "with nothing in the way the first sent goes first")
	t1.hull13 = int(two.id)
	check(Trips13._before(Trips13._queue_key(w, t2, two), Trips13._queue_key(w, t1, one)), "the second stands in the first one's way: it goes first")


## Drives `f` until the trip of `u` ends (at most 2000 ticks): {ended, least gap to `v` on the first bunker's floor, what `v` said}.
func _to_the_end(f: Dictionary, u: Dictionary, v: Dictionary) -> Dictionary:
	var out := {"ended": false, "worst": INF, "said": ""}
	for i in 2000:
		f.w.step()
		out.said = String(v.get("uorder", {}).get("wait13", out.said)) if not String(v.get("uorder", {}).get("wait13", "")).begins_with("Waiting") else out.said
		if Network13Trip(f.w, int(u.id)).is_empty():
			out.ended = true
			break
		if bool(v.get("uorder", {}).get(Trips13.WAY_KEY, false)) and v.uorder.has("stood13"):
			out.held = int(out.get("held", 0)) + 1   # s2-dbg46: ticks `v` could not go on making way
		if Floor11.floor_of(f.a, u) == Floor11.floor_of(f.a, v) and u.has("ufp") and v.has("ufp") and not Trips13._aboard(f.w).has(int(u.id)):
			out.worst = minf(out.worst, _gap(u, v))
	return out


## Round25: a vehicle already on its way through the hall meets an Atlas that came to rest in the door after it set off: the idle one makes way.
func test_overlap_a_hull_that_comes_to_rest_ahead_of_a_driving_vehicle_makes_way() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var lev := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_mb_atlas")
	w.step()
	_put(f.a, lev, f.a.understrike_floors[2], Vector2(10.5, 2.6))
	_put(f.a, ifv, b1, Vector2(6.0, 2.6))
	w.submit(_send(f.a, ifv, f.b))
	w.run_ticks(3)
	if not check(String(Network13Trip(w, int(ifv.id)).get("stage", "")) == "approach", "fixture: the IFV is on its way"):
		return
	_put(f.a, lev, b1, Trips13.approach_point(w, int(f.pa), ifv), 0.0)
	check(_gap(ifv, lev) >= 0.0, "fixture: the Atlas stands clear of it (%.3f)" % _gap(ifv, lev))
	var r := _to_the_end(f, ifv, lev)
	check(bool(r.ended) and not Floor11.floor_of(f.b, ifv).is_empty(), "the IFV gets to the other bunker (%s)" % String(Network13Trip(w, int(ifv.id)).get("reason", "")))
	check(float(r.worst) >= 0.0, "it never touches the Atlas (%.3f)" % float(r.worst))
	check_eq(int(r.get("held", 0)), 0, "s2-dbg46: it stands until the Atlas is out of its way and never creeps into the room that needs to turn")


## Round25: with both bays taken an idle vehicle in the way steps a few tiles aside: one in the hall in front of a departure, and one standing on
## the portal eye.
func test_overlap_an_idle_vehicle_steps_aside_when_no_bay_is_clear() -> void:
	for where in ["hall", "eye", "west hall", "west eye"]:
		var f := _halls(3 if where.begins_with("west") else 8)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var b1: Dictionary = f.a.understrike_floors[0]
		if where.begins_with("west"):
			_turn_west(b1, int(f.pa))
		var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
		var idle := Understrike.park_practice_vehicle(w, f.a, b1, "a_mb_atlas" if where.ends_with("hall") else "a_old_tank")
		var p1 := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_old_tank")
		var p2 := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[2], "a_old_tank")
		w.step()
		_put(f.a, p1, b1, Vector2(8.5, 2.6))
		_put(f.a, p2, b1, Vector2(12.5, 2.6))
		for p in [p1, p2]:
			p.uorder = {"type": "hold"}
		_put(f.a, idle, b1, Trips13.approach_point(w, int(f.pa), ifv) if where.ends_with("hall") else Links13.eye(w, int(f.pa)), PI * 0.5)
		var from: Vector2 = idle.ufp
		w.submit(_send(f.a, ifv, f.b))
		var r := _to_the_end(f, ifv, idle)
		check(bool(r.ended) and not Floor11.floor_of(f.b, ifv).is_empty(), "%s: the IFV gets to the other bunker (%s)" % [where, String(Network13Trip(w, int(ifv.id)).get("reason", ""))])
		var most := Trips13.ASIDE_REACH * (1.5 if where.ends_with("hall") else 2.0 * 1.5)   # s2-dbg51 (mutant Maside): the near spots are looked at first (_aside: a square of ASIDE_REACH), a longer way only when none does
		check((idle.ufp as Vector2).distance_to(from) <= most, "%s: a few tiles only (%.1f)" % [where, (idle.ufp as Vector2).distance_to(from)])
		check((idle.ufp as Vector2).distance_to(from) > 1.0 and [p1, p2].all(func(p): return _gap(idle, p) >= 0.0), "%s: the idle one stands aside, clear of the bays (at %s)" % [where, str(idle.ufp)])
		check(float(r.worst) >= 0.0, "%s: they never touch (%.3f)" % [where, float(r.worst)])


## s2-dbg46, the last line of defence of a vehicle that makes way: its own step never swings its hull into a trip vehicle that drove on in the
## same tick (the scene of the -0.044 touch: the Atlas turned its nose toward the next leg, beside the IFV).
func test_overlap_a_vehicle_making_way_never_turns_into_the_one_that_drives_on() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var atlas := Understrike.park_practice_vehicle(w, f.a, b1, "a_mb_atlas")
	_put(f.a, atlas, b1, Vector2(10.61434, -1.963595), 0.308)
	_put(f.a, ifv, b1, Vector2(9.537855, -0.556782), -0.983)
	ifv.uorder = {"type": "move", "floor_id": int(b1.id), "target": Vector2(10.5, -2.0), "path": [Vector2(10.5, -2.0)], "phase": "final", "net13_trip": 999}
	atlas.uorder = {"type": "move", "floor_id": int(b1.id), "target": Vector2(12.5, 2.6), "path": [Vector2(10.65, -1.952244), Vector2(12.4226, 3.020359), Vector2(12.5, 2.6)],
		"phase": "final", Trips13.WAY_KEY: true, Trips13.PARK_KEY: true, "replan13": w.tick + 100}
	check(_gap(ifv, atlas) > 0.0 and Trips13._moving(ifv), "fixture: clear of each other, the IFV driving (%.3f)" % _gap(ifv, atlas))
	check(Trips13.step_blocked(w, b1, atlas, atlas.uorder, 0.12), "the Atlas stands this tick instead of turning into the IFV")
	ifv.ufp = Vector2(6.0, 2.6)
	check(not Trips13.step_blocked(w, b1, atlas, atlas.uorder, 0.12), "and drives once the IFV is away")


## s2-dbg46 (A58): the turn on the spot at the staging point is a step too: it never swings the hull into a vehicle beside it. One on Hold is
## named and nothing moves; with the Hold lifted it makes way and the trip goes on.
func test_overlap_the_turn_at_the_staging_point_never_swings_into_a_hull() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var ifv := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	var tank := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_old_tank")
	w.step()
	_put(f.a, ifv, b1, Vector2(6.0, 2.6))
	w.submit(_send(f.a, ifv, f.b))
	w.run_ticks(3)
	var stop := Trips13.approach_point(w, int(f.pa), ifv)
	_put(f.a, ifv, b1, stop, 0.0)
	_put(f.a, tank, b1, stop + Vector2(0, Trips13._hull_half(ifv).y + Trips13._hull_half(tank).y + 0.1), 0.0)
	tank.uorder = {"type": "hold"}
	var turned := (ifv as Dictionary).duplicate()
	turned.ufacing = -PI * 0.5
	if not check(String(Network13Trip(w, int(ifv.id)).get("stage", "")) == "approach" and _gap(ifv, tank) > 0.0 and _gap(turned, tank) < 0.0, "fixture: at the staging point, clear now, not when turned"):
		return
	var at: Vector2 = tank.ufp
	var worst := INF
	for i in 120:
		w.step()
		worst = minf(worst, _gap(ifv, tank))
	check(worst >= 0.0, "it never swings into the tank on Hold (%.3f)" % worst)
	check(tank.ufp == at and String(Network13Trip(w, int(ifv.id)).get("reason", "")).contains(String(Trips13._def(tank).name)), "the tank stays and is named (%s)" % String(Network13Trip(w, int(ifv.id)).get("reason", "")))
	tank.erase("uorder")
	var r := _to_the_end(f, ifv, tank)
	check(bool(r.ended) and not Floor11.floor_of(f.b, ifv).is_empty(), "off Hold it makes way and the IFV gets to the other bunker (%s)" % String(Network13Trip(w, int(ifv.id)).get("reason", "")))
	check(float(r.worst) >= 0.0, "and they never touch (%.3f)" % float(r.worst))


## s2-dbg47 (B-319): how much deeper `u` and `v` overlap after one step of the world, split by who did it: [by u, by v] (0 or less). The units of a
## bunker move one after the other (Floor11.bunker_units), so the second one still stands at its old pose when the first has moved.
func _step_split(w: SimWorld, e: Dictionary, u: Dictionary, v: Dictionary) -> Array:
	var u0 := u.duplicate()
	var v0 := v.duplicate()
	w.step()
	if not u.has("ufp") or Floor11.floor_of(e, u) != Floor11.floor_of(e, v):
		return [0.0, 0.0]
	var ids: Array = Floor11.bunker_units(e).map(func(x): return int(x.id))
	var v_first: bool = ids.find(int(v.id)) < ids.find(int(u.id))
	var g0 := minf(0.0, _gap(u0, v0))
	var g1 := minf(0.0, _gap(u0, v) if v_first else _gap(u, v0))
	var g2 := minf(0.0, _gap(u, v))
	return [minf(0.0, g2 - g1 if v_first else g1 - g0), minf(0.0, g1 - g0 if v_first else g2 - g1)]


## s2-dbg47 (B-319, A58.moving): a carrier stands for a Leviathan that passes under the player's own move. The Leviathan's turn at its corner may
## swing its tail into the standing carrier (G12 movement); no step or turn of the carrier's own ever makes the overlap deeper, at the set-off
## either, and it gets into the link. 12 head starts of the Leviathan, so that the set-off meets it at different points of its way.
func test_overlap_a_carrier_setting_off_behind_a_passing_leviathan_never_goes_deeper() -> void:
	var stood := 0
	var swung := 0
	for k in 12:
		var f := _halls(8)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var b1: Dictionary = f.a.understrike_floors[0]
		var car := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_g13_carrier")
		var lev := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[2], "a_mb_leviathan")
		w.step()
		_put(f.a, car, b1, Vector2(5.6, 3.0), -PI * 0.5)
		_put(f.a, lev, b1, Vector2(9.5, 0.3 + 0.17 * k), PI * 0.5)
		lev.uorder = {"type": "hold"}
		if not check(_set_off(w, {"v": car, "from": f.a, "to": f.b}), "%d: the shipment starts" % k):
			return
		w.run_ticks(40)
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "bunker_unit_ids": [int(lev.id)], "order": "move",
			"floor_id": int(b1.id), "target_x": 15.0, "target_y": 9.5})
		var own := 0.0
		var its := 0.0
		var through := false
		for i in 900:
			var d := _step_split(w, f.a, car, lev)
			own = minf(own, float(d[0]))
			its = minf(its, float(d[1]))
			stood += 1 if String(Network13Trip(w, int(car.id)).get("reason", "")).contains("is passing") else 0
			if String(Network13Trip(w, int(car.id)).get("phase", "")) == "in_link":
				through = true
				break
		print("B319 %d: by the carrier %.5f, by the Leviathan %.3f" % [k, own, its])
		swung += 1 if its < -0.1 else 0
		check(own >= -Trips13.OVERLAP_EPS, "%d: no step of the carrier's own goes deeper into the Leviathan (%.4f)" % [k, own])
		check(through, "%d: it gets into the link once the way is clear (%s)" % [k, String(Network13Trip(w, int(car.id)).get("reason", ""))])
	check(stood > 0 and swung == 0, "it stood for the passing Leviathan (%d ticks), which never swings into it (%d runs)" % [stood, swung])


# ---------------------------------------------------------------- round 26 (s2-dbg48)
## B-328: a query asked from another thread while the sim steps never steers it. The thread asks about a second match that stands still (so it reads
## nothing that is written meanwhile), the first match steps: its hash is that of a match nobody asks beside, tick for tick. In that match a departure is
## shut in by a vehicle on Hold that is shifted a hair every 10 ticks, so its look searches anew and keeps the answer in the save (Trips13.SHUT) each time.
func test_b328_a_query_on_another_thread_never_steers_the_sim() -> void:
	var hashes := {}
	for ask in [false, true]:
		var still := _asked_match()
		var run := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
		if not check(not still.is_empty() and not run.is_empty(), "fixture"):
			return
		var w0: SimWorld = still.w
		var trip := {}
		for i in 600:   # until its look has a way to search: the trip in the link or at the portal
			w0.step()
			for t in w0.sys_state.network13.trips.values():
				if String(t.phase) in ["in_link", "at_portal"]:
					trip = t
			if not trip.is_empty():
				break
		check(not trip.is_empty(), "fixture: a trip the view may ask about")
		var hold: Dictionary = run.cars[0]
		hold.uorder = {"type": "hold"}
		check(_set_off(run.w, {"v": run.cars[1], "from": run.a, "to": run.to[1]}), "fixture: a departure behind one on Hold")
		var stop := [false]
		var asks := [0]
		var th := Thread.new()
		if ask:
			th.start(func():
				while not stop[0]:
					Trips13.emerge_block(w0, trip)
					asks[0] += 1)
		hashes[ask] = []
		for i in 600:
			if i % 10 == 0:
				hold.ufp += Vector2(0.001 if i % 20 == 0 else -0.001, 0.0)
			run.w.step()
			hashes[ask].append(run.w.state_hash())
		stop[0] = true
		if ask:
			th.wait_to_finish()
			check(Network13Trip(run.w, int(run.cars[1].id)).has("shut13"), "fixture: the shut-in departure keeps its answer")
			check(int(asks[0]) > 3, "fixture: the thread asked while the match ran (%d times)" % int(asks[0]))
	check(hashes[true] == hashes[false], "equal hashes at every step")


## A match with a Leviathan in the hall the arriving IFV comes out into, and one more IFV that waits to leave it.
func _asked_match() -> Dictionary:
	var f := _halls(4)
	if f.is_empty():
		return {}
	Understrike.park_practice_vehicle(f.w, f.a, f.a.understrike_floors[0], "a_mb_leviathan")
	var ifv := Understrike.park_practice_vehicle(f.w, f.b, f.b.understrike_floors[0], "ifv")
	f.w.step()
	f.w.submit(_send(f.b, ifv, f.a))
	return f


## B-328: no state of a query in a static: the statics of the G13 sim files are the ones listed here (content read once, and hooks only tests set).
func test_b328_no_static_query_state_in_the_g13_sim() -> void:
	var known := {"content13.gd": ["_units_cache", "_prod_cache", "_unlocks_cache"], "floor_types13.gd": ["_blocked_cache"],
		"freight13.gd": ["fake_trips"], "trips13.gd": ["job_event_spy"],
		"script13.gd": ["_data", "_pkgs", "_marks"],   # sign systems, locked languages, strokes: read from their files when the script loads, never written later
		"strike13.gd": ["_t"]}   # as content13.gd: whole at load, never written again
	var re := RegEx.create_from_string("(?m)^\\s*static\\s+var\\s+(\\w+)")
	var seen := 0
	for file in DirAccess.get_files_at("res://sim/systems"):
		if not file.ends_with(".gd") or not (file.ends_with("13.gd") or file.ends_with("_s4.gd") or file.ends_with("_s9.gd") or file.begins_with("understrike")):   # mag_*, yard*, grid* and far* end in 13.gd
			continue
		seen += 1
		for m in re.search_all(FileAccess.get_file_as_string("res://sim/systems/" + file)):
			check((known.get(file, []) as Array).has(m.get_string(1)), "%s: static var %s (query state goes down as an argument)" % [file, m.get_string(1)])
	check(seen >= 10, "the files were read (%d)" % seen)


## B-328: the bunker view asks the sim's query only while no step runs (MatchView.world_readable); meanwhile its last answer stands.
class BusyMatch:
	extends RefCounted
	signal world_events(events: Array)
	var _world: SimWorld = null
	var free := true
	func world_readable() -> bool:
		return free


func test_b328_the_bunker_view_asks_only_while_the_world_is_readable() -> void:
	for free in [true, false]:
		var f := _halls(4)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
		w.step()
		w.submit(_send(f.b, ifv, f.a))
		var v: Node2D = load("res://presentation/view/under_floor_view.gd").new()
		v.mv = BusyMatch.new()
		v.mv._world = w
		v.entrance_id = int(f.a.id)
		v.floor_index = 0
		v.mv.free = free
		var shown := 0
		var held := false
		for i in 900:
			w.step()
			v._update_ring(w)
			if not (v._entering as Array).is_empty():
				shown += 1
				if not held:   # shown once: with a step running the last answer stands
					held = true
					v.mv.free = false
					v._update_ring(w)
					check(not (v._entering as Array).is_empty(), "busy again: the last answer stands")
					v.mv.free = free
			if Network13Trip(w, int(ifv.id)).is_empty():
				break
		check((shown > 0) == free, "%s: %d frames show the vehicle coming out" % ["readable" if free else "a step runs", shown])
		v.free()


## B-328 (orch round26c.view_asks): at a speed that leaves no frame free the view asks at every hand-over (MatchView.world_events), so the picture of the
## vehicle coming out starts on its first tick, not some way out of the dark.
func test_b328_the_picture_starts_on_time_with_no_free_frame() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
	w.step()
	w.submit(_send(f.b, ifv, f.a))
	var v: Node2D = load("res://presentation/view/under_floor_view.gd").new()
	var m := BusyMatch.new()
	m._world = w
	v.open(m, 0, int(f.a.id), 0)
	m.free = false
	var shown := 0
	for i in 900:
		w.step()
		if i % 3 == 0:   # MatchView.THREAD_MAX_K steps a hand-over
			m.free = true
			m.world_events.emit([])
			m.free = false
		v._update_ring(w)
		shown += int(not (v._entering as Array).is_empty())
		if Network13Trip(w, int(ifv.id)).is_empty():
			break
	var ext := int(v._carry(ifv).ext)
	check(ext > 0 and shown >= ext, "the picture is drawn on all %d ticks before the sim lets the vehicle out: %d" % [ext, shown])
	v.free()


## s2-dbg51: a match whose sim thread lets the vehicle of `trip` out of its link in the middle of the view's frame (Trips13: trip.unit = {}).
class LettingOut:
	extends BusyMatch
	var trip := {}
	func world_readable() -> bool:
		if not trip.is_empty():
			trip.unit = {}
		return free


## s2-dbg51 (script errors "Invalid access to key 'id'" of the race run): the vehicle is read once a frame, so its picture stays whole that frame.
func test_dbg51_the_picture_stays_whole_when_a_step_lets_the_vehicle_out_meanwhile() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var ifv := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
	w.step()
	w.submit(_send(f.b, ifv, f.a))
	var v: Node2D = load("res://presentation/view/under_floor_view.gd").new()
	var m := LettingOut.new()
	m._world = w
	v.mv = m
	v.entrance_id = int(f.a.id)
	v.floor_index = 0
	var tested := false
	for i in 900:
		w.step()
		v._update_ring(w)
		var trip := Network13Trip(w, int(ifv.id))
		if trip.is_empty():
			break
		if (v._entering as Array).is_empty() or String(trip.phase) != "in_link":
			continue
		tested = true
		m.free = false
		m.trip = trip
		v._update_ring(w)
		m.trip = {}
		check((trip.unit as Dictionary).is_empty(), "fixture: let out in the middle of the frame")
		check((v._entering as Array).size() == 1, "its picture is still drawn this frame (%d)" % (v._entering as Array).size())
		for slot in v._entering:
			check(int((slot.unit as Dictionary).get("id", -1)) == int(ifv.id), "with the whole vehicle: %s" % str((slot.unit as Dictionary).keys()))
		break
	check(tested, "fixture: seen coming out of the ring")
	v.free()


const WEST := 100   # _ring_match: 100 + y is a portal in the west wall at y


## Portal `p` of `floor` moved from the north wall to the same place in the west wall.
func _turn_west(floor: Dictionary, p: int) -> void:
	var work: Dictionary = preload("res://sim/systems/understrike_works11.gd").find_work(floor, p)
	var swap := func(c): return Vector2i(c.y, c.x)
	for k in ["origin", "size"]:
		work[k] = swap.call(work[k])
	for k in ["cells", "doors"]:
		work[k] = (work[k] as Array).map(swap)


## B-325: bunker A with a portal at each x of `xs` on B1, each linked to a bunker of its own; `defs` drive to stand at the staging points `at` names (index
## into xs) and `to` is the portal each is sent through. {w, a, cars, to}, {} when the fixture cannot be built.
func _ring_match(xs: Array, defs: Array, at: Array, to: Array) -> Dictionary:
	var w := _world()
	w.factions[0].stock["fuel"] = 500
	var a := _bunker(w)
	if a.is_empty():
		return {}
	var f1: Dictionary = a.understrike_floors[0]
	for floor in a.understrike_floors:
		floor.vehicles = []
	var ports: Array = []
	var ends: Array = []
	for x in xs:
		var b := _bunker(w)
		if b.is_empty():
			return {}
		for floor in b.understrike_floors:
			floor.vehicles = []
		var p := Links13.build_portal_now(w, a, f1, x if x < WEST else x - WEST)
		if p < 0:
			return {}
		if x >= WEST:   # the same portal in the west wall
			_turn_west(f1, p)
		_link(w, p, Links13.build_portal_now(w, b, b.understrike_floors[0], 5))
		ports.append(p)
		ends.append(b)
	var cars: Array = []
	for i in defs.size():
		var u := Understrike.park_practice_vehicle(w, a, f1, defs[i])
		var bay := not u.is_empty()
		if not bay:   # no bay left on B1: from B2
			u = Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], defs[i])
			if u.is_empty():
				return {}
		w.step()
		var spot := Trips13.approach_point(w, int(ports[at[i]]), u)
		if not bay:
			_put(a, u, f1, spot, cars[0].ufacing)
			cars.append(u)
			continue
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(u.id)], "order": "move", "floor_id": int(f1.id),
			"target_x": spot.x, "target_y": spot.y})
		w.run_ticks(400)
		cars.append(u)
	preload("res://sim/systems/stock13.gd").put(w, a, "fuel", 100)
	return {"w": w, "a": a, "floor": f1, "cars": cars, "ports": ports, "to": to.map(func(k): return ends[k])}


## Runs the match until no trip is left: {done: ticks or -1, worst: how much deeper than before a hull ever got into another, gave: unit ids that gave way,
## unnamed: hall waits that name no vehicle, left}.
func _run_ring(f: Dictionary, limit := 4000) -> Dictionary:
	var w: SimWorld = f.w
	var r := {"done": -1, "worst": 0.0, "gave": {}, "unnamed": [], "left": []}
	var was := {}
	for i in limit:
		w.step()
		var on: Array = (f.floor.vehicles as Array).filter(func(v): return v.has("ufp") and not Trips13._aboard(w).has(int(v.id)))
		for x in on.size():
			for y in range(x + 1, on.size()):
				var key := "%d:%d" % [int(on[x].id), int(on[y].id)]
				var g := _gap(on[x], on[y])
				r.worst = minf(r.worst, g - minf(0.0, float(was.get(key, 0.0))))
				was[key] = g
		for t in w.sys_state.network13.trips.values():
			if t.has("yield13"):
				r.gave[int(t.unit_id)] = true
			if "another vehicle" in String(t.get("reason", "")):
				r.unnamed.append(t.reason)
		if i > 5 and w.sys_state.network13.trips.is_empty():
			r.done = i
			break
	r.left = w.sys_state.network13.trips.values().map(func(t): return [t.unit_id, t.phase, t.get("stage", ""), t.get("reason", "")])
	return r


## Each vehicle stands on Hold until it is sent itself, so none of them is moved out of the way before (an idle one makes way: _unblock).
func _send_ring(f: Dictionary) -> void:
	for u in f.cars:
		if not Trips13.is_carrier(u):   # one never makes way (A58); its freight job is no Send, so it would not replace the Hold
			u.uorder = {"type": "hold"}
	for i in f.cars.size():
		check(_set_off(f.w, {"v": f.cars[i], "from": f.a, "to": f.to[i]}), "%s: the send is taken" % String(f.cars[i].def))


## B-325: two departures, each at the staging point the other needs (reva40's twelve cases): both trips end, no hull goes deeper into another, and
## where they shut each other in exactly one gives way.
func test_b325_two_departures_in_each_others_way_both_leave() -> void:
	for xs in [[3, 9], [3, 8], [4, 9]]:
		for d in [["ifv", "ifv"], ["a_mb_atlas", "a_old_tank"], ["a_mb_atlas", "a_mb_atlas"], ["a_g13_carrier", "a_old_tank"]]:
			var tag := "%s %s" % [str(xs), str(d)]
			var f := _ring_match(xs, d, [1, 0], [0, 1])
			if not check(not f.is_empty(), "%s: fixture" % tag):
				continue
			_send_ring(f)
			var r := _run_ring(f)
			check(int(r.done) > 0, "%s: both trips end (left %s)" % [tag, str(r.left)])
			check(float(r.worst) > -0.01, "%s: no hull goes deeper into another (%.3f)" % [tag, float(r.worst)])
			check((r.gave as Dictionary).size() <= 1, "%s: at most one gives way (%s)" % [tag, str(r.gave.keys())])
			if d[1] == "a_mb_atlas" or d[0] == "a_g13_carrier":
				check_eq((r.gave as Dictionary).size(), 1, "%s: exactly one gives way" % tag)
			check_eq((r.unnamed as Array).slice(0, 1), [], "%s: the waiting line names the vehicle" % tag)


## B-325: a ring of three: each stands at the staging point the next one needs.
func test_b325_a_ring_of_three_ends() -> void:
	var f := _ring_match([WEST + 3, 3, 9], ["a_old_tank", "a_old_tank", "a_old_tank"], [0, 1, 2], [1, 2, 0])
	if not check(not f.is_empty(), "fixture: three portals and three tanks on one floor"):
		return
	print("RING3 at %s" % str(f.cars.map(func(u): return u.ufp)))
	_send_ring(f)
	var r := _run_ring(f, 6000)
	print("RING3 %s" % str(r))
	check_eq((r.gave as Dictionary).size(), 1, "exactly one gives way (%s)" % str(r.gave.keys()))
	check(int(r.done) > 0, "all three trips end (left %s)" % str(r.left))
	check(float(r.worst) > -0.01, "no hull goes deeper into another (%.3f)" % float(r.worst))


## B-325: saved and loaded while one gives way, and once more while it waits for the other: the match goes on tick for tick.
func test_b325_a_save_in_the_middle_of_giving_way() -> void:
	for moving in [true, false]:
		var f := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
		if not check(not f.is_empty(), "fixture"):
			return
		_send_ring(f)
		var w: SimWorld = f.w
		var hit := false
		for i in 600:
			w.step()
			for t in w.sys_state.network13.trips.values():
				if t.has("yield13") and Trips13._moving(Floor11.find_unit(f.a, int(t.unit_id))) == moving:
					hit = true
			if hit:
				break
		if not check(hit, "one %s" % ("is giving way" if moving else "has given way and waits")):
			continue
		var w2 := _reload(w)
		if not check(w2 != null, "saved and loaded"):
			continue
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the saved one")
		var same := true
		var done := false
		for i in 3000:
			w.step()
			w2.step()
			same = same and w.state_hash() == w2.state_hash()
			if w2.sys_state.network13.trips.is_empty():
				done = true
				break
		check(same, "equal hashes at every step after the load")
		check(done, "and both trips end")


## B-325: the one in the way is on Hold: it is named and never moved; off Hold the other goes on.
func test_b325_one_on_hold_is_named_not_moved() -> void:
	var f := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var u: Dictionary = f.cars[0]
	var v: Dictionary = f.cars[1]
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "bunker_unit_ids": [int(u.id)], "order": "hold", "floor_id": int(f.floor.id),
		"target_x": 0.0, "target_y": 0.0})
	w.step()
	var at: Vector2 = u.ufp
	check(_set_off(w, {"v": v, "from": f.a, "to": f.to[1]}), "the send is taken")
	w.run_ticks(600)
	check(u.ufp == at and Trips13.on_hold(u), "the one on Hold has not moved")
	var why := String(Network13Trip(w, int(v.id)).get("reason", ""))
	check(Trips13._unit_name(u) in why and why.begins_with("Waiting: "), "the wait names it ('%s')" % why)
	u.erase("uorder")
	var r := _run_ring(f)
	check(int(r.done) >= 0, "off Hold: the trip goes on and ends (left %s)" % str(r.left))


## B-324: a vehicle that never drove (no ufacing) counts as standing where the others see it: its first step does not swing into the next bay.
func test_b324_the_first_step_of_a_vehicle_that_never_drove() -> void:
	for x0 in [3, 8]:
		for d in [["a_mb_atlas", "a_g13_carrier"], ["a_mb_delver", "a_g13_carrier"], ["a_mb_ironclad", "a_g13_carrier"], ["a_mb_titan", "a_mb_atlas"]]:
			var tag := "x0 %d %s" % [x0, str(d)]
			var f := _halls(x0)
			if not check(not f.is_empty(), "%s: fixture" % tag):
				continue
			var w: SimWorld = f.w
			var b2: Dictionary = f.a.understrike_floors[1]
			b2.room = {"id": w._new_id(), "type": "workshop", "full13": "workshop", "remaining_ticks": 0}
			var u := Understrike.park_practice_vehicle(w, f.a, b2, d[0])
			var v := Understrike.park_practice_vehicle(w, f.a, b2, d[1])
			w.step()
			if not check(not u.is_empty() and not v.is_empty() and not u.has("ufacing"), "%s: both parked, the first has never driven" % tag):
				continue
			var was := _gap(u, v)
			var worst := INF
			check(was >= 0.0 and _set_off(w, {"v": u, "from": f.a, "to": f.b}), "%s: clear of each other, sent" % tag)
			for i in 1500:
				w.step()
				if Floor11.floor_of(f.a, u) != b2 or not u.has("ufp"):
					break
				worst = minf(worst, _gap(u, v))
			check(worst >= 0.0, "%s: never into the vehicle in the next bay (least gap %.3f)" % [tag, worst])
			check(Floor11.floor_of(f.a, u) != b2, "%s: and it leaves the floor" % tag)


## B-327: a raid on the floor of a vehicle that waits for its trip: it fires, and neither turns nor steps into the hull it waits for.
func test_b327_local_defence_keeps_a_waiting_vehicle_out_of_hulls() -> void:
	for c in [["a_mb_atlas", "a_old_tank", 9.5, 2.6, 0], ["a_g13_carrier", "a_mb_atlas", 8.5, -1.9, 0], ["a_mb_atlas", "a_old_tank", 9.5, 2.6, 16], ["a_g13_carrier", "a_mb_atlas", 8.5, -1.9, 16]]:
		var tag := "%s waits for %s, pressure %d" % [c[0], c[1], c[4]]
		var f := _halls(8)
		if not check(not f.is_empty(), "%s: fixture" % tag):
			continue
		var w: SimWorld = f.w
		var b1: Dictionary = f.a.understrike_floors[0]
		var t := Understrike.park_practice_vehicle(w, f.a, b1, c[1])
		var u := Understrike.park_practice_vehicle(w, f.a, b1, c[0])
		w.step()
		for kind in ["move", "hold"]:
			w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "bunker_unit_ids": [int(t.id)], "order": kind, "floor_id": int(b1.id), "target_x": c[2], "target_y": c[3]})
			w.run_ticks(160 if kind == "move" else 1)
		check(_set_off(w, {"v": u, "from": f.a, "to": f.b}), "%s: sent" % tag)
		w.run_ticks(60)
		check(not Network13Trip(w, int(u.id)).is_empty() and _gap(u, t) >= 0.0, "%s: it waits, clear of it" % tag)
		b1.raid = {"owner": 1, "strength": 3, "pressure": c[4], "approach": w.cell_of(f.a.pos), "opens_at": w.tick + 100000}
		var worst := INF
		var fired := false
		for i in 400:
			w.step()
			if Floor11.floor_of(f.a, u) != b1:
				break
			worst = minf(worst, _gap(u, t))
			fired = fired or int(u.get("ufire", -1)) >= 0
		check(worst >= 0.0, "%s: never into its hull (least gap %.3f)" % [tag, worst])
		if int(c[4]) == 16 and c[0] == "a_mb_atlas":   # the carrier stands out of reach of them
			check(fired, "%s: and it fires at the raiders in reach" % tag)


func _reload(w: SimWorld) -> SimWorld:
	var path := "user://test_b325_ring.sav"
	if not check_eq((load("res://sim/save_system.gd") as GDScript).save(w, path), "", "saved"):
		return null
	var loaded: SimWorld = (load("res://sim/save_system.gd") as GDScript).load(path)
	DirAccess.remove_absolute(path)
	return loaded


# ---------------------------------------------------------------- round 26b (s2-dbg49)
## B-332: Send is the player's newest order. A vehicle on Hold (or on a player's drive) that is sent and must queue keeps its trip; it does not end with
## "New orders given.", and an order given after the Send still ends it.
func test_b332_a_send_replaces_hold_also_when_it_must_queue() -> void:
	for kind in ["hold", "move"]:
		var f := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
		if not check(not f.is_empty(), "%s: fixture" % kind):
			return
		var w: SimWorld = f.w
		var wall: Dictionary = f.cars[0]
		var u: Dictionary = f.cars[1]
		var order := func(v, what, at): w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "bunker_unit_ids": [int(v.id)], "order": what,
			"floor_id": int(f.floor.id), "target_x": at.x, "target_y": at.y})
		order.call(wall, "hold", wall.ufp)
		order.call(u, kind, u.ufp + Vector2(0.0, 3.0))
		w.run_ticks(3)
		check_eq(String(u.get("uorder", {}).get("type", "")), kind, "%s: fixture: it is under the player's order" % kind)
		check(_set_off(w, {"v": u, "from": f.a, "to": f.to[1]}), "%s: the send is taken" % kind)
		var ended: Array = []
		for i in 60:
			w.step()
			for ev in w.events:
				if String(ev.get("type", "")) == "Network13TripEnded" or String(ev.get("name", "")) == "Network13TripEnded":
					ended.append(ev)
		var trip := Network13Trip(w, int(u.id))
		check(not trip.is_empty(), "%s: the trip stands 60 ticks after the send (%s)" % [kind, str(ended)])
		check(bool(trip.get("queued", false)), "%s: it is queued" % kind)
		check(not Trips13.on_hold(u), "%s: the Hold is gone" % kind)
		check(Trips13.on_hold(wall), "%s: the other one's Hold stands" % kind)
		order.call(u, "hold", u.ufp)
		w.run_ticks(3)
		check(Network13Trip(w, int(u.id)).is_empty() and Trips13.on_hold(u), "%s: a Hold given after the send ends the trip and stands" % kind)


## B-331: a search for a spot aside that found none is made again when the portal, the walls and doors, the lock or another floor of the bunker changed,
## not only when a vehicle on its floor moved.
func test_b331_the_search_aside_is_made_again_when_the_floor_changes() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var b2: Dictionary = f.a.understrike_floors[1]
	var v := Understrike.park_practice_vehicle(w, f.a, b1, "ifv")
	var u := Understrike.park_practice_vehicle(w, f.a, b1, "ifv")
	var x := Understrike.park_practice_vehicle(w, f.a, b2, "ifv")
	w.step()
	var pid: int = _sorted_ports(w, f.a)[0]
	var trip := {"id": 1}
	var asks := [0]
	var never := func(_room): asks[0] += 1; return v   # no spot will do
	var look := func(end: int) -> int:
		asks[0] = 0
		Trips13._unblock(w, trip, f.a, b1, v, u, end, never)
		var more := 0
		while trip.has(Trips13.ASIDE_NEXT) and more < 200:   # one search is spread over several looks: to its end
			Trips13._unblock(w, trip, f.a, b1, v, u, end, never)
			more += 1
		check(more < 200, "the search comes to an end")
		return asks[0]
	check(look.call(pid) > 0, "searched once")
	check_eq(look.call(pid), 0, "nothing changed: not again")
	b1.lockdown = true
	look.call(pid)
	b1.erase("lockdown")
	check(look.call(pid) > 0, "the lock changed: again")
	check_eq(look.call(pid), 0, "and once")
	var room: Dictionary = (b1.get("room", {}) as Dictionary).duplicate(true)
	b1.room = {"id": w._new_id(), "type": "storage", "full13": "storage", "remaining_ticks": 0}
	look.call(pid)
	b1.room = room
	check(look.call(pid) > 0, "the walls changed: again")
	x.ufp += Vector2(0.5, 0.0)
	check(look.call(pid) > 0, "a vehicle on another floor moved: again")
	check(look.call(_sorted_ports(w, f.b)[0]) > 0, "another portal: again")


## B-331: the memo does not stay on a vehicle whose step aside is over.
func test_b331_the_memo_goes_when_the_step_aside_ends() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var v := Understrike.park_practice_vehicle(w, f.a, b1, "ifv")
	w.step()
	var pid: int = _sorted_ports(w, f.a)[0]
	_put(f.a, v, b1, Links13.eye(w, pid) + Vector2(0.0, 2.0))
	v.aside_sig13 = [1]
	Trips13._send_clear(w, f.a, b1, v, pid)
	check(not (v.get("uorder", {}) as Dictionary).is_empty(), "sent clear")
	check(not v.has("aside_sig13"), "the memo is gone")
	v.aside_sig13 = [1]
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(f.a.id), "bunker_unit_ids": [int(v.id)], "order": "hold", "floor_id": int(b1.id),
		"target_x": 0.0, "target_y": 0.0})
	w.step()
	check(not v.has("aside_sig13"), "a player's order ends it too")


func _sorted_ports(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = w.sys_state.network13.portals.keys().filter(func(p): return int(w.sys_state.network13.portals[p].bunker) == int(e.id))
	out.sort()
	return out


## Round26b words: every line at the mouth and in the lane names the vehicle, whole sentence; of several the lowest id, whatever the floor's order.
func test_words_at_the_mouth_name_the_vehicle() -> void:
	var f := _halls(4)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.a.understrike_floors[0]
	var u := Understrike.park_practice_vehicle(w, f.a, b1, "ifv")
	var v := Understrike.park_practice_vehicle(w, f.a, b1, "a_old_tank")
	var x := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_atlas")   # moved to B1 below
	w.step()
	var pid: int = _sorted_ports(w, f.a)[0]
	var eye := Links13.eye(w, pid)
	var tank := Trips13._unit_name(v)
	var atlas := Trips13._unit_name(x)
	check(tank != atlas and tank != "" and int(v.id) < int(x.id), "fixture: two names, the tank has the lower id")
	_put(f.a, x, b1, eye)
	_put(f.a, v, b1, eye + Vector2(0.0, 0.5))
	b1.vehicles = [x, v, u]   # the higher id first
	var trip := {"id": 900001, "unit_id": int(u.id), "portal": pid, "phase": "to_portal", "unit": {}}
	var net: Dictionary = w.sys_state.network13
	check_eq(Trips13._lane_busy(w, b1, pid, u), "Waiting at the portal: the %s is standing in front of it." % tank, "lane, the tank stands (B-341)")
	check_eq(Trips13._mouth_out_busy(w, trip, u, b1), "Waiting: the %s is standing at the portal eye." % tank, "eye")
	for o in [x, v]:
		o.uorder = {"type": "move", "floor_id": int(b1.id), "target": Vector2(5, 5), "path": [], "phase": "plan"}
	check_eq(Trips13._mouth_out_busy(w, trip, u, b1), "Waiting: the %s is driving by the portal eye." % tank, "driving by")
	check_eq(Trips13._lane_busy(w, b1, pid, u), "Waiting at the portal: the %s is turning in front of it." % tank, "lane, it drives")
	for o in [x, v]:
		o.uorder.net13_clear = pid
	check_eq(Trips13._mouth_out_busy(w, trip, u, b1), "Waiting: the %s is driving clear of the portal eye." % tank, "driving clear")
	for o in [x, v]:
		o.erase("uorder")
	var link: Dictionary = net.links[net.links.keys()[0]]
	link.bore = {"borer": int(x.id)}
	check_eq(Trips13._lane_busy(w, b1, pid, u), "Waiting at the portal: the %s is working at the mouth." % atlas, "borer, seen from the link")
	_put(f.a, v, b1, eye + Vector2(0.0, 9.0))
	check_eq(Trips13._mouth_out_busy(w, trip, u, b1), "Waiting: the %s is working at the mouth." % atlas, "borer, seen from the hall")
	link.erase("bore")
	net.trips[900000] = {"id": 900000, "unit_id": int(v.id), "portal": pid, "phase": "to_bay", "unit": {}, "emerge": {"at": w.tick, "portal": pid}}
	check_eq(Trips13._mouth_out_busy(w, trip, u, b1), "Waiting: the %s is coming out of the portal." % tank, "coming out")
	check_eq(Trips13._mouth_busy(w, trip, pid), "Waiting at the portal: the %s is in the mouth." % tank, "in the mouth")
	for line in ["the %s is standing in front of it." % tank, "the %s is in the mouth." % tank, "another vehicle is in the mouth.", "a vehicle is turning in front of it.", "the %s goes first across the hall." % atlas]:
		check(Trips13._traffic("Waiting at the portal: " + line), "known as traffic at the eye, an older save's words too: %s" % line)
	check(not Trips13._traffic("Waiting: the %s is working at the mouth." % atlas), "not the line of one in the hall")
	check_eq(Trips13._hall_line(v, false, false), "Waiting: the %s is driving across the hall." % tank, "hall, driving")
	check_eq(Trips13._hall_line(v, true, true), "Waiting at the portal: the %s goes first across the hall." % tank, "hall, first")


## s2-dbg49: the shortcut in _hull_room (GAP_AXIS) changes no result: against the plain least gap over every pose, 3000 drives past 1 to 5 hulls.
func test_the_hull_shortcut_changes_no_result() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	var defs := ["ifv", "a_old_tank", "a_mb_atlas", "a_g13_carrier", "a_mb_leviathan"]
	var differ := 0
	for n in 3000:
		var unit := {"id": 1, "def": defs[rng.randi() % 5], "ufacing": rng.randf_range(-4.0, 4.0)}
		var still: Array = []
		for k in rng.randi_range(1, 5):
			still.append({"id": k + 2, "def": defs[rng.randi() % 5], "ufacing": rng.randf_range(-4.0, 4.0), "ufp": Vector2(rng.randf_range(0, 14), rng.randf_range(-6, 14))})
		var pts: Array = []
		for k in rng.randi_range(1, 5):
			pts.append(Vector2(rng.randf_range(0, 14), rng.randf_range(-6, 14)))
		if Trips13._hull_room(pts, still, unit) != _plain_hull_room(pts, still, unit):
			differ += 1
	check_eq(differ, 0, "the same least gap, to the last bit")


func _plain_hull_room(pts: Array, still: Array, unit: Dictionary) -> float:
	var room := INF
	var half := Trips13._hull_half(unit)
	for v in still:
		var vh := Trips13._hull_half(v)
		for i in maxi(1, pts.size() - 1):
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[mini(i + 1, pts.size() - 1)]
			if Geometry2D.get_closest_point_to_segment(v.ufp, p, q).distance_to(v.ufp) > vh.length() + half.length() + 1.0:
				continue
			var face := (q - p).angle() if p.distance_to(q) > 0.001 else float(unit.ufacing)
			var steps := maxi(1, ceili(p.distance_to(q) / Trips13.HULL_STEP))
			for k in steps + 1:
				room = minf(room, Trips13._box_gap(p.lerp(q, float(k) / float(steps)), face, half, v.ufp, float(v.ufacing), vh))
	return room


## B-325: two vehicles of a ring never give way to each other: when the one let through first gives way after all, the other goes on.
func test_b325_never_both_give_way_to_each_other() -> void:
	var f := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
	if not check(not f.is_empty(), "fixture"):
		return
	_send_ring(f)
	var w: SimWorld = f.w
	var one := {}
	for i in 100:
		w.step()
		for t in w.sys_state.network13.trips.values():
			if t.has("yield13"):
				one = t
		if not one.is_empty():
			break
	if not check(not one.is_empty(), "fixture: one gives way"):
		return
	var two: Dictionary = w.sys_state.network13.trips[int(one.yield13)]
	check(Trips13._give_way(w, two, one, [two, one]), "the other gives way after all")
	check(int(two.get("yield13", -1)) == int(one.id) and not one.has("yield13"), "only the last one still gives way")
	check(int(_run_ring(f).done) > 0, "and both trips end")


## s2-dbg51 (B-325, mutant N325yields): while the one that gave way lets the other go first it says for whom, at every look, until the other has left the hall.
func test_dbg51_one_that_gave_way_says_for_whom_until_the_other_has_left() -> void:
	var f := _ring_match([3, 9], ["a_mb_atlas", "a_mb_atlas"], [1, 0], [0, 1])
	if not check(not f.is_empty(), "fixture"):
		return
	_send_ring(f)
	var w: SimWorld = f.w
	var ticks := 0
	var wrong := {}
	for i in 4000:
		w.step()
		for t in w.sys_state.network13.trips.values():
			if not t.has(Trips13.YIELD):
				continue
			var u := Floor11.find_unit(f.a, int(t.unit_id))
			var o: Dictionary = w.sys_state.network13.trips.get(int(t[Trips13.YIELD]), {})
			if u.is_empty() or o.is_empty() or o.has("entered") or not String(o.phase) in ["to_portal", "at_portal"]:
				continue
			ticks += 1
			if String(t.reason) != Trips13.WAIT_WAY_HALL % Trips13._unit_name(Trips13._trip_unit(w, o)):
				wrong[String(t.reason)] = int(wrong.get(String(t.reason), 0)) + 1
		if w.sys_state.network13.trips.is_empty():
			break
	check(ticks > 3 * Trips13.HALL_RECHECK, "fixture: it waited for some looks (%d ticks)" % ticks)
	check_eq(wrong, {}, "it names the one it lets go first")
	check(w.sys_state.network13.trips.is_empty(), "both trips end")


## s2-dbg51 (B-329, mutant N329): a vehicle that waits behind a borer at work for a portal whose link is gone learns it from where it stands, while the new
## link is still being bored, not when the bore is done.
func test_dbg51_a_trip_whose_link_is_gone_ends_while_the_borer_still_works() -> void:
	var n = load("res://tests/test_net_flow13.gd").new()
	var s: Dictionary = n._world(3)
	if not check_eq((s.bunkers as Array).size(), 3, "three bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var c: Dictionary = s.bunkers[2]
	if n._connect_open(w, a, b) < 0:
		check(false, "fixture: an open link")
		return
	var heading: Dictionary = n._send(w, a, 2, b)
	w.destroy(int(b.id), "test", 1)
	n._run(w, 40)
	var lev: Dictionary = a.understrike_floors[0].vehicles[0]
	n.do_cmd(w, 0, n._cmd("network13_connect", a, {"portal_id": int(a.portal), "to_portal_id": int(c.portal), "vehicle_id": int(lev.id)}))
	var link := func(): return w.sys_state.network13.links.get(int(w.sys_state.network13.portals[int(a.portal)].link), {})
	check_eq(String(link.call().get("state", "")), "boring", "fixture: the new link is being bored")
	n._run(w, 6000, func(): return not w.sys_state.network13.trips.has(int(heading.get("tid", -1))) or String(link.call().get("state", "")) != "boring")
	check(not w.sys_state.network13.trips.has(int(heading.get("tid", -1))), "the trip has ended")
	check_eq(String(link.call().get("state", "")), "boring", "while the borer still works")


## s2-dbg51 (mutant Mfinal): on a carrier's last tiles to the eye an idle vehicle comes to rest on them: it is sent out of the lane, the carrier goes in.
func test_dbg51_an_idle_vehicle_on_the_last_tiles_of_a_carrier_makes_way() -> void:
	for def in [preload("res://sim/systems/freight13.gd").CARRIER, "ifv"]:
		var f := _halls(8)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var b1: Dictionary = f.a.understrike_floors[0]
		var c := Understrike.park_practice_vehicle(w, f.a, b1, def)
		var idle := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_old_tank")
		w.step()
		if not check(_set_off(w, {"v": c, "from": f.a, "to": f.b}), "fixture: it sets off"):
			return
		var put := -1
		for i in 3000:
			w.step()
			var t := Network13Trip(w, int(c.id))
			if t.is_empty() or t.has("entered") or String(t.phase) == "in_link":
				break
			if put < 0 and String(t.get("stage", "")) == "final" and Trips13._moving(c):
				put = i
				_put(f.a, idle, b1, Links13.eye(w, int(f.pa)), PI * 0.5)
		var trip := Network13Trip(w, int(c.id))
		check(put >= 0, "%s: fixture: put on its last tiles" % def)
		check(trip.has("entered") or String(trip.get("phase", "")) == "in_link", "%s: it goes into the link (%s)" % [def, str([trip.get("phase"), trip.get("stage"), trip.get("reason")])])
