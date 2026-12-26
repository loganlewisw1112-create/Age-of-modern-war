extends RefCounted
## G13 slice 8 "Surface strike group": the match rule and the data of the Anvil, Juggernaut and UGV families (CONTRACTS_S8).
## Data: every content13/strike/*.json, one file a family, tables units / weapons / production / buildings / research / rules, never
## under content/, so Content.rules(), Content.table() and every build and production list stay byte-identical (SAFE-S8).
## Content.unit / building / weapon / production fall back to it only for ids the G12 and slice 2 tables do not have. Every def here
## carries `strike13: true`; with the rule off nothing of it can be placed, queued or spawned (gate_place, may_own).
## Rule: match cfg strike13 -> w.sys_state.strike13 = {ver}. Absent: no state, no tick, no hash change.
## No class_name: preload by const.

const KEY := "strike13"
const DIR := "res://content13/strike"
const TABLES := ["units", "weapons", "production", "buildings", "research", "rules"]
const OWNER := "human_a"
const NOT_ON := "The surface strike group is not in this match."
const NOT_OURS := "Only Modern Human forces can use this."

## Filled whole when this script loads, before any match has a sim thread, and never written again (as content13.gd, B-328).
static var _t := _read_all()


static func _read_all() -> Dictionary:
	var out := {}
	for t in TABLES:
		out[t] = {}
	var files := []
	var dir := DirAccess.open(DIR)
	if dir != null:
		for fn in dir.get_files():
			var name := String(fn).trim_suffix(".remap")
			if name.ends_with(".json") and not files.has(name):
				files.append(name)
	files.sort()
	for name in files:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + name))
		if not parsed is Dictionary:
			push_error("Strike13: invalid JSON in %s" % name)
			continue
		var d: Dictionary = Content._normalize(parsed)
		for t in TABLES:
			for id in d.get(t, {}):
				if (out[t] as Dictionary).has(id):
					push_error("Strike13: %s redefines %s.%s" % [name, t, id])
				else:
					out[t][id] = d[t][id]
	var mult := float(Content.rules().get("g71_speed_mult", 1.0))   # every unit's speed (Content._apply_g71_speed)
	for id in out.units:
		out.units[id].speed = float(out.units[id].speed) * mult
	for id in out.buildings:
		var b: Dictionary = out.buildings[id]
		if not b.has("size") and b.has("footprint"):
			b["size"] = mini(int(b.footprint[0]), int(b.footprint[1]))   # the short side (Foot13)
	return out


static func table(name: String) -> Dictionary:
	return _t.get(name, {})


static func def(tname: String, id: String) -> Dictionary:
	return _t[tname].get(id, {})


## The rules block one family file wrote under `rules`.
static func rule(name: String) -> Dictionary:
	return _t.rules.get(name, {})


# ================================================================ the match rule
static func setup(w: SimWorld) -> void:
	if not bool(w.cfg.get(KEY, false)):
		return
	w.sys_state[KEY] = {"ver": 1}
	SimWorld.Ugv13.setup(w)
	SimWorld.Anvil13.setup(w)
	SimWorld.Jugg13.setup(w)


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## A live Modern Human side: the only one that may build, run or extend anything here (FCT-S8).
static func ours(w: SimWorld, fid: int) -> bool:
	return w.factions.has(fid) and String(w.factions[fid].faction_def) == OWNER


## {unit id: building def id}: units that a building has taken in and gives back alive, off the map meanwhile: the drones in a UGV Bay, on its
## lift and in its tunnel, the Juggernaut in its Hangar. They are no losses (Ops keeps them with their officer).
static func indoors(w: SimWorld) -> Dictionary:
	var out := {}
	if not on(w):
		return out
	for e in SimWorld.Ugv13.Bay13.all_stored(w):
		out[int(e.id)] = SimWorld.Ugv13.Bay13.BAY
	var yards: Dictionary = w.sys_state.get(SimWorld.Jugg13.KEY, {}).get("hangars", {})
	for bid in yards:
		if yards[bid].has("in"):
			out[int(yards[bid]["in"].id)] = SimWorld.Jugg13.HANGAR
	return out


## May side fid get a new `def_id` (editor, trigger, scenario, old save's map)? True for every def that is not a strike group one.
static func may_own(w: SimWorld, fid: int, def_id: String) -> bool:
	if not (_t.units.has(def_id) or _t.buildings.has(def_id)):
		return true
	return on(w) and ours(w, fid)


## "" or why side fid may not place building def_id (first question of Construction.placement_error).
static func gate_place(w: SimWorld, fid: int, def_id: String, origin := Vector2i(-1, -1)) -> String:
	if not _t.buildings.has(def_id):
		return ""
	if not on(w):
		return NOT_ON
	if not ours(w, fid):
		return NOT_OURS
	if def_id == SimWorld.Jugg13.HANGAR:
		return SimWorld.Jugg13.place_reason(w, fid)
	return SimWorld.Ugv13.Bay13.place_reason(w, fid, origin) if def_id == "a_ugv_bay" else ""


## "" or why production item `item` is not on offer in this match: the Juggernaut takes the place of the Heavy Battle Mech (JUG-01).
static func replaced(w: SimWorld, item: String) -> String:
	return "The Juggernaut takes its place: it is built at the Juggernaut R&D Hangar." if on(w) and item == String(_t.rules.juggernaut.replaces) else ""


## Building ids of this data side fid can build, in file order (the build menu's extra rows).
static func buildable(w: SimWorld, fid: int) -> Array:
	var out := []
	if on(w) and ours(w, fid):
		for id in _t.buildings:
			if bool(_t.buildings[id].get("buildable", false)):
				out.append(String(id))
	return out


## The strike group part of a replay header (recorded and compared only when the match has the rule on).
static func data_hash() -> String:
	return JSON.stringify(_t, "", true).sha256_text()
