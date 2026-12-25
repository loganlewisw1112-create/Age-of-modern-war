extends "res://tests/test_base.gd"
## s2-dbg52 (B-341, B-342, orch s2.jam_rule): on a floor nobody who wants to move waits for ever. Random player orders over many seeds (Send, Hold,
## un-Hold, Stop, Cancel, Move, Ship, a floor off and on, a tunnel cut), then every Hold is lifted and no order follows: every trip and every drive ends,
## nobody stands without progress longer than Trips13's limit, no hull drives into another, none jumps, none is lost or doubled.
## More seeds than the suite's: --only=test_jam13::test_random_orders -- --from=N --n=N [--log=1]
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Jam13 = preload("res://sim/systems/jam13.gd")
const Stock = preload("res://sim/systems/stock13.gd")
const DEFS := ["ifv", "a_old_tank", "a_mb_atlas", "a_g13_carrier", "a_mb_leviathan", "a_mb_striker", "a_mb_delver", "a_mb_badger"]
const CHAOS := 1800         # ticks of random orders
const EVERY := 36           # ticks between two of them
const STAND_MAX := 900      # s2.jam_rule: ticks one that wants to move may stand
const END_MAX := 14000      # ticks after the last order until all is still
const SUITE_SEEDS := [5, 8, 12, 42]   # 5: the practice match; 8, 12, 42: the jam rule serves (8: two side by side; 12: one queued for a full floor)

var rng := RandomNumberGenerator.new()


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


func _gap(u: Dictionary, v: Dictionary) -> float:
	return Trips13._box_gap(u.ufp, float(u.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(u), v.ufp,
		float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v))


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


func _pick(a: Array) -> Variant:
	return a[rng.randi_range(0, a.size() - 1)]


## 2 to 4 bunkers in a chain or round a hub, portals at random columns, small and full floors; every fifth seed: the slice 2 practice match.
func _site(seed_: int) -> Dictionary:
	if seed_ % 5 == 0:
		var c := SimWorld.default_config()
		c.sides[1].faction = "machine"
		c.sides[1].ai = true
		c.network13 = true
		c.practice13 = true
		c.practice13_s2 = true
		var pw := SimWorld.new_match(c)
		var ks: Array = pw.sys_state.network13.bunkers.keys()
		ks.sort()
		return {"w": pw, "bs": ks.map(func(k): return pw.entities[int(k)]), "practice": true}
	var w := _world()
	w.factions[0].stock["fuel"] = 5000
	var bs: Array = []
	for i in rng.randi_range(2, 4):
		var b := _bunker(w)
		if b.is_empty():
			return {}
		for floor in b.understrike_floors:
			floor.vehicles = []
		bs.append(b)
	var joins := [[0, 1], [0, 2], [1, 3]].slice(0, bs.size() - 1)
	var used := {}
	for j in joins:
		var ends: Array = []
		for k in j:
			var pid := -1
			for tries in 12:
				var f := rng.randi_range(0, 1)
				var x: int = _pick([3, 5, 7, 8, 9])
				if (used.get([k, f], []) as Array).any(func(u): return absi(u - x) < 5):
					continue
				pid = Links13.build_portal_now(w, bs[k], bs[k].understrike_floors[f], x)
				if pid >= 0:
					used[[k, f]] = (used.get([k, f], []) as Array) + [x]
					break
			ends.append(pid)
		if ends.has(-1):
			return {}
		_link(w, ends[0], ends[1])
	for b in bs:
		if rng.randf() < 0.35:
			var type: String = _pick(["workshop", "storage"])
			b.understrike_floors[1].room = {"id": w._new_id(), "type": type, "full13": type, "remaining_ticks": 0}
		Stock.put(w, b, "fuel", 200)
	return {"w": w, "bs": bs}


func _home(bs: Array, id: int) -> Dictionary:
	for b in bs:
		if not Floor11.find_unit(b, id).is_empty():
			return b
	return {}


func _give(w: SimWorld, c: Dictionary) -> bool:
	if c.is_empty() or w.preview_command(c) != "":
		return false
	w.submit(c)
	return true


func _floor_order(b: Dictionary, id: int, order: String, floor_id := -1, at := Vector2.ZERO) -> Dictionary:
	var c := {"type": "understrike_order", "issuer": 0, "building_id": int(b.id), "bunker_unit_ids": [id], "order": order}
	if order == "move":
		c.merge({"floor_id": floor_id, "target_x": at.x, "target_y": at.y})
	return c


## One random player order.
func _random_order(w: SimWorld, bs: Array, ids: Array) -> Dictionary:
	var r := rng.randf()
	var id: int = _pick(ids)
	var b := _home(bs, id)
	if r < 0.10:
		return {"type": "network13_ship", "issuer": 0, "building_id": int(_pick(bs).id), "to_bunker": int(_pick(bs).id), "key": "fuel", "pallets": rng.randi_range(1, 4)}
	if r > 0.985:
		var lid: int = _pick(w.sys_state.network13.links.keys())
		if not w.sys_state.network13.links[lid].has("cut") and String(w.sys_state.network13.links[lid].state) == "open":
			Links13.cut(w, lid, "raid")
		return {}
	if b.is_empty():
		return {}
	var v := Floor11.find_unit(b, id)
	var floors: Array = b.understrike_floors.slice(0, 2)
	if r < 0.56:
		return _send(b, v, _pick(bs))
	if r < 0.64:
		var t: Dictionary = SimWorld.Network13.trip_of(w, id)
		return {} if t.is_empty() else {"type": "network13_cancel_trip", "issuer": 0, "building_id": int(b.id), "trip_id": int(t.id)}
	if r < 0.74:
		return _floor_order(b, id, "hold")
	if r < 0.82:
		return _floor_order(b, id, "stop")
	if r < 0.96:
		var f: Dictionary = _pick(floors)
		return _floor_order(b, id, "move", int(f.id), _pick(Floor11.bay_points(f)) if rng.randf() < 0.5 and not Floor11.bay_points(f).is_empty() else Vector2(rng.randf_range(3.0, 12.0), rng.randf_range(1.5, 7.5)))
	return {"type": "network13_floor_switch", "issuer": 0, "building_id": int(b.id), "floor_id": int(_pick(floors).id)}


## True for a vehicle on a floor that wants to be somewhere else: on a trip, under a drive, or waiting for a bay (G13's or the player's order).
func _wants(w: SimWorld, v: Dictionary) -> bool:
	return not SimWorld.Network13.trip_of(w, int(v.id)).is_empty() or String(v.get("uorder", {}).get("type", "")) in ["move", "attack_move"]


## True for a vehicle the player sent to a floor of its bunker whose bays are all taken (counted here, not read from the sim's words), when its line says so and
## names a vehicle that stands there: the one wait s2.jam_rule allows with no Hold.
func _waits_full(w: SimWorld, bs: Array, v: Dictionary) -> bool:
	var o: Dictionary = v.get("uorder", {})
	if String(o.get("phase", "")) != "lift":
		return false
	for b in bs:
		for f in b.understrike_floors:
			if int(f.id) == int(o.floor_id):
				var used := Floor11.reserved_bays(f)
				for u in f.get("vehicles", []):
					used += Trips13._bays(u)
				var why := String(o.get("wait13", ""))
				return used >= Floor11.vehicle_capacity(f) and why.begins_with("Waiting: no free bay on B") \
					and (f.get("vehicles", []) as Array).any(func(u): return why.contains(Trips13._unit_name(u)))
	return false


func _show(w: SimWorld, bs: Array) -> void:
	for t in w.sys_state.network13.trips.values():
		var u := Trips13._trip_unit(w, t)
		print("      #%d u%d %s job%d portal %d %s/%s q%s '%s' y%s h%s keys %s at %s" % [t.id, t.unit_id, u.get("def", "?"), int(t.get("job", -9)), t.portal, t.phase, t.get("stage", ""), t.get("queued", false),
			t.get("reason", ""), t.get("yield13", "-"), t.get("hull13", "-"), str(t.keys().slice(18)), str(u.get("ufp"))])
	for b in bs:
		var tr: Dictionary = b.get("understrike_transfer", {})
		if not tr.is_empty() or b.has("understrike_transfer_queue"):
			print("      b%d lift %s queue %s" % [b.id, str(tr), str(b.get("understrike_transfer_queue", []))])
		for f in b.understrike_floors:
			for v in f.get("vehicles", []):
				print("      b%d f%d %s u%d %s %s face %.2f ord %s why '%s'" % [b.id, f.id, f.get("room", {}).get("full13", ""), v.id, v.def, str(v.get("ufp")), float(v.get("ufacing", -9)), str(v.get("uorder", {})).left(260), v.get(Trips13.PARK_WHY, "")])


## One seed: {err: [what broke], stand: the longest stand of one that wanted to move after the last order, end: ticks from the last order until all was still, ms...}.
func _run_seed(seed_: int, log_ := false) -> Dictionary:
	rng.seed = seed_
	var s: Dictionary = {}
	for tries in 20:
		s = _site(seed_)
		if not s.is_empty():
			break
	if s.is_empty():
		return {"err": ["no site"]}
	var w: SimWorld = s.w
	var bs: Array = s.bs
	var ids: Array = []
	if not s.has("practice"):
		var nv := rng.randi_range(2, 12)
		for i in nv:
			var b: Dictionary = _pick(bs)
			var u := Understrike.park_practice_vehicle(w, b, _pick(b.understrike_floors.slice(0, 3)), "a_g13_carrier" if i == 0 else _pick(DEFS))
			if not u.is_empty():
				ids.append(int(u.id))
	w.step()
	if s.has("practice"):
		for b in bs:
			for f in b.understrike_floors:
				for v in f.get("vehicles", []):
					ids.append(int(v.id))
		ids.sort()
	if ids.is_empty():
		return {"err": []}
	var out := {"err": [], "stand": 0, "who": "", "end": -1, "nv": ids.size(), "nb": bs.size(), "orders": 0, "worst_ms": 0, "ms": 0, "bay": 0}
	var was := {}     # unit id -> [ufp, ufacing, floor id]
	var since := {}   # unit id -> tick it last got on
	var sig := {}
	var orders: Array = []
	var last := w.tick
	for i in CHAOS + END_MAX:
		if i < CHAOS and i % EVERY == 0:
			var c := {}
			for tries in 6:   # until one is taken
				c = _random_order(w, bs, ids)
				if _give(w, c):
					break
				c = {}
			if not c.is_empty():
				out.orders += 1
				orders.append("%d %s %s" % [w.tick, String(c.type).trim_prefix("network13_").trim_prefix("understrike_"), str([c.get("order", ""), c.get("vehicle_id", c.get("bunker_unit_ids", c.get("trip_id", ""))), c.get("to_bunker", ""), c.get("floor_id", ""), c.get("target_x", ""), c.get("target_y", "")])])
		if i == CHAOS:
			for l in w.sys_state.network13.links.values():   # and the tunnels that were cut are dug free
				if l.has("cut"):
					l.erase("cut")
					l.state = "open"
			for b in bs:
				for f in b.understrike_floors:
					if bool(f.get("off13", false)) or f.get("room", {}).has("off13"):
						_give(w, {"type": "network13_floor_switch", "issuer": 0, "building_id": int(b.id), "floor_id": int(f.id)})
					for v in f.get("vehicles", []):
						if Trips13.on_hold(v):
							_give(w, _floor_order(b, int(v.id), "stop"))
						elif rng.randf() < 0.6:   # and most are sent once more, all at once
							_give(w, _send(b, v, _pick(bs)))
			last = w.tick
		var t0 := Time.get_ticks_usec()
		w.step()
		var ms := (Time.get_ticks_usec() - t0) / 1000
		out.ms += ms
		out.worst_ms = maxi(int(out.worst_ms), ms)
		if ms > 300 and _arg("slow", 0) == 1:
			print("   SLOW tick %d %d ms" % [w.tick, ms])
		_look(w, bs, ids, was, out)
		if i >= CHAOS and i % 10 == 0:
			if _settled(w, bs, since, sig, out):
				out.end = w.tick - last
				break
			if int(out.stand) > STAND_MAX * 2:
				break
	if int(out.stand) > STAND_MAX:
		out.err.append("stood %d ticks: %s" % [out.stand, out.who])
	if int(out.end) < 0:
		out.err.append("not ended after %d ticks" % (w.tick - last))
	if log_ and not (out.err as Array).is_empty():
		_show(w, bs)
		print("      orders %s" % str(orders))
	return out


## A line that says somebody drives, turns or passes is true: one of that name does (its words may be 60 ticks old: a wait looks again every 5 to 20).
func _true_words(w: SimWorld, bs: Array, out: Dictionary) -> void:
	var lines := {}
	var busy := {}
	for t in w.sys_state.network13.trips.values():
		if Trips13._trip_unit(w, t).is_empty():
			continue
		lines["trip %d" % int(t.id)] = String(t.get("reason", ""))
		if t.has("pend") or t.has("kneel") or t.has("stop") or t.has("entered") or String(t.get("stage", "")) == "turn" or String(t.phase) == "in_link":
			busy[Trips13._unit_name(Trips13._trip_unit(w, t))] = true
	for b in bs:
		for f in b.understrike_floors:
			for v in f.get("vehicles", []):
				lines["unit %d" % int(v.id)] = String(v.get("uorder", {}).get("wait13", ""))
				if w.tick - int(out.got_on.get(int(v.id), -999)) <= 5:
					busy[Trips13._unit_name(v)] = true
	for k in lines:
		var why: String = lines[k]
		var says := [" is turning in front of it", " is driving ", " is passing"].any(func(p): return why.contains(p))
		if not says or busy.keys().any(func(n): return why.contains(n)):
			out.lies.erase(k)
			continue
		out.lies[k] = int(out.lies.get(k, 0)) + 1
		if int(out.lies[k]) == 60 and out.err.size() < 6:
			out.err.append("tick %d: untrue for 60 ticks: %s" % [w.tick, why])


## The checks of one tick: hulls, jumps, count, words.
func _look(w: SimWorld, bs: Array, ids: Array, was: Dictionary, out: Dictionary) -> void:
	if not out.has("lies"):
		out.lies = {}
		out.got_on = {}
	_true_words(w, bs, out)
	var aboard := Trips13._aboard(w)
	var n := 0
	for b in bs:
		for floor in b.understrike_floors:
			var on: Array = (floor.get("vehicles", []) as Array).filter(func(v): return v.has("ufp") and not aboard.has(int(v.id)))
			n += (floor.get("vehicles", []) as Array).size()
			for x in on:
				var p: Array = was.get(int(x.id), [])
				if p.is_empty() or p[2] != int(floor.id) or (p[0] == x.ufp and p[1] == x.get("ufacing")):
					continue
				var far := (p[0] as Vector2).distance_to(x.ufp)
				if far > float(Trips13._def(x).get("speed", 2.0)) * SimWorld.DT * 2.0 + 0.01 and out.err.size() < 6:
					out.err.append("tick %d: %s u%d jumped %.2f" % [w.tick, x.def, x.id, far])
				for y in on:   # s2-dbg53: whatever order moves it, and one that drives itself too: a step of its own never makes an overlap deeper
					if is_same(x, y):
						continue
					var g := _gap(x, y)
					if g > -0.05:
						continue
					var ghost: Dictionary = x.duplicate()
					ghost.ufp = p[0]
					if p[1] != null:
						ghost.ufacing = p[1]
					if g - minf(0.0, _gap(ghost, y)) < -0.01 and out.err.size() < 6:
						out.err.append("tick %d: %s u%d at %s drove %.2f into %s u%d (%s order, that one %s)" % [w.tick, x.def, x.id, str(x.ufp), g, y.def, y.id,
							"G13" if Trips13.g13_drive(x.get("uorder", {})) else "plain", "drives" if (was.get(int(y.id), [y.ufp]) as Array)[0] != y.ufp else "stands"])
			for x in floor.get("vehicles", []):
				if aboard.has(int(x.id)):
					was.erase(int(x.id))   # it steps off elsewhere
			for x in on:
				if (was.get(int(x.id), []) as Array).slice(0, 3) != [x.ufp, x.get("ufacing"), int(floor.id)]:
					out["got_on"][int(x.id)] = w.tick
				was[int(x.id)] = [x.ufp, x.get("ufacing"), int(floor.id)]
		n += (b.get("understrike_lift", {}).get("units", []) as Array).size()
	for t in w.sys_state.network13.trips.values():
		if not (t.get("unit", {}) as Dictionary).is_empty():
			n += 1
	if w.tick % 5 == 0:
		var errs: Array = SimWorld.Network13.count_check(w)
		for e in errs:
			if String(e).contains("bays of parked"):
				out.bay += 1
				if _arg("bays", 0) == 1 and String(e) != String(out.get("bay_last", "")):
					out.bay_last = String(e)
					print("   BAY tick %d %s" % [w.tick, e])
			elif out.err.size() < 6:
				out.err.append("tick %d: %s" % [w.tick, e])


## True when no trip is left and nobody wants to move; notes the longest stand.
func _settled(w: SimWorld, bs: Array, since: Dictionary, sig: Dictionary, out: Dictionary) -> bool:
	var still := true
	var seen: Array = []
	for t in w.sys_state.network13.trips.values():
		seen.append([int(t.unit_id), Trips13._trip_unit(w, t), t])
	for b in bs:
		for f in b.understrike_floors:
			for v in f.get("vehicles", []):
				if _wants(w, v) and not seen.any(func(e): return e[0] == int(v.id)):
					seen.append([int(v.id), v, {}])
	for e in seen:
		var v: Dictionary = e[1]
		if (e[2] as Dictionary).is_empty() and _waits_full(w, bs, v):
			out.full = int(out.get("full", 0)) + 1
			since[e[0]] = w.tick   # s2-dbg53: the wait the rule allows is no part of the next one's length (the floor has a bay again, or a rider needs its spot)
			continue
		still = false
		var now := [v.get("ufp"), v.get("ufacing"), v.get("ufloor"), e[2].get("phase", ""), e[2].get("pos", 0), e[2].get("portal", 0), e[2].get("leg13", "")]
		if sig.get(e[0], []) != now:
			sig[e[0]] = now
			since[e[0]] = w.tick
		var stood := w.tick - int(since[e[0]]) if String(e[2].get("phase", "")) != "held" else 0   # held: a cut tunnel, the trip waits its set time there
		if stood > int(out.stand):
			out.stand = stood
			out.who = "%s u%d %s '%s'" % [v.get("def", "?"), e[0], e[2].get("phase", "order"), String(e[2].get("reason", v.get("uorder", {}).get("wait13", "")))]
	return still


func _arg(name_: String, d: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name_):
			return int(a.get_slice("=", 1))
	return d


func test_random_orders() -> void:
	var from := _arg("from", 0)
	var seeds: Array = range(from, from + _arg("n", 1)) if from > 0 else SUITE_SEEDS
	for k in seeds:
		var r := _run_seed(k, _arg("log", 0) == 1)
		print("JAM seed %d nb %d nv %d orders %d end %d stand %d bay %d full %d ms %d worst %d | %s | %s" % [k, r.get("nb", 0), r.get("nv", 0), r.get("orders", 0), r.get("end", -1), r.get("stand", -1),
			r.get("bay", 0), r.get("full", 0), r.get("ms", 0), r.get("worst_ms", 0), "OK" if (r.err as Array).is_empty() else "BAD " + str(r.err), r.get("who", "")])
		check_eq(r.err, [], "seed %d" % k)


## Steps until no trip is left and nobody drives (at most `limit`): {end: the ticks (-1: never), stand, who, err}.
func _until_still(w: SimWorld, bs: Array, limit: int) -> Dictionary:
	var out := {"err": [], "stand": 0, "who": "", "end": -1, "bay": 0}
	var ids: Array = []
	var was := {}
	var since := {}
	var sig := {}
	var from := w.tick
	while w.tick - from < limit:
		w.step()
		_look(w, bs, ids, was, out)
		if _settled(w, bs, since, sig, out):
			out.end = w.tick - from
			break
		if int(out.stand) > STAND_MAX * 2:
			break
	return out


## B-341: an arrival comes out on a floor where a carrier the player held and then stopped in the portal's lane has only G13's drive to its bay, and a Leviathan that
## was never ordered stands on its way. HEAD: both stood for ever (column 3), the arrival's line said the carrier was turning.
func test_b341_a_stopped_carrier_and_a_parked_leviathan() -> void:
	for x0 in [3, 5, 8]:
		var f := _halls(x0)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var c := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "a_g13_carrier")
		var i := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "ifv")
		var l := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_mb_leviathan")
		w.step()
		check(_give(w, _send(f.b, c, f.a)), "the carrier is sent")
		while w.tick < 3000 and (String(SimWorld.Network13.trip_of(w, int(c.id)).get("phase", "")) != "to_bay" or SimWorld.Network13.trip_of(w, int(c.id)).has("pend")):
			w.step()
		w.run_ticks(20)
		check(_give(w, _floor_order(f.a, int(c.id), "hold")), "held in the lane")
		w.run_ticks(20)
		check(_give(w, _send(f.b, i, f.a)), "the IFV is sent")
		w.run_ticks(200)
		check(_give(w, _floor_order(f.a, int(c.id), "stop")), "stopped")
		var r := _until_still(w, [f.a, f.b], 4000)
		print("  B-341 column %d: still after %d ticks, longest stand %d (%s), carrier at %s, Leviathan at %s" % [x0, r.end, r.stand, r.who, str(c.get("ufp")), str(l.get("ufp"))])
		check(int(r.end) > 0 and int(r.stand) <= STAND_MAX, "column %d: both get on (%s)" % [x0, str(r)])
		check_eq(r.err, [], "column %d: no hull into another" % x0)
		check((f.a.understrike_floors as Array).any(func(fl): return (fl.vehicles as Array).has(i)), "column %d: the IFV is in A" % x0)


## B-342: a ring through the lift: the Atlas in the cabin cannot step off for a second Atlas on the landing, that one waits for a Striker, the Striker for the first
## one's drive from the landing. HEAD: they stood for ever.
func test_b342_a_ring_through_the_lift_ends() -> void:
	for d in [["a_mb_atlas", "a_mb_atlas", "a_mb_striker"], ["a_mb_atlas", "a_g13_carrier", "a_mb_striker"], ["ifv", "a_mb_atlas", "a_old_tank"]]:
		var f := _halls(3)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		var rider := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], d[0])
		var on := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], d[1])
		var last := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], d[2])
		w.step()
		check(_give(w, _send(f.a, rider, f.b)), "%s: the rider is sent" % str(d))
		while w.tick < 2000 and not Floor11.in_cabin(f.a, int(rider.id)):
			w.step()
		_put(f.a, on, f.a.understrike_floors[0], Floor11.LIFT_LANDING + Vector2(0.3, 0.6), PI * 0.5)   # driven there while the cabin was under way
		check(_give(w, _send(f.a, last, f.b)), "%s: the third is sent" % str(d))
		w.step()
		check(_give(w, _send(f.a, on, f.b)), "%s: the one on the landing is sent" % str(d))
		var r := _until_still(w, [f.a, f.b], 6000)
		print("  B-342 %s: still after %d ticks, longest stand %d (%s)" % [str(d), r.end, r.stand, r.who])
		check(int(r.end) > 0 and int(r.stand) <= STAND_MAX, "%s: all get on (%s)" % [str(d), str(r)])
		check_eq(r.err, [], "%s: no hull into another" % str(d))


## A trip keeps one hold: one that settles in its own bunker gives back the bay it held at its destination. HEAD: that bay was lost for good.
func test_a_trip_that_turns_back_gives_its_bay_back() -> void:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var v := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "ifv")
	w.step()
	check(_give(w, _send(f.a, v, f.b)), "sent")
	var trip: Dictionary = {}
	var other: Dictionary = f.a.understrike_floors[1]
	w.step()
	trip = SimWorld.Network13.trip_of(w, int(v.id))
	check_eq(Floor11.reserved_bays(f.b.understrike_floors[0]), 1, "a bay is held at the destination")
	check(Trips13._reserve(w, trip, f.a, other, 1), "a hold at home")
	check_eq(Floor11.reserved_bays(f.b.understrike_floors[0]), 0, "the one at the destination is given back")
	check_eq(SimWorld.Network13.count_check(w), [], "the holds add up")


## B-343: a vehicle in the lift cabin on its way to a floor counts there before a bay of it is promised to an arrival.
func test_b343_a_rider_counts_on_the_floor_it_rides_to() -> void:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var b1: Dictionary = f.b.understrike_floors[0]
	var parked := Understrike.park_practice_vehicle(w, f.b, b1, "ifv")
	var rider := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[1], "a_old_tank")
	var sent := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "ifv")
	w.step()
	check(_give(w, _floor_order(f.b, int(rider.id), "move", int(b1.id), Vector2(12.5, 2.6))), "the tank is sent up")
	while w.tick < 2000 and not Floor11.in_cabin(f.b, int(rider.id)):
		w.step()
	check(_give(w, _send(f.a, sent, f.b)), "the arrival is sent")
	var bad := 0
	for k in 3000:
		w.step()
		bad += SimWorld.Network13.count_check(w).size()
	check_eq(bad, 0, "no floor promises more bays than it has")
	check(w.sys_state.network13.trips.is_empty() and not parked.is_empty(), "the arrival is in")


## B-345: Cancel Trip while the carrier kneels to unload says so (it said the carrier was driving to its bay and should be given a new order, which is refused then).
func test_b345_cancel_while_it_kneels_says_so() -> void:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	for b in [f.a, f.b]:
		b.understrike_floors[1].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	Stock.put(w, f.a, "fuel", 200)
	var c := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_g13_carrier")
	w.step()
	check(_give(w, {"type": "network13_ship", "issuer": 0, "building_id": int(f.a.id), "to_bunker": int(f.b.id), "key": "fuel", "pallets": 1}), "goods are sent (%s)" % w.preview_command({"type": "network13_ship", "issuer": 0, "building_id": int(f.a.id), "to_bunker": int(f.b.id), "key": "fuel", "pallets": 1}))
	var knelt := 0
	var drove := 0
	for i in 4000:
		w.step()
		var t: Dictionary = SimWorld.Network13.trip_of(w, int(c.id))
		if t.is_empty() or String(t.phase) != "to_bay":
			continue
		var home := _home([f.a, f.b], int(c.id))
		var said := Trips13._cancel_error(w, {"trip_id": int(t.id), "issuer": 0}, home)
		if t.has("kneel"):
			knelt += 1
			check_eq(said, "This carrier is kneeling to unload at the portal: once it has risen it drives to its bay and takes orders again.", "kneeling")
			check(String(Floor11.validate_command(w, _floor_order(home, int(c.id), "hold"))).contains("kneeling"), "an order is refused")
		elif not t.has("pend"):
			drove += 1
			check(said.contains("driving to its bay"), "risen: it drives, and takes orders")
			check_eq(String(Floor11.validate_command(w, _floor_order(home, int(c.id), "hold"))), "", "an order is taken")
		if drove > 3:
			break
	check(knelt > 0 and drove > 0, "both seen (%d, %d)" % [knelt, drove])


## s2.jam_rule: Hold is never moved. A vehicle on Hold on the lift landing keeps the rider in the cabin as long as the player leaves it there, the line names it,
## and the moment the Hold is off all get on.
func test_the_jam_rule_never_moves_a_vehicle_on_hold() -> void:
	var f := _halls(3)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var rider := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_atlas")
	var on := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[0], "a_mb_atlas")
	w.step()
	check(_give(w, _send(f.a, rider, f.b)), "the rider is sent")
	while w.tick < 2000 and not Floor11.in_cabin(f.a, int(rider.id)):
		w.step()
	var at := Floor11.LIFT_LANDING + Vector2(0.3, 0.6)
	_put(f.a, on, f.a.understrike_floors[0], at, PI * 0.5)
	check(_give(w, _floor_order(f.a, int(on.id), "hold")), "on Hold there")
	for i in 1500:
		w.step()
		if on.ufp != at or not is_equal_approx(float(on.ufacing), PI * 0.5) or not Trips13.on_hold(on):
			check(false, "tick %d: it was moved to %s" % [w.tick, str(on.ufp)])
			return
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(rider.id))
	check(Floor11.in_cabin(f.a, int(rider.id)), "the rider waits in the cabin")
	check(String(trip.get("reason", "")).contains(Trips13._unit_name(on)), "its line names the one on Hold: '%s'" % trip.get("reason", ""))
	check(not w.sys_state.network13.get("jam13", {}).get("s", {}).has(int(f.a.id)), "nobody is served where only a Hold is in the way")
	check(_give(w, _floor_order(f.a, int(on.id), "stop")), "the Hold is taken off")
	var r := _until_still(w, [f.a, f.b], 4000)
	check(int(r.end) > 0, "then it gets on (%s)" % str(r))


## One that steps aside for the jam rule keeps its own order: it stands at the spot until the service is over and then drives where the player sent it.
func test_one_that_steps_aside_keeps_its_order() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var v := Understrike.park_practice_vehicle(w, f.a, fl, "ifv")
	var o := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_old_tank")
	w.step()
	check(_give(w, _floor_order(f.a, int(v.id), "move", int(fl.id), Vector2(12.5, 2.6))), "sent across the hall")
	w.step()
	var goal: Vector2 = v.uorder.target
	Jam13._aside(w, f.a, fl, v, {"at": Vector2(4.5, 5.5), "path": Floor11.find_path(fl, v.ufp, Vector2(4.5, 5.5), true)}, {"v": o})
	for i in 200:
		w.step()
		if v.get("uorder", {}).has(Jam13.STAY):
			break
	check(v.get("uorder", {}).has(Jam13.STAY) and (v.ufp as Vector2).distance_to(Vector2(4.5, 5.5)) < 0.05, "it stands aside: %s" % str(v.get("ufp")))
	var at: Vector2 = v.ufp
	w.run_ticks(30)
	check_eq(v.ufp, at, "and stays there")
	Jam13._give_back(v)
	w.run_ticks(400)
	check((v.ufp as Vector2).distance_to(goal) < 0.05, "then it drives where it was sent (%s, not %s)" % [str(goal), str(v.ufp)])


## s2-dbg53: `orders` = [[def, from, facing, to, true for an order G13 writes (a park order), else the player's]] on one empty hall: every tick no hull is in another,
## and all get there within `limit` ticks. The vehicles in the order given, [] when something broke.
func _drive_all(tag: String, orders: Array, limit: int, each := Callable()) -> Array:
	var f := _halls(8)
	if not check(not f.is_empty(), "%s: fixture" % tag):
		return []
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var vs: Array = orders.map(func(o): return Understrike.park_practice_vehicle(w, f.a, fl, o[0]))
	w.step()
	for i in vs.size():
		_put(f.a, vs[i], fl, orders[i][1], orders[i][2])
	for i in vs.size():
		if orders[i][4]:
			Trips13._park_order(int(fl.id), vs[i], orders[i][3])
		else:
			vs[i].uorder = {"type": "move", "floor_id": int(fl.id), "target": orders[i][3], "path": [], "phase": "plan"}
	for t in limit:
		w.step()
		if each.is_valid():
			each.call(vs)
		for i in vs.size():
			for j in i:
				if not check(_gap(vs[i], vs[j]) > -0.001, "%s: tick %d: %s and %s are in one another (%.3f)" % [tag, w.tick, vs[i].def, vs[j].def, _gap(vs[i], vs[j])]):
					return []
		if range(vs.size()).all(func(i): return (vs[i].ufp as Vector2).distance_to(orders[i][3]) < 0.05 or (orders[i][4] and (vs[i].get("uorder", {}) as Dictionary).is_empty())):   # a park order that finds its spot taken picks another
			return vs
	check(false, "%s: not all there after %d ticks: %s" % [tag, limit, str(vs.map(func(v): return [v.def, v.ufp, v.get("uorder", {})]))])
	return []


## s2-dbg53: no vehicle ever drives into another one, whichever order moves it, standing or driving: a fast one behind a slow one, and two nose to nose.
func test_no_order_drives_one_vehicle_into_another() -> void:
	for g13 in [[false, false], [true, false], [false, true], [true, true]]:
		_drive_all("behind a slow one %s" % str(g13), [["a_g13_carrier", Vector2(6.5, 5.5), 0.0, Vector2(12.5, 5.5), g13[0]], ["ifv", Vector2(2.5, 5.5), 0.0, Vector2(8.5, 5.5), g13[1]]], 900)
		_drive_all("nose to nose %s" % str(g13), [["ifv", Vector2(2.5, 5.5), 0.0, Vector2(9.5, 5.5), g13[0]], ["a_old_tank", Vector2(10.5, 5.5), PI, Vector2(2.5, 5.5), g13[1]]], 900)


## s2-dbg53: one that waits for the lift stands there: a hull for everybody (an Atlas drove into a Striker queued for a full floor).
func test_one_queued_for_the_lift_is_a_standing_hull() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var under: Dictionary = f.a.understrike_floors[1]
	for i in Floor11.vehicle_capacity(under):
		Understrike.park_practice_vehicle(w, f.a, under, "a_old_tank")
	var q := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_striker")
	var atlas := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	w.step()
	_put(f.a, atlas, fl, Vector2(12.5, 0.8))
	q.uorder = {"type": "move", "floor_id": int(under.id), "target": Vector2(8.5, 2.6), "path": [], "phase": "plan"}
	for i in 300:
		w.step()
		if String(q.get("uorder", {}).get("phase", "")) == "lift":
			break
	check_eq(String(q.get("uorder", {}).get("phase", "")), "lift", "fixture: it is queued for the full floor")
	check(not Trips13._moving(q), "it stands")
	var at: Vector2 = q.ufp
	_put(f.a, atlas, fl, at + Vector2(-5.0, 0.0), 0.0)
	Trips13._park_order(int(fl.id), atlas, at + Vector2(5.0, 0.0))
	atlas.uorder.path = [at + Vector2(5.0, 0.0)]
	atlas.uorder.phase = "final"
	var least := INF
	for i in 400:
		w.step()
		least = minf(least, _gap(atlas, q))
	check(least > -0.001, "the Atlas never drove into it (%.3f)" % least)
	check(String(atlas.get("uorder", {}).get("wait13", "")).contains(" is passing") == false, "nor says that one passes: %s" % str(atlas.get("uorder", {}).get("wait13", "")))


## s2-dbg53: two long hulls in lanes a tile apart touch: neither holds the other, each drives off along it (seed 8: both stood for ever).
func test_two_side_by_side_do_not_hold_each_other() -> void:
	_drive_all("side by side", [["a_mb_atlas", Vector2(5.590438, 3.5), PI, Vector2(12.5, 5.5), false], ["a_mb_atlas", Vector2(6.585437, 2.5), PI, Vector2(3.5, 6.5), false]], 1500)


## s2-dbg53: one that steps aside and cannot turn (one along its side, one before its nose) backs out straight first, its nose where it was, and then drives on.
func test_one_that_cannot_turn_backs_out() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var v := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	var side := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	var nose := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_atlas")
	w.step()
	_put(f.a, v, fl, Vector2(8.5, 2.5), PI)
	_put(f.a, side, fl, Vector2(7.5, 3.5), PI)
	_put(f.a, nose, fl, Vector2(3.8, 2.5), 0.0)
	var to := Vector2(12.5, 5.5)
	var turned := (v as Dictionary).duplicate()
	turned.ufacing = PI * 0.5
	check(_gap(turned, side) < 0.0, "fixture: it cannot turn where it stands")
	var way: Array = Jam13._drive(w, fl, v, v.ufp, to, int(f.pa))
	if not check(way.size() > 1 and is_equal_approx(float(way[0].y), 2.5) and way[0].x > 8.6, "straight back first: %s" % str(way)):
		return
	Jam13._aside(w, f.a, fl, v, {"at": to, "path": way}, {"v": side})
	var back := 0
	for i in 400:
		var was: Vector2 = v.ufp
		w.step()
		if v.ufp.x > was.x and is_equal_approx(v.ufp.y, 2.5) and is_equal_approx(absf(float(v.ufacing)), PI):
			back += 1
		if not check(_gap(v, side) > -0.001 and _gap(v, nose) > -0.001, "tick %d: clear of the others" % w.tick):
			return
		if (v.ufp as Vector2).distance_to(to) < 0.05:
			break
	check(back > 5, "it backed out with its nose where it was (%d ticks)" % back)
	check((v.ufp as Vector2).distance_to(to) < 0.05 and not v.get("uorder", {}).has("back13"), "and got to its spot (%s)" % str(v.ufp))


## The widest way over the nodes, found by measuring every leg, is what the faster search says (s2-dbg52: it skips legs and nodes that cannot matter).
func test_the_faster_search_finds_the_same_way() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var shut := 0
	var open_ := 0
	for x0 in [3, 8]:
		var f := _halls(x0)
		var w: SimWorld = f.w
		var fl: Dictionary = f.a.understrike_floors[0]
		var us: Array = []
		for d in ["ifv", "a_mb_atlas", "a_old_tank"]:
			f.a.understrike_floors[1].vehicles = []
			us.append(Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], d))
		for k in 9:
			fl.vehicles = []
			var me: Dictionary = us[k % 3]
			for u in us:
				if is_same(u, me) and k % 2 == 0 or not is_same(u, me):
					u.ufp = Vector2(r.randf_range(3.0, 12.0), r.randf_range(0.5, 5.0))
					u.ufacing = float(r.randi_range(0, 7)) * PI / 4.0
					if not is_same(u, me):
						fl.vehicles.append(u)
			var eye: Vector2 = Links13.eye(w, f.pa)
			var from: Vector2 = Vector2(r.randf_range(2.0, 13.0), r.randf_range(1.0, 5.0))
			var still: Array = Trips13._still(fl, me, w)
			var g := Floor11._grid(fl)
			var side := 0.5 * float(Trips13._bays(me)) + 0.1
			var nodes: Array = Trips13._drive_nodes(w, fl, g, me, from, f.pa, eye, still, side, true)
			var best: Array = nodes.map(func(_p): return -INF)
			best[0] = INF
			var todo := range(nodes.size())
			while not todo.is_empty():
				var u: int = todo[0]
				for i in todo:
					if best[i] > best[u]:
						u = i
				if best[u] == -INF or u == 1:
					break
				todo.erase(u)
				for v in todo:
					if best[v] < best[u] and Trips13._leg_ok(g, false, nodes[u], nodes[v], side):
						best[v] = maxf(best[v], minf(best[u], Trips13._hull_room([nodes[u], nodes[v]], still, me)))
			var want: float = best[1] if best[1] >= 0.0 else -INF
			var got: float = Trips13._widest_room(nodes, {}, g, false, still, me, side, true, Trips13._node_caps(nodes, still, me, true), -INF, 0.0,
				Trips13._cut_boxes(still, me, 0.0), Trips13._in_boxes(nodes, still))
			shut += 1 if want < 0.0 else 0
			open_ += 1 if want >= 0.0 else 0
			check(got == want or absf(got - want) < 0.0001, "column %d layout %d: %f, measured %f" % [x0, k, got, want])
	check(shut > 1 and open_ > 1, "layouts of both kinds (%d shut, %d open)" % [shut, open_])


## s2-dbg53 (seed 42): the turn at the staging point minds a vehicle that drives by as well as one that stands.
func test_a_turn_minds_one_that_drives_by() -> void:
	var f := _halls(3)
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	fl.vehicles = []
	f.a.understrike_floors[1].vehicles = []
	var me := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_atlas")
	f.a.understrike_floors[1].vehicles = []
	var other := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "ifv")
	f.a.understrike_floors[1].vehicles = []
	fl.vehicles = [me, other]
	me.ufp = Vector2(5.5, 2.5)
	me.ufacing = 0.0
	other.ufp = Vector2(5.5, 4.0)
	other.ufacing = 0.0
	var order := {"type": "move", "floor_id": int(fl.id), "target": Vector2(9.5, 4.0), "path": [Vector2(9.5, 4.0)], "phase": "final"}
	for o in [{}, order]:
		other.uorder = o
		check_eq(int(Trips13._turn_blocker(w, fl, me, PI / 2.0).get("id", -1)), int(other.id), "it would swing into the IFV (%s)" % ("drives" if not o.is_empty() else "stands"))
	other.ufp = Vector2(11.5, 4.0)
	check(Trips13._turn_blocker(w, fl, me, PI / 2.0).is_empty(), "clear of it, it turns")


## s2-dbg53 (seed 56): one the jam rule lets go stays in its link while another drives in the lane of its portal; one that stands there is judged by hulls.
func test_one_let_go_never_comes_out_into_one_that_drives() -> void:
	var f := _halls(3)
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	f.a.understrike_floors[1].vehicles = []
	var me := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_badger")
	f.a.understrike_floors[1].vehicles = []
	var other := Understrike.park_practice_vehicle(w, f.a, f.a.understrike_floors[1], "a_mb_atlas")
	f.a.understrike_floors[1].vehicles = []
	var eye: Vector2 = Links13.eye(w, f.pa)
	fl.vehicles = [other]
	other.ufp = eye + Vector2(0, 3.0)
	other.ufacing = -PI / 2.0
	var trip := {"id": 9001, "unit_id": int(me.id), "unit": me, "go13": true}
	other.uorder = {"type": "move", "floor_id": int(fl.id), "target": eye, "path": [eye], "phase": "final"}
	check(Trips13._jam_or_lane(w, trip, f.a, fl, f.pa) != "", "it waits for the Atlas on its run to the eye")
	other.uorder.stood13 = true
	check_eq(Trips13._jam_or_lane(w, trip, f.a, fl, f.pa), "", "not for one that stands: that is for the hull look")


## One order each to vehicles placed by hand on B1 of a bunker ([def, at, facing, target or null]): the longest any of them stood under it, and what the first
## still waiting says ("": all are done in `limit` ticks); no two hulls ever touch.
func _spots(tag: String, column: int, list: Array, limit: int) -> Dictionary:
	var f := _halls(column)
	if not check(not f.is_empty(), "%s: fixture" % tag):
		return {}
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var units: Array = []
	for e in list:
		var keep: Array = fl.vehicles
		fl.vehicles = []
		var u := Understrike.park_practice_vehicle(w, f.a, fl, e[0])
		fl.vehicles = keep
		if not check(not u.is_empty(), "%s: %s is there" % [tag, e[0]]):
			return {}
		fl.vehicles.append(u)
		units.append(u)
	w.step()
	for i in list.size():
		if list[i][1] is Vector2:
			_put(f.a, units[i], fl, list[i][1], float(list[i][2]))
	for i in list.size():
		if list[i][3] is Vector2:
			check(_give(w, _floor_order(f.a, int(units[i].id), "move", int(fl.id), list[i][3])), "%s: the order to %d is taken" % [tag, i])
	var out := {"f": f, "units": units, "worst": 0, "left": ""}
	var stood := {}
	var was := {}
	for i in limit:
		w.step()
		out.left = ""
		for u in units:
			var o: Dictionary = u.get("uorder", {})
			if String(o.get("type", "")) != "move" or o.has("jam13"):
				stood.erase(int(u.id))
				continue
			out.left = "u%d at %s '%s'" % [int(u.id), str(u.ufp), str(o.get("wait13", ""))]
			stood[int(u.id)] = int(stood.get(int(u.id), 0)) + 1 if was.get(int(u.id)) == u.ufp else 0
			was[int(u.id)] = u.ufp
			out.worst = maxi(out.worst, int(stood[int(u.id)]))
		for a in units.size():
			for b in a:
				if not check(_gap(units[a], units[b]) > -0.001, "%s tick %d: no two hulls touch" % [tag, w.tick]):
					return out
		if out.left == "":
			break
	return out


## B-350: a Move to a spot in a cell no vehicle can enter (the stairs, the module room's wall), past an idle vehicle: that one steps aside and it gets to where
## the floor's own way there ends.
func test_b350_a_move_into_a_closed_cell_is_not_held_by_an_idle_vehicle() -> void:
	for c in [["stairs", 8, [["a_mb_atlas", null, 0.0, null], ["a_mb_atlas", null, 0.0, Vector2(2.76, 1.93)]]],
			["room wall", 8, [["a_mb_delver", Vector2(9.5, 6.5), 0.0, null], ["a_mb_atlas", Vector2(12.5, 2.6), PI, Vector2(9.40, 7.26)]]]]:
		var r := _spots(c[0], c[1], c[2], 2400)
		if r.is_empty():
			continue
		var fl: Dictionary = r.f.a.understrike_floors[0]
		var to: Vector2 = c[2][1][3]
		var end: Vector2 = Floor11.find_path(fl, Vector2(12.5, 0.5), to, true).back()
		check(int(r.worst) > 300, "%s: fixture: the idle one held it (%d ticks)" % [c[0], int(r.worst)])
		check(not Floor11._enter(Floor11._grid(fl), Vector2i(floori(to.x), floori(to.y)), true), "%s: the spot is in a closed cell" % c[0])
		check_eq(String(r.left), "", "%s: it is through (stood %d ticks at most)" % [c[0], int(r.worst)])
		check(int(r.worst) <= STAND_MAX, "%s: nobody stood longer than %d ticks (%d)" % [c[0], STAND_MAX, int(r.worst)])
		check((r.units[1].ufp as Vector2).distance_to(end) < 0.05, "%s: it stands where the floor's way to the spot ends (%s, not %s)" % [c[0], str(end), str(r.units[1].ufp)])


## B-351: two abreast at the wall, noses the same way, both sent back past their tails: neither can turn beside the other. One leaves straight on.
func test_b351_two_abreast_with_no_room_to_turn_part() -> void:
	var r := _spots("abreast", 5, [["a_mb_striker", Vector2(12.3848, 6.771854), 0.0, Vector2(6.102936, 3.300537)],
		["a_old_tank", Vector2(12.78913, 5.760177), 0.0, Vector2(8.531639, 5.899405)]], 2400)
	if not r.is_empty():
		check_eq(String(r.left), "", "both are through (stood %d ticks at most)" % int(r.worst))
		check(int(r.worst) <= STAND_MAX, "neither stood longer than %d ticks (%d)" % [STAND_MAX, int(r.worst)])


## B-351: one for which nobody could be moved is looked at again after Jam13.AGAIN ticks, also when no hull has moved since.
func test_b351_one_given_up_is_looked_at_again() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var idle := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	var v := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	w.step()
	check(_give(w, _floor_order(f.a, int(v.id), "move", int(fl.id), Vector2(2.76, 1.93))), "the order is taken")
	var c := []
	for i in 700:
		w.step()
		c = w.sys_state.network13.get(Jam13.KEY, {}).get("c", {}).get(int(v.id), [])
		if not c.is_empty() and w.tick - int(c[0]) >= 400:
			break
	if not check(not c.is_empty() and w.tick - int(c[0]) >= 400, "fixture: it stands before the idle one"):
		return
	var at: int = w.tick
	var again := int((Jam13 as GDScript).get_script_constant_map().get("AGAIN", 300))
	w.sys_state.network13[Jam13.KEY].c[int(v.id)] = [at - Jam13.STAND] + c.slice(1, 5) + [Jam13._layout(w, f.a), at]   # given up now, as a service whose steps aside are used up leaves it
	w.run_ticks(again - 20)
	check(not w.sys_state.network13.get(Jam13.KEY, {}).get("s", {}).has(int(f.a.id)) and (idle.get("uorder", {}) as Dictionary).is_empty(), "not at once: nothing has moved")
	w.run_ticks(40)
	check((idle.get("uorder", {}) as Dictionary).has("jam13"), "then the idle one is asked to step aside")
	w.run_ticks(600)
	check((v.get("uorder", {}) as Dictionary).is_empty(), "and it gets through (%s)" % str(v.ufp))


## B-351: nobody steps aside into a portal's chamber while there is a spot in the hall: it is sent home from there for the next arrival, back onto the way.
func test_b351_nobody_steps_aside_into_the_portal_chamber() -> void:
	var f := _halls(8)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var v := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_striker")
	var o := Understrike.park_practice_vehicle(w, f.a, fl, "a_mb_atlas")
	w.step()
	var chamber := 0
	for x in range(5, 12):
		_put(f.a, v, fl, Vector2(x + 0.5, 0.5), PI)
		_put(f.a, o, fl, Vector2(14.5, 5.5), PI)
		var keep := [[[Vector2(14.5, 0.5), Vector2(2.5, 0.5), Vector2(2.5, 2.6), Vector2(14.5, 2.6)], o]]   # over the bays too
		var near: Array = Trips13._aside(fl, v, 2 * Trips13.ASIDE_REACH, Vector2.ZERO, Jam13.SPOTS)
		chamber += int(near.any(func(p): return p.y < 0.0))
		var spot := {}
		var s := {"ways": {}, "asked": 0}
		for i in 60:   # the search goes on over several looks
			s.erase("more")
			s.asked = 0
			spot = Jam13._spot_off(w, f.a, fl, v, keep, [], s)
			if not s.has("more"):
				break
		check(not spot.is_empty() and spot.at.y > 0.0, "from column %d it steps aside in the hall (%s)" % [x, str(spot.get("at"))])
	check(chamber > 0, "fixture: spots in the chamber were near (%d)" % chamber)


## B-349: two sent vehicles on their last tiles into the same eye, each with its nose in the other's way: the jam rule sees them there too, and both get in.
func test_b349_two_started_ones_beside_the_eye_do_not_hold_each_other() -> void:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var fl: Dictionary = f.a.understrike_floors[0]
	var units: Array = [Understrike.park_practice_vehicle(w, f.a, fl, "ifv"), Understrike.park_practice_vehicle(w, f.a, fl, "ifv")]
	w.step()
	var eye := Links13.eye(w, int(f.pa))
	_put(f.a, units[0], fl, eye + Vector2(0.5, 0.0), -2.19)
	_put(f.a, units[1], fl, eye + Vector2(-0.516127, 0.507102), -2.21)
	check(_gap(units[0], units[1]) >= 0.0, "fixture: they do not touch (%.3f)" % _gap(units[0], units[1]))
	for u in units:
		check(_give(w, _send(f.a, u, f.b)), "the send is taken")
	w.step()
	for u in units:   # both set off for the eye (as before B-349, when the second one did not wait for the first)
		var t: Dictionary = SimWorld.Network13.trip_of(w, int(u.id))
		t.erase("queued")
		_put(f.a, u, fl, eye + (Vector2(0.5, 0.0) if is_same(u, units[0]) else Vector2(-0.516127, 0.507102)), -2.19 if is_same(u, units[0]) else -2.21)
		Trips13._order_to_eye(w, t, u)
	var met := 0
	for i in 2500:
		w.step()
		if units.all(func(u): return (fl.vehicles as Array).has(u) and bool(u.get("uorder", {}).get("stood13", false))):
			met += 1
		if (fl.vehicles as Array).size() == 2 and not check(_gap(units[0], units[1]) > -0.001, "tick %d: they do not touch" % w.tick):
			return
		if w.sys_state.network13.trips.is_empty():
			break
	check(met > 100, "fixture: they stood there for each other (%d ticks)" % met)
	check(met <= STAND_MAX, "not longer than %d ticks" % STAND_MAX)
	check(w.sys_state.network13.trips.is_empty(), "both trips ended")


## B-354's scene: `ra` rides from B1 down to B2 (a full floor of `type`; "": the small one) while `rb` on B2 is sent up to B1 and queues at the landing.
func _b354(type: String, ra: String, rb: String, going := true) -> Dictionary:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return {}
	var w: SimWorld = f.w
	f.b1 = f.a.understrike_floors[0]
	f.b2 = f.a.understrike_floors[1]
	f.b3 = f.a.understrike_floors[2]
	if type != "":
		f.b2.room = {"id": w._new_id(), "type": type, "full13": type, "remaining_ticks": 0}
	f.r = Understrike.park_practice_vehicle(w, f.a, f.b1, ra)
	f.q = Understrike.park_practice_vehicle(w, f.a, f.b2, rb)
	w.step()
	check(_give(w, _floor_order(f.a, int(f.r.id), "move", int(f.b2.id), Floor11.lift_at(f.b2) + Vector2(5.0, 0.0))), "%s: the first is sent down" % type)
	for i in 900:
		if Floor11.in_cabin(f.a, int(f.r.id)):
			break
		w.step()
	check(Floor11.in_cabin(f.a, int(f.r.id)), "%s: it rides" % type)
	if going:
		check(_give(w, _floor_order(f.a, int(f.q.id), "move", int(f.b1.id), Vector2(8.5, 2.6))), "%s: the other is sent up" % type)
		w.step()
	return f


## Steps until the first is held in the cabin with the landing covered.
func _until_held(f: Dictionary) -> String:
	for i in 600:
		if Trips13._waits_lift(String(f.r.get("uorder", {}).get("wait13", f.r.get(Trips13.CABIN_WHY, "")))):
			break
		f.w.step()
	return String(f.r.get("uorder", {}).get("wait13", f.r.get(Trips13.CABIN_WHY, "")))


func _on_floor(f: Dictionary, u: Dictionary) -> int:
	return Floor11.floor_index(f.a, int(Floor11.floor_of(f.a, u).get("id", -1))) + 1


## B-354: the rider is sent back to B1, while it rides or when its card says the landing is covered: it stays in the cabin and rides back, and the other comes up
## after it. HEAD: both stood for ever, and nobody else in the bunker had a lift.
func test_b354_a_rider_sent_back_rides_back() -> void:
	for type in ["", "workshop"]:
		for pair in [["a_mb_atlas", "ifv"], ["a_old_tank", "a_mb_striker"], ["a_g13_carrier", "ifv"]]:
			for back in ["riding", "held"]:
				var tag := "'%s' %s %s" % [type, str(pair), back]
				var f := _b354(type, pair[0], pair[1])
				if f.is_empty():
					return
				if back == "riding":
					f.w.run_ticks(20)
				else:
					check(_until_held(f).ends_with(Trips13.WAIT_LIFT_TAIL), "%s: its card names the one on the landing" % tag)
					f.w.run_ticks(60)
				check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b1.id), Vector2(12.5, 2.6))), "%s: sent back" % tag)
				var r := _until_still(f.w, [f.a, f.b], 4000)
				print("  B-354 %s: still after %d ticks, longest stand %d (%s)" % [tag, r.end, r.stand, r.who])
				check(int(r.end) > 0 and int(r.stand) <= STAND_MAX, "%s: both get on (%s)" % [tag, str(r)])
				check_eq(r.err, [], "%s: no hull into another" % tag)
				check_eq([_on_floor(f, f.r), _on_floor(f, f.q)], [1, 1], "%s: both where they were sent" % tag)
				check(not f.a.has("understrike_transfer") and not f.a.has("understrike_transfer_queue"), "%s: the lift is free" % tag)


## B-354: ordered on to a floor with no room left, the rider cannot stay aboard: it is set down here (the one queued makes room) and waits for a bay outside the
## cabin, its card says so. HEAD: it kept the cabin for ever.
func test_b354_a_rider_with_no_room_there_leaves_the_cabin() -> void:
	var f := _b354("", "a_mb_atlas", "ifv")
	if f.is_empty():
		return
	check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b3.id), Vector2(12.5, 5.5))), "sent on to B3 while it rides")
	f.w.step()
	while Floor11.vehicle_capacity(f.b3) > Understrike.bays_used(f.b3):   # its last bays are taken before it is at B2
		if Understrike.park_practice_vehicle(f.w, f.a, f.b3, "ifv").is_empty():
			break
	check(Understrike.bays_used(f.b3) >= Floor11.vehicle_capacity(f.b3), "B3 is full")
	var r := _until_still(f.w, [f.a, f.b], 3000)
	check(int(r.end) > 0 and int(r.stand) <= STAND_MAX, "nobody else stands (%s)" % str(r))
	check_eq([_on_floor(f, f.r), _on_floor(f, f.q)], [2, 1], "the first waits on B2, the other came up")
	check(not Floor11.in_cabin(f.a, int(f.r.id)), "the cabin is free")
	check(Understrike.bays_used(f.b3) <= Floor11.vehicle_capacity(f.b3), "B3 is not over full")
	check(String(f.r.get("uorder", {}).get("wait13", "")).begins_with(Jam13.WAIT_FULL_MARK), "its card says B3 is full (%s)" % str(f.r.get("uorder")))


## B-354 with Hold: one told to hold while it rides is set down, for the one queued makes room, and holds there; one on Hold on the landing never moves, the
## rider's card names it, and sent back it rides back. HEAD: the first kept the cabin for ever, and so did the last.
func test_b354_hold_and_the_lift() -> void:
	var f := _b354("", "a_mb_atlas", "ifv")
	if f.is_empty():
		return
	_until_held(f)
	check(_give(f.w, _floor_order(f.a, int(f.r.id), "hold")), "the rider is told to hold")
	for i in STAND_MAX:
		if not Floor11.in_cabin(f.a, int(f.r.id)):
			break
		f.w.step()
	check(not Floor11.in_cabin(f.a, int(f.r.id)) and Trips13.on_hold(f.r) and _on_floor(f, f.r) == 2, "it is set down on B2 and holds there")
	var at: Vector2 = f.r.ufp
	f.w.run_ticks(900)
	check_eq(f.r.ufp, at, "Hold is never moved")
	check(_on_floor(f, f.q) == 1 or String(f.q.get("uorder", {}).get("wait13", "")).contains("Atlas"), "the other got on, or its card names the Hold (%s)" % str(f.q.get("uorder")))
	check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b2.id), Vector2(12.5, 5.5))), "it is sent on")
	var r := _until_still(f.w, [f.a, f.b], 4000)
	check(int(r.end) > 0 and int(r.stand) <= STAND_MAX and r.err == [], "both get on (%s)" % str(r))
	check_eq([_on_floor(f, f.r), _on_floor(f, f.q)], [2, 1], "both where they were sent")
	f = _b354("", "a_mb_atlas", "a_mb_atlas", false)
	if f.is_empty():
		return
	_put(f.a, f.q, f.b2, Floor11.lift_at(f.b2) + Vector2(0.4, 0.3))
	check(_give(f.w, _floor_order(f.a, int(f.q.id), "hold")), "one holds on the landing")
	f.w.step()
	at = f.q.ufp
	_until_held(f)
	f.w.run_ticks(1500)
	check_eq([f.q.ufp, Trips13.on_hold(f.q)], [at, true], "Hold is never moved")
	check(Floor11.in_cabin(f.a, int(f.r.id)) and String(f.r.uorder.get("wait13", "")).ends_with(Trips13.WAIT_LIFT_TAIL), "the rider waits and names it (%s)" % str(f.r.get("uorder")))
	check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b1.id), Vector2(12.5, 2.6))), "sent back")
	f.w.run_ticks(600)
	check_eq([_on_floor(f, f.r), f.r.has("uorder"), f.q.ufp], [1, false, at], "it rode back past the Hold")


## B-354 with a lost floor: the rider's card says it, sent back it rides back, and one queued for that floor does not keep the lift from the others.
## HEAD: the cabin stood there until the floor worked again, whatever the rider was told.
func test_b354_a_lost_floor_does_not_keep_the_lift() -> void:
	var lost := "Waiting: B2 is out of action until it is secured and repaired."
	for who in ["a_mb_atlas", "a_g13_carrier"]:
		var f := _b354("", who, "ifv", false)
		if f.is_empty():
			return
		f.b2.repair_ticks = 1000000
		f.w.run_ticks(200)
		check(Floor11.in_cabin(f.a, int(f.r.id)) and String(f.r.uorder.get("wait13", "")) == lost, "%s: its card says why it waits (%s)" % [who, str(f.r.uorder)])
		check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b1.id), Vector2(12.5, 2.6))), "%s: sent back" % who)
		f.w.run_ticks(600)
		check_eq([_on_floor(f, f.r), f.r.has("uorder")], [1, false], "%s: it rode back" % who)
		check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b2.id), Vector2(12.5, 2.6))), "%s: sent to the lost floor" % who)
		f.w.run_ticks(300)
		var s := Understrike.park_practice_vehicle(f.w, f.a, f.b3, "ifv")
		f.w.step()
		check(_give(f.w, _floor_order(f.a, int(s.id), "move", int(f.b1.id), Vector2(12.5, 5.5))), "%s: another on B3 is sent up to B1" % who)
		f.w.run_ticks(1500)
		check_eq([_on_floor(f, s), s.has("uorder")], [1, false], "%s: the other rode up" % who)
		check_eq(String(f.r.uorder.get("wait13", "")), lost, "%s: the first still says why it waits" % who)
		f.b2.erase("repair_ticks")
		f.w.run_ticks(900)
		check_eq([_on_floor(f, f.r), f.r.has("uorder")], [2, false], "%s: with the floor back it gets there" % who)


## B-354 with a queue on both floors, and the same match after a save at each stage: same hash for 300 ticks.
func test_b354_queues_on_both_floors_and_a_save() -> void:
	var f := _b354("workshop", "a_mb_atlas", "ifv")
	if f.is_empty():
		return
	var more: Array = []
	for d in [[f.b1, "a_mb_striker", f.b3], [f.b2, "a_mb_badger", f.b3]]:
		var v := Understrike.park_practice_vehicle(f.w, f.a, d[0], d[1])
		f.w.step()
		check(_give(f.w, _floor_order(f.a, int(v.id), "move", int(d[2].id), Vector2(8.5, 5.5))), "%s sent" % d[1])
		more.append(v)
	_until_held(f)
	check(_give(f.w, _floor_order(f.a, int(f.r.id), "move", int(f.b1.id), Vector2(12.5, 2.6))), "sent back")
	var saves := {}
	var hashes := {}
	for i in 520:
		if i in [0, 1, 5, 70, 150, 220]:   # the order just given, in the cabin, on its way back, off it
			saves[f.w.tick] = var_to_bytes(f.w.to_dict())
		hashes[f.w.tick] = f.w.state_hash()
		f.w.step()
	for at in saves:
		var c := SimWorld.from_dict(bytes_to_var(saves[at]))
		var same := true
		for i in 300:
			same = same and c.state_hash() == hashes[c.tick]
			c.step()
		check(same, "saved at tick %d: loaded and played on the same for 300 ticks" % at)
	var r := _until_still(f.w, [f.a, f.b], 6000)
	print("  B-354 queues: still after %d ticks more, longest stand %d (%s)" % [r.end, r.stand, r.who])
	check(int(r.end) > 0 and int(r.stand) <= STAND_MAX and r.err == [], "all get on (%s)" % str(r))
	check_eq([_on_floor(f, f.r), _on_floor(f, f.q), _on_floor(f, more[0]), _on_floor(f, more[1])], [1, 1, 3, 3], "each where it was sent")


## B-354 (dbg56): a step that ends a hair behind a corner turns the vehicle; the turned hull is measured too. HEAD: the Striker's nose swung 0.69 tiles into
## the Atlas it had just passed (lift scene 5), for five ticks.
func test_b354_a_step_that_ends_at_a_corner_looks_at_the_turn() -> void:
	var f := _halls(5)
	if not check(not f.is_empty(), "fixture"):
		return
	var b1: Dictionary = f.a.understrike_floors[0]
	var still := Understrike.park_practice_vehicle(f.w, f.a, b1, "a_mb_atlas")
	var u := Understrike.park_practice_vehicle(f.w, f.a, b1, "a_mb_striker")
	var step := float(Trips13._def(u).get("speed", 2.0)) * SimWorld.DT
	for over in [0.0, 0.00001, 0.0005, 0.0015, 0.01]:
		_put(f.a, still, b1, Vector2(9.98, 2.5), PI)
		_put(f.a, u, b1, Vector2(11.5 - step + over, 3.5), 0.0)
		check(_gap(u, still) > -0.001, "fixture: it passes clear of it (%.4f)" % _gap(u, still))
		u.uorder = {"type": "move", "floor_id": int(b1.id), "target": Vector2(12.5, 2.6), "phase": "final", "path": [Vector2(11.5, 3.5), Vector2(12.5, 2.6)]}
		Floor11._walk_clear(f.w, b1, u, u.uorder, step)
		check(_gap(u, still) > -0.01, "%.5f tiles past the corner: its hull stays out of the other (%.2f)" % [over, _gap(u, still)])
