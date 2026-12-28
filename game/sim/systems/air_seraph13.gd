extends RefCounted
## G13 slice 5 AIR-06: the Seraph, the heavy medevac: module "medic" of the aircraft core (air_craft13.gd), and what is special about its floor.
## The wounded are the game's own (medical.gd): sys_state.medical marks them, a Seraph takes them up as any ambulance does (Medical._pick_up, .carriers), and they
##   ride with it as entities. Going below they become its cargo and leave the medical books with the time they had left (left13); no soldier is ever in two places.
## It fetches by itself (the floor's `auto`) whoever of its own side lies wounded, is not another ambulance's, can still be reached in time and is not under enemy
##   anti-air; by order it goes anywhere. It lands beside them, nobody of any side inside its outline, its left side (the litter ramp of the approved sheets) towards
##   them; somebody walks in while it comes down: it waits above, and after ten seconds looks for another place. Two litter teams go out to one after the other and
##   carry them in; who lies on a stretcher is in the medics' care and off the ground. Where it cannot land or enemies are near it hovers and winches them up one by
##   one (owner, 6C), and says why. Sixteen stretchers.
## It takes them home to the hospital floor (air_hospital13.gd). Is that full, shut, lost or not built, it says so (event AirHospitalFull, page.note) and does what
##   medical.gd does: the nearest Hospital or Field Hospital on the surface, and when there is none they stay aboard, stable, until there is a bed.
## Its floor comes with two aircraft (f.owed) and has no line; the bought build-and-storage module (air_hangar, room.module13) builds one and stores two more.
## Its own tube and portal: air_basilisk13.gd, way "cradle". Craft fields here: goal "" | fetch | bring, pick (wounded it goes for), litters [{id, leg out | lift | in,
##   from, to (map points: its door and the man), t (ticks left of this leg), total}], face (how it lands), wait, hoist, med (surface hospital), fwd, at, spot, note.

const Gun = preload("res://sim/systems/air_attack13.gd")
const Lift13 = preload("res://sim/systems/air_lift13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")

const GOING := ["go", "corkscrew", "flare", "hoist"]
const PLAIN := ["move", "pad", "land"]   # flown exactly as the Gryphon does
const HOT := 8.0         # enemies this near the wounded: it does not land
const HOIST_ALT := 60    # the approved sheet: 6 m
const LOW := 20          # it waits this high for the ground to be free
const BLOCKED := "Somebody stands where it wants to land: it waits above."
const HOT_WORDS := "Enemies are near the wounded: it winches them up."
const NO_GROUND := "No open, level ground beside them: it hovers instead of landing."


static func _k() -> Variant:
	return SimWorld.Network13.AirWing13.Craft13


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func _hosp() -> Variant:
	return SimWorld.Network13.AirWing13.Hospital13


# ---------------------------------------------------------------- the wounded aboard
static func slots(c: Dictionary) -> int:
	return SimWorld.Medical.capacity(String(_k().kind(c).unit))


## The units on its stretchers, wherever it is, by id.
static func patients(w: SimWorld, c: Dictionary) -> Array:
	if _k().below(c):
		return (c.unit.get("cargo", []) as Array).filter(func(u): return bool(u.get("wounded", false)))   # a Gryphon's able troops sit among them
	return (w.sys_state.get("medical", {}).get("carriers", {}).get(int(c.id), []) as Array).filter(func(id): return w.entities.has(int(id))).map(func(id): return w.entities[int(id)])


## Its list in the medical books, the dead and the healed taken out; made when it has none yet.
static func _load(w: SimWorld, c: Dictionary) -> Array:
	return SimWorld.Medical._clean_load(w, SimWorld.Medical._state(w), int(c.id))


## Craft13.submerge: they go below with it.
static func stow(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	if not w.sys_state.has("medical"):
		return
	var st: Dictionary = w.sys_state.medical
	var aboard: Array = []
	for id in _load(w, c):
		var u: Dictionary = w.entities[int(id)]
		u.left13 = int(st.wounded.get(int(id), 1))
		st.wounded.erase(int(id))
		u.erase("evac_by")
		w.entities.erase(int(id))
		aboard.append(u)
	st.carriers.erase(int(c.id))
	e.erase("evac_load")
	if not aboard.is_empty():
		aboard.append_array(e.get("cargo", []))
		aboard.sort_custom(func(a, b): return int(a.id) < int(b.id))
		e.cargo = aboard


## Craft13.emerge: up again with them, on the way to a hospital on the surface.
static func unstow(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var aboard: Array = (e.get("cargo", []) as Array).filter(func(u): return bool(u.get("wounded", false)))
	if aboard.is_empty():
		return
	unload(e, aboard)
	var st: Dictionary = SimWorld.Medical._state(w)
	for u in aboard:
		st.wounded[int(u.id)] = int(u.left13)
		u.erase("left13")
		u.merge({"pos": e.pos, "wnd_pos": e.pos, "evac_by": int(c.id)}, true)
	st.carriers[int(c.id)] = aboard.map(func(u): return int(u.id))
	e.evac_load = st.carriers[int(c.id)].duplicate()
	SimWorld.Transport._reinsert(w, aboard)


## These lie in it no longer; its other cargo stays.
static func unload(e: Dictionary, out: Array) -> void:
	e.cargo = (e.cargo as Array).filter(func(u): return not out.has(u))
	if e.cargo.is_empty():
		e.erase("cargo")


## Craft13.forget: shot down or lost. Who lay aboard outside is on the ground again and bleeds, as after any lost ambulance (Medical._bleed).
static func gone(w: SimWorld, c: Dictionary) -> void:
	if w.sys_state.get("medical", {}).get("carriers", {}).has(int(c.id)):
		SimWorld.Medical._drop_all(w, w.sys_state.medical, int(c.id))
		w.sys_state.medical.carriers.erase(int(c.id))


# ---------------------------------------------------------------- who lies where
## The wounded of side fid on the ground that no ambulance and no other Seraph is going for, by id.
static func waiting(w: SimWorld, fid: int, me := -1) -> Array:
	var st: Dictionary = w.sys_state.get("medical", {})
	if st.is_empty() or (st.wounded as Dictionary).is_empty():
		return []
	var taken := {}
	for ev in (st.evac as Dictionary).values():
		taken[int(ev.get("cur", -1))] = true
	var crafts: Dictionary = _k().state(w).crafts
	for id in crafts:
		if id != me and crafts[id].has("pick"):
			taken[int(crafts[id].pick)] = true
		for L in crafts[id].get("litters", []):
			taken[int(L.id)] = true
	return _wing()._ids(st.wounded).filter(func(id): return not taken.has(id) and _lies(w, fid, id)).map(func(id): return w.entities[id])


static func _lies(w: SimWorld, fid: int, id: int) -> bool:
	var u: Dictionary = w.entities.get(id, {})
	return not u.is_empty() and bool(u.get("wounded", false)) and int(u.owner) == fid and not u.has("evac_by")


## A Field Aid Station heals only who has not lain long (medical.gd); `later`: how many ticks he will lie on until somebody has him.
static func light(w: SimWorld, u: Dictionary, later := 0) -> bool:
	var left := int(u.get("left13", w.sys_state.get("medical", {}).get("wounded", {}).get(int(u.id), 0)))
	return left - (0 if bool(u.get("wstab", false)) else later) >= SimWorld.Medical.light_ticks()


## The nearest hospital on the surface that takes at least one of those aboard, or null.
static func surface(w: SimWorld, c: Dictionary) -> Variant:
	return SimWorld.Medical._nearest_med(w, _probe(w, c), bool(c.get("fwd", false)) or not patients(w, c).any(func(u): return light(w, u)), {})


## Why there is none; no full stop.
static func surface_error(w: SimWorld, c: Dictionary) -> String:
	var b: Variant = SimWorld.Medical._nearest_med(w, _probe(w, c), false, {})
	return "No hospital on the surface" if b == null else "The %s takes only the lightly wounded" % String(Content.building(String(b.def)).name)


## Ticks until it could have this one aboard, from where it is now.
static func eta(w: SimWorld, c: Dictionary, at: Vector2) -> int:
	var T: Dictionary = _k().kind(c)
	var out := int(T.down) + int(T.stretcher) + 4 * int(T.walk)
	var from := Vector2.ZERO
	if _k().below(c):
		from = _k().door_pos(w, c)
		out += int(T.get("deck", 0)) + int(T.get("climb", 0)) * (_k().floor_index(w, c) + 2) + int(T.rise)
		if c.state != "deck":
			out += int(C5.factory(String(T.floor)).tow) + int(T.prep)
	else:
		from = w.entities[int(c.id)].pos
	return out + int(from.distance_to(at) / float(T.dash) * 24.0)   # a fifth on top: it turns, speeds up and brakes


static func _in_time(w: SimWorld, c: Dictionary, u: Dictionary) -> bool:
	return bool(u.get("wstab", false)) or int(w.sys_state.medical.wounded.get(int(u.id), 0)) >= eta(w, c, u.pos)


## Those this mission is for.
static func _targets(w: SimWorld, c: Dictionary, m: Dictionary) -> Array:
	var list := waiting(w, int(c.owner), int(c.id))
	if m.has("unit_ids"):
		return list.filter(func(u): return (m.unit_ids as Array).has(int(u.id)))
	if m.has("target"):
		var r := float(_k().kind(c).radius)
		return list.filter(func(u): return Vector2(u.pos).distance_to(m.target) <= r)
	if m.has("auto"):
		return list.filter(func(u): return _in_time(w, c, u) and not _wing().aa_covers(w, int(c.owner), u.pos))
	return list


static func _nearest(list: Array, at: Vector2) -> Dictionary:
	var best := {}
	var near := INF
	for u in list:
		var d := at.distance_squared_to(u.pos)
		if d < near:
			near = d
			best = u
	return best


# ---------------------------------------------------------------- its floor (AirWing13._tick_ready, once a second)
static func tick_floor(w: SimWorld, f: Dictionary) -> void:
	_owed(w, f)
	var all: Array = _wing().crafts_of(w, int(f.id))
	keep_down(w, all)
	if not bool(f.auto):
		return
	var list := waiting(w, int(f.owner))
	var room := 0
	for c in all:
		var auto: bool = (c.mission as Dictionary).has("auto") and c.mission.kind == "medevac"
		if auto and _k().below(c) and bool(c.go) and list.is_empty() and c.state in ["stowed", "service", "tow", "deck"]:
			c.go = false   # somebody else has fetched them
			c.mission = {}
		elif auto and (not _k().below(c) or bool(c.go)):
			room += slots(c) - patients(w, c).size()
	var ready := all.filter(func(c): return _wing()._at_home(w, c) and not c.has("repair") and _k().can_fly(c) and not (bool(c.lock) and c.level == "stowed"))
	if ready.is_empty() or _k().launch_error(w, ready[0]) != "":
		return
	for c in ready:
		if not patients(w, c).is_empty():
			_take_on(w, c)
			continue
		if _targets(w, c, {"auto": true}).size() > room:
			_wing().send(w, c, {"kind": "medevac", "auto": true})
			_k()._emit(w, "AirMedevac", c, {"waiting": list.size()})
			return


## Not up again before the last stretcher is out.
static func keep_down(w: SimWorld, all: Array) -> void:
	for c in all:
		if _k().below(c) and bool(c.go) and not patients(w, c).is_empty() and (c.mission as Dictionary).get("kind", "") != "deliver":
			c.hold = maxi(int(c.get("hold", 0)), 41)


## No hospital floor will ever take them here: to one on the surface, if there is one.
static func _take_on(w: SimWorld, c: Dictionary) -> void:
	if _hosp().of(w, int(c.bunker)).is_empty() and surface(w, c) != null:
		_wing().send(w, c, {"kind": "deliver", "auto": true})


## A Gryphon floor (AirWing13._tick_ready): the wounded its aircraft brought home.
static func tend(w: SimWorld, f: Dictionary) -> void:
	var all: Array = _wing().crafts_of(w, int(f.id)).filter(func(c): return _k().below(c) and not patients(w, c).is_empty())
	keep_down(w, all)
	for c in all if bool(f.auto) else []:
		if _wing()._at_home(w, c) and not c.has("repair") and _k().can_fly(c) and _k().launch_error(w, c) == "":
			_take_on(w, c)


## It is home with wounded aboard, however it got there: why nobody comes for them, or nothing (the medical lift is on its way).
static func arrived(w: SimWorld, c: Dictionary) -> void:
	var aboard := patients(w, c)
	if aboard.is_empty():
		return
	c.hold = 41
	var err: String = _hosp().room_error(w, int(c.bunker))
	if err == "" or c.has("note"):
		return
	c.note = err + " They stay aboard, stable."
	_k()._emit(w, "AirHospitalFull", c, {"why": String(c.note), "aboard": aboard.size()})


## What Medical._nearest_med measures from: the aircraft, or its door while it stands below.
static func _probe(w: SimWorld, c: Dictionary) -> Dictionary:
	return {"owner": int(c.owner), "pos": _k().door_pos(w, c) if _k().below(c) else w.entities[int(c.id)].pos}


## The two aircraft that belong to the floor come as soon as the side has the supply for them.
static func _owed(w: SimWorld, f: Dictionary) -> void:
	if int(f.get("owed", 0)) <= 0:
		return
	var side: Dictionary = w.factions[int(f.owner)]
	var place: int = _wing().free_place(w, f)
	var type := String(C5.factory(String(f.type)).craft)
	if place < 0 or int(side.pop) + _wing()._building(w, int(f.owner)) + int(Content.unit(String(C5.craft(type).unit)).pop) > int(side.pop_cap):
		return
	f.owed = int(f.owed) - 1
	_k()._emit(w, "AirCraftBuilt", _k().add(w, f, type, place))


# ---------------------------------------------------------------- the module
static func mission_error(w: SimWorld, c: Dictionary, m: Dictionary) -> String:
	var aboard := patients(w, c)
	if m.kind == "deliver":
		if aboard.is_empty():
			return "It has no wounded aboard."
		return "" if surface(w, c) != null else surface_error(w, c) + "."
	if m.kind == "pad":
		return SimWorld.Network13.AirTube13.pad_error(w, int(c.bunker))
	if _k().below(c) and not aboard.is_empty():
		return "Its stretchers are not unloaded yet."
	if m.kind != "medevac" or m.has("target"):
		var err: String = Gun.point_error(w, m)
		if err != "":
			return err
	if m.kind == "land" and _k().landing_spot(w, c, w.cell_of(m.target), 6).x < 0:
		return "There is no open, level ground for it to land there."
	if m.kind == "medevac":
		if aboard.size() >= slots(c):
			return "Its stretchers are full."
		if _targets(w, c, m).is_empty():
			return "No wounded of yours wait there."
	return ""


## Unarmed: an attack order leaves it on its way.
static func attack_order(_w: SimWorld, _c: Dictionary, _target: int) -> Dictionary:
	return {}


static func guns(_w: SimWorld, _c: Dictionary, _e: Dictionary) -> void:
	pass


static func unfinished(w: SimWorld, c: Dictionary) -> bool:
	return (c.mission as Dictionary).get("kind", "") == "medevac" and not c.mission.has("auto") and not _targets(w, c, c.mission).is_empty()


static func opens(c: Dictionary) -> bool:
	return Lift13.opens(c)


static func docked(w: SimWorld, c: Dictionary) -> void:
	for key in ["goal", "pick", "litters", "face", "wait", "hoist", "med", "fwd", "at", "spot", "stuck", "side"]:
		c.erase(key)
	arrived(w, c)


static func begin(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	for key in ["goal", "pick", "litters", "face", "wait", "hoist", "med", "fwd", "note"]:
		c.erase(key)
	if PLAIN.has(String(c.mission.kind)):
		Lift13.begin(w, c, e)
	elif c.mission.kind == "deliver":
		_bring(w, c, e)
	else:
		_next(w, c, e)


## The next one to fetch, or away with those aboard.
static func _next(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	c.erase("pick")
	c.erase("litters")
	c.erase("spot")
	if c.mission.kind == "deliver":
		_bring(w, c, e)   # the hospital it was going to is gone: another, or home
		return
	var u := {} if _load(w, c).size() >= slots(c) else _nearest(_targets(w, c, c.mission), e.pos)
	if u.is_empty():
		_bring(w, c, e)
		return
	c.goal = "fetch"
	c.pick = int(u.id)
	if _hot(w, c, u.pos):
		_aim(c, {}, u.pos, HOT_WORDS)
		return
	var group := _targets(w, c, c.mission).map(func(x): return x.pos).filter(func(p): return Vector2(u.pos).distance_to(p) <= float(_k().kind(c).reach))
	_aim(c, _beside(w, c, u.pos, group, int(_k().kind(c).reach) - 1), u.pos)


static func _hot(w: SimWorld, c: Dictionary, at: Vector2) -> bool:
	return not Gun.enemies(w, int(c.owner), at, HOT, false).is_empty()


## Where everybody on the ground stands within r of `at`, of any side; not who rides in something.
static func _standing(w: SimWorld, c: Dictionary, at: Vector2, r: float) -> Array:
	var out: Array = []
	for u in SimWorld.SimIndex.of(w, "unit"):
		if absf(u.pos.x - at.x) <= r and absf(u.pos.y - at.y) <= r and int(u.id) != int(c.id) and w.entities.has(int(u.id)) and not u.has("evac_by") and not u.has("garrisoned_in") \
				and (bool(u.get("air_landed", false)) or not bool(Content.unit(String(u.def)).get("is_air", false))):
			out.append(u.pos)
	return out


## Nobody inside its outline and a tile around it, standing at `at` with its nose to `face`.
static func _clear(c: Dictionary, standing: Array, at: Vector2, face: float) -> bool:
	var T: Dictionary = _k().kind(c)
	var nose := Vector2.from_angle(face)
	return not standing.any(func(p): return absf((p - at).dot(nose)) < float(T.length) / 2.0 + 1.0 and absf((p - at).cross(nose)) < float(T.width) / 2.0 + 1.0)


static func free_below(w: SimWorld, c: Dictionary, at: Vector2) -> bool:
	return _clear(c, _standing(w, c, at, 6.0), at, float(c.face))


## Low over its place: the nose round, and nobody below it. While somebody stands there it waits, and says so.
static func settle(w: SimWorld, c: Dictionary, e: Dictionary, at: Vector2) -> bool:
	if not _k().turn_to(c, e, float(c.face)):
		return false
	e.facing = float(c.face)
	if free_below(w, c, at):
		c.why = ""
		return true
	c.why = BLOCKED
	c.wait = int(c.wait) + 1
	return false


## The free place nearest to `near` with its left side to the middle of `group`: {cell, face}, or {}.
static func _beside(w: SimWorld, c: Dictionary, near: Vector2, group: Array, reach: int) -> Dictionary:
	var mid := Vector2.ZERO
	for p in group:
		mid += p
	mid /= float(group.size())
	var standing := _standing(w, c, near, float(reach) + 6.0)
	var side := PI if bool(_k().kind(c).get("ramp", false)) else PI / 2.0   # its door to them: the ramp at the back, or the left side
	for r in range(1, reach + 1):
		for cell in SimWorld.Construction.ring_cells(w.cell_of(near), 1, r):
			var at := Vector2(cell) + Vector2(0.5, 0.5)
			var face := snappedf(wrapf((mid - at).angle() + side, -PI, PI), _k().Q)
			if _clear(c, standing, at, face) and _k().landing_spot(w, c, cell, 0) == cell:
				return {"cell": cell, "face": face}
	return {}


## On to open ground, or, without any, to a hover over the place itself, and why.
static func _aim(c: Dictionary, place: Dictionary, over: Vector2, why := NO_GROUND) -> void:
	c.leg = "go"
	c.wait = 0
	c.hoist = place.is_empty()
	if bool(c.hoist):
		c.at = over
		c.note = why if c.goal == "fetch" else String(c.note)
	else:
		c.spot = Vector2(place.cell)
		c.face = float(place.face)
		c.at = Vector2(place.cell) + Vector2(0.5, 0.5)


## Its left side door on the ground, or the foot of its ramp, where the litter teams go in and out.
static func door(c: Dictionary, e: Dictionary) -> Vector2:
	if bool(_k().kind(c).get("ramp", false)):
		return Vector2(e.pos) - Vector2.from_angle(float(e.facing)) * float(_k().kind(c).ramp_foot)
	return Vector2(e.pos) + Vector2.from_angle(float(e.facing) - PI / 2.0) * (float(_k().kind(c).width) / 2.0 + 0.5)


## Why its own hospital floor cannot take them now, or "".
static func home_error(w: SimWorld, c: Dictionary) -> String:
	if not _k().has_home(w, c):
		return "Its hangar is lost."
	var err: String = _hosp().room_error(w, int(c.bunker))
	if err == "" and _k().tube_error(w, c) != "" and _k().lift_error(w, c) != "":
		err = "The way down is shut."
	return err


## With the wounded aboard: the hospital floor, else a hospital on the surface, else home with them aboard.
static func _bring(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	c.erase("pick")
	c.erase("spot")
	if _load(w, c).is_empty():
		_k().send_home(w, c)
		return
	var err := home_error(w, c)
	if err == "":
		c.erase("note")
		_k().send_home(w, c)
		return
	var b: Variant = surface(w, c)
	c.note = err + (" %s: they stay aboard, stable." % surface_error(w, c) if b == null else " It takes them to the %s." % String(Content.building(String(b.def)).name))
	_k()._emit(w, "AirHospitalFull", c, {"why": String(c.note), "aboard": _load(w, c).size()})
	if b == null:
		_k().send_home(w, c)
		return
	var place := _beside(w, c, b.pos, [b.pos], 9)
	if place.is_empty() and not _k().kind(c).has("hoist"):
		c.note = "%s There is no open, level ground by the %s: they stay aboard, stable." % [err, Content.building(String(b.def)).name]
		_k().send_home(w, c)
		return
	c.goal = "bring"
	c.med = int(b.id)
	_aim(c, place, b.pos)


static func _up(c: Dictionary, e: Dictionary) -> void:
	e.air_landed = false
	e.wing13.open = false
	c.leg = "up"


static func tick(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	if PLAIN.has(String(c.mission.kind)):
		Lift13.tick(w, c, e)
		return
	var K: Variant = _k()
	var T: Dictionary = K.kind(c)
	var at := Vector2(c.at)
	var d := Vector2(e.pos).distance_to(at)
	if GOING.has(c.leg) and not _goal_stands(w, c):
		_next(w, c, e)
		return
	match String(c.leg):
		"go":
			K.climb(c, K.cruise_alt(c))
			K.steer(w, c, e, at, true, float(T.dash) if d > 15.0 else -1.0)
			if d < HOT and c.goal == "fetch" and not bool(c.hoist) and _hot(w, c, w.entities[int(c.pick)].pos):
				_aim(c, {}, w.entities[int(c.pick)].pos, HOT_WORDS)   # now that it sees them: enemies too near to land
			elif d < 5.0:
				c.leg = "corkscrew" if _wing().aa_covers(w, int(c.owner), at) else "flare"
				c.t = int(T.corkscrew)
		"corkscrew":
			K.climb(c, 60, 4)
			K.steer(w, c, e, K.clamp_in(w, at + Vector2.from_angle((Vector2(e.pos) - at).angle() + 0.6) * 2.5), false, float(T.speed) * 0.7)
			c.t = int(c.t) - 1
			if int(c.t) <= 0:
				c.leg = "flare"
		"flare":
			var low: bool = K.climb(c, HOIST_ALT if bool(c.hoist) else LOW, 6)
			if not K.steer(w, c, e, at, true) or not low:
				return
			if bool(c.hoist):
				c.leg = "hoist"
				c.t = int(T.hoist)
			elif settle(w, c, e, at):
				c.leg = "down"
				c.t = int(T.down)
			elif int(c.wait) >= int(T.patience):
				if c.goal == "fetch":
					_next(w, c, e)
				else:
					_bring(w, c, e)
		"down":
			if int(c.alt) > 0 and not free_below(w, c, at):
				c.leg = "flare"   # up again: somebody walked in below it
				return
			c.t = int(c.t) - 1
			K.climb(c, 0, 1)
			if int(c.t) <= 0:
				c.alt = 0
				e.air_landed = true
				e.wing13.open = true
				c.leg = "board" if c.goal == "fetch" else "out"
				c.t = 0 if c.goal == "fetch" else int(T.unload)
				c.litters = []
				if c.goal == "bring":
					c.erase("litters")
		"board":
			_board(w, c, e, T)
		"hoist":
			K.steer(w, c, e, at, true)
			c.t = int(c.t) - 1
			if int(c.t) > 0:
				return
			if c.goal == "bring":
				_hand_over(w, c, e)
				return
			SimWorld.Medical._pick_up(w, e, w.entities[int(c.pick)], _load(w, c))
			_next(w, c, e)
		"out":
			c.t = int(c.t) - 1
			if int(c.t) <= 0:
				_hand_over(w, c, e)
				if c.leg == "go" or String(c.act) == "home":
					e.air_landed = false
					e.wing13.open = false
		"up":
			if K.climb(c, 150, 4):
				c.erase("spot")
				_next(w, c, e)


## The one it goes for still lies there, the hospital it goes to still stands.
static func _goal_stands(w: SimWorld, c: Dictionary) -> bool:
	if c.goal == "bring":
		return w.entities.has(int(c.med)) and int(w.entities[int(c.med)].owner) == int(c.owner)
	return _lies(w, int(c.owner), int(c.pick))


## Whom its teams can walk to from where it stands.
static func around(w: SimWorld, c: Dictionary, e: Dictionary) -> Array:
	var T: Dictionary = _k().kind(c)
	var list := waiting(w, int(c.owner), int(c.id)).filter(func(u): return Vector2(u.pos).distance_to(e.pos) <= float(T.reach) + 1.0)
	if not bool(c.mission.get("light", false)):
		return list
	var from := door(c, e)   # an extract with only a Field Aid Station to go to (Lift13.care): who is still light when the team has him
	return list.filter(func(u): return light(w, u, _walk(T, from, u.pos) + int(T.stretcher) + 2))


static func _walk(T: Dictionary, from: Vector2, to: Vector2) -> int:
	return maxi(1, int(T.walk) * ceili(from.distance_to(to)))


## It leaves when the last stretcher is in.
static func _board(w: SimWorld, c: Dictionary, e: Dictionary, T: Dictionary) -> void:
	c.erase("pick")
	if not carry(w, c, e, T, -1):
		_up(c, e)


## The litter teams fetch one after the other, the nearest first: out to him, onto the stretcher (from then on he is off the ground and in their care, by medical.gd's
## own books), and in with him. `most`: how many it may have aboard, -1: as many as it has stretchers. False when all are in and nobody is left to fetch.
static func carry(w: SimWorld, c: Dictionary, e: Dictionary, T: Dictionary, most: int) -> bool:
	c.t = maxi(0, int(c.t) - 1)
	var load := _load(w, c)
	var still: Array = []
	for L in c.litters:
		L.t = int(L.t) - 1
		if L.leg != "in" and not (w.entities.has(int(L.id)) and bool(w.entities[int(L.id)].get("wounded", false)) and not w.entities[int(L.id)].has("evac_by")):
			continue   # he died, or somebody else took him: the team is free again
		if int(L.t) <= 0:
			if L.leg == "in":
				continue
			if L.leg == "lift":
				SimWorld.Medical._pick_up(w, e, w.entities[int(L.id)], load)
			L.leg = "lift" if L.leg == "out" else "in"
			L.t = int(T.stretcher) if L.leg == "lift" else int(T.walk) * ceili(Vector2(L.from).distance_to(L.to))
			L.total = L.t
		still.append(L)
	c.litters = still
	if still.size() == int(T.teams) or int(c.t) > 0 or (w.tick + int(c.id)) % 5 != 0:   # `waiting` goes through all the wounded
		return true
	if most < 0:
		most = slots(c)
	var near := around(w, c, e)
	var u := {} if load.size() + still.filter(func(L): return L.leg != "in").size() >= most else _nearest(near, e.pos)
	if u.is_empty():
		return not still.is_empty()
	var from := door(c, e)
	var ticks := _walk(T, from, u.pos)
	still.append({"id": int(u.id), "leg": "out", "from": from, "to": Vector2(u.pos), "t": ticks, "total": ticks})
	c.t = int(T.stagger)
	return true


## Where a litter team is now, and whether somebody lies on the stretcher.
static func litter_at(L: Dictionary) -> Dictionary:
	var done := 1.0 - float(L.t) / float(maxi(1, int(L.total)))
	var way := done if L.leg == "out" else 1.0 if L.leg == "lift" else 1.0 - done
	return {"id": int(L.id), "leg": String(L.leg), "from": L.from, "to": L.to, "progress": int(done * 100.0), "pos": Vector2(L.from).lerp(L.to, way), "loaded": L.leg == "in"}


## At a hospital on the surface: medical.gd takes them over; a Field Hospital keeps the light cases, and the rest fly on to a Hospital.
static func _hand_over(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var load := _load(w, c)
	SimWorld.Medical._deliver(w, w.sys_state.medical, e, w.entities[int(c.med)], load, {})
	c.fwd = not load.is_empty()
	if c.mission.kind == "medevac" and load.is_empty():
		_up(c, e)
	else:
		_bring(w, c, e)


# ---------------------------------------------------------------- read side (pure): board fact s5.medevac.api
static func _one(u: Dictionary) -> Dictionary:
	return {"id": int(u.id), "def": String(u.def)}


static func page(w: SimWorld, c: Dictionary) -> Dictionary:
	return {"stretchers": patients(w, c).map(_one), "slots": slots(c), "note": String(c.get("note", "")), "goal": String(c.get("goal", "")), "litters": (c.get("litters", []) as Array).map(litter_at), "hoist": bool(c.get("hoist", false)), "crew": [int(_k().kind(c).crew), int(_k().kind(c).medics), int(_k().kind(c).guards)]}


## The Seraph floor, beside AirWing13.page: its cradle portal, the module, and who waits outside.
static func floor_page(w: SimWorld, building: int, floor_id: int, fid: int) -> Dictionary:
	var f: Dictionary = _k().state(w).floors.get(floor_id, {})
	var r: Dictionary = _wing().Basilisk13.ramp(w, floor_id)
	if f.is_empty() or f.type != "air_seraph" or r.is_empty() or int(f.bunker) != building or int(f.owner) != fid or not w.entities.has(building):
		return {}
	var F := C5.factory("air_seraph")
	var b: Dictionary = w.entities.get(int(r.portal), {})
	var iris: Dictionary = SimWorld.Network13.AirTube13.tube_of(w, building).lanes[r.lane].iris
	var orders := {}
	for cmd in [["module", {"type": "air_hangar"}], ["portal", {"type": "air_ramp"}]]:
		orders[cmd[0]] = w.preview_command({"issuer": fid, "building_id": building, "floor_id": floor_id}.merged(cmd[1]))
	var list := waiting(w, fid)
	return {"module": "bought" if int(f.halls) > 0 else "building" if int(f.hall_t) > 0 else "locked", "module_cost": F.hangar.cost, "module_ticks": int(f.hall_t), "owed": int(f.owed), "waiting": list.size(),
		"covered": list.filter(func(u): return _wing().aa_covers(w, fid, u.pos)).size(), "portal": int(r.portal), "portal_percent": SimWorld.Network13.AirTube13._percent(b) if not b.is_empty() else 0, "portal_cost": C5.part("cradle").cost,
		"iris": int(iris.pos) * 100 / int(iris.full), "job": (r.job as Dictionary).duplicate(), "tube": int(r.tube), "broken": bool(r.broken), "low": bool(r.low), "why": String(r.why) if String(r.why) != "" else _wing().Basilisk13.door_error(w, floor_id),
		"hospital": _hosp().room_error(w, building), "orders": orders}
