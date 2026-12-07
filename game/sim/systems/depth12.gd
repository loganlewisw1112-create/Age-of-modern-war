extends RefCounted
## G12 slice 7b to 7g: soldier depth (docs/G12_LATER_SLICES.md, docs/g12/SOLDIER_DEPTH.md).
## Runs only when the match config has `depth: true`; a match without the key keeps no state and gives no entity a
## new field, so its state and hash are exactly as before. Numbers: content/g12/rules_g12_depth.json.
##
##   7b Training    order soldiers standing by a barracks onto a course (credits, time). A finished course changes
##                  how they shoot. Soldiers also learn by doing: enough kills earns the matching course free.
##      Readiness   0 to 100 per soldier. Falls in combat, falls slowly in the field, rises at a bunk.
##   7c Bunks       resting at a barracks, bunker or headquarters restores readiness; a full rest is a refresher,
##                  which lifts the ceiling that otherwise sinks the longer a soldier stays out.
##   7d Security    each side has a threat state: green, amber (enemy inside the outer line), red (enemy inside the
##                  inner line). Defenders inside the outer line stand to and shoot better. A building can be
##                  hardened once for more hit points.
##   7e Close quarters   inside a short range trained soldiers shoot better and untrained ones worse.
##                  A breach is an order: trained soldiers beside an enemy building blow a charge that damages it
##                  and pins everyone around it.
##   7f Teams       a shooter and a spotter paired by order. Together the shooter is better at long range and the
##                  spotter marks the nearest enemy; every friendly shot at a marked enemy is better.
##   7g Kits and upgrades   one kit per soldier (marksman, breacher, signaller); side-wide upgrades (optics, body
##                  armour, radios).
##   Close-out (2026-12-06)  side-wide vehicle upgrades (add-on armour, smoke dischargers, thermal sights) that need
##                  a vehicle factory, bought with the same order (numbers: content/g12/rules_g12_depth_close.json).
##                  A soldier on a course is held at the barracks: his order is "course12" (no automatic fire or
##                  chase, only return fire), group orders leave him out (on_command), and firing or an order to him
##                  alone ends the course with the reason kept for the inspector.
##
## State (w.sys_state.depth12, saved with the match):
##   tr: {unit id -> {c: [course ids], k: kills, busy: [course, end tick, building id]}}
##   rdy: {unit id -> [readiness, tick of last refresher, ticks rested in a row]}
##   sec: {side -> [state 0..2, tick it last rose or was confirmed]}
##   teams: {shooter id -> spotter id}     marks: {target id -> [team, until tick]}
##   up: {side -> [upgrade ids]}           kit: {unit id -> kit id}      breach: {unit id -> tick ready again}
##   smoke: {vehicle id -> [screened until tick, ready again tick]}   (only once a side has bought smoke dischargers)
## Entity fields (only on soldiers, only when on): s12 = 1 or 2 while standing to inside their own perimeter.
## Hooks: Combat._fire multiplies accuracy by shot_mult; Combat._g4_mult multiplies damage by dmg_mult;
## Morale.tick calls on_tick. All three are skipped when w.sys_state has no depth12.

const KEY := "depth12"
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const STATES := ["green", "amber", "red"]


static func rules() -> Dictionary:
	return Content.rules().get("g12_depth", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("depth", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Creates the state at match start (SimWorld.new_match) when the config asks for it.
static func setup(w: SimWorld) -> void:
	if enabled(w) and not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"tr": {}, "rdy": {}, "sec": {}, "teams": {}, "marks": {}, "up": {}, "kit": {}, "breach": {}}


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func is_soldier(e: Dictionary) -> bool:
	return Soldiers12.is_soldier(e)


static func _matches(def_id: String, words: Array) -> bool:
	for s in words:
		if def_id.contains(String(s)):
			return true
	return false


static func is_facility(b: Dictionary) -> bool:
	return String(b.get("kind", "")) == "building" and bool(b.get("built", false)) and _matches(String(b.def), rules().get("facility_words", []))


static func is_bunk(b: Dictionary) -> bool:
	return String(b.get("kind", "")) == "building" and bool(b.get("built", false)) and _matches(String(b.def), rules().get("bunk_words", []))


static func veh_rules() -> Dictionary:
	return Content.rules().get("g12_depth_veh", {})


## A human ground vehicle (what the vehicle upgrades apply to): not a foot soldier, not a machine, not air or sea.
static func is_vehicle(e: Dictionary) -> bool:
	if String(e.get("kind", "")) != "unit":
		return false
	var d: Dictionary = Content.unit(String(e.get("def", "")))
	return String(d.get("faction", "")) != "machine" and (veh_rules().get("vehicle_classes", ["vehicle"]) as Array).has(String(d.get("move_class", "")))


static var _vf := {}   # building def -> true when it builds ground vehicles (content is fixed, so cached)


## A finished building that builds ground vehicles (a motor pool, works or underground factory).
static func makes_vehicles(b: Dictionary) -> bool:
	if String(b.get("kind", "")) != "building" or not bool(b.get("built", false)):
		return false
	var did := String(b.def)
	if not _vf.has(did):
		var yes := false
		for p in Content.building(did).get("produces", []):
			yes = yes or String(Content.unit(String(p)).get("move_class", "")) == "vehicle"
		_vf[did] = yes
	return bool(_vf[did])


## The def of a soldier or vehicle upgrade; {} when unknown.
static func upgrade_def(id: String) -> Dictionary:
	var u: Dictionary = rules().get("upgrades", {}).get(id, {})
	return u if not u.is_empty() else veh_rules().get("upgrades", {}).get(id, {})


static func is_veh_upgrade(id: String) -> bool:
	return (veh_rules().get("upgrades", {}) as Dictionary).has(id)


## Nearest own barracks (facility) or bunk within r tiles of p; -1 when none.
static func _near_building(w: SimWorld, fid: int, p: Vector2, r: float, facility: bool) -> int:
	var best := -1
	var bd := r
	for b in w.buildings_of(fid):
		if (is_facility(b) if facility else is_bunk(b)):
			var d := (b.pos as Vector2).distance_to(p)
			if d <= bd:
				bd = d
				best = int(b.id)
	return best


# ================================================================ reads (inspector, AI, tests)
static func courses_of(w: SimWorld, uid: int) -> Array:
	if not on(w):
		return []
	return (_st(w).tr.get(uid, {}) as Dictionary).get("c", [])


static func has_course(w: SimWorld, uid: int, course: String) -> bool:
	return courses_of(w, uid).has(course)


static func busy(w: SimWorld, uid: int) -> Array:
	if not on(w):
		return []
	return (_st(w).tr.get(uid, {}) as Dictionary).get("busy", [])


static func readiness(w: SimWorld, uid: int) -> float:
	if not on(w):
		return 100.0
	var r = _st(w).rdy.get(uid)
	return float(r[0]) if r != null else float(rules().get("readiness", {}).get("start", 80))


static func kit_of(w: SimWorld, uid: int) -> String:
	return String(_st(w).kit.get(uid, "")) if on(w) else ""


static func upgrades_of(w: SimWorld, fid: int) -> Array:
	return _st(w).up.get(fid, []) if on(w) else []


static func threat(w: SimWorld, fid: int) -> int:
	if not on(w):
		return 0
	var s = _st(w).sec.get(fid)
	return int(s[0]) if s != null else 0


static func threat_name(w: SimWorld, fid: int) -> String:
	return String(STATES[threat(w, fid)])


static func partner(w: SimWorld, uid: int) -> int:
	if not on(w):
		return -1
	var t: Dictionary = _st(w).teams
	if t.has(uid):
		return int(t[uid])
	for s in t:
		if int(t[s]) == uid:
			return int(s)
	return -1


static func marked(w: SimWorld, tid: int, team: int) -> bool:
	if not on(w):
		return false
	var m = _st(w).marks.get(tid)
	return m != null and int(m[0]) == team and int(m[1]) >= w.tick


## Lines for the unit inspector. Empty when off or not a soldier.
static func info(w: SimWorld, e: Dictionary) -> Array:
	if not on(w):
		return []
	if not is_soldier(e):
		return _veh_info(w, e)
	var uid := int(e.id)
	var out: Array = ["Readiness %d" % int(round(readiness(w, uid)))]
	var names: Dictionary = rules().get("courses", {})
	var cs: Array = []
	for c in courses_of(w, uid):
		cs.append(String(names.get(c, {}).get("name", c)))
	if not cs.is_empty():
		out.append("Trained: " + ", ".join(cs))
	var b := busy(w, uid)
	if not b.is_empty():
		out.append("On course: %s, %d s left" % [String(names.get(b[0], {}).get("name", b[0])), maxi(0, (int(b[1]) - w.tick) / SimWorld.TICK_RATE)])
	var k := kit_of(w, uid)
	if k != "":
		out.append("Kit: " + String(rules().get("kits", {}).get(k, {}).get("name", k)))
	var p := partner(w, uid)
	if p >= 0:
		out.append("Team: %s" % ("shooter" if _st(w).teams.has(uid) else "spotter"))
	if e.has("s12"):
		out.append("Standing to (%s)" % STATES[int(e.s12)])
	var d := dropped(w, uid)
	if not d.is_empty() and w.tick - int(d[2]) <= DROP_SHOW_SECS * SimWorld.TICK_RATE:
		out.append("Course dropped: %s (%s)" % [String(names.get(d[0], {}).get("name", d[0])), String(d[1])])
	return out


const DROP_SHOW_SECS := 30


## [course, reason, tick] of the last course this soldier dropped, [] when none.
static func dropped(w: SimWorld, uid: int) -> Array:
	if not on(w):
		return []
	return (_st(w).tr.get(uid, {}) as Dictionary).get("drop", [])


## Inspector lines for a vehicle: the side's vehicle upgrades it carries, and a smoke screen while it is up.
static func _veh_info(w: SimWorld, e: Dictionary) -> Array:
	if not is_vehicle(e):
		return []
	var out: Array = []
	var vu: Dictionary = veh_rules().get("upgrades", {})
	var fitted: Array = []
	for u in upgrades_of(w, int(e.owner)):
		if vu.has(u):
			fitted.append(String(vu[u].get("name", u)))
	if not fitted.is_empty():
		out.append("Fitted: " + ", ".join(fitted))
	var sm = (_st(w).get("smoke", {}) as Dictionary).get(int(e.id))
	if sm != null and int(sm[0]) >= w.tick:
		out.append("Smoke screen up, %d s" % ceili(float(int(sm[0]) - w.tick) / SimWorld.TICK_RATE))
	return out


# ================================================================ combat hooks
## Accuracy factor for one shot. Called only when the state exists.
static func shot_mult(w: SimWorld, e: Dictionary, _s: Dictionary, t: Dictionary) -> float:
	var st := _st(w)
	var m := 1.0
	var team := int(w.factions[int(e.owner)].get("team", int(e.owner))) if w.factions.has(int(e.owner)) else int(e.owner)
	var mk = st.marks.get(int(t.id))
	var R := rules()
	if mk != null and int(mk[0]) == team and int(mk[1]) >= w.tick:
		m *= float(R.get("teams", {}).get("mark_acc", 1.1))
	if st.has("smoke"):   # vehicle upgrade: a screened vehicle is harder to hit
		var sm = st.smoke.get(int(t.id))
		if sm != null and int(sm[0]) >= w.tick:
			m *= float(veh_rules().get("upgrades", {}).get("smoke", {}).get("acc", 0.6))
	if (st.up.get(int(e.owner), []) as Array).has("thermals") and is_vehicle(e):
		m *= float(veh_rules().get("upgrades", {}).get("thermals", {}).get("acc", 1.1))
	if String(e.get("kind", "")) != "unit" or not is_soldier(e):
		return m
	var uid := int(e.id)
	var rd: Dictionary = R.get("readiness", {})
	var r = st.rdy.get(uid)
	var ready := float(r[0]) if r != null else float(rd.get("start", 80))
	m *= lerpf(float(rd.get("acc_low", 0.8)), float(rd.get("acc_high", 1.05)), clampf(ready / 100.0, 0.0, 1.0))
	var d := (e.pos as Vector2).distance_to(t.pos)
	var cq: Dictionary = R.get("cqb", {})
	var rec: Dictionary = st.tr.get(uid, {})
	var cs: Array = rec.get("c", [])
	var kit := String(st.kit.get(uid, ""))
	if d <= float(cq.get("range", 3.0)):
		m *= float(cq.get("trained", 1.25)) if cs.has("cqb") else float(cq.get("untrained", 0.9))
	elif d >= float(R.get("long_range", 6.0)):
		if cs.has("marksmanship"):
			m *= float(R.get("courses", {}).get("marksmanship", {}).get("acc", 1.1))
		if kit == "marksman":
			m *= float(R.get("kits", {}).get("marksman", {}).get("acc", 1.1))
		var sp = st.teams.get(uid)
		if sp != null:
			var se = w.entities.get(int(sp))
			if se != null and (se.pos as Vector2).distance_to(e.pos) <= float(R.get("teams", {}).get("range", 3.0)):
				m *= float(R.get("teams", {}).get("shooter_acc", 1.2))
	if e.has("s12"):
		m *= float(R.get("security", {}).get("stand_to", [1.0, 1.08, 1.15])[int(e.s12)])
	if (st.up.get(int(e.owner), []) as Array).has("optics"):
		m *= float(R.get("upgrades", {}).get("optics", {}).get("acc", 1.05))
	return m


## Damage factor for one hit on t. Called only when the state exists.
static func dmg_mult(w: SimWorld, t: Dictionary) -> float:
	if String(t.get("kind", "")) != "unit":
		return 1.0
	if not is_soldier(t):
		if (_st(w).up.get(int(t.owner), []) as Array).has("applique") and is_vehicle(t):
			return float(veh_rules().get("upgrades", {}).get("applique", {}).get("damage", 0.85))
		return 1.0
	if (_st(w).up.get(int(t.owner), []) as Array).has("armour"):
		return float(rules().get("upgrades", {}).get("armour", {}).get("damage", 0.9))
	return 1.0


# ================================================================ tick
static func on_tick(w: SimWorld) -> void:
	if not w.sys_state.has(KEY):
		return
	var st := _st(w)
	if not w.events.is_empty():
		_events(w, st)
	if w.tick % SimWorld.TICK_RATE != 7:
		return
	_second(w, st)


## Kills (learning by doing) and the dead.
static func _events(w: SimWorld, st: Dictionary) -> void:
	var R := rules()
	var counted := {}
	var smokers := {}   # sides with smoke dischargers
	for fid in st.up:
		if (st.up[fid] as Array).has("smoke"):
			smokers[int(fid)] = true
	for ev in w.events:
		var ty := String(ev.type)
		if ty == "EntityDestroyed":
			var id := int(ev.id)
			if st.has("smoke"):
				st.smoke.erase(id)
			st.tr.erase(id)
			st.rdy.erase(id)
			st.kit.erase(id)
			st.breach.erase(id)
			st.marks.erase(id)
			st.teams.erase(id)
			for s in st.teams.keys():
				if int(st.teams[s]) == id:
					st.teams.erase(s)
			continue
		if ty != "Damage":
			continue
		var tid := int(ev.get("target", -1))
		if not smokers.is_empty() and w.entities.has(tid):
			_smoke(w, st, w.entities[tid], smokers)
		if counted.has(tid) or w.entities.has(tid):
			continue
		counted[tid] = true
		var s = w.entities.get(int(ev.get("shooter", -1)))
		if s == null or not is_soldier(s):
			continue
		var rec: Dictionary = st.tr.get(int(s.id), {})
		if rec.is_empty():
			rec = {"c": [], "k": 0}
			st.tr[int(s.id)] = rec
		rec["k"] = int(rec.get("k", 0)) + 1
		var need := int(R.get("learn_kills", 5))
		if int(rec.k) % need != 0:
			continue
		# the course that fits how the soldier has been fighting: where they stood for this kill
		var course := "marksmanship"
		for ev2 in w.events:
			if String(ev2.type) == "EntityDestroyed" and int(ev2.id) == tid and ev2.has("pos"):
				if (ev2.pos as Vector2).distance_to(s.pos) <= float(R.get("cqb", {}).get("range", 3.0)):
					course = "cqb"
		if not (rec.c as Array).has(course):
			(rec.c as Array).append(course)
			w.emit("CourseLearned", {"id": int(s.id), "owner": int(s.owner), "course": course, "how": "doing"})


## Smoke dischargers: a hit vehicle of a side that bought them screens itself, then reloads.
static func _smoke(w: SimWorld, st: Dictionary, t: Dictionary, smokers: Dictionary) -> void:
	if not smokers.has(int(t.get("owner", -1))) or not is_vehicle(t):
		return
	if not st.has("smoke"):
		st["smoke"] = {}
	var s = st.smoke.get(int(t.id))
	if s != null and int(s[1]) > w.tick:
		return
	var u: Dictionary = veh_rules().get("upgrades", {}).get("smoke", {})
	st.smoke[int(t.id)] = [w.tick + int(float(u.get("secs", 8)) * SimWorld.TICK_RATE), w.tick + int(float(u.get("reload", 45)) * SimWorld.TICK_RATE)]
	w.emit("SmokeScreen", {"id": int(t.id), "owner": int(t.owner), "pos": t.pos})


## Once a second: courses finishing, readiness, bunks, threat states, standing to, marks.
static func _second(w: SimWorld, st: Dictionary) -> void:
	var R := rules()
	var rd: Dictionary = R.get("readiness", {})
	var sc: Dictionary = R.get("security", {})
	var tm: Dictionary = R.get("teams", {})
	var outer := float(sc.get("outer", 14.0))
	var inner := float(sc.get("inner", 7.0))
	# buildings by side, once
	var blds := {}
	var bunks := {}
	for fid in w.factions:
		blds[fid] = []
		bunks[fid] = []
	for id in w.entities:
		var b: Dictionary = w.entities[id]
		if String(b.kind) == "building" and blds.has(int(b.owner)):
			(blds[int(b.owner)] as Array).append(b)
			if is_bunk(b):
				(bunks[int(b.owner)] as Array).append(b)
	# threat states
	var level := {}
	for fid in w.factions:
		level[fid] = 0
	var ids: Array = w.entities.keys()
	ids.sort()
	for id in ids:
		var e: Dictionary = w.entities[id]
		if String(e.kind) != "unit":
			continue
		for fid in w.factions:
			if int(level[fid]) == 2 or not w.is_enemy(fid, int(e.owner)):
				continue
			for b in blds[fid]:
				var d := (b.pos as Vector2).distance_to(e.pos) - float(b.size) * 0.5
				if d <= inner:
					level[fid] = 2
					break
				elif d <= outer:
					level[fid] = maxi(int(level[fid]), 1)
	var calm := int(sc.get("calm_secs", 15)) * SimWorld.TICK_RATE
	for fid in w.factions:
		var cur = st.sec.get(fid)
		var now := int(level[fid])
		if cur == null:
			if now > 0:
				st.sec[fid] = [now, w.tick]
				w.emit("ThreatState", {"owner": int(fid), "state": STATES[now], "from": STATES[0]})
			continue
		if now >= int(cur[0]):
			if now > int(cur[0]):
				w.emit("ThreatState", {"owner": int(fid), "state": STATES[now], "from": STATES[int(cur[0])]})
			cur[0] = now
			cur[1] = w.tick
		elif w.tick - int(cur[1]) >= calm:   # steps down one state at a time, after a quiet spell
			w.emit("ThreatState", {"owner": int(fid), "state": STATES[int(cur[0]) - 1], "from": STATES[int(cur[0])]})
			cur[0] = int(cur[0]) - 1
			cur[1] = w.tick
	# soldiers
	var fresh := int(rd.get("combat_secs", 10)) * SimWorld.TICK_RATE
	var bunk_r := float(rd.get("bunk_range", 4.0))
	var signal_marks: Array = []
	for id in ids:
		var e: Dictionary = w.entities[id]
		if String(e.kind) != "unit" or not is_soldier(e):
			continue
		var uid := int(id)
		var fid := int(e.owner)
		# course in progress
		var rec = st.tr.get(uid)
		if rec != null and rec.has("busy"):
			var bz: Array = rec.busy
			var fb = w.entities.get(int(bz[2]))
			var why := ""
			if fb == null:
				why = "barracks lost"
			elif (fb.pos as Vector2).distance_to(e.pos) > float(R.get("facility_range", 6.0)) + float(fb.size) * 0.5:
				why = "left the barracks"
			elif bz.size() > 3 and int(e.get("last_fired_tick", -100000)) >= int(bz[3]):
				why = "fired his weapon"
			if why != "":
				_drop(w, e, rec, why)
			elif w.tick >= int(bz[1]):
				rec.erase("busy")
				if not (rec.c as Array).has(String(bz[0])):
					(rec.c as Array).append(String(bz[0]))
				_release(w, e)
				w.emit("CourseLearned", {"id": uid, "owner": fid, "course": String(bz[0]), "how": "course"})
		# readiness
		var r = st.rdy.get(uid)
		if r == null:
			r = [float(rd.get("start", 80)), w.tick, 0]
			st.rdy[uid] = r
		var in_fight := w.tick - int(e.get("last_fired_tick", -100000)) < fresh or w.tick - int(e.get("last_hit_tick", -100000)) < fresh
		var at_bunk := false
		if not in_fight:
			for b in bunks.get(fid, []):
				if (b.pos as Vector2).distance_to(e.pos) <= bunk_r + float(b.size) * 0.5:
					at_bunk = true
					break
		var cap := clampf(100.0 - float(w.tick - int(r[1])) / SimWorld.TICK_RATE / float(rd.get("ceiling_secs_per_point", 20)),
			float(rd.get("ceiling_min", 70)), 100.0)
		var v := float(r[0])
		if in_fight:
			var loss := float(rd.get("loss_combat", 0.25))
			if rec != null and (rec.get("c", []) as Array).has("fieldcraft"):
				loss *= float(R.get("courses", {}).get("fieldcraft", {}).get("loss", 0.7))
			v -= loss
			r[2] = 0
		elif at_bunk:
			v += float(rd.get("gain_bunk", 1.5))
			r[2] = int(r[2]) + 1
			if int(r[2]) == int(rd.get("refresher_secs", 40)):
				r[1] = w.tick
				cap = 100.0
				w.emit("Refreshed", {"id": uid, "owner": fid})
		else:
			v -= float(rd.get("loss_field", 0.03))
			r[2] = 0
		r[0] = snappedf(clampf(v, 0.0, cap), 0.01)
		# standing to
		var lv := int(st.sec.get(fid, [0, 0])[0])
		var stand := 0
		if lv > 0:
			for b in blds.get(fid, []):
				if (b.pos as Vector2).distance_to(e.pos) <= outer + float(b.size) * 0.5:
					stand = lv
					break
		if stand > 0:
			e["s12"] = stand
		elif e.has("s12"):
			e.erase("s12")
		# who marks: a spotter beside their shooter, or a signaller on their own
		var spots := String(st.kit.get(uid, "")) == "signaller"
		if not spots:
			for s in st.teams:
				if int(st.teams[s]) == uid:
					var se = w.entities.get(int(s))
					spots = se != null and (se.pos as Vector2).distance_to(e.pos) <= float(tm.get("range", 3.0))
		if spots:
			signal_marks.append(e)
	# teams whose member is gone (a death this module did not see as an event)
	for sid in st.teams.keys():
		if not w.entities.has(int(sid)) or not w.entities.has(int(st.teams[sid])):
			st.teams.erase(sid)
	# marks
	for tid in st.marks.keys():
		if int(st.marks[tid][1]) < w.tick or not w.entities.has(int(tid)):
			st.marks.erase(tid)
	var mr := float(tm.get("mark_range", 12.0))
	for e in signal_marks:
		var fid := int(e.owner)
		var best := -1
		var bd := mr
		for id in ids:
			var t: Dictionary = w.entities[id]
			if String(t.kind) != "unit" or not w.is_enemy(fid, int(t.owner)):
				continue
			var d := (t.pos as Vector2).distance_to(e.pos)
			if d < bd and w.is_visible(fid, t.pos):
				bd = d
				best = int(id)
		if best < 0:
			continue
		var secs := float(tm.get("mark_secs", 8))
		if (st.up.get(fid, []) as Array).has("radios"):
			secs *= float(R.get("upgrades", {}).get("radios", {}).get("mark_secs", 1.5))
		var team := int(w.factions[fid].get("team", fid))
		var was = st.marks.get(best)
		st.marks[best] = [team, w.tick + int(secs * SimWorld.TICK_RATE)]
		if was == null:
			w.emit("TargetMarked", {"id": best, "by": int(e.id), "owner": fid})


# ================================================================ courses hold soldiers (close-out)
## Orders that would take a soldier away from his course. A group order leaves soldiers on a course out; an order
## given to soldiers on a course alone (the player picked them) ends their course: "ordered away".
const HOLD_FROM := ["move", "attack_move", "attack", "stop", "hold", "patrol", "guard", "fall_back", "suppress_area",
	"clear_building", "flow_send", "load", "garrison", "board", "ops12_start", "occupy12"]


## Called by SimWorld._apply_due_commands before a command is validated, only when the state exists.
static func on_command(w: SimWorld, c: Dictionary) -> void:
	if not HOLD_FROM.has(String(c.get("type", ""))):
		return
	var ids: Array = c.get("unit_ids", [])
	if ids.is_empty():
		return
	var st := _st(w)
	var held: Array = []
	var free: Array = []
	for id in ids:
		if (st.tr.get(int(id), {}) as Dictionary).has("busy"):
			held.append(int(id))
		else:
			free.append(id)
	if held.is_empty():
		return
	if free.is_empty():
		for id in held:
			var e = w.entities.get(id)
			if e != null:
				_drop(w, e, st.tr[id], "ordered away")
		return
	c["unit_ids"] = free
	w.emit("CourseHeld", {"ids": held, "owner": int(c.get("issuer", -1)), "type": String(c.type)})


## On a course: stand still, no automatic fire or chase (order "course12": combat only returns fire).
static func _hold(w: SimWorld, e: Dictionary) -> void:
	SimWorld.Movement.stop_path(e)
	SimWorld.HotState.set_target(w, int(e.id), -1)
	SimWorld.HotState.set_order(w, int(e.id), {"type": "course12"})


static func _release(w: SimWorld, e: Dictionary) -> void:
	if e.get("order") is Dictionary and String(e.order.get("type", "")) == "course12":
		SimWorld.HotState.set_order(w, int(e.id), "idle")


static func _drop(w: SimWorld, e: Dictionary, rec: Dictionary, why: String) -> void:
	var bz: Array = rec.busy
	rec.erase("busy")
	rec["drop"] = [String(bz[0]), why, w.tick]
	_release(w, e)
	w.emit("TrainingCancelled", {"id": int(e.id), "owner": int(e.owner), "course": String(bz[0]), "reason": why})


# ================================================================ commands
const TYPES := ["train12", "harden12", "breach12", "team12", "kit12", "upgrade12"]


static func _soldiers(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and is_soldier(e):
			out.append(e)
	return out


static func _cost(c: Dictionary, n := 1) -> Dictionary:
	return {"credits": int(c.get("cost", 0)) * n}


## Soldiers of the order that can start `course` now: untrained in it, not on a course, beside a barracks.
static func _trainees(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	var course := String(cmd.get("course", ""))
	var fr := float(rules().get("facility_range", 6.0))
	for e in _soldiers(w, cmd):
		var rec: Dictionary = _st(w).tr.get(int(e.id), {})
		if (rec.get("c", []) as Array).has(course) or rec.has("busy"):
			continue
		var b := _near_building(w, int(e.owner), e.pos, fr + 2.0, true)
		if b >= 0:
			out.append([e, b])
	return out


## Breach-capable soldiers of the order within reach of the building, off cooldown.
static func _breachers(w: SimWorld, cmd: Dictionary, t: Dictionary) -> Array:
	var out: Array = []
	var st := _st(w)
	var reach := float(rules().get("breach", {}).get("reach", 2.5)) + float(t.get("size", 1)) * 0.5
	for e in _soldiers(w, cmd):
		var uid := int(e.id)
		if not (has_course(w, uid, "breaching") or String(st.kit.get(uid, "")) == "breacher"):
			continue
		if int(st.breach.get(uid, 0)) > w.tick or (e.pos as Vector2).distance_to(t.pos) > reach:
			continue
		out.append(e)
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Soldier depth is off in this match."
	var R := rules()
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"train12":
			var c: Dictionary = R.get("courses", {}).get(String(cmd.get("course", "")), {})
			if c.is_empty():
				return "Unknown course."
			var n := _trainees(w, cmd).size()
			if n == 0:
				return "No soldier here can start that course. They must stand by a barracks and not have it already."
			return w.can_afford(fid, _cost(c, n))
		"harden12":
			var b = w.entities.get(int(cmd.get("building_id", -1)))
			if b == null or not bool(b.get("built", false)):
				return "Not a finished building."
			if b.has("hard12"):
				return "Already hardened."
			return w.can_afford(fid, _cost(R.get("security", {}).get("harden", {})))
		"breach12":
			var t = w.entities.get(int(cmd.get("target", -1)))
			if t == null or String(t.kind) != "building" or not w.is_enemy(fid, int(t.owner)):
				return "Pick an enemy building."
			if _breachers(w, cmd, t).is_empty():
				return "No trained breacher is beside that building and ready."
			return ""
		"team12":
			var s := _soldiers(w, cmd)
			if s.size() != 2:
				return "A team is two soldiers."
			if partner(w, int(s[0].id)) >= 0 or partner(w, int(s[1].id)) >= 0:
				return "One of them is already in a team."
			return ""
		"kit12":
			var k: Dictionary = R.get("kits", {}).get(String(cmd.get("kit", "")), {})
			if k.is_empty():
				return "Unknown kit."
			var n := 0
			for e in _soldiers(w, cmd):
				if String(_st(w).kit.get(int(e.id), "")) != String(cmd.kit):
					n += 1
			if n == 0:
				return "No soldier here needs that kit."
			return w.can_afford(fid, _cost(k, n))
		"upgrade12":
			var uk := String(cmd.get("upgrade", ""))
			var u := upgrade_def(uk)
			if u.is_empty():
				return "Unknown upgrade."
			if upgrades_of(w, fid).has(uk):
				return "Already bought."
			var veh := is_veh_upgrade(uk)
			var have := false
			for b in w.buildings_of(fid):
				have = have or (makes_vehicles(b) if veh else is_facility(b))
			if not have:
				return "Needs a vehicle factory." if veh else "Needs a barracks."
			return w.can_afford(fid, _cost(u))
	return "Unknown command type."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var R := rules()
	var st := _st(w)
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"train12":
			var course := String(cmd.course)
			var c: Dictionary = R.courses[course]
			var list := _trainees(w, cmd)
			if not w.spend(fid, _cost(c, list.size()), "train12"):
				return
			for p in list:
				var uid := int(p[0].id)
				var rec: Dictionary = st.tr.get(uid, {})
				if rec.is_empty():
					rec = {"c": [], "k": 0}
					st.tr[uid] = rec
				rec["busy"] = [course, w.tick + int(float(c.get("secs", 30)) * SimWorld.TICK_RATE), int(p[1]), w.tick]
				_hold(w, p[0])
				w.emit("TrainingStarted", {"id": uid, "owner": fid, "course": course, "building": int(p[1])})
		"harden12":
			var b: Dictionary = w.entities[int(cmd.building_id)]
			var h: Dictionary = R.get("security", {}).get("harden", {})
			if not w.spend(fid, _cost(h), "harden12"):
				return
			var k := float(h.get("hp", 1.25))
			b["hard12"] = true
			b.hp = snappedf(float(b.hp) * k, 0.01)
			b.max_hp = snappedf(float(b.max_hp) * k, 0.01)
			w.emit("BuildingHardened", {"id": int(b.id), "owner": fid})
		"breach12":
			var t: Dictionary = w.entities[int(cmd.target)]
			var br: Dictionary = R.get("breach", {})
			var who := _breachers(w, cmd, t)
			var e: Dictionary = who[0]   # one charge per order: the first ready breacher sets it
			var cd := float(br.get("cooldown", 45))
			if String(st.kit.get(int(e.id), "")) == "breacher":
				cd *= float(R.get("kits", {}).get("breacher", {}).get("cooldown", 0.6))
			st.breach[int(e.id)] = w.tick + int(cd * SimWorld.TICK_RATE)
			var pinned := 0
			var rad := float(br.get("stun_radius", 3.0)) + float(t.get("size", 1)) * 0.5
			var ids: Array = w.entities.keys()
			ids.sort()
			for id in ids:
				var u: Dictionary = w.entities[id]
				if String(u.kind) == "unit" and u.has("supp") and w.is_enemy(fid, int(u.owner)) and (u.pos as Vector2).distance_to(t.pos) <= rad:
					u.supp = snappedf(minf(100.0, float(u.supp) + float(br.get("suppress", 70))), 0.01)
					u.supp_tick = w.tick
					u.pinned = true
					pinned += 1
			w.emit("Breach", {"id": int(e.id), "owner": fid, "target": int(t.id), "pos": t.pos, "pinned": pinned})
			var dmg := float(br.get("damage", 120))
			t.hp = snappedf(float(t.hp) - dmg, 0.01)
			t["last_hit_tick"] = w.tick
			w.emit("Damage", {"shooter": int(e.id), "target": int(t.id), "amount": dmg, "weapon": "breach12"})
			if float(t.hp) <= 0.0:
				w.destroy(int(t.id), "breach", fid)
		"team12":
			var s := _soldiers(w, cmd)
			st.teams[int(s[0].id)] = int(s[1].id)
			w.emit("TeamFormed", {"shooter": int(s[0].id), "spotter": int(s[1].id), "owner": fid})
		"kit12":
			var kit := String(cmd.kit)
			var list: Array = []
			for e in _soldiers(w, cmd):
				if String(st.kit.get(int(e.id), "")) != kit:
					list.append(e)
			if not w.spend(fid, _cost(R.kits[kit], list.size()), "kit12"):
				return
			for e in list:
				st.kit[int(e.id)] = kit
				w.emit("KitIssued", {"id": int(e.id), "owner": fid, "kit": kit})
		"upgrade12":
			if not w.spend(fid, _cost(upgrade_def(String(cmd.upgrade))), "upgrade12"):
				return
			if not st.up.has(fid):
				st.up[fid] = []
			(st.up[fid] as Array).append(String(cmd.upgrade))
			w.emit("UpgradeBought", {"owner": fid, "upgrade": String(cmd.upgrade)})
