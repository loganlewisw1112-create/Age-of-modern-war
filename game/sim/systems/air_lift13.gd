extends RefCounted
## G13 slice 5, module "lift" of the aircraft core (AIR-04, the Gryphon): drop, extract, land, pad and move; launchers, chin gun, door guns, flares and jammers.
## Troops alone jump from a low hover; with a vehicle, or on the player's word, it touches down. It comes in with a glide and a flare, or in a corkscrew where
## enemy anti-air reaches the landing zone, and slides sideways over the zone while its troops get off (owner, 5A).

const Combat = preload("res://sim/systems/combat.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Gun = preload("res://sim/systems/air_attack13.gd")

const LAUNCHER := {"at": "ua_gryphon_missile", "frag": "ua_gryphon_frag"}   # the missile type is picked per salvo
const MINIGUN := "ua_gryphon_minigun"
const DOORGUN := "ua_gryphon_doorgun"
const SALVO := 4
const LOOK_TICKS := 10
const STUCK_TICKS := 200   # nobody could get off for this long: it leaves with them


## Wounded by the landing zone of an extract come along (owner's design, Gryphon point 11): its crew carries them up the ramp, by the medic module's own rules
## (air_seraph13.gd: carry, stow, deliver), and at home the medical lift takes them straight to the hospital floor. Is that full or missing, it says so and
## takes them to a hospital on the surface, or keeps them aboard, stable.
const BUILD := "build a hospital floor in its bunker, or a hospital on the surface."
const LOADED := "Its stretchers are not unloaded yet."
const NOBODY := "Nobody waits there any more."


static func _medic() -> Variant:
	return SimWorld.Network13.AirWing13.Seraph13


static func _k() -> Variant:
	return SimWorld.Network13.AirWing13.Craft13


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func cargo(c: Dictionary, w: SimWorld) -> Array:
	return _k().unit_of(w, c).get("cargo", [])


static func has_vehicle(list: Array) -> bool:
	return list.any(func(u): return String(Content.unit(String(u.def)).get("move_class", "foot")) != "foot")


## A light vehicle: light armour, not more hit points than the rule says, and no carrier itself.
static func light(def_id: String) -> bool:
	var d := Content.unit(def_id)
	return Transport.cargo_class_of(def_id).begins_with("vehicle") and String(d.get("armor", "")) == "light" and int(d.get("hp", 0)) <= SimWorld.Network13.AirWing13.C5.wing_rule("light_hp")


static func board_error(c: Dictionary, u: Dictionary) -> String:
	if not bool(c.wing13.open):
		return "It takes troops aboard only on the ground with its ramp down."
	return "" if Transport.cargo_class_of(String(u.def)) == "foot" or light(String(u.def)) else "It carries a light vehicle at most."


static func _jumps(w: SimWorld, c: Dictionary, m: Dictionary) -> bool:
	return m.kind == "drop" and String(m.get("mode", "auto")) != "land" and not has_vehicle(cargo(c, w))


static func mission_error(w: SimWorld, c: Dictionary, m: Dictionary) -> String:
	if m.kind == "deliver":
		return _medic().mission_error(w, c, m)
	if _k().below(c) and not _medic().patients(w, c).is_empty():
		return LOADED
	if m.kind == "pad":
		return SimWorld.Network13.AirTube13.pad_error(w, int(c.bunker))
	var err: String = Gun.point_error(w, m)
	if err != "" or m.kind == "move":
		return err
	if not String(m.get("mode", "auto")) in ["auto", "jump", "land"]:
		return "This order is not valid."
	var list := cargo(c, w)
	if m.kind == "drop" and list.is_empty():
		return "It has nobody aboard."
	if m.kind == "drop" and String(m.get("mode", "auto")) == "jump" and has_vehicle(list):
		return "A vehicle cannot jump: let it touch down."
	if m.kind == "extract" and _waiting(w, c, m).is_empty() and not _lying(w, c, m.target).is_empty():
		var takes := care(w, c)
		if takes == "":
			return "No hospital could take its wounded: " + BUILD
		if takes == "light" and not _lying(w, c, m.target).any(func(u): return _medic().light(w, u, _medic().eta(w, c, u.pos))):
			return "%s, and these are not: %s" % [_medic().surface_error(w, c), BUILD]
	elif m.kind == "extract" and _waiting(w, c, m).is_empty():
		return "Choose the troops it shall pick up."
	if not _jumps(w, c, m) and _k().landing_spot(w, c, w.cell_of(m.target), 6).x < 0:
		return "There is no open, level ground for it to land there."
	return ""


## The mission's own units that are alive, on their feet and still outside.
static func _waiting(w: SimWorld, c: Dictionary, m: Dictionary) -> Array:
	return (m.get("unit_ids", []) as Array).filter(func(id): return w.entities.has(int(id)) and w.entities[int(id)].kind == "unit" and int(w.entities[int(id)].owner) == int(c.owner) and not bool(w.entities[int(id)].get("wounded", false)))


## Which wounded somebody could take over from it: "all", "light" (there is only a Field Aid Station) or "" (nobody). The others stay where they are: aboard they
## would block its cabin for good.
static func care(w: SimWorld, c: Dictionary) -> String:
	if not _wing().Hospital13.of(w, int(c.bunker)).is_empty() or SimWorld.Medical._nearest_med(w, _medic()._probe(w, c), true, {}) != null:
		return "all"
	return "light" if SimWorld.Medical._nearest_med(w, _medic()._probe(w, c), false, {}) != null else ""


## The wounded of its side whom nobody else is going for, as far as its crew walks with a stretcher.
static func _lying(w: SimWorld, c: Dictionary, at: Vector2) -> Array:
	if not w.sys_state.has("medical"):
		return []
	return _medic().waiting(w, int(c.owner), int(c.id)).filter(func(u): return at.distance_to(u.pos) <= float(_k().kind(c).reach))


## An attack order points its launchers: it does not leave its mission.
static func attack_order(w: SimWorld, c: Dictionary, target: int) -> Dictionary:
	if fire_error(w, c, target, "at") == "":
		fire(w, c, target, "at")
	return {}


static func unfinished(w: SimWorld, c: Dictionary) -> bool:
	var m: Dictionary = c.mission
	return m.get("kind", "") == "drop" and not cargo(c, w).is_empty() or m.get("kind", "") == "extract" and (not _waiting(w, c, m).is_empty() or bool(m.get("more", false)))


static func opens(c: Dictionary) -> bool:
	return String((c.mission as Dictionary).get("kind", "")) in ["land", "pad"]


static func stow(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	_medic().stow(w, c, e)


static func unstow(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	_medic().unstow(w, c, e)


static func gone(w: SimWorld, c: Dictionary) -> void:
	_medic().gone(w, c)


static func docked(w: SimWorld, c: Dictionary) -> void:
	for key in ["at", "salvo", "pop", "cd_l", "cd_g", "cd_d", "list", "fg", "jg", "stuck", "side", "goal", "litters", "face", "hoist", "med", "fwd"]:
		c.erase(key)
	_medic().arrived(w, c)
	c.unit.wing13.pop = false
	if (c.again as Dictionary).is_empty() or c.again.kind == "extract":   # full, it could not take up the rest
		_wing().disembark(w, c)


static func begin(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var m: Dictionary = c.mission
	if m.kind == "deliver":
		_deliver(w, c, e, m, true)
		return
	for key in ["note", "face", "litters"]:
		c.erase(key)
	c.leg = "go"
	c.stuck = 0
	c.wait = 0
	c.erase("spot")
	c.at = Vector2(e.pos)
	if m.kind == "pad":
		return
	c.at = _k().clamp_in(w, m.target)
	if m.kind == "move" or _jumps(w, c, m):
		return
	var lying: Array = []
	if m.kind == "extract":
		var takes := care(w, c)
		m.care = takes != ""
		m.light = takes == "light"
		lying = _lying(w, c, m.target).filter(func(u): return not bool(m.light) or _medic().light(w, u, _medic().eta(w, c, u.pos))) if bool(m.care) else []
		if lying.is_empty() and _waiting(w, c, m).is_empty():
			c.note = NOBODY if not bool(m.light) else "%s, and nobody else waits there." % _medic().surface_error(w, c)
			_k().send_home(w, c)
			return
	var cell: Vector2i = _k().landing_spot(w, c, w.cell_of(m.target), 6)
	if cell.x < 0:
		c.why = "There is no open, level ground for it to land there."
		_k().send_home(w, c)
		return
	if m.kind == "extract":
		var place := {}
		if not lying.is_empty():
			place = _medic()._beside(w, c, _medic()._nearest(lying, m.target).pos, lying.map(func(u): return u.pos), int(_k().kind(c).reach) - 1)
		if not place.is_empty():
			cell = place.cell   # beside them, not on them, its ramp towards them
			c.face = float(place.face)
	c.spot = Vector2(cell)
	c.at = c.spot + Vector2(0.5, 0.5)


static func tick(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var K: Variant = _k()
	var T: Dictionary = K.kind(c)
	var m: Dictionary = c.mission
	if m.kind == "move":
		c.leg = "hold"
		K.climb(c, K.cruise_alt(c))
		K.hold(w, c, e, c.at)
		return
	if m.kind == "pad":
		_to_pad(w, c, e, K)
		return
	if m.kind == "deliver":
		_deliver(w, c, e, m, false)
		return
	var at := Vector2(c.at)
	var d := Vector2(e.pos).distance_to(at)
	match String(c.leg):
		"go":
			K.climb(c, K.cruise_alt(c))
			K.steer(w, c, e, at, true, float(T.dash) if d > 15.0 else -1.0)
			if d < 5.0:
				var hot: bool = _wing().aa_covers(w, int(c.owner), at)
				c.leg = "corkscrew" if hot else "flare"
				c.t = int(T.corkscrew)
		"corkscrew":
			K.climb(c, 60, 4)
			K.steer(w, c, e, K.clamp_in(w, at + Vector2.from_angle((Vector2(e.pos) - at).angle() + 0.6) * 2.5), false, float(T.speed) * 0.7)
			c.t = int(c.t) - 1
			if int(c.t) <= 0:
				c.leg = "flare"
		"flare":
			if c.has("face") and int(c.wait) >= int(T.patience):
				begin(w, c, e)   # somebody stands there and does not go away: another place
				return
			var low: bool = K.climb(c, 20, 6)
			if K.steer(w, c, e, at, true) and low:
				if m.kind == "land":
					K._begin_land(c, "field")
				elif _jumps(w, c, m):
					c.leg = "jump"
					c.t = 0
					c.side = 0
				elif not c.has("face") or _medic().settle(w, c, e, at):
					c.leg = "down"
					c.t = int(T.down)
		"jump":
			c.side = int(c.side) + 1
			var wave := absf(fmod(float(c.side) / 40.0 + 1.0, 4.0) - 2.0) - 1.0   # side to side over the zone, 8 s there and back
			e.pos = K.clamp_in(w, at + Vector2.from_angle(float(e.facing) + PI / 2.0) * wave * float(T.slide))
			_get_off(w, c, e, T)
		"down":
			if c.has("face") and int(c.alt) > 0 and not _medic().free_below(w, c, at):
				c.leg = "flare"
				return
			c.t = int(c.t) - 1
			K.climb(c, 0, 1)
			if int(c.t) <= 0:
				c.alt = 0
				e.air_landed = true
				e.wing13.open = true
				c.erase("spot")
				c.t = 0
				c.wait = 0
				c.litters = []
				c.leg = "board" if m.kind == "extract" else "out"
		"out":
			_get_off(w, c, e, T)
		"board":
			_board(w, c, e, K, T, m)
		"up":
			if K.climb(c, 150, 4):
				if _medic().patients(w, c).is_empty():
					K.send_home(w, c, true)
				else:
					c.mission = {"kind": "deliver", "auto": true, "rest": m if unfinished(w, c) else {}}
					_deliver(w, c, e, c.mission, true)


## With wounded aboard it flies as the Seraph does: home to the hospital floor, or to one on the surface. Whoever is still to be fetched comes after that.
static func _deliver(w: SimWorld, c: Dictionary, e: Dictionary, m: Dictionary, first: bool) -> void:
	if first:
		_medic().begin(w, c, e)
	else:
		_medic().tick(w, c, e)
	if String(c.act) == "home" and not (m.get("rest", {}) as Dictionary).is_empty():
		c.again = m.rest


static func _up(c: Dictionary, e: Dictionary) -> void:
	e.air_landed = false
	e.wing13.open = false
	c.leg = "up"


static func _get_off(w: SimWorld, c: Dictionary, e: Dictionary, T: Dictionary) -> void:
	c.t = int(c.t) - 1
	if int(c.t) > 0:
		return
	var list: Array = e.get("cargo", [])
	if list.is_empty() or int(c.stuck) > STUCK_TICKS:
		_up(c, e)
		if not list.is_empty():
			c.mission = {}   # no ground to put them on: it brings them home
			c.why = "Nobody could get off there."
		return
	var u: Dictionary = list[0]
	var foot := not has_vehicle([u])
	Transport.unload(w, e, [int(u.id)], e.pos, "unload")
	if w.entities.has(int(u.id)):
		c.stuck = 0
		c.t = int(T.jump_gap if foot else T.drive_gap)
	else:
		c.stuck = int(c.stuck) + 10
		c.t = 10


static func _board(w: SimWorld, c: Dictionary, e: Dictionary, K: Variant, T: Dictionary, m: Dictionary) -> void:
	c.wait = int(c.wait) + 1
	var left := _waiting(w, c, m)
	var room := left.filter(func(id): return Transport.can_carry(e, w.entities[int(id)]) == "" and Transport.fits(e, w.entities[int(id)]))
	var medic: Variant = _medic()
	var late := int(c.wait) > int(T.wait)
	var spare: bool = int(c.fuel) > K.bingo(w, c, e)
	var care: bool = w.sys_state.has("medical") and bool(m.get("care", false))
	if care and spare:
		var called := 0   # who was called has his seat
		for id in left:
			called += Transport._count_of(String(w.entities[int(id)].def)) if not has_vehicle([w.entities[int(id)]]) and not late else 0
		if medic.carry(w, c, e, T, int(e.wing13.cap.foot) - int(Transport.group_load(e).foot) - called) and (late or room.is_empty()):
			return
	if (c.litters as Array).is_empty() and room.is_empty() or late or not spare:
		m.more = care and not medic.around(w, c, e).is_empty()   # it is full: they are next
		c.litters = []
		_up(c, e)
		m.unit_ids = [] if int(c.wait) > int(T.wait) else left   # who did not come in a minute stays
		return
	if int(c.wait) % 40 == 1:
		Transport.apply_command(w, {"type": "load", "issuer": int(c.owner), "unit_ids": room, "carrier": int(c.id)})


static func _to_pad(w: SimWorld, c: Dictionary, e: Dictionary, K: Variant) -> void:
	c.leg = "go"
	var tube: Variant = SimWorld.Network13.AirTube13
	K.climb(c, 200)
	if not w.entities.has(int(c.bunker)) or tube.pad_error(w, int(c.bunker)) != "":
		K.send_home(w, c)
	elif K.steer(w, c, e, K.pad_pos(w, int(c.bunker)), true) and (tube.tube_of(w, int(c.bunker)).lanes["pad"].rows as Dictionary).is_empty() and tube.pad_take(w, int(c.bunker), int(c.id)):
		c.stand = int(c.bunker)
		K._begin_land(c, "pad")


# ---------------------------------------------------------------- weapons and defences
static func fire_error(w: SimWorld, c: Dictionary, target: int, what: String) -> String:
	if not LAUNCHER.has(what):
		return "This order is not valid."
	if _k().below(c):
		return "It is in the bunker."
	var t: Dictionary = w.entities.get(target, {})
	if t.is_empty() or not t.kind in ["unit", "building"] or not w.is_enemy(int(c.owner), int(t.owner)) or not Gun.seen(w, int(c.owner), t):
		return "Target not visible."
	if int(c.am.launchers) <= 0:
		return "Its launchers are empty: only its hangar reloads them."
	if not Combat.can_target(Gun.ws(LAUNCHER[what]), t):
		return "These missiles cannot reach aircraft."
	if Vector2(w.entities[int(c.id)].pos).distance_to(t.pos) > float(Gun.ws(LAUNCHER[what]).range):
		return "The target is out of range of its launchers."
	return ""


static func fire(w: SimWorld, c: Dictionary, target: int, what: String) -> void:
	c.salvo = {"target": target, "left": SALVO, "what": what}
	if int(c.get("pop", 0)) == 0:
		c.pop = w.tick + int(_k().kind(c).pop)


static func guns(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	if String(c.state) == "pad":
		return
	var T: Dictionary = _k().kind(c)
	if (w.tick + int(c.id)) % LOOK_TICKS == 0 or not c.has("list"):
		c.list = Gun.enemies(w, int(c.owner), e.pos, 8.0, true).map(func(t): return int(t.id))
		if not c.has("salvo") and int(c.am.launchers) > 0:
			var s := Gun.ws(LAUNCHER.at)
			var air := Gun.nearest(_alive(w, c), e.pos, func(t): return t.kind == "unit" and bool(Combat.stats(t).is_air) and not bool(t.get("air_landed", false)) and Combat.can_target(s, t))
			if not air.is_empty():
				fire(w, c, int(air.id), "at")   # by itself against aircraft and drones
	_launchers(w, c, e, T)
	if (c.list as Array).is_empty():
		return
	if w.tick >= int(c.get("cd_g", 0)) and int(c.am.minigun) > 0:
		_gun(w, c, e, "cd_g", MINIGUN, "minigun", "chin", 0.0, 1.4)
	if w.tick >= int(c.get("cd_d", 0)) and int(c.am.doors) > 0:
		for side in [["left", -PI / 2.0], ["right", PI / 2.0]]:
			_gun(w, c, e, "cd_d", DOORGUN, "doors", side[0], side[1], 1.1)


static func _alive(w: SimWorld, c: Dictionary) -> Array:
	return (c.list as Array).filter(func(id): return w.entities.has(id) and w.is_enemy(int(c.owner), int(w.entities[id].owner))).map(func(id): return w.entities[id])


static func _gun(w: SimWorld, c: Dictionary, e: Dictionary, timer: String, id: String, belt: String, mount: String, middle: float, arc: float) -> void:
	var s := Gun.ws(id)
	var t := Gun.nearest(_alive(w, c), e.pos, func(o): return Vector2(e.pos).distance_to(o.pos) <= float(s.range) and absf(wrapf(Gun.off_nose(e, o.pos) - middle, -PI, PI)) <= arc and Combat.can_target(s, o))
	if t.is_empty():
		return
	c[timer] = w.tick + int(round(float(s.cooldown) * 20.0))
	c.am[belt] = maxi(0, int(c.am[belt]) - int(Content.weapon(id).rounds))
	Gun.shoot(w, e, id, t, mount)


## The two boxes slide out and tilt (T.pop ticks), fire one after the other, and fold away.
static func _launchers(w: SimWorld, c: Dictionary, e: Dictionary, T: Dictionary) -> void:
	e.wing13.pop = int(c.get("pop", 0)) > 0
	if int(c.get("pop", 0)) == 0 or w.tick < maxi(int(c.pop), int(c.get("cd_l", 0))):
		return
	var S: Dictionary = c.get("salvo", {})
	var t: Dictionary = w.entities.get(int(S.get("target", -1)), {})
	var s := Gun.ws(LAUNCHER[S.get("what", "at")])
	if S.is_empty() or int(S.left) <= 0 or int(c.am.launchers) <= 0 or t.is_empty() or Vector2(e.pos).distance_to(t.pos) > float(s.range) + 1.0 or not Combat.can_target(s, t):
		c.erase("salvo")
		c.pop = 0
		return
	S.left = int(S.left) - 1
	c.am.launchers = int(c.am.launchers) - 1
	c.cd_l = w.tick + int(T.salvo_gap)
	Gun.shoot(w, e, LAUNCHER[S.what], t, "launcher_%d" % (int(S.left) % 2))


## Flares and chaff take a missile each; the laser jammers blind one now and then without using anything up.
static func shot_blocked(w: SimWorld, c: Dictionary, src: Dictionary, s: Dictionary) -> bool:
	if not (bool(s.get("guided", false)) or bool(s.get("aa", false)) and String(s.get("cls", "")) == "at"):
		return false
	var T: Dictionary = _k().kind(c)
	var how := ""
	if int(c.am.flares) > 0 and w.tick >= int(c.get("fg", 0)):
		c.am.flares = int(c.am.flares) - 1
		c.fg = w.tick + int(T.flare_gap)
		how = "flares"
	elif w.tick >= int(c.get("jg", 0)):
		c.jg = w.tick + int(T.jam_ticks)
		how = "jammer"
	else:
		return false
	_k()._emit(w, "AirDefence", c, {"how": how, "by": int(src.get("id", -1)), "left": int(c.am.flares)})
	return true


static func page(w: SimWorld, c: Dictionary) -> Dictionary:
	return {"stretchers": _medic().patients(w, c).map(_medic()._one), "litters": (c.get("litters", []) as Array).map(_medic().litter_at), "note": String(c.get("note", "")), "cargo": cargo(c, w).map(func(u): return {"id": int(u.id), "def": String(u.def), "hp": float(u.hp)}), "cap": _k().unit_of(w, c).get("wing13", {}).get("cap", {}), "setup": String(c.setup), "popped": int(c.get("pop", 0)) > 0}
