extends RefCounted
## G12 slice 7a: named soldiers and careers (docs/G12_LATER_SLICES.md). Builds on G6.1 veterancy (e.xp, e.vet).
## Only runs when the match config has `careers: true` (skirmish setup turns it on); a match without the key keeps
## no record at all, so its state and hash are exactly as before.
## Who: human foot soldiers (unit def move_class "foot", faction not "machine").
## Name: a pure function of (w.seed_value, unit id), never stored: title by rank, given initial, family name.
## Record (w.sys_state.soldiers12, saved with the match):
##   car: {unit id -> [kills, first tick, rank]}       a soldier appears here with their first kill or promotion
##   fallen: [{id, owner, name, rank, kills, tick}]    notable soldiers who died, newest last, capped per rules
##   veh: {vehicle id -> [kills, first tick, rank]}   crewed human vehicles, from their first kill or promotion
## A soldier is notable at rules.g12_soldiers.notable_kills kills or rank notable_rank and above.
## Close-out (2026-12-06): crewed human vehicles get a named crew (commander, gunner, driver; pilot; captain ... by
## move class, rules.g12_crews), a pure function of (seed, vehicle id, seat) like soldier names. Kills count to the
## vehicle. A notable crew lost with its vehicle goes on the fallen roll (rec.crew lists them). Drones, robots and
## machines have no crew.
## Called from Morale.tick right after Veterancy.on_tick, on this tick's Damage / EntityDestroyed events.

const KEY := "soldiers12"
const ForgeMatch12 = preload("res://sim/systems/forge_match12.gd")   # G12 close-out: Shadow Coalition names from their language


static func rules() -> Dictionary:
	return Content.rules().get("g12_soldiers", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("careers", false))


static func is_soldier_def(def_id: String) -> bool:
	var d: Dictionary = Content.unit(def_id)
	return String(d.get("move_class", "")) == "foot" and String(d.get("faction", "")) != "machine"


static func is_soldier(e: Dictionary) -> bool:
	return String(e.get("kind", "")) == "unit" and is_soldier_def(String(e.get("def", "")))


static func _pick(a: Array, h: int) -> String:
	return String(a[posmod(h, a.size())]) if not a.is_empty() else ""


static func _mix(a: int, b: int) -> int:
	var x := (a * 73856093) ^ (b * 19349663) ^ 0x9E3779B9
	x = (x ^ (x >> 15)) * 0x2C1B3C6D
	x = (x ^ (x >> 12)) * 0x297A2D39
	return (x ^ (x >> 15)) & 0x7FFFFFFF


## "Sgt J. Mercer". The same soldier keeps the same name for the whole match and across save and load.
static func name_for(w: SimWorld, uid: int, rank: int) -> String:
	var r := rules()
	var h := _mix(int(w.seed_value), uid)
	var given := _pick(r.get("given", []), h)
	var family := _pick(r.get("family", []), _mix(h, 7))
	var titles: Array = r.get("titles", [])
	var title := String(titles[clampi(rank, 0, titles.size() - 1)]) if not titles.is_empty() else ""
	var e = w.entities.get(uid)
	var native: String = ForgeMatch12.person_name(w, int(e.owner), uid) if e != null else ""
	if native != "":   # G12 close-out: a Shadow Coalition soldier's name in the Scavenger cant (option languages)
		return ("%s %s" % [title, native]).strip_edges()
	return ("%s %s. %s" % [title, given.left(1), family]).strip_edges()


static func full_name(w: SimWorld, uid: int) -> String:
	var e = w.entities.get(uid)
	var native: String = ForgeMatch12.person_name(w, int(e.owner), uid) if e != null else ""
	if native != "":
		return native
	var r := rules()
	var h := _mix(int(w.seed_value), uid)
	return "%s %s" % [_pick(r.get("given", []), h), _pick(r.get("family", []), _mix(h, 7))]


# ---------------------------------------------------------------- vehicle crews (close-out)
static func crew_rules() -> Dictionary:
	return Content.rules().get("g12_crews", {})


static var _roles := {}   # unit def -> crew seats (content is fixed, so cached)


## The seats of a vehicle's crew, [] for foot soldiers, machines, drones and robots.
static func crew_roles(def_id: String) -> Array:
	if _roles.has(def_id):
		return _roles[def_id]
	var d: Dictionary = Content.unit(def_id)
	var mc := String(d.get("move_class", ""))
	var out: Array = []
	if not d.is_empty() and mc != "foot" and mc != "" and String(d.get("faction", "")) != "machine":
		var crewless := bool(d.get("unmanned", false)) or (d.get("drone") is String and String(d.drone) != "")
		var look := (def_id + " " + String(d.get("name", ""))).to_lower()
		for word in crew_rules().get("crewless_words", []):
			crewless = crewless or look.contains(String(word))
		if not crewless:
			var seats: Dictionary = crew_rules().get("roles", {}).get(mc, {})
			out = seats.get("armed" if String(d.get("weapon", "")) != "" else "unarmed", [])
	_roles[def_id] = out
	return out


static func is_crewed(e: Dictionary) -> bool:
	return String(e.get("kind", "")) == "unit" and not crew_roles(String(e.get("def", ""))).is_empty()


## [[seat, "Sgt A. Hale"], ...]: the first seat leads (two ranks up), the second one rank up, the rest at the
## vehicle's rank. Pilots and captains take officer titles.
static func crew_of(w: SimWorld, uid: int, def_id: String, rank: int) -> Array:
	var r := rules()
	var cr := crew_rules()
	var titles: Array = r.get("titles", [])
	var officers: Array = cr.get("officer_titles", [])
	var out: Array = []
	var seats := crew_roles(def_id)
	var base := _mix(int(w.seed_value), uid)
	for i in seats.size():
		var h := _mix(base, 101 + i)
		var seat := String(seats[i])
		var up := 2 if i == 0 else (1 if i == 1 else 0)
		var tt: Array = officers if (cr.get("officer_roles", []) as Array).has(seat) and not officers.is_empty() else titles
		var title := String(tt[clampi(rank + up, 0, tt.size() - 1)]) if not tt.is_empty() else ""
		out.append([seat, ("%s %s. %s" % [title, _pick(r.get("given", []), h).left(1), _pick(r.get("family", []), _mix(h, 7))]).strip_edges()])
	return out


static func veh_kills(w: SimWorld, vid: int) -> int:
	var c = (w.sys_state.get(KEY, {}) as Dictionary).get("veh", {}).get(vid)
	return int(c[0]) if c != null else 0


## {} unless careers are on and e is a crewed human vehicle: {name (the lead), crew, rank, kills, vehicle}.
static func crew(w: SimWorld, e: Dictionary) -> Dictionary:
	if not enabled(w) or not is_crewed(e):
		return {}
	var rank := int(e.get("vet", 0))
	var c := crew_of(w, int(e.id), String(e.def), rank)
	return {"name": String(c[0][1]), "crew": c, "rank": rank, "kills": veh_kills(w, int(e.id)),
		"vehicle": String(Content.unit(String(e.def)).get("name", e.def))}


## Living crewed vehicles of one side with at least one kill, most kills first (ties: lower id).
static func crews(w: SimWorld, fid: int, limit := 10) -> Array:
	var out: Array = []
	var veh: Dictionary = (w.sys_state.get(KEY, {}) as Dictionary).get("veh", {})
	for vid in veh:
		var e = w.entities.get(int(vid))
		if e != null and int(e.owner) == fid and int(veh[vid][0]) > 0:
			var c := crew(w, e)
			if not c.is_empty():
				c["id"] = int(vid)
				out.append(c)
	out.sort_custom(func(a, b): return a.kills > b.kills if a.kills != b.kills else a.id < b.id)
	return out.slice(0, limit)


static func kills(w: SimWorld, uid: int) -> int:
	var c = (w.sys_state.get(KEY, {}) as Dictionary).get("car", {}).get(uid)
	return int(c[0]) if c != null else 0


## {} for anything that is not a named soldier or when careers are off.
static func career(w: SimWorld, e: Dictionary) -> Dictionary:
	if not enabled(w) or not is_soldier(e):
		return {}
	var uid := int(e.id)
	var rank := int(e.get("vet", 0))
	return {"name": name_for(w, uid, rank), "full_name": full_name(w, uid), "rank": rank, "kills": kills(w, uid)}


static func fallen(w: SimWorld, fid := -1) -> Array:
	var out: Array = []
	for f in (w.sys_state.get(KEY, {}) as Dictionary).get("fallen", []):
		if fid < 0 or int(f.owner) == fid:
			out.append(f)
	return out


## Living soldiers of one side with at least one kill, most kills first (ties: lower id).
static func roll(w: SimWorld, fid: int, limit := 10) -> Array:
	var out: Array = []
	var car: Dictionary = (w.sys_state.get(KEY, {}) as Dictionary).get("car", {})
	for uid in car:
		var e = w.entities.get(int(uid))
		if e != null and int(e.owner) == fid and int(car[uid][0]) > 0:
			out.append({"id": int(uid), "name": name_for(w, int(uid), int(e.get("vet", 0))), "rank": int(e.get("vet", 0)), "kills": int(car[uid][0])})
	out.sort_custom(func(a, b): return a.kills > b.kills if a.kills != b.kills else a.id < b.id)
	return out.slice(0, limit)


static func on_tick(w: SimWorld) -> void:
	if w.events.is_empty() or not enabled(w):
		return
	var st = w.sys_state.get(KEY)
	var dead := {}        # id -> EntityDestroyed event
	for ev in w.events:
		if String(ev.type) == "EntityDestroyed":
			dead[int(ev.id)] = ev
	var counted := {}
	for ev in w.events:
		if String(ev.type) == "RankUp":
			var pe = w.entities.get(int(ev.id))
			if pe != null and is_soldier(pe):
				if st == null:
					st = {"car": {}, "fallen": []}
					w.sys_state[KEY] = st
				if st.car.has(int(ev.id)):
					st.car[int(ev.id)][2] = int(ev.rank)
				else:
					st.car[int(ev.id)] = [0, int(w.tick), int(ev.rank)]
			elif pe != null and is_crewed(pe):
				st = _veh_rec(w, st, int(ev.id))
				st.veh[int(ev.id)][2] = int(ev.rank)
			continue
		if String(ev.type) != "Damage":
			continue
		var tid := int(ev.get("target", -1))
		if counted.has(tid) or w.entities.has(tid):
			continue
		counted[tid] = true
		var s = w.entities.get(int(ev.get("shooter", -1)))
		if s == null:
			continue
		if not is_soldier(s):
			if is_crewed(s):   # close-out: a vehicle's kills count to its crew
				st = _veh_rec(w, st, int(s.id))
				var vc: Array = st.veh[int(s.id)]
				vc[0] = int(vc[0]) + 1
				vc[2] = int(s.get("vet", 0))
			continue
		if st == null:
			st = {"car": {}, "fallen": []}
			w.sys_state[KEY] = st
		var c = st.car.get(int(s.id))
		if c == null:
			st.car[int(s.id)] = [1, int(w.tick), int(s.get("vet", 0))]
		else:
			c[0] = int(c[0]) + 1
			c[2] = int(s.get("vet", 0))
	if dead.is_empty():
		return
	var r := rules()
	for uid in dead:
		var ev: Dictionary = dead[uid]
		if String(ev.get("kind", "")) == "unit" and not crew_roles(String(ev.get("def", ""))).is_empty():
			st = _crew_lost(w, st, int(uid), ev, r)
			continue
		if String(ev.get("kind", "")) != "unit" or not is_soldier_def(String(ev.get("def", ""))):
			continue
		var k := 0
		var rank := 0
		if st != null and st.car.has(uid):
			k = int(st.car[uid][0])
			rank = int(st.car[uid][2])
			st.car.erase(uid)
		if k < int(r.get("notable_kills", 3)) and rank < int(r.get("notable_rank", 2)):
			continue
		if st == null:
			st = {"car": {}, "fallen": []}
			w.sys_state[KEY] = st
		var rec := {"id": int(uid), "owner": int(ev.get("owner", -1)), "name": name_for(w, int(uid), rank), "rank": rank, "kills": k, "tick": int(w.tick)}
		st.fallen.append(rec)
		while st.fallen.size() > int(r.get("fallen_max", 30)):
			st.fallen.pop_front()
		w.emit("SoldierFallen", rec)


## The record of a crewed vehicle, created on first need (the state itself too). Returns the state.
static func _veh_rec(w: SimWorld, st, vid: int) -> Dictionary:
	if st == null:
		st = {"car": {}, "fallen": []}
		w.sys_state[KEY] = st
	if not st.has("veh"):
		st["veh"] = {}
	if not st.veh.has(vid):
		var e = w.entities.get(vid)
		st.veh[vid] = [0, int(w.tick), int(e.get("vet", 0)) if e != null else 0]
	return st


## A crewed vehicle is gone: a notable crew goes on the fallen roll under its lead's name. Returns the state.
static func _crew_lost(w: SimWorld, st, vid: int, ev: Dictionary, r: Dictionary):
	var k := 0
	var rank := 0
	if st != null and st.has("veh") and st.veh.has(vid):
		k = int(st.veh[vid][0])
		rank = int(st.veh[vid][2])
		st.veh.erase(vid)
	if k < int(r.get("notable_kills", 3)) and rank < int(r.get("notable_rank", 2)):
		return st
	if st == null:
		st = {"car": {}, "fallen": []}
		w.sys_state[KEY] = st
	var def_id := String(ev.get("def", ""))
	var c := crew_of(w, vid, def_id, rank)
	var names: Array = []
	for seat in c:
		names.append("%s (%s)" % [String(seat[1]), String(seat[0])])
	var veh := String(Content.unit(def_id).get("name", def_id))
	var rec := {"id": vid, "owner": int(ev.get("owner", -1)), "name": "%s and crew (%s)" % [String(c[0][1]), veh], "rank": rank,
		"kills": k, "tick": int(w.tick), "crew": names, "vehicle": veh}
	st.fallen.append(rec)
	while st.fallen.size() > int(r.get("fallen_max", 30)):
		st.fallen.pop_front()
	w.emit("CrewFallen", rec)
	return st
