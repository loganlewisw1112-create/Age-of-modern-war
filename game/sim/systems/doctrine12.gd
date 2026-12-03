extends RefCounted
## G12 slice 9: doctrine and formation identity (docs/g12/DOCTRINE_AND_FORMATIONS.md).
## Off unless the match config has `doctrine: {"<side>": "<doctrine id>"}`; a match without it creates no state and
## hashes as before.
##
## Doctrine: one choice per side, made before the match, never changed during it. Each doctrine makes one arm better
## and another worse (content/g12/rules_g12_doctrine.json): factors on accuracy, damage dealt, damage taken and speed,
## by class (foot, vehicle, air, building).
## Formation identity: a side with a doctrine fights as a named formation ("3rd Armoured Brigade"), and earns battle
## honours from things that really happened in the match (first kill, a hundred kills, missions done, a scenario won).
## Honours are a record only; they change nothing in the fight.
##
## State (w.sys_state.doc12): {d: {fid: doctrine id}, name: {fid: formation name}, hon: {fid: [{id, tick}]}}.

const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")

const KEY := "doc12"
const CLASSES := ["foot", "vehicle", "air", "building"]
const ORDINAL := ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "11th", "12th", "14th", "17th", "21st", "23rd", "27th"]


static func rules() -> Dictionary:
	return Content.rules().get("g12_doctrine", {})


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## [{id, name, text}] in file order.
static func catalogue() -> Array:
	var out: Array = []
	var D: Dictionary = rules().get("doctrines", {})
	for id in D:
		out.append({"id": String(id), "name": String(D[id].name), "text": String(D[id].get("text", ""))})
	return out


static func validate(v) -> String:
	if not (v is Dictionary):
		return "doctrine must be a dictionary of side number to doctrine id."
	var D: Dictionary = rules().get("doctrines", {})
	for k in v:
		if not String(k).is_valid_int():
			return "doctrine: '%s' is not a side number." % String(k)
		if not D.has(String(v[k])):
			return "doctrine: unknown doctrine '%s'." % String(v[k])
	return ""


static func setup(w: SimWorld) -> void:
	if not w.cfg.has("doctrine") or w.sys_state.has(KEY):
		return
	var st := {"d": {}, "name": {}, "hon": {}}
	var D: Dictionary = rules().get("doctrines", {})
	var keys: Array = (w.cfg.doctrine as Dictionary).keys()
	keys.sort()
	for k in keys:
		var fid := int(String(k))
		if not w.factions.has(fid):
			continue
		var id := String(w.cfg.doctrine[k])
		st.d[fid] = id
		var h := absi(int(w.seed_value) * 31 + fid * 977 + id.hash())
		st.name[fid] = "%s %s" % [ORDINAL[h % ORDINAL.size()], String(D[id].get("formation", "Brigade"))]
		st.hon[fid] = []
	# A computer side with no entry picks one itself (rules.ai_pick, by faction): the same match always picks the same.
	var picks: Dictionary = rules().get("ai_pick", {})
	var fids: Array = w.factions.keys()
	fids.sort()
	for fid in fids:
		if st.d.has(fid) or not bool(w.factions[fid].get("is_ai", false)):
			continue
		var opts: Array = picks.get(String(w.factions[fid].get("faction_def", "")), picks.get("default", []))
		var ok: Array = []
		for o in opts:
			if D.has(String(o)):
				ok.append(String(o))
		if ok.is_empty():
			continue
		var id := String(ok[absi(int(w.seed_value) * 131 + int(fid) * 7919) % ok.size()])
		st.d[fid] = id
		var h := absi(int(w.seed_value) * 31 + int(fid) * 977 + id.hash())
		st.name[fid] = "%s %s" % [ORDINAL[h % ORDINAL.size()], String(D[id].get("formation", "Brigade"))]
		st.hon[fid] = []
	if not (st.d as Dictionary).is_empty():
		w.sys_state[KEY] = st


static func doctrine_of(w: SimWorld, fid: int) -> String:
	if not on(w):
		return ""
	return String(w.sys_state[KEY].d.get(fid, ""))


static func formation_name(w: SimWorld, fid: int) -> String:
	if not on(w):
		return ""
	return String(w.sys_state[KEY].name.get(fid, ""))


static func class_of(e: Dictionary) -> String:
	if String(e.kind) == "building":
		return "building"
	var mc := String(Content.unit(String(e.def)).get("move_class", "foot"))
	if mc == "foot":
		return "foot"
	if Terrain.is_air(mc):
		return "air"
	return "vehicle"


static func _f(w: SimWorld, e: Dictionary, what: String) -> float:
	var id = w.sys_state[KEY].d.get(int(e.owner))
	if id == null:
		return 1.0
	return float((rules().doctrines[id].get(what, {}) as Dictionary).get(class_of(e), 1.0))


## Accuracy factor for a shooter (Combat._fire).
static func acc_mult(w: SimWorld, e: Dictionary) -> float:
	return _f(w, e, "acc")


## Damage factor for one hit: what the shooter's doctrine adds times what the target's takes off (Combat._g4_mult).
static func dmg_mult(w: SimWorld, e: Dictionary, t: Dictionary) -> float:
	return _f(w, e, "out") * _f(w, t, "in")


## Speed factor for a unit (Morale's realism pass).
static func speed_mult(w: SimWorld, e: Dictionary) -> float:
	return _f(w, e, "speed")


## Lines for a unit's info card: the formation and what its doctrine does to this unit.
static func info(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	if not on(w) or not w.sys_state[KEY].d.has(int(e.owner)):
		return out
	var id := String(w.sys_state[KEY].d[int(e.owner)])
	out.append("%s, %s doctrine" % [formation_name(w, int(e.owner)), String(rules().doctrines[id].name)])
	var parts: Array = []
	for pair in [["acc", "accuracy"], ["out", "damage dealt"], ["in", "damage taken"], ["speed", "speed"]]:
		var f := _f(w, e, String(pair[0]))
		if absf(f - 1.0) > 0.001:
			parts.append("%s %+d%%" % [String(pair[1]), int(round((f - 1.0) * 100.0))])
	if not parts.is_empty():
		out.append("Doctrine: " + ", ".join(parts))
	return out


## Called every ten seconds (Morale's realism pass, tick % 200 == 19): battle honours from real match state.
static func on_tick(w: SimWorld) -> void:
	if w.tick % (SimWorld.TICK_RATE * 10) != 19:
		return
	var st: Dictionary = w.sys_state[KEY]
	var H: Dictionary = rules().get("honours", {})
	var fids: Array = st.d.keys()
	fids.sort()
	for fid in fids:
		if not w.factions.has(fid):
			continue
		var have := {}
		for h in st.hon[fid]:
			have[String(h.id)] = true
		var killed := int((w.factions[fid].get("stats", {}) as Dictionary).get("killed", 0))
		var lost := int((w.factions[fid].get("stats", {}) as Dictionary).get("lost", 0))
		var done := 0
		for m in Ops12.record(w, fid):
			if String(m.phase) == "done":
				done += 1
		var secs := int(w.tick / SimWorld.TICK_RATE)
		var earned: Array = []
		if killed >= 1:
			earned.append("first_blood")
		if killed >= int(H.get("hundred", {}).get("n", 100)):
			earned.append("hundred")
		if secs >= int(H.get("steadfast", {}).get("secs", 600)) and bool(w.factions[fid].alive):
			earned.append("steadfast")
		if done >= int(H.get("raiders", {}).get("n", 3)):
			earned.append("raiders")
		if killed >= int(H.get("clean", {}).get("kills", 20)) and killed >= lost * int(H.get("clean", {}).get("ratio", 3)):
			earned.append("clean")
		for id in earned:
			if not have.has(id) and H.has(id):
				st.hon[fid].append({"id": id, "tick": int(w.tick)})
				w.emit("HonourEarned", {"owner": int(fid), "id": id, "name": String(H[id].name), "formation": String(st.name[fid])})


## [{id, name, text, tick}] earned by a side, oldest first.
static func honours(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var H: Dictionary = rules().get("honours", {})
	for h in w.sys_state[KEY].hon.get(fid, []):
		out.append({"id": String(h.id), "name": String(H[String(h.id)].name), "text": String(H[String(h.id)].get("text", "")), "tick": int(h.tick)})
	return out


## Lines for the after-action report.
static func report_lines(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w) or not w.sys_state[KEY].d.has(fid):
		return out
	var id := String(w.sys_state[KEY].d[fid])
	out.append("%s, %s doctrine." % [formation_name(w, fid), String(rules().doctrines[id].name)])
	var hs := honours(w, fid)
	if hs.is_empty():
		out.append("No battle honours this time.")
	for h in hs:
		out.append("Battle honour: %s. %s" % [String(h.name), String(h.text)])
	return out
