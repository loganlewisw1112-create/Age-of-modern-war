extends RefCounted
## G13 slice 8 UGV-05: the drones' research, 27 role-track tiers and three global techs. Rows: content13/strike/ugv13.json `research`
## (names, costs, effect numbers; PROVISIONAL). They are ordinary research projects: order `research`, one project a side at a time,
## finished ones in w.factions[fid].research.done. Different from the other projects only in where they run: in a completed UGV Works
## of the level the row asks for (`facility`, `facility_level`), not in the research building (hooks in Progression).
## This file turns the finished rows into numbers and answers the other systems: damage, accuracy, range, speed, ammunition, active
## protection, visibility. Everything is 1.0 / false for a unit that is not a drone, and without a finished row.
##
## Orders (unit_ids): ugv_silent {}, ugv_fiber {on}, ugv_loiter {target_id | target}.
## State in e.ugv13: hp: hit point factor fitted to the hull, sd: silent until tick, sr: next silent drive, sp: sides that see a silent
##   drone, fb: {at, m: rough tiles driven, p: last position} on the cable, dc / ap: next free miss / next intercept, lc: next launch.
## State w.sys_state.ugv13.loiter = [{id, fid, t, at, left, total, from}] munitions in the air.
## Events: UgvSilent {id, owner}, UgvCableCut {id, owner}, UgvApsIntercept {id, owner, by: "aps" | "decoy", pos, from}, UgvLoiter {id, owner, to}.

const Strike13 = preload("res://sim/systems/strike13.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")

const KEY := "ugv13"
const T := 20                 # SimWorld.TICK_RATE (a preload back would be a cycle)
const TRACKS := ["weapon", "armor", "mobility"]
const GLOBALS := ["ugv_mesh_relay", "ugv_fiber_spool", "ugv_swarm_ai"]
const NONE := {}
const ORDERS := ["ugv_silent", "ugv_fiber", "ugv_loiter"]
const FIRED_SEEN := 60        # a silent drone that fired this many ticks ago is seen like any other

static var _role := {}        # def -> role of the drone ("" = none)
static var _drone_src := {}   # def -> it is a flying drone (content is read-only)


# ================================================================ the finished rows of a side
## {picket / skyward / breaker: merged effects, "": effects of the global techs, n}. Rebuilt when the side finished another project.
static func tech(w: SimWorld, fid: int) -> Dictionary:
	var fac = w.factions.get(fid)
	if fac == null:
		return NONE
	var done: Array = fac.research.done
	var all = w.cache.get("ugv_tech")
	if all == null:
		all = {}
		w.cache["ugv_tech"] = all
	var t = all.get(fid)
	if t != null and int(t.n) == done.size():
		return t
	t = {"n": done.size(), "guns": {}, "": {}, "picket": {}, "skyward": {}, "breaker": {}}
	if Strike13.ours(w, fid):
		for id in done:
			var row := Strike13.def("research", String(id))
			if row.has("role") and row.has("effect"):
				(t[row.role] as Dictionary).merge(row.effect, true)
	all[fid] = t
	return t


static func role(e: Dictionary) -> String:
	var r = _role.get(e.def)
	if r == null:
		r = String(Strike13.def("units", String(e.def)).get("ugv", NONE).get("role", ""))
		_role[e.def] = r
	return r


## Effects of drone e's role track.
static func fx(w: SimWorld, e: Dictionary) -> Dictionary:
	return tech(w, int(e.owner)).get(role(e), NONE)


static func global_fx(w: SimWorld, fid: int) -> Dictionary:
	return tech(w, fid).get("", NONE)


## Tier finished on a track (0 to 3), for the card and the sprite.
static func tier(w: SimWorld, fid: int, r: String, track: String) -> int:
	var n := 0
	for i in [1, 2, 3]:
		if (w.factions[fid].research.done as Array).has("ugv_%s_%s_t%d" % [r, track, i]):
			n = i
	return n


# ================================================================ where the projects run (Progression)
## A completed building of the side that can run `p` now (the current one first), else null.
static func lab(w: SimWorld, fid: int, p: Dictionary, cur := -1):
	var best = null
	for b in w.buildings_of(fid, String(p.facility)):
		if b.built and SimWorld.Ugv13.level_of(w, b) >= int(p.facility_level) and (best == null or int(b.id) == cur):
			best = b
	return best


## Is the side's active project one that runs in a building of the strike group?
static func active_row(w: SimWorld, fid: int) -> Dictionary:
	return Strike13.def("research", String(w.factions[fid].research.active))


## "" or why side fid cannot start strike project p here (asked by Progression after "already done", "another one runs" and the chain).
static func start_reason(w: SimWorld, fid: int, p: Dictionary, cmd: Dictionary) -> String:
	if not Strike13.on(w):
		return Strike13.NOT_ON
	var nm := String(Content.building(String(p.facility)).get("name", p.facility))
	var need := "Requires %s level %d." % [nm, int(p.facility_level)] if int(p.facility_level) > 1 else "Requires a completed %s." % nm
	if cmd.has("building_id"):
		var b: Dictionary = w.entities[int(cmd.building_id)]
		if String(b.def) != String(p.facility):
			return "This is researched in the %s." % nm
		if not b.built or SimWorld.Ugv13.level_of(w, b) < int(p.facility_level):
			return need
	elif lab(w, fid, p) == null:
		return need
	return w.can_afford(fid, p.cost)


# ================================================================ answers for the other systems
static func damage_mult(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> float:
	var m := 1.0
	if src.has(KEY):
		var f := fx(w, src)
		m *= float(f.get("damage", 1.0))
		if f.has("heavy_damage") and String(SimWorld.Combat.stats(t).armor) == "heavy":
			m *= float(f.heavy_damage)
	if t.has(KEY) and from_above(src, s):
		m *= float(fx(w, t).get("top_damage", 1.0))
	return m


## Drone attacks and hits from above: the net kit catches them.
static func from_above(src: Dictionary, s: Dictionary) -> bool:
	return bool(s.get("indirect", false)) or String(s.get("cls", "")) == "top_attack" or _flying_drone(String(src.get("def", "")))


static func _flying_drone(def: String) -> bool:
	if not _drone_src.has(def):
		var d := Content.unit(def)
		var cd: Dictionary = SimWorld.Airdef.cfg().get("counter_drone", {})
		_drone_src[def] = bool(d.get("drone", false)) or (cd.get("drone_roles", []) as Array).has(String(d.get("role", ""))) \
			or (cd.get("drone_aircraft", []) as Array).has(String(d.get("aircraft", ""))) or String(d.get("aircraft", "")).contains("drone")
	return _drone_src[def]


## Weapon range: Skywards against aircraft (their guns that also hit the ground reach further only while they aim at one).
static func range_mult(w: SimWorld, e: Dictionary, s: Dictionary) -> float:
	if not e.has(KEY) or float(s.range) <= 0.0:
		return 1.0
	var add := float(fx(w, e).get("air_range", 0.0))
	if add <= 0.0:
		return 1.0
	if not bool(s.get("air_only", false)):
		var t = w.entities.get(int(e.target))
		if t == null or t.kind != "unit" or not bool(SimWorld.Combat.stats(t).air_t):
			return 1.0
	return (float(s.range) + add) / float(s.range)


static func auto_accuracy(w: SimWorld, e: Dictionary, base: float) -> float:
	return float(fx(w, e).get("auto_accuracy", base))


## Vehicle speed (Pace71): band tracks, silent drive, the burst off the Bay's ramp.
static func speed_mult(w: SimWorld, e: Dictionary) -> float:
	var f := fx(w, e)
	var m := float(f.get("speed", 1.0))
	var u: Dictionary = e[KEY]
	if int(u.get("sd", 0)) > w.tick:
		m *= float(f.get("silent", {"speed": 1.0}).speed)
	if int(u.get("rb", 0)) > w.tick:
		m *= float(Strike13.def("buildings", "a_ugv_bay").abilities.ramp_launch.speed_mult)
	return m


## Rounds one shot uses (Supply.on_shot): heavier belts hold 50 % more, so a shot costs two thirds of a round.
static func ammo_use(w: SimWorld, e: Dictionary) -> float:
	return 1.0 / float(fx(w, e).get("ammo", 1.0))


## Any side with a finished row? (G6Hooks: the RANGE and SHOT bits)
static func any(w: SimWorld, key: String) -> bool:
	if not w.sys_state.has(KEY):
		return false
	for fid in w.factions:
		var t := tech(w, int(fid))
		for r in ["picket", "skyward", "breaker"]:
			if t[r].has(key):
				return true
	return false


## Armour tier 3: an L hull's decoys make one shot miss, an M or H hull shoots one rocket or missile down.
static func shot_blocked(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary, _at: Vector2) -> bool:
	var u = t.get(KEY)
	if u == null or not w.is_enemy(int(src.get("owner", -1)), int(t.owner)):
		return false
	var f := fx(w, t)
	if not f.has("aps_s"):
		return false
	var light: bool = String(SimWorld.Ugv13.ugv(String(t.def)).hull) == "l"
	var k := "dc" if light else "ap"
	if int(u.get(k, 0)) > w.tick or (not light and not bool(s.get("guided", false)) and not ["at", "top_attack"].has(String(s.get("cls", "")))):
		return false
	u[k] = w.tick + int(f["decoy_s" if light else "aps_s"]) * T
	w.emit("UgvApsIntercept", {"id": int(t.id), "owner": int(t.owner), "by": "decoy" if light else "aps", "pos": t.pos, "from": src.get("pos", t.pos)})
	return true


## A silent drone is seen only by sides that have something within half its sight of it (u.sp, refreshed with the links).
static func visible_to(w: SimWorld, fid: int, t: Dictionary) -> bool:
	var u = t.get(KEY)
	if u == null or int(u.get("sd", 0)) <= w.tick or w.tick - int(t.get("last_fired_tick", -100000)) <= FIRED_SEEN:
		return true
	return fid == int(t.owner) or w.is_ally(fid, int(t.owner)) or (u.get("sp", []) as Array).has(fid)


# ================================================================ steps (called by Ugv13)
## Every look at the links: hull fitted to the armour tier, who sees a silent drone.
static func look(w: SimWorld, e: Dictionary) -> void:
	fit(w, e)
	var u: Dictionary = e[KEY]
	if u.has("sd"):
		if int(u.sd) <= w.tick:
			u.erase("sd")
			u.erase("sp")
		else:
			_spot(w, e, u)


## Reactive tiles: 20 % more hit points on every hull, also one built before the project was finished (the same share stays).
static func fit(w: SimWorld, e: Dictionary) -> void:
	var u: Dictionary = e[KEY]
	var k := float(fx(w, e).get("hp", 1.0))
	var was := float(u.get("hp", 1.0))
	if k == was:
		return
	e.max_hp = snappedf(float(Content.unit(String(e.def)).hp) * k, 1.0 / 1024.0)
	e.hp = minf(snappedf(float(e.hp) * k / was, 1.0 / 1024.0), float(e.max_hp))
	u.hp = k


static func _spot(w: SimWorld, e: Dictionary, u: Dictionary) -> void:
	var cut := float(fx(w, e).get("silent", {"detect": 1.0}).detect)
	var out := []
	for kind in ["unit", "building"]:
		for x in SimIndex.of(w, kind):
			var fid := int(x.owner)
			if not SimIndex.alive(w, x) or out.has(fid) or not w.is_enemy(int(e.owner), fid):
				continue
			if Vector2(x.pos).distance_to(e.pos) <= float(SimWorld.Combat.stats(x).sight) * cut:
				out.append(fid)
	out.sort()
	u.sp = out


## Mesh Relay Network: linked drones pass the link on. ids = this side's drones, ascending.
static func mesh(w: SimWorld, ids: Array, tall: Dictionary) -> void:
	var by := {}
	for id in ids:
		var e: Dictionary = w.entities[id]
		if global_fx(w, int(e.owner)).has("relay"):
			if not by.has(int(e.owner)):
				by[int(e.owner)] = [[], []]
			by[int(e.owner)][0 if SimWorld.Ugv13.linked(w, e[KEY]) else 1].append(e)
	for fid in by:
		var front: Array = by[fid][0]
		var dark: Array = by[fid][1].filter(func(e): return not e[KEY].has("fb") and not bool(e[KEY].ln))
		var r := float(global_fx(w, fid).relay)
		while not front.is_empty() and not dark.is_empty():
			var src := front.map(func(e): return [e.pos, r, Rect2i(w.cell_of(e.pos), Vector2i.ONE)])
			front = []
			for e in dark.duplicate():
				if SimWorld.Ugv13.in_link(w, e.pos, src, tall):
					e[KEY].ln = true
					dark.erase(e)
					if SimWorld.Ugv13.linked(w, e[KEY]):
						front.append(e)


## The cable: linked while it lies within its length of the Works; rough ground can cut it (the drone then drops out and is on radio).
static func cable(w: SimWorld, e: Dictionary, u: Dictionary) -> bool:
	var f: Dictionary = global_fx(w, int(e.owner)).get("fiber", NONE)
	if f.is_empty():
		u.erase("fb")
		return false
	var fb: Dictionary = u.fb
	var d := Vector2(e.pos).distance_to(fb.p)
	fb.p = e.pos
	if d > 0.0 and rough(w, w.cell_of(e.pos)):
		var before := int(float(fb.m) / float(f.snag_tiles))
		fb.m = snappedf(float(fb.m) + d, 1.0 / 1024.0)
		var n := int(float(fb.m) / float(f.snag_tiles))
		if n > before and SimWorld.Ugv13.roll(w, int(e.id), w.tick, 3, 100) < int(f.snag_pct):
			u.erase("fb")
			u.du = w.tick + int(SimWorld.Ugv13.link_rule().jam.drop_max_ticks)
			w.emit("UgvCableCut", {"id": int(e.id), "owner": int(e.owner)})
			return false
	return Vector2(e.pos).distance_to(fb.at) <= float(f.radius)


static func rough(w: SimWorld, c: Vector2i) -> bool:
	var t := w.terrain_at(c)
	return t == Terrain.FOREST or (Terrain.passable(t, "vehicle") and Terrain.speed_mult(t, "vehicle") < 1.0)


## Munitions in the air.
static func loiter_step(w: SimWorld, st: Dictionary) -> void:
	if not st.has("loiter"):
		return
	for m in (st.loiter as Array).duplicate():
		m.left = int(m.left) - 1
		if int(m.left) > 0:
			continue
		st.loiter.erase(m)
		_strike(w, m)
	if st.loiter.is_empty():
		st.erase("loiter")


static func _strike(w: SimWorld, m: Dictionary) -> void:
	var row: Dictionary = Strike13.def("research", "ugv_breaker_weapon_t3").effect.loiter
	var wd := Content.weapon(String(row.weapon))
	var src := {"id": int(m.id), "kind": "unit", "def": String(m.def), "owner": int(m.fid), "pos": m.from, "facing": 0.0}
	var s: Dictionary = SimWorld.Combat.stats(src).duplicate()
	s.merge({"weapon": String(row.weapon), "cls": String(wd["class"]), "damage": float(wd.damage), "guided": true, "indirect": false, "splash": 0.0,
		"air_only": false, "salvo": 1, "setup": 0}, true)
	var t = w.entities.get(int(m.t))
	if t == null or not w.is_enemy(int(m.fid), int(t.get("owner", -1))) or SimWorld.Combat.dist_to(m.at, t) > float(row.search):
		t = null
		var best := INF
		for c in SimWorld.G4bMech.near_units(w, m.at, float(row.search)):   # it circles and takes the nearest enemy vehicle or soldier it finds
			var d := Vector2(c.pos).distance_to(m.at)
			if w.is_enemy(int(m.fid), int(c.owner)) and not bool(SimWorld.Combat.stats(c).is_air) and (d < best or (d == best and int(c.id) < int(t.id))):
				t = c
				best = d
	if t == null:
		w.emit("UgvLoiterLost", {"id": int(m.id), "owner": int(m.fid), "pos": m.at})
		return
	w.emit("ShotFired", {"shooter": int(m.id), "target": int(t.id), "weapon": s.weapon, "hit": true, "from": Vector2(t.pos) + Vector2(-0.6, -0.6), "to": t.pos, "indirect": false})
	if SimWorld.G6Hooks.shot_blocked(w, src, s, t, t.pos):
		return
	s.damage = float(s.damage) * SimWorld.G6Hooks.damage_mult(w, src, s, t)
	SimWorld.Combat.Damage.apply_hit(w, src, t, s, true)


# ================================================================ orders
## "" or why these drones (own ones, checked by Ugv13) cannot do it.
static func reason(w: SimWorld, cmd: Dictionary, list: Array) -> String:
	var g := global_fx(w, int(cmd.issuer))
	match String(cmd.type):
		"ugv_silent":
			var can := list.filter(func(e): return fx(w, e).has("silent"))
			if can.is_empty():
				return "Requires research: Silent Drive."
			var ready := can.filter(func(e): return int(e.get(KEY, NONE).get("sr", 0)) <= w.tick)
			return "" if not ready.is_empty() else "Silent Drive recharges: %d s." % ceili(float(_soonest(can, "sr") - w.tick) / T)
		"ugv_fiber":
			if not g.has("fiber"):
				return "Requires research: Fiber-Optic Spool."
			if not bool(cmd.get("on", true)):
				return ""
			return "" if list.any(func(e): return _anchor(w, e) != null) else "Lay the cable within %d tiles of the drone's UGV Works." % int(g.fiber.radius)
		"ugv_loiter":
			var pods := list.filter(func(e): return fx(w, e).has("loiter"))
			if pods.is_empty():
				return "Requires research: Loitering munitions." if list.any(func(e): return role(e) == "breaker") else "Only Breakers launch loitering munitions."
			var ready := pods.filter(func(e): return int(e.get(KEY, NONE).get("lc", 0)) <= w.tick)
			if ready.is_empty():
				return "Reloading: %d s." % ceili(float(_soonest(pods, "lc") - w.tick) / T)
			var at = _aim(w, cmd)
			if at is String:
				return at
			var r := float(fx(w, ready[0]).loiter.range)
			return "" if ready.any(func(e): return Vector2(e.pos).distance_to(at) <= r) else "Out of range (%d tiles)." % int(r)
	return "Unknown UGV order."


static func _soonest(list: Array, k: String) -> int:
	return int(list.map(func(e): return int(e[KEY].get(k, 0))).min())


## The Works the cable runs from, when the drone stands within its length; null otherwise.
static func _anchor(w: SimWorld, e: Dictionary):
	var b = w.entities.get(int(e.get(KEY, {"home": -1}).home))
	return b.pos if b != null and Vector2(b.pos).distance_to(e.pos) <= float(global_fx(w, int(e.owner)).fiber.radius) else null


## Where the munitions go: a position, or a String that says why not.
static func _aim(w: SimWorld, cmd: Dictionary):
	if cmd.has("target_id"):
		var t = w.entities.get(int(cmd.target_id))
		if t == null or not w.is_enemy(int(cmd.issuer), int(t.get("owner", -1))) or not SimWorld.Fog.entity_visible(w, int(cmd.issuer), t):
			return "Pick an enemy you can see."
		if t.kind == "unit" and bool(SimWorld.Combat.stats(t).is_air):
			return "Loitering munitions hit ground targets only."
		return Vector2(t.pos)
	var p = cmd.get("target")
	if not (p is Vector2 or p is Vector2i) or not w.in_bounds(w.cell_of(Vector2(p))):
		return "Pick a target on the map."
	return Vector2(p)


static func apply(w: SimWorld, cmd: Dictionary, list: Array) -> void:
	for e in list:
		var u: Dictionary = SimWorld.Ugv13._rec(w, e)
		match String(cmd.type):
			"ugv_silent":
				var f: Dictionary = fx(w, e).get("silent", NONE)
				if not f.is_empty() and int(u.get("sr", 0)) <= w.tick:
					u.sd = w.tick + int(f.s) * T
					u.sr = int(u.sd) + int(f.recharge_s) * T
					_spot(w, e, u)
					w.emit("UgvSilent", {"id": int(e.id), "owner": int(e.owner)})
			"ugv_fiber":
				u.erase("fb")
				if bool(cmd.get("on", true)):
					var a = _anchor(w, e)
					if a != null:
						u.fb = {"at": a, "m": 0.0, "p": e.pos}
						u.erase("du")
			"ugv_loiter":
				_launch(w, cmd, e, u)


static func _launch(w: SimWorld, cmd: Dictionary, e: Dictionary, u: Dictionary) -> void:
	var f: Dictionary = fx(w, e).get("loiter", NONE)
	if f.is_empty() or int(u.get("lc", 0)) > w.tick:
		return
	var at: Vector2 = _aim(w, cmd)
	var d := Vector2(e.pos).distance_to(at)
	if d > float(f.range):
		return
	u.lc = w.tick + int(f.recharge_s) * T
	var st: Dictionary = w.sys_state[KEY]
	if not st.has("loiter"):
		st.loiter = []
	for i in int(f.count):
		var n := maxi(1, ceili(d / float(f.speed) * T)) + 6 * i
		st.loiter.append({"id": int(e.id), "def": String(e.def), "fid": int(e.owner), "t": int(cmd.get("target_id", -1)), "at": at, "from": e.pos, "left": n, "total": n})
	e.last_fired_tick = w.tick
	w.emit("UgvLoiter", {"id": int(e.id), "owner": int(e.owner), "from": e.pos, "to": at})
