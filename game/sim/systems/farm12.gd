extends RefCounted
## G12 close-out farms (owner approved 2026-12-07; brief .plan/s12/tmp/orch/farm12_build.md; sheets
## docs/g12/contact/farm/farm_human_a_1.png and _2.png). Part of land use: no state and no rule here applies unless the
## match config has `land: true` (Timber12.setup / on_tick call setup / on_tick here), so a match without land use hashes
## as before. Numbers: content/g12/defs_g12_farm.json, rules g12_farm.
##
## The four Human A farm buildings: a_field_farm (5 x 5, up to 8 workers), a_greenhouse (3 x 3, up to 4),
##   a_container_lab (4 x 4, three containers of 2 workers), a_grow_tower (4 x 4, exactly 2). Built by the side's
##   builder; refused while land use is off; the Field Farm needs at least half its ground grass or dirt (gate_place).
##   Cost: the def credits plus a quarter of that in timber (Timber12.cost_of, building_frac).
## Workers: Work Crews only (rules workers). assign12 sends them one by one; each takes the first free slot (the Lab:
##   container 1 grower, packer, then container 2, then 3). They walk there and go inside (rest quarters: hidden, they
##   never fire out); any other order brings them out and frees the slot. unassign12 {slot} brings one out.
##   Crews stay assigned in winter.
## Work: each bed (the Lab has 3 containers, the others 1) runs a crop cycle of four stages (plant, young, growing, ripe
##   and harvest) whose lengths are rules cycle at full speed. Speed = crew (rules speed by workers; Lab: by workers in
##   that container; Tower: 0 below 2) x season x fertility (Field Farm: grass 1, dirt 0.5, other 0, averaged over its
##   footprint) x power (Greenhouse half without power; Lab and Tower stop). Nothing is made while an enemy unit is within
##   enemy_range. In the harvest stage the bin or crate fills head by head; a full one is carried to the store (mv) and
##   its food is added there (Food12.add, src "farm"), whole bins or crates only.
##   Progress is kept in integers (work units of 1/1000 tick at full speed), so save, load and replays give the same.
## Commands (world.gd COMMANDS, routed through Timber12):
##   assign12   {issuer, unit_ids, building_id}         Work Crews to a farm building (first free slots)
##   unassign12 {issuer, building_id, slot}             slot index; -1 or absent: the last filled (or walking) slot
## State: w.sys_state.farm12 = {farms: {bid: {wt: [int per bed], u: [units harvested this cycle per bed],
##   mvt: [ticks of the carry, -1 none], jk: [ticks of the Lab pallet jack, -1 none], rk: [speed x 1000 per bed],
##   fert: int x 1000, why, ws: [worker id per slot, -1 none: a copy of f12.w kept so a destroyed farm can still say
##   who was inside]}}, go: [{u, b, s}] ascending u, ai: {fid: next tick}}.
## Entity field the art reads (board fact farm12.contract): b.f12 = {w, ph, job, on, sp, why, made, bd: [{on, stage, gp,
##   fill, max, mv, store, smax, m: {st, p}}]}.
## Events: FarmReady {id, owner}, FarmWorkerIn {unit, building, slot}, FarmWorkerOut {unit, building, slot, cause},
##   FarmItem {building, owner, food, item}. A farm that is destroyed sends FarmWorkerOut cause "destroyed" for every
##   worker inside or on the way (sim12f).
## Public: is_farm_building, uses, gate_build, gate_place, ground_share, fertility, farms_of, farm, free_slots,
##   worker_of, is_worker_def, food_rate (food per 10 s at full crew on the given speed), info, ai_step.

const Garrison = preload("res://sim/systems/garrison.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Food12 = preload("res://sim/systems/food12.gd")   # board fact food12.api

const KEY := "farm12"
const TAKEOVER := ["move", "attack_move", "attack", "stop", "patrol", "guard", "hold", "load", "garrison", "ops12_start",
	"build", "assist_build", "gather", "repair", "occupy12"]
const K := 1000                     # work units per tick at full speed
const AI_EVERY := 100               # ticks between the computer player's farm decisions
const AI_KEEP := 1                  # Work Crews the computer player keeps out for building
const AI_MAX_FARMS := 4
const AI_PLAN_CREW := 2             # crews the computer player counts on for a farm still going up (sim12f)


static func rules() -> Dictionary:
	return Content.rules().get("g12_farm", {})


static func brule(def_id: String) -> Dictionary:
	return (rules().get("buildings", {}) as Dictionary).get(def_id, {})


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"farms": {}, "go": [], "ai": {}}


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func is_farm_building(def_id: String) -> bool:
	return (rules().get("buildings", {}) as Dictionary).has(def_id)


static func is_worker_def(def_id: String) -> bool:
	return (rules().get("workers", []) as Array).has(def_id)


static func uses(w: SimWorld, fid: int) -> bool:
	return on(w) and w.factions.has(fid) and (rules().get("sides", []) as Array).has(String(w.factions[fid].get("faction_def", "")))


# ---------------------------------------------------------------- food (Food12, board fact food12.api)
## Adds n food to side fid (the one call into Food12).
static func _add_food(w: SimWorld, fid: int, n: int) -> void:
	if n > 0:
		Food12.add(w, fid, n, "farm")


# ---------------------------------------------------------------- placement
## Share of grass or dirt cells under the n x n footprint at o.
static func ground_share(w: SimWorld, o: Vector2i, n: int) -> float:
	var good := 0
	for dy in n:
		for dx in n:
			var c := o + Vector2i(dx, dy)
			if w.in_bounds(c):
				var t := w.terrain_at(c)
				if t == Terrain.GRASS or t == Terrain.DIRT:
					good += 1
	return float(good) / float(maxi(1, n * n))


## Mean fertility of the footprint: grass 1, dirt 0.5, anything else 0.
static func fertility(w: SimWorld, o: Vector2i, n: int) -> float:
	var sum := 0.0
	for dy in n:
		for dx in n:
			var c := o + Vector2i(dx, dy)
			if w.in_bounds(c):
				var t := w.terrain_at(c)
				if t == Terrain.GRASS:
					sum += 1.0
				elif t == Terrain.DIRT:
					sum += 0.5
	return sum / float(maxi(1, n * n))


## "" or why def_id cannot be built (land use off).
static func gate_build(w: SimWorld, _fid: int, def_id: String) -> String:
	if not is_farm_building(def_id):
		return ""
	if not on(w):
		return "%s needs the Land use option." % String(Content.building(def_id).get("name", def_id))
	return ""


## gate_build plus the ground: the Field Farm needs at least min_fertile of its cells grass or dirt.
static func gate_place(w: SimWorld, fid: int, def_id: String, origin: Vector2i) -> String:
	var g := gate_build(w, fid, def_id)
	if g != "" or not is_farm_building(def_id):
		return g
	var br := brule(def_id)
	if bool(br.get("fertile", false)):
		var n := int(Content.building(def_id).get("size", 1))
		if ground_share(w, origin, n) < float(br.get("min_fertile", 0.5)):
			return "The %s needs fertile ground: at least half grass or dirt." % String(Content.building(def_id).get("name", def_id))
	return ""


# ---------------------------------------------------------------- public: farms and workers
static func farms_of(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w):
		return out
	for bid in _st(w).farms:
		var b = w.entities.get(int(bid))
		if b != null and int(b.owner) == fid:
			out.append(int(bid))
	out.sort()
	return out


## {def, workers, slots, walking: [ids], sp, why, made} of a registered farm, else {}.
static func farm(w: SimWorld, bid: int) -> Dictionary:
	if not on(w) or not (_st(w).farms as Dictionary).has(bid):
		return {}
	var b = w.entities.get(bid)
	if b == null:
		return {}
	var f: Dictionary = b.f12
	var walking: Array = []
	for g in _st(w).go:
		if int(g.b) == bid:
			walking.append(int(g.u))
	return {"def": String(b.def), "workers": _count(f.w), "slots": (f.w as Array).size(), "walking": walking,
		"sp": float(f.sp), "why": String(f.why), "made": int(f.made)}


static func _count(ids: Array) -> int:
	var n := 0
	for id in ids:
		if int(id) >= 0:
			n += 1
	return n


## Free slot indices of farm bid, in the order they fill.
static func free_slots(w: SimWorld, bid: int) -> Array:
	var out: Array = []
	if not on(w) or not (_st(w).farms as Dictionary).has(bid):
		return out
	var f: Dictionary = w.entities[bid].f12
	var taken := {}
	for g in _st(w).go:
		if int(g.b) == bid:
			taken[int(g.s)] = true
	for i in (f.w as Array).size():
		if int(f.w[i]) < 0 and not taken.has(i):
			out.append(i)
	return out


## {building, slot} when unit uid works (or walks to work) at a farm, else {}.
static func worker_of(w: SimWorld, uid: int) -> Dictionary:
	if not on(w):
		return {}
	for g in _st(w).go:
		if int(g.u) == uid:
			return {"building": int(g.b), "slot": int(g.s)}
	for bid in _st(w).farms:
		var b = w.entities.get(int(bid))
		if b == null:
			continue
		var i := (b.f12.w as Array).find(uid)
		if i >= 0:
			return {"building": int(bid), "slot": i}
	return {}


## Food per 10 s of one bed at speed 1 (the rules' full-crew target).
static func food_rate(def_id: String) -> float:
	var br := brule(def_id)
	var t := 0.0
	for s in br.get("cycle", []):
		t += float(s)
	return float(int(br.get("items", 0)) * int(br.get("food", 0))) * 10.0 / maxf(1.0, t) * float(int(br.get("beds", 1)))


# ---------------------------------------------------------------- commands
static func _workers(w: SimWorld, cmd: Dictionary) -> Array:
	var ids: Array = []
	for raw in cmd.get("unit_ids", []):
		ids.append(int(raw))
	ids.sort()
	var out: Array = []
	for id in ids:
		var e = w.entities.get(id)
		if e != null and String(e.kind) == "unit" and int(e.owner) == int(cmd.issuer) and is_worker_def(String(e.def)):
			out.append(e)
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Land use is off in this match."
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	if b == null or String(b.kind) != "building" or int(b.owner) != int(cmd.issuer) or not is_farm_building(String(b.def)):
		return "Pick one of your farm buildings."
	if not bool(b.get("built", false)) or not (_st(w).farms as Dictionary).has(int(b.id)):
		return "That building is not finished yet."
	match String(cmd.type):
		"assign12":
			if _workers(w, cmd).is_empty():
				return "Only Work Crews can work on a farm."
			if free_slots(w, int(b.id)).is_empty():
				return "All %d places there are taken." % (b.f12.w as Array).size()
			return ""
		"unassign12":
			if _slot_to_free(w, int(b.id), int(cmd.get("slot", -1))) < 0:
				return "Nobody works there." if int(cmd.get("slot", -1)) < 0 else "Nobody works in that place."
			return ""
	return "Unknown order."


## The slot an unassign frees: the given one when filled or walked to, else (slot -1) the last filled or walked-to one.
static func _slot_to_free(w: SimWorld, bid: int, slot: int) -> int:
	var f: Dictionary = w.entities[bid].f12
	var n := (f.w as Array).size()
	var used := {}
	for i in n:
		if int(f.w[i]) >= 0:
			used[i] = true
	for g in _st(w).go:
		if int(g.b) == bid:
			used[int(g.s)] = true
	if slot >= 0:
		return slot if used.has(slot) else -1
	for i in range(n - 1, -1, -1):
		if used.has(i):
			return i
	return -1


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var bid := int(cmd.building_id)
	var b: Dictionary = w.entities[bid]
	match String(cmd.type):
		"assign12":
			for e in _workers(w, cmd):
				var was := worker_of(w, int(e.id))
				if not was.is_empty():
					if int(was.building) == bid:
						continue
					_release(w, int(was.building), int(was.slot), "reassigned")
				var open := free_slots(w, bid)
				if open.is_empty():
					break
				# a crew walking to a wood building stops that walk (Timber12 drops it on any takeover order)
				SimWorld.Timber12.on_applied(w, {"type": "move", "unit_ids": [int(e.id)]})
				_send(w, e, b, int(open[0]))
		"unassign12":
			_release(w, bid, _slot_to_free(w, bid, int(cmd.get("slot", -1))), "unassigned")


## Another order to a worker on its way ends the walk; an assign12 to another building takes it off this list too.
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	if not on(w):
		return
	var t := String(cmd.get("type", ""))
	if t == "assign12":
		var tb = w.entities.get(int(cmd.get("building_id", -1)))
		if tb == null or is_farm_building(String(tb.get("def", ""))):
			return
	elif not TAKEOVER.has(t):
		return
	var ids: Array = cmd.get("unit_ids", [])
	if ids.is_empty():
		return
	var keep: Array = []
	for g in _st(w).go:
		if ids.has(int(g.u)):
			w.emit("FarmWorkerOut", {"unit": int(g.u), "building": int(g.b), "slot": int(g.s), "cause": "order"})
		else:
			keep.append(g)
	_st(w).go = keep


static func _send(w: SimWorld, e: Dictionary, b: Dictionary, slot: int) -> void:
	_st(w).go.append({"u": int(e.id), "b": int(b.id), "s": slot})
	_st(w).go.sort_custom(func(x, y): return int(x.u) < int(y.u))
	if e.has("garrisoned_in"):
		Garrison._leave(w, e, "farm12")
	_walk(w, e, b)


static func _walk(w: SimWorld, e: Dictionary, b: Dictionary) -> void:
	var goal := _door(w, b, e.pos)
	e.erase("patrol")
	e.erase("guard")
	e.target = -1
	e.order = {"type": "move", "target": goal}
	e.nav_for = -1
	Movement.order_path(w, e, goal)


static func _door(w: SimWorld, b: Dictionary, from: Vector2) -> Vector2:
	var best := Vector2(-1, -1)
	var bd := INF
	for c in Construction.ring_cells(Vector2i(b.cell), int(b.size), 1):
		if not w.in_bounds(c) or not Movement.is_passable(w, c, "foot"):
			continue
		var p := Vector2(c) + Vector2(0.5, 0.5)
		var d := p.distance_to(from)
		if d < bd:
			bd = d
			best = p
	if best.x < 0:
		best = Vector2(Movement.nearest_free_cell(w, Vector2i(b.cell) + Vector2i(0, int(b.size)), "foot")) + Vector2(0.5, 0.5)
	return best


## The worker in (or walking to) slot steps out beside the building.
static func _release(w: SimWorld, bid: int, slot: int, cause: String) -> void:
	if slot < 0:
		return
	var keep: Array = []
	for g in _st(w).go:
		if int(g.b) == bid and int(g.s) == slot:
			var u = w.entities.get(int(g.u))
			if u != null:
				Construction.make_idle(u)
			w.emit("FarmWorkerOut", {"unit": int(g.u), "building": bid, "slot": slot, "cause": cause})
		else:
			keep.append(g)
	_st(w).go = keep
	var b = w.entities.get(bid)
	if b == null or not b.has("f12"):
		return
	var f: Dictionary = b.f12
	if slot >= (f.w as Array).size():
		return
	var uid := int(f.w[slot])
	if uid < 0:
		return
	f.w[slot] = -1
	f.ph[slot] = -1.0
	f.job[slot] = ""
	var e = w.entities.get(uid)
	if e != null and int(e.get("garrisoned_in", -1)) == bid:
		Garrison._leave(w, e, "farm12")
		Construction.make_idle(e)
	w.emit("FarmWorkerOut", {"unit": uid, "building": bid, "slot": slot, "cause": cause})
	# G12 review (rev12a): decide again now, so the crop does not keep growing for up to a second on the old crew
	var rec = (_st(w).farms as Dictionary).get(bid)
	if rec != null:
		_decide(w, b, rec)


# ---------------------------------------------------------------- tick
## Every tick from Timber12.on_tick (land use on). Workers, crews and speed once a second (tick % 20 == 3); the crop,
## the bins and crates, the machines and the work phases every tick so the art can follow them smoothly.
static func on_tick(w: SimWorld) -> void:
	if not on(w):
		return
	var st := _st(w)
	var second := w.tick % SimWorld.TICK_RATE == 3
	if second:
		_find_new(w, st)
		_walkers(w, st)
	var ids: Array = (st.farms as Dictionary).keys()
	ids.sort()
	for bid in ids:
		var b = w.entities.get(int(bid))
		if b == null or String(b.kind) != "building":
			_lost(w, st, int(bid))
			continue
		if second:
			_decide(w, b, st.farms[bid])
		_flow(w, b, st.farms[bid])


## Farm bid is gone (destroyed). Garrison has already put its workers out and made them idle; this sends the
## FarmWorkerOut event for each of them (cause "destroyed", from the copy rec.ws) and for each worker still walking
## there, then forgets the farm. sim12f: before, the farm was dropped without the event.
static func _lost(w: SimWorld, st: Dictionary, bid: int) -> void:
	var rec: Dictionary = st.farms[bid]
	var ws: Array = rec.get("ws", [])
	for i in ws.size():
		if int(ws[i]) < 0:
			continue
		# rec.ws is refreshed once a second: skip a worker who died since, and a worker the garrison did not put out (it
		# walked out on its own order since: "left")
		var we = w.entities.get(int(ws[i]))
		if not (we is Dictionary):
			continue
		var cause := "destroyed" if String(((we as Dictionary).get("order", {}) as Dictionary).get("type", "idle")) == "idle" else "left"
		w.emit("FarmWorkerOut", {"unit": int(ws[i]), "building": bid, "slot": i, "cause": cause})
	(st.farms as Dictionary).erase(bid)
	var keep: Array = []
	for g in st.go:
		if int(g.b) != bid:
			keep.append(g)
		else:
			w.emit("FarmWorkerOut", {"unit": int(g.u), "building": bid, "slot": int(g.s), "cause": "destroyed"})
			# a worker still walking to the farm stops where he is instead of walking on to the rubble
			var e = w.entities.get(int(g.u))
			if e is Dictionary and String(((e as Dictionary).get("order", {}) as Dictionary).get("type", "")) == "move":
				Movement.stop_path(e)
				e.order = {"type": "idle"}
				e.target = -1
	st.go = keep


static func _find_new(w: SimWorld, st: Dictionary) -> void:
	for b in SimIndex.of(w, "building"):
		if not bool(b.get("built", false)) or (st.farms as Dictionary).has(int(b.id)) or not is_farm_building(String(b.def)):
			continue
		if not uses(w, int(b.owner)):
			continue
		var br := brule(String(b.def))
		var slots := int(br.get("slots", 1))
		var beds := int(br.get("beds", 1))
		var ws: Array = []
		var ph: Array = []
		var job: Array = []
		for i in slots:
			ws.append(-1)
			ph.append(-1.0)
			job.append("")
		var bd: Array = []
		var rec := {"wt": [], "u": [], "mvt": [], "jk": [], "rk": [], "why": "crew", "fert": K, "ws": ws.duplicate()}
		for i in beds:
			bd.append({"on": 0, "stage": 0, "gp": 0.0, "fill": 0, "max": int(br.get("max", 1)), "mv": -1.0, "store": 0,
				"smax": int(br.get("smax", 1)), "m": {"st": String(br.get("idle", "")), "p": 0.0}})
			for k in ["wt", "u", "rk"]:
				rec[k].append(0)
			rec.mvt.append(-1)
			rec.jk.append(-1)
		if bool(br.get("fertile", false)):
			rec.fert = int(round(fertility(w, Vector2i(b.cell), int(b.size)) * K))
		b.f12 = {"w": ws, "ph": ph, "job": job, "on": 0, "sp": 0.0, "why": "crew", "made": 0, "bd": bd}
		st.farms[int(b.id)] = rec
		w.emit("FarmReady", {"id": int(b.id), "owner": int(b.owner)})


static func _walkers(w: SimWorld, st: Dictionary) -> void:
	if (st.go as Array).is_empty():
		return
	var reach := float(rules().get("reach", 1.6))
	var keep: Array = []
	for g in st.go:
		var e = w.entities.get(int(g.u))
		var b = w.entities.get(int(g.b))
		if e == null or not (st.farms as Dictionary).has(int(g.b)):
			continue
		if b == null or String(b.kind) != "building":
			keep.append(g)      # the farm is gone: _lost sends the event for this walker below
			continue
		var f: Dictionary = b.f12
		if int(f.w[int(g.s)]) >= 0:
			Construction.make_idle(e)
			continue
		if Construction.footprint_dist(e.pos, Vector2i(b.cell), int(b.size)) <= reach:
			if Garrison.place_inside(w, int(b.id), int(e.id), (f.w as Array).size()) == "":
				f.w[int(g.s)] = int(e.id)
				w.emit("FarmWorkerIn", {"unit": int(e.id), "building": int(b.id), "slot": int(g.s)})
			continue
		if String((e.order as Dictionary).get("type", "idle")) == "idle" and not bool(e.get("moving", false)):
			_walk(w, e, b)      # lost its path: try again
		keep.append(g)
	st.go = keep


static func _season(w: SimWorld, br: Dictionary) -> float:
	var sm: Dictionary = br.get("season", {})
	if sm.is_empty() or not w.sys_state.has("env12"):
		return 1.0
	return float(sm.get(String((w.cfg.get("env", {}) as Dictionary).get("season", "summer")), 1.0))


static func _powered(w: SimWorld, fid: int) -> bool:
	var f: Dictionary = w.factions[fid]
	return int(f.get("power_prod", 0)) >= int(f.get("power_use", 0))


static func _enemy_near(w: SimWorld, b: Dictionary) -> bool:
	var near := float(rules().get("enemy_range", 8.0))
	for u in SimIndex.of(w, "unit"):
		if w.is_enemy(int(b.owner), int(u.owner)) and (u.pos as Vector2).distance_to(b.pos) <= near:
			return true
	return false


## One second at farm b: who is still inside, the crew per bed, the speed and why it is stopped.
static func _decide(w: SimWorld, b: Dictionary, rec: Dictionary) -> void:
	var br := brule(String(b.def))
	var f: Dictionary = b.f12
	var bid := int(b.id)
	for i in (f.w as Array).size():
		var uid := int(f.w[i])
		if uid >= 0:
			var e = w.entities.get(uid)
			if e == null or int(e.get("garrisoned_in", -1)) != bid:
				f.w[i] = -1
				w.emit("FarmWorkerOut", {"unit": uid, "building": bid, "slot": i, "cause": "left"})
	var beds := (f.bd as Array).size()
	var per := (f.w as Array).size() / beds
	var speed: Array = br.get("speed", [1.0])
	var crews: Array = []
	var any := false
	for k in beds:
		var n := 0
		for i in range(k * per, (k + 1) * per):
			if int(f.w[i]) >= 0:
				n += 1
		var c := float(speed[mini(n, speed.size()) - 1]) if n > 0 else 0.0
		crews.append(c)
		if c > 0.0:
			any = true
	var power := String(br.get("power", "none"))
	var pw := 1.0
	if power != "none" and not _powered(w, int(b.owner)):
		pw = 0.5 if power == "half" else 0.0
	var season := _season(w, br)
	var why := ""
	if not any:
		why = "crew"
	elif pw <= 0.0:
		why = "power"
	elif season <= 0.0:
		why = "winter"
	elif _enemy_near(w, b):
		why = "enemy"
	var sum := 0.0
	for k in beds:
		var r := 0.0 if why != "" else float(crews[k]) * season * pw * float(rec.fert) / float(K)
		rec.rk[k] = int(round(r * K))
		sum += float(rec.rk[k]) / float(K)
	rec.why = why
	f.why = why
	f.sp = snappedf(sum / float(beds), 0.001)
	rec.ws = (f.w as Array).duplicate()   # who is inside, for _lost


## One tick at farm b: the crop, the bins or crates, the carry to the store, the machines and each slot's job and phase.
static func _flow(w: SimWorld, b: Dictionary, rec: Dictionary) -> void:
	var br := brule(String(b.def))
	var f: Dictionary = b.f12
	var tr := SimWorld.TICK_RATE
	var cycle: Array = br.get("cycle", [30, 30, 30, 30])
	var items := int(br.get("items", 1))
	var mx := int(br.get("max", 1))
	var units := items * mx
	var mv_t := maxi(1, int(round(float(br.get("mv", 2.0)) * tr)))
	var jack_t := maxi(1, int(round(float(br.get("jack", 0.0)) * tr)))
	var stopped := String(rec.why) != ""
	var beds := (f.bd as Array).size()
	var per := (f.w as Array).size() / beds
	var any_on := 0
	for k in beds:
		var bd: Dictionary = f.bd[k]
		var rk := int(rec.rk[k])
		bd.on = 1 if rk > 0 else 0
		any_on = maxi(any_on, int(bd.on))
		if rk > 0:
			var stage := int(bd.stage)
			var L := int(cycle[stage]) * tr * K
			var wt := int(rec.wt[k]) + rk
			if stage < 3:
				if wt >= L:
					wt -= L
					bd.stage = stage + 1
			else:
				var done := mini(units, (wt * units) / L)
				while int(rec.u[k]) < done:
					rec.u[k] = int(rec.u[k]) + 1
					bd.fill = int(bd.fill) + 1
					if int(bd.fill) >= mx:
						bd.fill = 0
						if int(rec.mvt[k]) >= 0:
							_deliver(w, b, br, rec, k)   # the one before is set down at once
						rec.mvt[k] = 0
				if wt >= L:
					wt -= L
					bd.stage = 0
					rec.u[k] = 0
					bd.fill = 0
			rec.wt[k] = wt
			bd.gp = snappedf(minf(0.999, float(wt) / float(int(cycle[int(bd.stage)]) * tr * K)), 0.001)
		var n := 0
		for i in range(k * per, (k + 1) * per):
			if int(f.w[i]) >= 0:
				n += 1
		# the full bin or crate on its way to the store. G12 review (rev12a): when the farm stops it is set down at
		# once, so no carry hangs in the picture with a worker drawn on it who has left.
		if int(rec.mvt[k]) >= 0:
			if stopped:
				_deliver(w, b, br, rec, k)
			else:
				rec.mvt[k] = int(rec.mvt[k]) + 1
				if int(rec.mvt[k]) >= mv_t:
					_deliver(w, b, br, rec, k)
		bd.mv = -1.0 if int(rec.mvt[k]) < 0 else snappedf(float(rec.mvt[k]) / float(mv_t), 0.001)
		# the Lab's pallet jack takes a full pallet to the cold store (finished at once when nobody is left in the
		# container or the farm stops: rev12a, the jack froze with its driver on a dark Lab)
		if int(rec.jk[k]) >= 0:
			if stopped or n == 0:
				rec.jk[k] = -1
				bd.store = 0
			else:
				rec.jk[k] = int(rec.jk[k]) + 1
				if int(rec.jk[k]) >= jack_t:
					rec.jk[k] = -1
					bd.store = 0
		# the machine (a driven machine needs its driver in place: rev12a, the tractor ran with slot 0 still walking)
		var driver_in := true
		if String(((br.get("jobs", [[""]]) as Array)[0] as Array)[0]) == "drive":
			driver_in = int(f.w[k * per]) >= 0
		bd.m = _machine(br, bd, rec, k, n, stopped or rk <= 0 or not driver_in, jack_t)
		# each slot of this bed: its job and work phase
		var loops: Dictionary = rules().get("loop", {})
		var jobs: Array = br.get("jobs", [])
		var alone: Array = br.get("alone", [])
		for i in range(k * per, (k + 1) * per):
			if int(f.w[i]) < 0 or stopped or rk <= 0:
				f.ph[i] = -1.0
				f.job[i] = ""
				continue
			var row: Array = alone if n == 1 and not alone.is_empty() else jobs[(i - k * per) % jobs.size()]
			var job := String(row[int(bd.stage)])
			if job != String(f.job[i]):
				f.job[i] = job
				f.ph[i] = 0.0
			var step := 1.0 / (float(loops.get(job, 3.0)) * tr)
			var p := snappedf(maxf(0.0, float(f.ph[i])) + step, 0.001)
			f.ph[i] = p - 1.0 if p >= 1.0 else p
	f.on = any_on


static func _machine(br: Dictionary, bd: Dictionary, rec: Dictionary, k: int, n: int, idle: bool, jack_t: int) -> Dictionary:
	var move := String(br.get("move", ""))
	if move == "jack":
		if int(rec.jk[k]) >= 0:
			return {"st": "jack", "p": snappedf(float(rec.jk[k]) / float(jack_t), 0.001)}
		return {"st": String(br.get("idle", "")), "p": 0.0}
	if idle or n < int(br.get("machine_crew", 1)):
		return {"st": String(br.get("idle", "")), "p": 0.0}
	if move != "" and float(bd.mv) >= 0.0:
		return {"st": move, "p": float(bd.mv)}
	var st := String((br.get("machine", []) as Array)[int(bd.stage)])
	var p := float(bd.gp)
	if st == "up" or st == "down":
		var trays := float(br.get("trays", 1))
		p = snappedf(fposmod(p * trays, 1.0), 0.001)
	elif st == String(br.get("idle", "")):
		p = 0.0
	return {"st": st, "p": p}


## A full bin or crate reaches the store: its food is added, the stack grows (a full stack is taken away; the Lab's
## pallet goes on the jack).
static func _deliver(w: SimWorld, b: Dictionary, br: Dictionary, rec: Dictionary, k: int) -> void:
	rec.mvt[k] = -1
	var bd: Dictionary = b.f12.bd[k]
	var smax := int(bd.smax)
	if String(br.get("move", "")) == "jack":
		bd.store = mini(smax, int(bd.store) + 1)
		if int(bd.store) >= smax and int(rec.jk[k]) < 0:
			rec.jk[k] = 0
	else:
		bd.store = 1 if int(bd.store) >= smax else int(bd.store) + 1
	b.f12.made = int(b.f12.made) + 1
	var food := int(br.get("food", 0))
	_add_food(w, int(b.owner), food)
	w.emit("FarmItem", {"building": int(b.id), "owner": int(b.owner), "food": food, "item": int(b.f12.made)})


# ---------------------------------------------------------------- info
const WHY_WORDS := {"crew": "no workers", "power": "no power", "winter": "winter", "enemy": "enemies close"}
const STAGE_WORDS := ["planting", "young", "growing", "harvest"]


static func info(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	if not on(w) or String(e.kind) != "building" or not (_st(w).farms as Dictionary).has(int(e.id)):
		return out
	var f: Dictionary = e.f12
	var br := brule(String(e.def))
	var why := String(f.why)
	if why == "crew" and bool(br.get("need2", false)) and _count(f.w) == 1:
		why = "needs 2 workers"
	else:
		why = String(WHY_WORDS.get(why, why))
	var bd: Dictionary = f.bd[0]
	out.append("%s: %d of %d workers, speed %d%%%s. %s. %d %s made, %d food each." % [
		String(Content.building(String(e.def)).get("name", e.def)), _count(f.w), (f.w as Array).size(),
		int(round(float(f.sp) * 100.0)), (", stopped: " + why) if why != "" else "", String(STAGE_WORDS[int(bd.stage)]).capitalize(),
		int(f.made), "bins" if String(e.def) == "a_field_farm" else "crates", int(br.get("food", 0))])
	return out


# ---------------------------------------------------------------- computer player (called by the AI each think)
## Builds a farm when the side's food runs short, and sends idle Work Crews into its farms. Own buildings, own units,
## own food and the map's ground only. Runs every AI_EVERY ticks; nothing with land use off or for a side without farms.
static func ai_step(w: SimWorld, fid: int) -> void:
	if not uses(w, fid):
		return
	var st := _st(w)
	if w.tick < int((st.ai as Dictionary).get(fid, 0)):
		return
	st.ai[fid] = w.tick + AI_EVERY
	var crews: Array = []
	var gathering: Array = []
	for u in w.units_of(fid):
		if not is_worker_def(String(u.def)) or u.has("garrisoned_in"):
			continue
		if not worker_of(w, int(u.id)).is_empty() or not SimWorld.Timber12.worker_of(w, int(u.id)).is_empty():
			continue
		var ot := String((u.order as Dictionary).get("type", "idle"))
		if ot == "idle":
			crews.append(u)
		elif ot == "gather":
			gathering.append(u)
	crews.sort_custom(func(a, c): return int(a.id) < int(c.id))
	gathering.sort_custom(func(a, c): return int(a.id) < int(c.id))
	var short := _short(w, fid)
	# G12 review (rev12b): gathering crews join a farm only while food runs short, and at most half of them, so the
	# side's credits keep coming in
	if short:
		var spare: int = gathering.size() / 2
		for i in spare:
			crews.push_front(gathering[gathering.size() - 1 - i])
	# work crews into farms with free places, keeping AI_KEEP out for building. The orders apply next tick, so count
	# each farm's free places once (rev12b: re-reading them sent every crew to the first farm).
	var sent := {}
	for bid in farms_of(w, fid):
		var room: int = mini(free_slots(w, int(bid)).size(), crews.size() - AI_KEEP)
		if room <= 0:
			continue
		var ids: Array = []
		for i in room:
			ids.append(int(crews.pop_back().id))
		var cmd := {"type": "assign12", "issuer": fid, "unit_ids": ids, "building_id": int(bid)}
		if w.preview_command(cmd) == "":
			w.submit(cmd)
			sent[int(bid)] = ids.size()
	# a new farm when food is short and none is going up. sim12f: short here counts the food the side's farms will make
	# (built and crewed, or going up), so a new farm no longer counts as short until its first harvest
	if crews.is_empty() or not short or not _short_counted(w, fid, sent):
		return
	var have := 0
	for b in w.buildings_of(fid):
		if is_farm_building(String(b.def)):
			if not bool(b.get("built", false)):
				return
			have += 1
	if have >= AI_MAX_FARMS:
		return
	for def_id in ["a_field_farm", "a_greenhouse"]:
		if _season(w, brule(def_id)) <= 0.0:
			continue   # review: a farm that makes nothing this season (the Field Farm in winter) is not built
		if w.can_afford(fid, w.cost_of(fid, def_id)) != "":
			continue
		var o := _ai_site(w, fid, def_id, int(crews[0].id))
		if o.x >= 0:
			w.submit({"type": "build", "issuer": fid, "unit_ids": [int(crews[0].id)], "def": def_id, "origin": o})
			return


static func _short(w: SimWorld, fid: int) -> bool:
	if not Food12.has_food(w, fid):
		return false
	var r: Dictionary = Food12.rates(w, fid)
	return Food12.stock(w, fid) < 150 or int(r.get("made", 0)) < int(r.get("eaten", 0))


## Food per minute the side's farm buildings will make: a built farm at the speed of its crew (inside, on the way, or
## sent: {bid: crews ordered there this step}) times its ground; a farm going up, or finished but not yet taken in (up
## to a second), at the speed of AI_PLAN_CREW crews times the ground under it, times the season (fixed for the match;
## a Field Farm in winter plans nothing). Power and enemies are left out: they come and go. Own buildings only.
static func planned_rate(w: SimWorld, fid: int, sent: Dictionary = {}) -> float:
	if not uses(w, fid):
		return 0.0
	var walking := {}
	for g in _st(w).go:
		walking[int(g.b)] = int(walking.get(int(g.b), 0)) + 1
	var sum := 0.0
	for b in w.buildings_of(fid):
		var def_id := String(b.def)
		if not is_farm_building(def_id):
			continue
		var br := brule(def_id)
		var speed: Array = br.get("speed", [1.0])
		var slots := int(br.get("slots", 1))
		var beds := int(br.get("beds", 1))
		var fert := 1.0
		if bool(br.get("fertile", false)):
			fert = fertility(w, Vector2i(b.cell), int(b.size))
		var n := AI_PLAN_CREW
		if bool(b.get("built", false)):
			var rec = (_st(w).farms as Dictionary).get(int(b.id))
			if rec != null:
				fert = float(rec.fert) / float(K)
				n = _count(b.f12.w) + int(walking.get(int(b.id), 0)) + int(sent.get(int(b.id), 0))
		n = mini(n, slots)
		if n <= 0:
			continue
		# crew spread over the beds the way the slots fill (the Lab: two per container, in order)
		var per: int = maxi(1, slots / beds)
		var crew := 0.0
		var left := n
		for k in beds:
			var m := mini(left, per)
			left -= m
			if m > 0:
				crew += float(speed[mini(m, speed.size()) - 1])
		crew /= float(beds)
		sum += food_rate(def_id) * 6.0 * crew * fert * _season(w, br)
	return sum


## Short even with the food the farms will make counted: less made or planned than eaten a minute, or the stock under
## 150 with no farm making or planned to make anything.
static func _short_counted(w: SimWorld, fid: int, sent: Dictionary = {}) -> bool:
	var r: Dictionary = Food12.rates(w, fid)
	var plan := planned_rate(w, fid, sent)
	var made := maxf(float(r.get("made", 0)), plan)
	if made < float(r.get("eaten", 0)):
		return true
	return Food12.stock(w, fid) < 150 and plan <= 0.0


## A place near the side's first building where the build order is accepted (the Field Farm only on fertile ground).
static func _ai_site(w: SimWorld, fid: int, def_id: String, builder: int) -> Vector2i:
	var own: Array = w.buildings_of(fid)
	if own.is_empty():
		return Vector2i(-1, -1)
	own.sort_custom(func(a, c): return int(a.id) < int(c.id))
	var n := int(Content.building(def_id).get("size", 1))
	var c0 := Vector2i(own[0].cell) - Vector2i(n / 2, n / 2)
	var fert := bool(brule(def_id).get("fertile", false))
	var tries := 0
	for r in range(6, 22, 2):
		for dy in range(-r, r + 1, 2):
			for dx in range(-r, r + 1, 2):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if fert and ground_share(w, o, n) < float(brule(def_id).get("min_fertile", 0.5)):
					continue
				tries += 1
				if tries > 40:
					return Vector2i(-1, -1)
				if w.preview_command({"type": "build", "issuer": fid, "unit_ids": [builder], "def": def_id, "origin": o}) == "":
					return o
	return Vector2i(-1, -1)
