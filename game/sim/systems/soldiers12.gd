extends RefCounted
## G12 slice 7a: named soldiers and careers (docs/G12_LATER_SLICES.md). Builds on G6.1 veterancy (e.xp, e.vet).
## Only runs when the match config has `careers: true` (skirmish setup turns it on); a match without the key keeps
## no record at all, so its state and hash are exactly as before.
## Who: human foot soldiers (unit def move_class "foot", faction not "machine").
## Name: a pure function of (w.seed_value, unit id), never stored: title by rank, given initial, family name.
## Record (w.sys_state.soldiers12, saved with the match):
##   car: {unit id -> [kills, first tick, rank]}       a soldier appears here with their first kill or promotion
##   fallen: [{id, owner, name, rank, kills, tick}]    notable soldiers who died, newest last, capped per rules
## A soldier is notable at rules.g12_soldiers.notable_kills kills or rank notable_rank and above.
## Called from Morale.tick right after Veterancy.on_tick, on this tick's Damage / EntityDestroyed events.

const KEY := "soldiers12"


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
	return ("%s %s. %s" % [title, given.left(1), family]).strip_edges()


static func full_name(w: SimWorld, uid: int) -> String:
	var r := rules()
	var h := _mix(int(w.seed_value), uid)
	return "%s %s" % [_pick(r.get("given", []), h), _pick(r.get("family", []), _mix(h, 7))]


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
			continue
		if String(ev.type) != "Damage":
			continue
		var tid := int(ev.get("target", -1))
		if counted.has(tid) or w.entities.has(tid):
			continue
		counted[tid] = true
		var s = w.entities.get(int(ev.get("shooter", -1)))
		if s == null or not is_soldier(s):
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
