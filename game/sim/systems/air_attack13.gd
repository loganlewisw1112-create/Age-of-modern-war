extends RefCounted
## G13 slice 5, module "attack" of the aircraft core (AIR-03, the Wyvern): strike, patrol and move, and the shooting helpers every module uses.
## Attack mode (owner): strafing runs where enemy anti-air reaches the target or the target moves; a hover at stand-off range against a fixed
## target nobody guards. The player may set it. Missiles and cannon come out of the pack its hangar loaded; an unfinished strike goes on after service.

const Combat = preload("res://sim/systems/combat.gd")
const Damage = preload("res://sim/systems/damage.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")

const MISSILE := "ua_wyvern_missile"
const CANNON := "ua_wyvern_cannon"
const MODES := ["auto", "strafe", "hover"]
const LOST_TICKS := 100      # out of sight this long, the target is given up
const NOTHING_TICKS := 200   # over a target area with nothing left in it


static func _k() -> Variant:
	return SimWorld.Network13.AirWing13.Craft13


# ---------------------------------------------------------------- shared by the modules
## A weapon's numbers, made fresh at each call (no static state: the view may ask from its own thread). In a loop: ask once, hand it down.
static func ws(id: String) -> Dictionary:
	return SimWorld.Vanta7._wstats(id)


static func seen(w: SimWorld, fid: int, t: Dictionary) -> bool:
	return SimWorld.Fog.is_visible(w, fid, t.pos) if t.kind == "building" else Combat._seen(w, fid, t)


## Enemy units and buildings within r of p that side fid sees, by id.
static func enemies(w: SimWorld, fid: int, p: Vector2, r: float, buildings: bool) -> Array:
	var out: Array = []
	for what in (["unit", "building"] if buildings else ["unit"]):
		for t in SimIndex.of(w, what):
			if int(t.owner) != fid and p.distance_to(t.pos) <= r and w.entities.has(int(t.id)) and w.is_enemy(fid, int(t.owner)) and seen(w, fid, t):
				out.append(t)
	return in_order(out, func(_t): return 0)


## Sorted by key(entity), then by id: with plain numbers, many times cheaper than a comparison in script.
static func in_order(list: Array, key: Callable) -> Array:
	if list.size() < 2:
		return list
	var by := {}
	var keys: Array = []
	for t in list:
		by[int(t.id)] = t
		keys.append([key.call(t), int(t.id)])
	keys.sort()
	return keys.map(func(k): return by[k[1]])


## How far the nearest enemy unit within r of p is that side fid sees, or INF. Whether one is seen is the dear question: the nearest is asked first.
static func closest(w: SimWorld, fid: int, p: Vector2, r: float) -> float:
	var list: Array = []
	var first: Array = [INF, {}]
	for t in SimIndex.of(w, "unit"):
		if int(t.owner) == fid:
			continue
		var d := p.distance_to(t.pos)
		if d <= r and w.entities.has(int(t.id)) and w.is_enemy(fid, int(t.owner)):
			list.append([d, t])
			if d < first[0]:
				first = list[-1]
	if list.is_empty() or seen(w, fid, first[1]):
		return first[0]   # nearly always
	list.sort_custom(func(a, b): return a[0] < b[0])
	for near in list:
		if seen(w, fid, near[1]):
			return near[0]
	return INF


static func nearest(list: Array, p: Vector2, ok: Callable) -> Dictionary:
	var best := {}
	var near := INF
	for t in list:
		var d := p.distance_squared_to(t.pos)
		if d < near and ok.call(t):
			near = d
			best = t
	return best


## One shot, hit or miss, past the target's own defences.
static func shoot(w: SimWorld, e: Dictionary, id: String, t: Dictionary, mount: String) -> void:
	var s := ws(id)
	var hit := w.rng.randf() < float(s.accuracy)
	var blocked: bool = SimWorld.G6Hooks.shot_blocked(w, e, s, t, t.pos)
	e.firing = 6
	w.emit("ShotFired", {"shooter": int(e.id), "target": int(t.id), "weapon": id, "hit": hit and not blocked, "from": Vector2(e.pos), "to": Vector2(t.pos), "indirect": false, "vt": mount})
	if blocked:
		return
	var at := Vector2(t.pos)
	Damage.apply_hit(w, e, t, SimWorld.Design13.hit(w, e, s, t), hit)   # slice 7: packages of a design
	if hit and float(s.splash) > 0.0:
		var half := s.merged({"damage": float(s.damage) * 0.5}, true)
		for o in enemies(w, int(e.owner), at, float(s.splash), false):
			if int(o.id) != int(t.id) and w.entities.has(int(o.id)) and Combat.can_target(s, o):
				Damage.apply_hit(w, e, o, SimWorld.Design13.hit(w, e, half, o), true)


static func off_nose(e: Dictionary, p: Vector2) -> float:
	return wrapf((p - Vector2(e.pos)).angle() - float(e.facing), -PI, PI)


static func point_error(w: SimWorld, m: Dictionary) -> String:
	if typeof(m.get("target")) != TYPE_VECTOR2 or not (m.target as Vector2).is_finite():
		return "Choose where it shall go."
	return "" if w.in_bounds(w.cell_of(m.target)) else "That is outside the map."


# ---------------------------------------------------------------- the module
static func mission_error(w: SimWorld, c: Dictionary, m: Dictionary) -> String:
	if not MODES.has(m.get("mode", "auto")):
		return "This order is not valid."
	if String(m.kind) != "strike" or not m.has("target_id"):
		return point_error(w, m)
	var t: Dictionary = w.entities.get(int(m.target_id), {})
	if t.is_empty() or not t.kind in ["unit", "building"] or not w.is_enemy(int(c.owner), int(t.owner)) or not seen(w, int(c.owner), t):
		return "Target not visible."
	return "" if Combat.can_target(ws(MISSILE), t) else "The Wyvern cannot attack aircraft."


static func attack_order(w: SimWorld, c: Dictionary, target: int) -> Dictionary:
	var m := {"kind": "strike", "target_id": target}
	return m if mission_error(w, c, m) == "" else {}


static func unfinished(w: SimWorld, c: Dictionary) -> bool:
	var m: Dictionary = c.mission
	return String(m.get("kind", "")) == "patrol" or String(m.get("kind", "")) == "strike" and (not m.has("target_id") or w.entities.has(int(m.target_id)))


static func opens(_c: Dictionary) -> bool:
	return false


static func docked(_w: SimWorld, c: Dictionary) -> void:
	for key in ["aim_id", "mode", "at", "seen", "cd_m", "cd_c", "door", "idle"]:
		c.erase(key)


static func begin(w: SimWorld, c: Dictionary, _e: Dictionary) -> void:
	c.leg = "go"
	c.aim_id = int(c.mission.get("target_id", -1))
	c.seen = w.tick
	c.idle = 0


static func _valid(w: SimWorld, c: Dictionary, s: Dictionary) -> Dictionary:
	var t: Dictionary = w.entities.get(int(c.get("aim_id", -1)), {})
	if t.is_empty() or not t.has("owner") or not w.is_enemy(int(c.owner), int(t.owner)) or not Combat.can_target(s, t):
		return {}
	if seen(w, int(c.owner), t):
		c.seen = w.tick
	return t if t.kind == "building" or w.tick - int(c.seen) <= LOST_TICKS else {}


## What hangs in its bay: the missile, or the other loadout (Squad13).
static func bay(c: Dictionary) -> String:
	return SimWorld.Network13.AirWing13.Squad13.weapon(c)


static func _target(w: SimWorld, c: Dictionary, e: Dictionary) -> Dictionary:
	var s := ws(bay(c))
	var t := _valid(w, c, s)
	if not t.is_empty() or c.mission.has("target_id") or (w.tick + int(c.id)) % 10 != 0:
		return t
	var at: Vector2 = c.mission.target
	if Vector2(e.pos).distance_to(at) > 20.0:
		return {}
	t = nearest(enemies(w, int(c.owner), at, SimWorld.Network13.AirWing13.C5.wing_rule("patrol"), true), e.pos, func(o): return Combat.can_target(s, o))
	c.aim_id = int(t.get("id", -1))
	c.seen = w.tick
	if not t.is_empty():
		c.leg = "go"
	return t


static func _mode(w: SimWorld, c: Dictionary, t: Dictionary) -> String:
	if int(c.am.missiles) <= 0:
		return "strafe"   # the cannon only reaches in a run
	var asked := String(c.mission.get("mode", "auto"))
	if asked != "auto":
		return asked
	return "strafe" if t.kind == "unit" and bool(t.get("moving", false)) or SimWorld.Network13.AirWing13.aa_covers(w, int(c.owner), t.pos) else "hover"


static func tick(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var K: Variant = _k()
	var T: Dictionary = K.kind(c)
	var m: Dictionary = c.mission
	if m.kind == "move":
		c.leg = "hold"
		K.climb(c, K.cruise_alt(c))
		K.hold(w, c, e, m.target)
		return
	if int(c.am.missiles) <= 0 and int(c.am.cannon) <= 0:
		K.send_home(w, c, true)
		return
	var t := _target(w, c, e)
	if t.is_empty():
		if m.has("target_id"):
			K.send_home(w, c)
			return
		c.leg = "hold"
		K.climb(c, K.cruise_alt(c))
		K.hold(w, c, e, m.target)
		if m.kind == "strike" and Vector2(e.pos).distance_to(m.target) < 6.0:
			c.idle = int(c.get("idle", 0)) + 1
			if int(c.idle) > NOTHING_TICKS:
				K.send_home(w, c)
		return
	c.idle = 0
	_attack(w, c, e, t, K, T)


static func _attack(w: SimWorld, c: Dictionary, e: Dictionary, t: Dictionary, K: Variant, T: Dictionary) -> void:
	var at := Vector2(t.pos)
	var d := Vector2(e.pos).distance_to(at)
	match String(c.leg):
		"station":
			K.climb(c, 300)
			if (w.tick + int(c.id)) % 20 == 0 and _mode(w, c, t) == "strafe":
				c.leg = "run"
				return
			if Vector2(c.at).distance_to(at) > float(ws(bay(c)).range):
				c.at = K.clamp_in(w, at + (Vector2(e.pos) - at).normalized() * float(T.station))
			if K.steer(w, c, e, c.at, true):
				K.turn_to(c, e, (at - Vector2(e.pos)).angle())
		"run":
			K.climb(c, 200)
			K.steer(w, c, e, at, false, float(T.dash))
			if d < 1.5:
				c.leg = "past"
				c.at = K.clamp_in(w, at + Vector2.from_angle(float(e.facing)) * float(T.overshoot))
		"past":
			K.climb(c, 450)
			if K.steer(w, c, e, c.at, false):
				_approach(w, c, e, t, K, T)
		_:
			c.leg = "go"
			K.climb(c, K.cruise_alt(c))
			K.steer(w, c, e, at, false, float(T.dash) if d > 20.0 else -1.0)
			if d < float(T.station) + 5.0:
				_approach(w, c, e, t, K, T)


static func _approach(w: SimWorld, c: Dictionary, e: Dictionary, t: Dictionary, K: Variant, T: Dictionary) -> void:
	c.leg = "run" if _mode(w, c, t) == "strafe" else "station"
	c.at = K.clamp_in(w, Vector2(t.pos) + (Vector2(e.pos) - Vector2(t.pos)).normalized() * float(T.station))


static func guns(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	e.wing13.door = w.tick < int(c.get("door", 0))
	if String(c.act) != "mission" or not String(c.leg) in ["station", "run"]:
		return
	var s := ws(bay(c))
	var t := _valid(w, c, s)
	if t.is_empty() or not seen(w, int(c.owner), t):
		return
	var d := Vector2(e.pos).distance_to(t.pos)
	var off := absf(off_nose(e, t.pos))
	if int(c.am.missiles) > 0 and off < 0.35 and d <= float(s.range) and w.tick >= int(c.get("cd_m", 0)):
		c.cd_m = w.tick + int(float(s.cooldown) * 20.0)
		c.door = w.tick + 15   # the bay opens only to fire
		e.wing13.door = true
		c.am.missiles = int(c.am.missiles) - 1
		shoot(w, e, bay(c), t, "bay")
	if String(c.leg) == "run" and int(c.am.cannon) > 0 and off < 0.25 and d <= float(ws(CANNON).range) and w.tick >= int(c.get("cd_c", 0)) and w.entities.has(int(t.id)):
		c.cd_c = w.tick + 2
		c.am.cannon = maxi(0, int(c.am.cannon) - int(Content.weapon(CANNON).rounds))
		shoot(w, e, CANNON, t, "nose")


static func page(_w: SimWorld, c: Dictionary) -> Dictionary:
	return {"mode": String((c.mission as Dictionary).get("mode", "auto")), "target_id": int(c.get("aim_id", -1))}
