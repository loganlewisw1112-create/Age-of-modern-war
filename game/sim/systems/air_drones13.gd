extends RefCounted
## G13 slice 5 AIR-07: the Furies in the air (air_furies13.gd has their floor). Each is an ordinary launched-drone unit, so every weapon, CIWS, net and jammer
## that takes drones takes them; here is what they do. flights {unit id: R}:
##   R {id, floor, owner, type, nose, t (ticks of charge left), leg out | go | work | dive | home | wait, at (its area), target (unit or building id, -1), n (grenades left), cd, vx, vy
##     (tiles a tick), auto, idle}
## Cheap by design: a drone thinks every 4th tick and only flies on the others, and all that work one area share one list of targets, looked up once a second
##   (state.scan), so the cost grows with the drones outside, not with the store or the enemies. It is a straight walk in ascending id, no random source.
## Strix: warhead (dives in, used up), bomblet (drops six in a pass, flies home) or jammer. Harpy: grenades from a hover, a dive, or a jammer. Halo: a proximity charge against
##   drones and helicopters, or a jammer. A jammer nose is a def with a `jammer` field: enemy drones in it drop and guided shots into it miss (Counterdrone).
## Nobody perches: with nothing left to do, or little charge, a drone flies home and drops into the reload feed.

const C5 = preload("res://sim/systems/content13_s5.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")
const Combat = preload("res://sim/systems/combat.gd")
const Damage = preload("res://sim/systems/damage.gd")
const Movement = preload("res://sim/systems/movement.gd")
const HotState = preload("res://sim/hot_state.gd")
const Q := 1.0 / 1024.0
const WEAPONS := {"warhead": "ua_strix_warhead", "bomblet": "ua_strix_bomblet", "grenade": "ua_harpy_grenade", "dive": "ua_harpy_dive", "charge": "ua_halo_charge"}
const DIVERS := ["warhead", "dive", "charge"]
const FAST := 8.5


static func _furies() -> Variant:
	return SimWorld.Network13.AirWing13.Furies13


static func _rule(id: String) -> int:
	return int(C5.furies("swarm")[id])


# ---------------------------------------------------------------- out and in
static func launch(w: SimWorld, F: Dictionary, o: Dictionary, k: int) -> void:
	var T: Dictionary = C5.furies("types")[o.type]
	var portal: Vector2 = SimWorld.Network13.AirWing13.Craft13.portal_pos(w, int(F.bunker))
	var a := TAU * k / 8.0
	var id := w.spawn_unit(String(T.unit) + ("_j" if o.nose == "jammer" else ""), int(F.owner), _snap(portal + Vector2.from_angle(a)))
	var e: Dictionary = w.entities[id]
	e.facing = snappedf(a, Q)
	var v := Vector2.from_angle(a) * float(T.speed) * 0.05
	_furies().state(w).flights[id] = {"id": id, "floor": int(F.id), "owner": int(F.owner), "type": String(o.type), "nose": String(o.nose), "t": int(T.life), "leg": "out", "at": Vector2(o.target), "target": int(o.target_id),
		"n": int(T.drops), "cd": 15, "vx": v.x, "vy": v.y, "auto": bool(o.get("auto", false)), "idle": 0}
	e.fury13 = {"type": String(o.type), "nose": String(o.nose), "leg": "out"}
	HotState.touch(w, id)
	_emit(w, "AirDroneLaunched", F, id, {"drone": String(o.type), "nose": String(o.nose)})


static func _emit(w: SimWorld, type: String, F: Dictionary, id: int, data := {}) -> void:
	w.emit(type, {"owners": [int(F.owner)], "id": id, "building_id": int(F.bunker), "floor_id": int(F.id)}.merged(data, true))


## Into the reload feed.
static func stow(w: SimWorld, F: Dictionary, id: int) -> void:
	var R: Dictionary = _furies().state(w).flights[id]
	_furies()._fit(F)
	var e: Dictionary = w.entities[id]
	var where := "broken" if float(e.hp) * 100.0 < float(e.max_hp) * float(C5.furies("store").broken_percent) else "worn"
	F[where][R.type] = int(F[where][R.type]) + 1
	_furies().state(w).flights.erase(id)
	w.entities.erase(id)
	HotState.touch(w, id)
	_emit(w, "AirDroneHome", F, id, {"drone": String(R.type)})


static func go_home(R: Dictionary) -> void:
	R.leg = "home"
	R.target = -1


## Gone: `used` (its own charge) or lost.
static func _gone(w: SimWorld, R: Dictionary, used: bool, cause: String) -> void:
	var F: Dictionary = _furies().floor_of(w, int(R.floor))
	_furies().state(w).flights.erase(int(R.id))
	if w.entities.has(int(R.id)):
		SimWorld.Strikes._remove(w, w.entities[int(R.id)], cause)
	if F.is_empty():
		return
	F["used" if used else "lost"] = int(F["used" if used else "lost"]) + 1
	_emit(w, "AirDroneUsed" if used else "AirDroneLost", F, int(R.id), {"drone": String(R.type), "cause": cause})


# ---------------------------------------------------------------- targets
## Ids of what side fid can see of the enemy within r of a point, nearest first: "ground" (units and buildings a warhead can hit) or "sky" (drones, helicopters, transports; not
## the fast jets). Looked up at most once a second for each area, and kept in the state, so a loaded match has the same list.
static func scan(w: SimWorld, fid: int, at: Vector2, r: int, what: String) -> Array:
	var all: Dictionary = _furies().state(w).scan
	var key := "%s:%d:%d:%d:%d" % [what, fid, floori(at.x / 2.0), floori(at.y / 2.0), r]
	var hit: Dictionary = all.get(key, {})
	if hit.is_empty() or w.tick - int(hit.tick) >= _rule("scan"):
		var list: Array
		if what == "sky":
			list = SimWorld.Network13.AirWing13.Basilisk13.air_enemies(w, fid).filter(func(t): return at.distance_to(t.pos) <= r and _hunted(t))
		else:
			list = Attack13.enemies(w, fid, at, float(r), r <= _rule("area")).filter(func(t): return SimWorld.Air.is_landed(t))
		list.sort_custom(func(a, b): return a.id < b.id if at.distance_squared_to(a.pos) == at.distance_squared_to(b.pos) else at.distance_squared_to(a.pos) < at.distance_squared_to(b.pos))
		hit = {"tick": w.tick, "ids": list.map(func(t): return int(t.id))}
		all[key] = hit
	return hit.ids


static func _hunted(t: Dictionary) -> bool:
	return float(Content.unit(String(t.def)).get("speed", 0.0)) < FAST or bool(Content.unit(String(t.def)).get("launched_drone", false))


static func target_error(w: SimWorld, fid: int, type: String, t: Dictionary) -> String:
	if t.is_empty() or not t.get("kind", "") in ["unit", "building"] or not w.is_enemy(fid, int(t.owner)):
		return "Target not visible."
	var flies: bool = not SimWorld.Air.is_landed(t)
	if flies != (type == "halo"):
		return "A Halo hunts drones and helicopters." if type == "halo" else "It cannot reach aircraft: send Halos."
	return "" if Attack13.seen(w, fid, t) or flies and SimWorld.Airdef.radar_covers(w, fid, t.pos) else "Target not visible."


static func _aim(w: SimWorld, R: Dictionary) -> Dictionary:
	var t: Dictionary = w.entities.get(int(R.target), {})
	if t.is_empty() or not t.has("owner") or not w.is_enemy(int(R.owner), int(t.owner)):
		return {}
	return t if SimWorld.Air.is_landed(t) != (R.type == "halo") else {}


## The next target of its area; neighbours in the swarm take different ones.
static func _pick(w: SimWorld, R: Dictionary) -> Dictionary:
	var r := _rule("area")
	if bool(R.auto):
		r = _rule("air_range" if R.type == "halo" else "ground_range")
	var ids := scan(w, int(R.owner), R.at, r, "sky" if R.type == "halo" else "ground")
	for i in mini(ids.size(), 6):
		var id := int(ids[(int(R.id) + i) % ids.size()])
		R.target = id
		var t := _aim(w, R)
		if not t.is_empty():
			return t
	R.target = -1
	return {}


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld, S: Dictionary) -> void:
	if w.tick % 200 == 0:
		for key in S.scan.keys():
			if w.tick - int(S.scan[key].tick) > 200:
				S.scan.erase(key)
	var ids: Array = S.flights.keys()
	ids.sort()
	var think := _rule("think")
	for id in ids:
		var R: Dictionary = S.flights[id]
		if not w.entities.has(id):
			_gone(w, R, false, "shot_down")
			continue
		var e: Dictionary = w.entities[id]
		R.t = int(R.t) - 1
		R.cd = int(R.cd) - 1
		if int(R.t) <= 0:
			_gone(w, R, false, "spent")
			continue
		if (w.tick + id) % think == 0:
			_think(w, R, e)
		if R.leg == "dive" and _strike(w, R, e):
			continue
		if R.vx != 0.0 or R.vy != 0.0:
			HotState.set_pos(w, id, _snap(SimWorld.Airfield.clamp_in(w, Vector2(e.pos.x + R.vx, e.pos.y + R.vy))))
	for id in ids:   # hit by one that came after it in this tick
		if S.flights.has(id) and not w.entities.has(id):
			_gone(w, S.flights[id], false, "shot_down")


static func _snap(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, Q), snappedf(p.y, Q))


## Toward a point: what flies on a jet turns in an arc, the others almost on the spot; `stop` comes to a hover there.
static func _fly(R: Dictionary, e: Dictionary, goal: Vector2, speed: float, stop: bool) -> float:
	var T: Dictionary = C5.furies("types")[R.type]
	var to := goal - Vector2(e.pos)
	var d := to.length()
	if stop and d < 0.4:
		R.vx = 0.0
		R.vy = 0.0
		return d
	var step := deg_to_rad(float(T.turn)) * 0.05 * _rule("think")
	var a := float(e.facing) + clampf(wrapf(to.angle() - float(e.facing), -PI, PI), -step, step)
	e.facing = snappedf(wrapf(a, -PI, PI), Q)
	var v := minf(speed, d * 5.0) if stop else speed   # it would overshoot between two thoughts
	R.vx = snappedf(cos(a) * v * 0.05, Q)
	R.vy = snappedf(sin(a) * v * 0.05, Q)
	return d


static func _orders(w: SimWorld, R: Dictionary, e: Dictionary) -> void:
	var o: Dictionary = e.order
	match String(o.type):
		"attack":
			if target_error(w, int(R.owner), String(R.type), w.entities.get(int(o.get("target_id", -1)), {})) == "":
				R.target = int(o.target_id)
				R.at = Vector2(w.entities[int(R.target)].pos)
		"move", "attack_move":
			R.at = Vector2(o.get("target", e.path[-1] if not (e.path as Array).is_empty() else e.pos))
			R.target = -1
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	R.auto = false
	R.idle = 0
	R.leg = "go"


static func _think(w: SimWorld, R: Dictionary, e: Dictionary) -> void:
	if e.order.type != "idle":
		_orders(w, R, e)
	var T: Dictionary = C5.furies("types")[R.type]
	var speed := float(T.speed)
	var leg := String(R.leg)
	if leg == "out":
		if int(R.cd) <= 0:
			R.leg = "go"
		return
	if leg in ["home", "wait"]:
		_home(w, R, e, speed)
	elif leg != "dive" and int(R.t) < _way_home(w, R, e, speed):
		go_home(R)
	else:
		_work(w, R, e, T, speed)
	if e.fury13.leg != R.leg:
		e.fury13.leg = R.leg


static func _way_home(w: SimWorld, R: Dictionary, e: Dictionary, speed: float) -> int:
	var F: Dictionary = _furies().floor_of(w, int(R.floor))
	return 300 + int(Vector2(e.pos).distance_to(w.entities[int(F.bunker)].pos) / speed * 26.0) if not F.is_empty() else 0


## Over the portal it circles or hovers until the feed takes it (Furies13._tick_feed).
static func _home(w: SimWorld, R: Dictionary, e: Dictionary, speed: float) -> void:
	var F: Dictionary = _furies().floor_of(w, int(R.floor))
	if F.is_empty() or not _furies().holds(w, F):
		if not _furies().find_home(w, R):
			_fly(R, e, R.at, speed, true)
			return
		F = _furies().floor_of(w, int(R.floor))
	var at: Vector2 = SimWorld.Network13.AirWing13.Craft13.portal_pos(w, int(F.bunker))
	var ring := at + Vector2.from_angle(float(int(R.id) % 8) * TAU / 8.0) * 1.5
	R.leg = "wait" if _fly(R, e, ring, speed, true) < 2.0 else "home"


static func _work(w: SimWorld, R: Dictionary, e: Dictionary, T: Dictionary, speed: float) -> void:
	var t := _aim(w, R)
	if R.nose == "jammer":
		_jam(w, R, e, t, speed)
		return
	if t.is_empty():
		R.leg = "go"
		R.target = -1
		if (w.tick / _rule("think") + int(R.id)) % 3 == 0:
			t = _pick(w, R)
	if t.is_empty():
		_loiter(w, R, e, speed)
		return
	R.idle = 0
	var d := Vector2(e.pos).distance_to(t.pos)
	if DIVERS.has(R.nose):
		_fly(R, e, _lead(t, d / speed), speed, false)
		if d < 5.0 and absf(Attack13.off_nose(e, t.pos)) < 0.6:
			R.leg = "dive"
		return
	R.leg = "work" if d < 1.5 else "go"
	if T.body == "jet":
		_fly(R, e, t.pos, speed, false)   # one pass over it, dropping
	else:
		_fly(R, e, t.pos, speed, true)
	if d < 1.0 or int(R.n) < int(T.drops) and T.body == "jet":
		_drop(w, R, e, T)


static func _lead(t: Dictionary, secs: float) -> Vector2:
	if not bool(t.get("moving", false)):
		return t.pos
	return Vector2(t.pos) + Vector2.from_angle(float(t.get("facing", 0.0))) * float(Content.unit(String(t.def)).get("speed", 0.0)) * minf(secs, 1.0)


static func _loiter(w: SimWorld, R: Dictionary, e: Dictionary, speed: float) -> void:
	var d := Vector2(e.pos).distance_to(R.at)
	if d < 6.0:
		R.idle = int(R.idle) + _rule("think")
	if bool(R.auto) and int(R.idle) >= 20 or R.type != "strix" and int(R.idle) > _rule("idle"):
		go_home(R)   # a Harpy or a Halo flies on a task or is stowed; only a Strix loiters until it sees something
		return
	_circle(R, e, R.at, speed)


static func _circle(R: Dictionary, e: Dictionary, at: Vector2, speed: float) -> void:
	if Vector2(e.pos).distance_to(at) > 5.0:
		_fly(R, e, at, speed, false)
		return
	var a := (Vector2(e.pos) - at).angle() + 0.9
	_fly(R, e, at + Vector2.from_angle(a) * (2.0 + int(R.id) % 3), speed * 0.7, false)


## A jammer stays near its target, or over its area, until its charge runs low; by itself only as long as there is an enemy.
static func _jam(w: SimWorld, R: Dictionary, e: Dictionary, t: Dictionary, speed: float) -> void:
	R.leg = "work"
	if t.is_empty() and (w.tick / _rule("think") + int(R.id)) % 5 == 0:
		t = _pick(w, R)
		R.idle = 0 if not t.is_empty() else int(R.idle) + 5 * _rule("think")
		if t.is_empty() and bool(R.auto) and int(R.idle) > _rule("idle"):
			go_home(R)
			return
	_circle(R, e, t.pos if not t.is_empty() else R.at, speed)


## Bomblets and grenades: munitions falling from where it is (Strikes.drop_munition: a CIWS may still take them).
static func _drop(w: SimWorld, R: Dictionary, e: Dictionary, T: Dictionary) -> void:
	if int(R.cd) > 0:
		return
	R.cd = int(T.drop_gap)
	R.n = int(R.n) - 1
	SimWorld.Strikes.drop_munition(w, e, e.pos, 14, WEAPONS[R.nose])
	if int(R.n) <= 0:
		go_home(R)


## The last few tiles, watched every tick: true when it went off.
static func _strike(w: SimWorld, R: Dictionary, e: Dictionary) -> bool:
	var t := _aim(w, R)
	if t.is_empty():
		R.leg = "go"
		return false
	var T: Dictionary = C5.furies("types")[R.type]
	var v := float(T.speed) * float(T.dive)
	var to := Vector2(t.pos) - Vector2(e.pos)
	var d := to.length()
	if d > v * 0.05 + (0.5 if R.nose == "charge" else 0.2):
		var a := to.angle()
		e.facing = snappedf(a, Q)
		R.vx = snappedf(cos(a) * v * 0.05, Q)
		R.vy = snappedf(sin(a) * v * 0.05, Q)
		return false
	if R.nose == "charge":
		_burst(w, R, e, Vector2(t.pos))
	else:
		SimWorld.Strikes.detonate(w, e, t.pos, WEAPONS[R.nose], 1.0, 0.0)
	_gone(w, R, true, "impact")
	return true


## The Halo's proximity charge: everything of the enemy that flies close by.
static func _burst(w: SimWorld, R: Dictionary, e: Dictionary, at: Vector2) -> void:
	var s := Attack13.ws(WEAPONS.charge)
	var hits := 0
	for t in SimWorld.Network13.AirWing13.Basilisk13.air_enemies(w, int(R.owner)):
		var d := at.distance_to(t.pos)
		if d <= float(s.splash) and w.entities.has(int(t.id)) and Combat.can_target(s, t):
			hits += 1
			Damage.apply_hit(w, e, t, s.merged({"damage": float(s.damage) * (1.0 - 0.5 * d / float(s.splash))}, true), true)
	w.emit("DroneBlast", {"pos": at, "owner": int(R.owner), "src": int(e.id), "kind": "charge", "surface": "air", "hits": hits, "weapon": WEAPONS.charge})
