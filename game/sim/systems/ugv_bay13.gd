extends RefCounted
## G13 slice 8 UGV-04: the UGV Bay (a_ugv_bay, 4 x 5, levels 1 and 2), the garage on the rollout end of a UGV Works.
## Spec: docs/g13/ugv/UGV_FLEET_SPEC.md 4 and 4a; numbers: content13/strike/ugv13.json (PROVISIONAL). Part of Ugv13 (same state key).
##
## Place: only on the +x end of an own finished Works, one each (place_reason; the build ghost snaps with snap()).
## Store: a stored drone leaves w.entities and lies, whole, in exactly one list of the Bay's row: g ground floor (slots L 1, M 2, H 3; 12),
##   d deck (level 2: 32 bays, L hulls only), lift.e in the lift car, o come down and waiting at the doors. One in the tunnel lies in
##   st.tun. It still counts for population (Economy) and for the Works' fleet targets. Finished drones drive straight in; others come
##   by order (ugv_store) or by themselves when badly hit or out of ammunition (e.ugv13.bay = the Bay it drives to).
## Service: arms (2, level 2: 4) swap battery and ammunition in 8 s (rounds come out of the side's ammo stock), then repair 20 hp a second.
## Lift: one car, 6 s a trip, 2 L hulls. It takes drones up while the ground floor has no room left for an H hull, and brings drones that
##   are ordered out down after the ground floor has left (16 trips and 15 empty returns for a full deck: 186 s). Parks upstairs.
## Out: u.go = -1 through the exit doors to the Bay's rally point (level 2: down the ramp with a speed burst), u.go = exit id into the
##   tunnel hatch: 20 s + a third of a second a tile, then up at an own UNDERSTRIKE entrance or FOB with a relay node.
## Lost or captured Bay: everything inside is outside again at half health (a drone in the tunnel still arrives).
##
## Row w.sys_state.ugv13.bays[bid] = {fid, lvl, at: cell, g, d, o, lift: {top, left, e, up}, next: tick of the next one through the
##   doors, dn: door, up?: {to, left, total, paid}, noauto?, noin?, an?: {st, from, to} doors in motion}
## Events: UgvStored {id, building_id, owner}, UgvSortie {building_id, count, owner}, UgvTunnelOut {id, exit_id, owner},
##   UgvBayLost {building_id, count, owner}, UgvWorksLevel (also for the Bay).

const Strike13 = preload("res://sim/systems/strike13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")

const KEY := "ugv13"
const BAY := "a_ugv_bay"
const WORKS := "a_ugv_works"
const T := 20
const DOOR_TICKS := 12        # doors, ramp and hatch: opening or closing
const NEAR := 1.6             # tiles from a door that count as there
const TRY := 40               # ticks before a drone standing off tries to reach the doors again
const ORDERS := ["ugv_sortie", "ugv_deploy", "ugv_bay_auto", "ugv_bay_intake"]
const W_FULL := "Full: no room for another drone."


# ================================================================ data
static func bdef() -> Dictionary:
	return Strike13.def("buildings", BAY)


static func rows(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("bays", {})


static func hull(e: Dictionary) -> String:
	return String(SimWorld.Ugv13.ugv(String(e.def)).hull)


static func slots(e: Dictionary) -> int:
	return int(bdef().slot_cost[hull(e)])


static func used(list: Array) -> int:
	var n := 0
	for e in list:
		n += slots(e)
	return n


static func ground_free(row: Dictionary) -> int:
	return int(bdef().slots_ground) - used(row.g)


static func deck_bays(row: Dictionary) -> int:
	return int(bdef().deck.bays) if int(row.lvl) >= int(bdef().deck.level) else 0


static func deck_free(row: Dictionary) -> int:
	return deck_bays(row) - row.d.size() - (row.lift.e.size() if row.lift.has("up") else 0)


## Every drone lying in this Bay, ascending id.
static func inside(row: Dictionary) -> Array:
	var out: Array = row.g + row.d + row.lift.e + row.o
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## Every stored drone of every side, in bays and tunnels (population, fleet targets).
static func all_stored(w: SimWorld) -> Array:
	var out := []
	var r := rows(w)
	for bid in r:
		out.append_array(inside(r[bid]))
	for t in w.sys_state.get(KEY, {}).get("tun", []):
		out.append(t.e)
	return out


static func add_population(w: SimWorld, pop: Dictionary) -> void:
	for e in all_stored(w):
		if pop.has(int(e.owner)):
			pop[int(e.owner)] = int(pop[int(e.owner)]) + int(Content.unit(String(e.def)).get("pop", 1))


# ================================================================ place
## The Bay on the rollout end of this Works (also one still being built), or null.
static func bay_of(w: SimWorld, works: Dictionary):
	var at := Vector2i(works.cell) + Vector2i(Foot13.of(works).x, 0)
	for b in w.buildings_of(int(works.owner), BAY):
		if Vector2i(b.cell) == at:
			return b
	return null


static func works_of(w: SimWorld, bay: Dictionary):
	for b in w.buildings_of(int(bay.owner), WORKS):
		if Vector2i(b.cell) + Vector2i(Foot13.of(b).x, 0) == Vector2i(bay.cell):
			return b
	return null


static func place_reason(w: SimWorld, fid: int, origin: Vector2i) -> String:
	var any := false
	for b in w.buildings_of(fid, WORKS):
		if not b.built:
			continue
		any = true
		if Vector2i(b.cell) + Vector2i(Foot13.of(b).x, 0) == origin:
			return "This UGV Works already has a UGV Bay." if bay_of(w, b) != null else ""
	return "The UGV Bay goes on the rollout end of a UGV Works." if any else "Requires a completed UGV Works first."


## Build ghost: the spot of the nearest own Works without a Bay within a few tiles of the cursor, else under the cursor.
static func snap(w: SimWorld, fid: int, def_id: String, p: Vector2) -> Vector2i:
	var best: Vector2i = Foot13.origin_at(Content.building(def_id), p)
	var best_d := 12.0
	for b in w.buildings_of(fid, WORKS):
		var at := Vector2i(b.cell) + Vector2i(Foot13.of(b).x, 0)
		var d := p.distance_to(Vector2(at) + Vector2(Foot13.of_def(bdef())) * 0.5)
		if b.built and d < best_d and bay_of(w, b) == null:
			best_d = d
			best = at
	return best


## Ground point before exit door 0 or 1 (+x end).
static func door(b: Dictionary, i: int) -> Vector2:
	return Vector2(b.cell) + Vector2(Foot13.of(b).x + 0.5, 1.5 + 2.0 * i)


# ================================================================ tick (Ugv13.begin)
## Called with the links: every finished own Bay has its row.
static func adopt(w: SimWorld, st: Dictionary, b: Dictionary) -> void:
	if not st.has("bays"):
		st.bays = {}
	if st.bays.has(int(b.id)):
		return
	b.rally = door(b, 0) + Vector2(3.0, 1.0) if b.rally == Vector2(b.cell) + Vector2(Foot13.of(b).x * 0.5, Foot13.of(b).y + 1.0) else b.rally
	st.bays[int(b.id)] = {"fid": int(b.owner), "lvl": 1, "at": Vector2i(b.cell), "g": [], "d": [], "o": [], "lift": {"top": 0, "left": 0, "e": []}, "next": 0, "dn": 0}
	var works = works_of(w, b)
	if works != null and Rect2(Foot13.rect(b)).has_point(works.rally):
		works.rally = door(b, 0) + Vector2(3.0, 1.0)   # the Works' yard is inside the Bay now


static func step(w: SimWorld, st: Dictionary) -> void:
	if st.has("bays"):
		for bid in SimWorld.Ugv13._sorted(st.bays):
			var row: Dictionary = st.bays[bid]
			var b = w.entities.get(bid)
			if b == null or int(b.owner) != int(row.fid):
				_lose(w, st, int(bid), row)
			else:
				_bay_step(w, st, b, row)
	if st.has("tun"):
		_tunnel_step(w, st)


static func _bay_step(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary) -> void:
	var why := ""
	if row.has("up"):
		row.up.left = int(row.up.left) - 1
		why = "Upgrade to level %d under way." % int(row.up.to)
		if int(row.up.left) <= 0:
			row.lvl = int(row.up.to)
			row.erase("up")
			row.lift.top = 1
			why = ""
			w.emit("UgvWorksLevel", {"building_id": int(b.id), "level": int(row.lvl), "owner": int(b.owner)})
	if row.has("an") and w.tick >= int(row.an.to):
		row.erase("an")
	_service(w, b, row)
	if int(row.lvl) >= int(bdef().lift.level):
		_lift(w, row)
	if w.tick >= int(row.next):
		_leave(w, st, b, row)
	if why == "" and ground_free(row) <= 0 and deck_free(row) <= 0:
		why = W_FULL
	b.status = why


## Drones on their way in: take them at the doors, send the badly hit and the empty ones home. Called for every live drone.
static func drone_step(w: SimWorld, st: Dictionary, e: Dictionary) -> void:
	var u: Dictionary = e[KEY]
	if u.has("rb") and int(u.rb) <= w.tick:
		u.erase("rb")
	if u.has("bay"):
		_approach(w, st, e, u)
	elif (w.tick + int(e.id)) % SimWorld.Ugv13.LINK_EVERY == 0 and st.has("bays") and not st.bays.is_empty():
		if not critical(e):
			u.erase("ar")
		elif not u.has("ar") and not u.has("hold") and needs(w, e):
			var bid := home_bay(w, st, e)
			if bid >= 0 and not st.bays[bid].has("noauto") and send_in(w, e, w.entities[bid]):
				u.ar = 1   # once: an order given after that counts
				w.emit("UgvHoming", {"id": int(e.id), "owner": int(e.owner)})


static func critical(e: Dictionary) -> bool:
	return float(e.hp) < float(bdef().service.auto_return_hp) * float(e.max_hp) or int(e.get("ammo", 1)) <= 0


## The Bay of its own Works, else the nearest own one; -1: none.
static func home_bay(w: SimWorld, st: Dictionary, e: Dictionary) -> int:
	var h = w.entities.get(int(e[KEY].home))
	if h != null and int(h.owner) == int(e.owner):
		var b = bay_of(w, h)
		if b != null and st.get("bays", {}).has(int(b.id)):
			return int(b.id)
	return SimWorld.Ugv13._nearest(w.buildings_of(int(e.owner), BAY).filter(func(x): return st.get("bays", {}).has(int(x.id))), e)


## Order drone e to the doors of Bay b (the nearer one).
static func send_in(w: SimWorld, e: Dictionary, b: Dictionary) -> bool:
	var i := 0 if Vector2(e.pos).distance_squared_to(door(b, 0)) <= Vector2(e.pos).distance_squared_to(door(b, 1)) else 1
	var u: Dictionary = SimWorld.Ugv13._rec(w, e)
	u.erase("fb")
	u.bay = int(b.id)
	u.bt = w.tick + TRY
	if Vector2(e.pos).distance_to(door(b, i)) > NEAR:
		if not SimWorld.Ugv13.drive_home(w, e, door(b, i)):
			u.erase("bay")
			return false
	else:
		e.order = {"type": "idle"}
	return true


static func _approach(w: SimWorld, st: Dictionary, e: Dictionary, u: Dictionary) -> void:
	var b = w.entities.get(int(u.bay))
	var driving: bool = e.order.has("ugv_home")
	if b == null or int(b.owner) != int(e.owner) or not st.get("bays", {}).has(int(u.bay)) or not (driving or ["idle", "ugv_auto"].has(String(e.order.type))):
		u.erase("bay")   # another order was given, or the Bay is gone
		return
	var row: Dictionary = st.bays[int(u.bay)]
	if minf(Vector2(e.pos).distance_to(door(b, 0)), Vector2(e.pos).distance_to(door(b, 1))) <= NEAR:
		if ground_free(row) >= slots(e):
			store(w, b, row, e)
			_motion(w, row, "doors")
	elif not driving and w.tick >= int(u.bt):
		send_in(w, e, b)   # crowded off: waits near the doors and drives up again


## Takes drone e off the map into the ground floor.
static func store(w: SimWorld, b: Dictionary, row: Dictionary, e: Dictionary) -> void:
	SimWorld.Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	e.moving = false
	if e.has("deployed"):
		e.deployed = false
		e.setup_left = 0
	for k in ["patrol", "guard"]:
		e.erase(k)
	var u: Dictionary = e[KEY]
	for k in ["bay", "bt", "lt", "hs", "hr", "hold", "du", "sw", "sh", "ar", "rb", "sd", "sp", "fb", "go", "sv"]:
		u.erase(k)
	e.pos = b.pos
	w.entities.erase(int(e.id))
	SimWorld.Transport._invalidate(w)
	row.g.append(e)
	w.emit("UgvStored", {"id": int(e.id), "building_id": int(b.id), "owner": int(e.owner)})


## A finished drone of the Works: into the Bay when it takes new ones and has room. False: it drives to the rally point.
static func take_new(w: SimWorld, works: Dictionary, e: Dictionary) -> bool:
	var b = bay_of(w, works)
	var row = rows(w).get(int(b.id)) if b != null else null
	if row == null or row.has("noin") or ground_free(row) < slots(e):
		return false
	store(w, b, row, e)
	return true


# ================================================================ service arms
static func needs(w: SimWorld, e: Dictionary) -> bool:
	return float(e.hp) < float(e.max_hp) or (_short(e) > 0 and w._balance(w.factions[int(e.owner)], "ammo") > 0) or _broken(e)


static func _short(e: Dictionary) -> int:
	return maxi(0, int(Content.unit(String(e.def)).get("ammo_max", 0)) - int(e.get("ammo", 0)))


static func _broken(e: Dictionary) -> bool:
	return e.has("comp") and (e.comp as Dictionary).values().any(func(v): return float(v) < 100.0)


static func arms(row: Dictionary) -> int:
	return int(bdef().service_arms[str(int(row.lvl))])


static func _service(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	var free := arms(row)
	for first in [true, false]:   # those on an arm keep it
		for e in row.g:
			var u: Dictionary = e[KEY]
			if free <= 0 or u.has("sv") != first or (not first and (not needs(w, e) or (_go(e) and not critical(e)))):
				continue
			if not first:
				u.sv = int(bdef().service.swap_s) * T
			free -= 1
	for e in row.g:
		if e[KEY].has("sv"):
			_serve(w, b, e)


static func _serve(w: SimWorld, b: Dictionary, e: Dictionary) -> void:
	var u: Dictionary = e[KEY]
	if int(u.sv) > 0:
		u.sv = int(u.sv) - 1
		if int(u.sv) == 0 and _short(e) > 0:
			e.ammo = int(e.get("ammo", 0)) + SimWorld.Air._draw(w, int(e.owner), "ammo", _short(e))
		return
	e.hp = minf(float(e.max_hp), float(e.hp) + float(bdef().service.repair_hp_s) / T)
	if float(e.hp) >= float(e.max_hp):
		if e.has("comp"):
			for k in e.comp:
				e.comp[k] = 100
		u.erase("sv")
		w.emit("UgvServiced", {"id": int(e.id), "building_id": int(b.id), "owner": int(e.owner)})


# ================================================================ lift
static func _go(e: Dictionary) -> bool:
	return e[KEY].has("go")


static func _lift(w: SimWorld, row: Dictionary) -> void:
	var l: Dictionary = row.lift
	if int(l.left) > 0:
		l.left = int(l.left) - 1
		if int(l.left) > 0:
			return
		l.top = 1 - int(l.top)
		if l.has("up"):
			row.d.append_array(l.e)
			l.erase("up")
		else:
			row.o.append_array(l.e)
		l.e = []
	var n := int(bdef().lift.per_trip)
	var top: bool = int(l.top) == 1
	var out: Array = row.d.filter(_go)
	var down: bool = not out.is_empty() and row.o.is_empty() and not row.g.any(func(e): return _go(e) and not e[KEY].has("sv"))   # the ground floor leaves first, but nobody waits for a repair
	var up: Array = [] if deck_free(row) <= 0 or ground_free(row) >= int(bdef().slot_cost.h) \
		else row.g.filter(func(e): return hull(e) == "l" and not _go(e) and not e[KEY].has("sv") and not needs(w, e))
	if not out.is_empty():
		if down and top:
			l.e = out.slice(0, n)
			for e in l.e:
				row.d.erase(e)
		elif top:
			return
	elif not up.is_empty():
		if not top:
			l.e = up.slice(0, mini(n, deck_free(row)))
			for e in l.e:
				row.g.erase(e)
			l.up = 1
	elif top:
		return   # parked upstairs
	l.left = int(bdef().lift.trip_s) * T


# ================================================================ out
static func _motion(w: SimWorld, row: Dictionary, what: String) -> void:
	if row.has("an") and String(row.an.st) == what:
		row.an.to = maxi(int(row.an.to), w.tick + 2 * DOOR_TICKS)
	else:
		row.an = {"st": what, "from": w.tick, "to": w.tick + 2 * DOOR_TICKS}


## The next drone that is ordered out, role by role: first the ones the lift brought, then the ground floor. One on a service arm
## leaves when it is done.
static func _leave(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary) -> void:
	var from: Array = row.o if not row.o.is_empty() else row.g
	var pick = null
	for e in from:
		if _go(e) and not e[KEY].has("sv") and not (critical(e) and needs(w, e)) and (pick == null or _rank(e) < _rank(pick)):
			pick = e
	if pick == null:
		return
	from.erase(pick)
	row.next = w.tick + int(bdef().sortie_gap_ticks)
	var x := int(pick[KEY].go)
	pick[KEY].erase("go")
	if x >= 0 and exit_reason(w, b, w.entities.get(x)) == "":
		_into_tunnel(w, st, b, row, pick, w.entities[x])
		return
	var ramp: bool = int(row.lvl) >= int(bdef().abilities.ramp_launch.level)
	put_out(w, pick, door(b, int(row.dn)))
	if ramp:
		pick[KEY].rb = w.tick + int(bdef().abilities.ramp_launch.duration_s) * T
	row.dn = 1 - int(row.dn)
	_motion(w, row, "ramp" if ramp else "doors")
	SimWorld.Movement.order_move(w, pick, Vector2(b.rally) + Vector2(int(pick.id) % 3 - 1, (int(pick.id) / 3) % 3 - 1) * 0.9)


static func _rank(e: Dictionary) -> int:
	return SimWorld.Ugv13.ROLES.find(SimWorld.Ugv13.ugv(String(e.def)).role) * 10000000 + int(e.id)


## Puts a stored drone back on the map at the free cell nearest to p.
static func put_out(w: SimWorld, e: Dictionary, p: Vector2) -> void:
	var c: Vector2i = SimWorld.Movement.nearest_free_cell(w, w.cell_of(p), "vehicle")
	e.pos = p if c == w.cell_of(p) else Vector2(c) + Vector2(0.5, 0.5)
	e.facing = 0.0
	e.order = {"type": "idle"}
	for k in ["go", "sv"]:
		e[KEY].erase(k)
	SimWorld.Transport._reinsert(w, [e])
	SimWorld.HotState.touch(w, int(e.id))
	var ids: Array = w.sys_state[KEY].ids
	if not ids.has(int(e.id)):
		ids.append(int(e.id))
		ids.sort()


static func _lose(w: SimWorld, st: Dictionary, bid: int, row: Dictionary) -> void:
	st.bays.erase(bid)
	var list := inside(row)
	var at := Vector2(row.at) + Vector2(Foot13.of_def(bdef())) * 0.5
	for e in list:
		e.hp = minf(float(e.hp), snappedf(float(e.max_hp) * float(bdef().eject_on_destroyed_hp), 1.0 / 1024.0))
		put_out(w, e, at)
	if not list.is_empty():
		w.emit("UgvBayLost", {"building_id": bid, "count": list.size(), "owner": int(row.fid)})
	SimWorld.Ugv13.mark_ruin(w, BAY, at, int(row.lvl))


# ================================================================ tunnel
## "" or why drones of Bay b cannot come up at building x.
static func exit_reason(w: SimWorld, b: Dictionary, x) -> String:
	var a: Dictionary = bdef().abilities.tunnel_deploy
	if x == null or x.kind != "building" or not (a.requires_any as Array).has(String(x.def)) or int(x.owner) != int(b.owner):
		return "Pick one of your UNDERSTRIKE entrances or FOBs."
	if not x.built:
		return "That exit is still under construction."
	if Vector2(x.pos).distance_to(b.pos) > float(a.max_range_tiles):
		return "Too far: the tunnel reaches %d tiles." % int(a.max_range_tiles)
	return ""


## Own exits in reach, nearest first (the card's rows).
static func exits(w: SimWorld, b: Dictionary) -> Array:
	var out := []
	for d in bdef().abilities.tunnel_deploy.requires_any:
		out.append_array(w.buildings_of(int(b.owner), String(d)).filter(func(x): return exit_reason(w, b, x) == ""))
	out.sort_custom(func(p, q): return Vector2(p.pos).distance_to(b.pos) < Vector2(q.pos).distance_to(b.pos) or (Vector2(p.pos).distance_to(b.pos) == Vector2(q.pos).distance_to(b.pos) and int(p.id) < int(q.id)))
	return out


static func transit_ticks(b: Dictionary, x: Dictionary) -> int:
	var a: Dictionary = bdef().abilities.tunnel_deploy
	return roundi((float(a.transit_s) + Vector2(x.pos).distance_to(b.pos) * float(a.transit_per_tile_s)) * T)


static func _into_tunnel(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary, e: Dictionary, x: Dictionary) -> void:
	if not st.has("tun"):
		st.tun = []
	var n := transit_ticks(b, x)
	st.tun.append({"e": e, "x": int(x.id), "b": int(b.id), "at": Vector2(x.pos) + Vector2(0.0, Foot13.of(x).y * 0.5 + 0.5), "left": n, "total": n})
	_motion(w, row, "hatch")


## Arrivals. An exit that was lost meanwhile: they come out at the Bay again, or where the exit stood when the Bay is gone too.
static func _tunnel_step(w: SimWorld, st: Dictionary) -> void:
	var node: Dictionary = bdef().abilities.tunnel_deploy.breadcrumb_relay
	for t in (st.tun as Array).duplicate():
		t.left = int(t.left) - 1
		if int(t.left) > 0:
			continue
		st.tun.erase(t)
		var e: Dictionary = t.e
		var x = w.entities.get(int(t.x))
		var b = w.entities.get(int(t.b))
		if x != null and int(x.owner) == int(e.owner) or b == null or int(b.owner) != int(e.owner):
			put_out(w, e, t.at)
			_relay(w, st, int(e.owner), t.at, int(node.duration_s) * T)
			w.emit("UgvTunnelOut", {"id": int(e.id), "exit_id": int(t.x), "owner": int(e.owner)})
		else:
			put_out(w, e, door(b, 0))
	if st.tun.is_empty():
		st.erase("tun")


## One node at an exit: later drones of the group renew it.
static func _relay(w: SimWorld, st: Dictionary, fid: int, at: Vector2, ticks: int) -> void:
	for n in st.nodes:
		if int(n.fid) == fid and Vector2(n.pos) == at:
			n.until = w.tick + ticks
			return
	SimWorld.Ugv13.add_node(w, fid, at, ticks)


# ================================================================ orders
static func _chosen(row: Dictionary, r: String) -> Array:
	return inside(row).filter(func(e): return r == "" or String(SimWorld.Ugv13.ugv(String(e.def)).role) == r)


static func bay_reason(w: SimWorld, cmd: Dictionary) -> String:
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	if b == null or b.def != BAY or int(b.owner) != int(cmd.issuer):
		return "Select a UGV Bay."
	if not b.built:
		return "The building is still under construction."
	var row = rows(w).get(int(b.id))
	if row == null:
		return "The UGV Bay is opening."
	if ["ugv_bay_auto", "ugv_bay_intake"].has(String(cmd.type)):
		return ""
	var r := String(cmd.get("role", ""))
	if r != "" and not SimWorld.Ugv13.ROLES.has(r):
		return "Unknown drone role."
	if cmd.type == "ugv_deploy":
		var lv := int(bdef().abilities.tunnel_deploy.level)
		if int(row.lvl) < lv:
			return "Requires UGV Bay level %d." % lv
		var why := exit_reason(w, b, w.entities.get(int(cmd.get("exit_id", -1))))
		if why != "":
			return why
	var list := _chosen(row, r)
	if list.is_empty():
		return "No drone is stored here." if r == "" else "No %s is stored here." % r.capitalize()
	return "" if list.any(func(e): return not _go(e)) else "They are on their way out."


static func apply_bay(w: SimWorld, cmd: Dictionary) -> void:
	var row: Dictionary = rows(w)[int(cmd.building_id)]
	match String(cmd.type):
		"ugv_sortie", "ugv_deploy":
			var n := 0
			for e in _chosen(row, String(cmd.get("role", ""))):
				if not _go(e):
					e[KEY].go = int(cmd.exit_id) if cmd.type == "ugv_deploy" else -1
					n += 1
			w.emit("UgvSortie", {"building_id": int(cmd.building_id), "count": n, "owner": int(cmd.issuer)})
		"ugv_bay_auto":
			row.erase("noauto")
			if not bool(cmd.get("on", true)):
				row.noauto = 1
		"ugv_bay_intake":
			row.erase("noin")
			if not bool(cmd.get("on", true)):
				row.noin = 1


## ugv_store: "" or why these drones cannot drive into a Bay ({building_id} or the Bay of their own Works).
static func store_reason(w: SimWorld, cmd: Dictionary, list: Array) -> String:
	var st: Dictionary = w.sys_state[KEY]
	var b = null
	if cmd.has("building_id"):
		b = w.entities.get(int(cmd.building_id))
		if b == null or b.def != BAY or int(b.owner) != int(cmd.issuer) or not st.get("bays", {}).has(int(b.id)):
			return "Pick one of your finished UGV Bays."
	for e in list:
		var bid: int = int(b.id) if b != null else home_bay(w, st, e) if e.has(KEY) else -1
		if bid < 0:
			return "You have no UGV Bay."
		var row: Dictionary = st.bays[bid]
		if ground_free(row) >= slots(e) or (hull(e) == "l" and deck_free(row) > 0):
			return ""
	return W_FULL


static func apply_store(w: SimWorld, cmd: Dictionary, list: Array) -> void:
	for e in list:
		SimWorld.Ugv13._rec(w, e)
		var bid := int(cmd.get("building_id", home_bay(w, w.sys_state[KEY], e)))
		if bid >= 0:
			send_in(w, e, w.entities[bid])


# ================================================================ pictures
## Row for composite13.building_picks: lvl, up, st with k (doors, ramp, lift, hatch, service).
static func art_row(w: SimWorld, row: Dictionary) -> Dictionary:
	var x := {"lvl": int(row.lvl)}
	if row.has("up"):
		x.up = 1.0 - float(row.up.left) / float(row.up.total)
	elif row.has("an"):
		x.st = String(row.an.st)
		x.k = clampf(minf(float(w.tick - int(row.an.from)), float(int(row.an.to) - w.tick)) / DOOR_TICKS, 0.0, 0.999)
	elif int(row.lift.left) > 0 and not row.lift.e.is_empty():   # the sheet shows two drones aboard: an empty trip keeps the idle picture
		var k := float(row.lift.left) / (int(bdef().lift.trip_s) * T)
		x.st = "lift"
		x.k = clampf(1.0 - k if row.lift.has("up") else k, 0.0, 0.999)
	elif row.g.any(func(e): return e[KEY].has("sv")):
		x.st = "service"
	return x
