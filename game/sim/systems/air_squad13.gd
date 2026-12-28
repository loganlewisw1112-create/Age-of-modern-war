## G13 slice 5, answers 1, 10 and 11: what the people of the aircraft floors do. Lost crews (f.crew, percent), the Wyvern's other loadout (c.pack), the squad that
## belongs to a Gryphon (c.squad, unit ids) and the armoury that rearms soldiers who come home. All keys are optional: without them everything is as before.
extends RefCounted

const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AmmoBearer = preload("res://sim/systems/ammo_bearer.gd")
const WEAPONS := {"": "ua_wyvern_missile", "cluster": "ua_wyvern_cluster"}


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


# ---------------------------------------------------------------- 1: crews
static func crew(f: Dictionary) -> int:
	return int(f.get("crew", 100))


## Below half its crew a floor works at half speed, as without power; never slower.
static func enough(f: Dictionary) -> bool:
	return not f.has("crew") or crew(f) >= C5.wing_rule("crew_half")


static func hit(w: SimWorld, floor_id: int) -> void:
	var f: Dictionary = w.sys_state[_wing().KEY].floors.get(floor_id, {})
	if not f.is_empty():
		f.crew = maxi(0, crew(f) - C5.wing_rule("crew_hit"))


## Once a second: new people come down from the bunker.
static func tick_floor(w: SimWorld, f: Dictionary) -> void:
	if f.has("crew"):
		f.crew = crew(f) + C5.wing_rule("crew_new")
		if int(f.crew) >= 100:
			f.erase("crew")
	if String(f.type) == "air_gryphon":
		for c in _wing().crafts_of(w, int(f.id)):
			if c.has("squad"):
				_tick_squad(w, c)


# ---------------------------------------------------------------- 10: loadouts
static func weapon(c: Dictionary) -> String:
	return WEAPONS[String(c.get("pack", ""))]


static func pack_error(w: SimWorld, c: Dictionary, cmd: Dictionary) -> String:
	if String(c.type) != "wyvern":
		return "It has only one kind of load."
	if not WEAPONS.has(cmd.get("pack", "?")):
		return "This order is not valid."
	if not _wing()._at_home(w, c):
		return "Its load is changed in the bunker."
	return "This order already stands." if String(cmd.pack) == String(c.get("pack", "")) else ""


## The robot takes the whole pack out and back to the stock; the other one goes in with the next service, or on the deck.
static func set_pack(w: SimWorld, c: Dictionary, pack: String) -> void:
	var P: Dictionary = _wing().Craft13.kind(c).pack.missiles
	if int(c.am.missiles) == int(P.n):
		w.credit(int(c.owner), {"ammo": int(P.ammo)}, "air_service")
	c.am.missiles = 0
	c.again_at = 0
	c.armed = false
	c.pack = pack
	if pack == "":
		c.erase("pack")


# ---------------------------------------------------------------- 11: the squad and the armoury
static func squad_error(w: SimWorld, c: Dictionary, cmd: Dictionary) -> String:
	if not _wing().Craft13.kind(c).has("caps"):
		return "It carries nobody."
	if not cmd.get("troop_ids") is Array:
		return "This order is not valid."
	if (cmd.troop_ids as Array).is_empty():
		return "" if c.has("squad") else "It has no squad."
	if not _wing()._at_home(w, c):
		return "Its squad is chosen in the bunker."
	return "" if not _picked(w, c, cmd).is_empty() else "None of these can board it."


static func _picked(w: SimWorld, c: Dictionary, cmd: Dictionary) -> Array:
	return _wing()._boarding(w, c, {"troop_ids": cmd.troop_ids}).map(func(p): return int(p[0].id))


static func set_squad(w: SimWorld, c: Dictionary, cmd: Dictionary) -> void:
	if (cmd.troop_ids as Array).is_empty():
		c.erase("squad")
	else:
		c.squad = _picked(w, c, cmd)
		c.squad.sort()


## On alert its squad sits aboard; when the alert is over it goes back to the ready room.
static func _tick_squad(w: SimWorld, c: Dictionary) -> void:
	if not _wing()._at_home(w, c) or c.has("repair") or int(c.get("hold", 0)) > 0:
		return
	var aboard: Array = c.unit.get("cargo", [])
	if String(c.level) == "alert":
		var list: Array = _wing()._boarding(w, c, {"troop_ids": c.squad})
		if not list.is_empty():
			_wing()._load(w, c, list)
			c.sat = true
	elif c.has("sat"):
		c.erase("sat")
		if not aboard.is_empty() and aboard.all(func(u): return (c.squad as Array).has(int(u.id))):
			_wing().disembark(w, c)


## AirWing13.disembark: the robot armoury fills up a soldier's magazines out of this floor's rack.
static func rearm(w: SimWorld, c: Dictionary, u: Dictionary) -> void:
	if not u.has("ammo"):
		return
	var most := AmmoBearer._ammo_max(u)
	if int(u.ammo) < most and _wing().Stores13.draw(w, int(c.bunker), int(c.floor), C5.wing_rule("rearm")) == "":
		u.ammo = most


## Those of the squad who still live, for the page.
static func alive(w: SimWorld, c: Dictionary) -> int:
	var ids := {}
	for u in U.bunked_infantry(w.entities.get(int(c.bunker), {})) + _wing().Craft13.unit_of(w, c).get("cargo", []):
		ids[int(u.id)] = true
	return (c.get("squad", []) as Array).filter(func(id): return ids.has(id) or w.entities.has(id)).size()
