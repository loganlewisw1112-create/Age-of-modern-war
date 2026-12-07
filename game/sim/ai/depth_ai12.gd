extends RefCounted
## G12 close-out (ai12): the computer player uses soldier depth (sim/systems/depth12.gd) when the match has
## `depth: true`. Every action is one of the orders on the player's Soldiers page (train12, kit12, upgrade12,
## team12, breach12, harden12) plus ordinary move / hold / stop orders, checked with preview_command first.
##   courses    up to MAX_COURSE soldiers at a time walk to a barracks, start a course and hold there until it
##              ends: two breachers first, then marksmanship, then fieldcraft, then close quarters. Sappers, medics,
##              drone teams and fire controllers are not sent (other parts of the computer player give them jobs)
##   kits       a signaller kit once it has 5 soldiers (two at 12), a marksman kit for each team shooter, and a
##              breacher kit while fewer than two soldiers can breach
##   upgrades   optics, then body armour, then section radios, once it has 5 soldiers
##   teams      one shooter and spotter team per 6 soldiers (at most 3): two soldiers standing side by side
##   breach     a soldier who can breach and sees an occupied enemy building close by (a town house the enemy
##              holds, a bunker or a gun tower) walks up to it and blows a charge
##   harden     the base threat state rises by itself (depth12) when the enemy comes near. When a building has been
##              hit in the last HIT_SECS seconds, or the state is red and the enemy stands inside the inner line by a
##              building, it hardens that building, one every HARDEN_GAP seconds, HQ and barracks first on a tie (in the first
##              OPEN_SECS only a building under fire: a scout driving past is not worth the starting money)
##   rest       a tired soldier at home walks to a bunk beside the rally point
## Money: every purchase leaves RESERVE credits for the army, OPEN_RESERVE in the first OPEN_SECS (the starting money
## builds the base and the first army; buying kits and upgrades with it cost side 0 a third of its early army). State: w.sys_state.tac12.dep = {fid: {...}}.

const L = preload("res://sim/ai/ai12_lib.gd")
const U = preload("res://sim/ai/ai_util.gd")
const Depth12 = preload("res://sim/systems/depth12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Houses12 = preload("res://sim/systems/houses12.gd")   # Houses12.DEF: a town house the enemy holds

const RESERVE := 600           # (ai12d) was 400: credits left for the army after any course, kit or upgrade
const OPEN_SECS := 240          # the first 4 minutes: the starting money builds the base and the first army
const OPEN_RESERVE := 2000      # credits left for the army during those minutes
const OWN_JOB_KEYS := ["can_sweep", "detects_mines", "mine_detect", "wounded_slots", "drone_charges", "designator"]
const HARDEN_RESERVE := 100
const HARDEN_GAP := 3           # seconds between two hardenings
const HIT_SECS := 10            # a building hit this recently is under attack
const MAX_COURSE := 2          # (ai12d) was 4: soldiers on a course at once are out of the next wave
const COURSE_GIVE_UP := 40      # seconds to reach the barracks
const FIND_R := 24.0            # soldiers this close to the barracks may be sent on a course
const HOME_R := 16.0
const BREACH_SEEK := 9.0        # tiles from the building's edge at which a breacher goes for it
const BREACH_MOVE_GAP := 8      # seconds between walks toward a building, per soldier
const TIRED := 65.0


static func _side(st: Dictionary, fid: int) -> Dictionary:
	if not st.has("dep"):
		st["dep"] = {}
	if not st.dep.has(fid):
		st.dep[fid] = {"crs": {}, "teams": [], "brgo": {}, "rest": {}, "hard_t": 0}
	return st.dep[fid]


static func tick(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	var me := _side(st, fid)
	var soldiers: Array = []
	for e in units:
		if Depth12.is_soldier(e) and float(e.hp) > 0.0:
			soldiers.append(e)
	_course_progress(w, st, fid, me)
	_harden(w, st, fid, me)
	if soldiers.is_empty():
		return
	_breach(w, st, fid, me, soldiers)
	var s := w.tick / SimWorld.TICK_RATE + fid
	if s % 2 == 0:
		_course_start(w, st, fid, me, soldiers)
	if s % 5 == 1:
		_teams(w, st, fid, me, soldiers)
	if s % 5 == 3:
		_kits(w, st, fid, me, soldiers)
	if s % 5 == 4:
		_rest(w, st, fid, me, soldiers)
	if s % 10 == 7:
		_upgrades(w, st, fid, soldiers)


## Credits a course, kit or upgrade must leave: much more in the opening minutes, when the starting money is meant for
## the base and the first army.
static func _reserve(w: SimWorld) -> int:
	return OPEN_RESERVE if w.tick < OPEN_SECS * SimWorld.TICK_RATE else RESERVE


static func _cash(w: SimWorld, fid: int) -> int:
	return int(w.factions[fid].credits)


static func _busy_elsewhere(w: SimWorld, st: Dictionary, uid: int) -> bool:
	return st.hold.has(uid) or not Ops12.mission_of(w, uid).is_empty() or not Depth12.busy(w, uid).is_empty()


## Soldiers at home this side may give a job: idle (or walking to cover this layer chose), not in the wave, not the
## scout, not held, not on a course or mission.
static func _spare(w: SimWorld, st: Dictionary, fid: int, soldiers: Array, min_hp := 0.6) -> Array:
	var ai: Dictionary = w.ai_state[fid]
	var wave := L.wave_set(w, fid)
	var rally := Vector2(ai.get("rally", Vector2.ZERO))
	var home := U.base_pos(w, fid)
	var scout := int(ai.get("scout_id", -1))
	var out: Array = []
	for e in soldiers:
		var uid := int(e.id)
		if wave.has(uid) or uid == scout or _busy_elsewhere(w, st, uid) or L.hp_frac(e) < min_hp:
			continue
		var ot := L.order_type(e)
		if ot != "idle" and not (ot == "move" and (st.get("cov", {}) as Dictionary).has(uid)):
			continue
		var p := e.pos as Vector2
		if p.distance_to(rally) > HOME_R and p.distance_to(home) > HOME_R:
			continue
		out.append(e)
	return out


# ---------------------------------------------------------------- courses
static func _barracks(w: SimWorld, fid: int, near: Vector2):
	var best = null
	var bd := 1.0e9
	for b in w.buildings_of(fid):
		if Depth12.is_facility(b):
			var d := (b.pos as Vector2).distance_to(near)
			if d < bd:
				bd = d
				best = b
	return best


static func _reach(b: Dictionary) -> float:
	var fr := float(Depth12.rules().get("facility_range", 6.0))
	return fr + minf(2.0, float(b.size) * 0.5) - 0.4


static func _next_course(w: SimWorld, uid: int, breachers: int) -> String:
	var cs := Depth12.courses_of(w, uid)
	if breachers < 2 and not cs.has("breaching") and Depth12.kit_of(w, uid) != "breacher":
		return "breaching"
	for c in ["marksmanship", "fieldcraft", "cqb"]:
		if not cs.has(c):
			return c
	return ""


static func _breach_capable(w: SimWorld, me: Dictionary, soldiers: Array) -> int:
	var n := 0
	for e in soldiers:
		var uid := int(e.id)
		if Depth12.has_course(w, uid, "breaching") or Depth12.kit_of(w, uid) == "breacher":
			n += 1
		elif me.crs.has(uid) and String(me.crs[uid][0]) == "breaching":
			n += 1
	return n


static func _course_start(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, soldiers: Array) -> void:
	if me.crs.size() >= MAX_COURSE or Depth12.threat(w, fid) >= 2:
		return
	var ai: Dictionary = w.ai_state[fid]
	if String(ai.get("objective", "")) == "defend":
		return
	var b = _barracks(w, fid, Vector2(ai.get("rally", U.base_pos(w, fid))))
	if b == null:
		return
	var bp := b.pos as Vector2
	var cand := _spare(w, st, fid, soldiers)
	cand = cand.filter(func(e): return (e.pos as Vector2).distance_to(bp) <= FIND_R and not has_own_job(e))
	cand.sort_custom(func(a, c):
		var da := (a.pos as Vector2).distance_to(bp)
		var dc := (c.pos as Vector2).distance_to(bp)
		return da < dc if da != dc else int(a.id) < int(c.id))
	var breachers := _breach_capable(w, me, soldiers)
	var sent := 0
	for e in cand:
		if sent >= 2 or me.crs.size() >= MAX_COURSE:
			return
		var uid := int(e.id)
		var course := _next_course(w, uid, breachers)
		if course == "":
			continue
		var cost := int(Depth12.rules().courses[course].get("cost", 0))
		if _cash(w, fid) < cost + _reserve(w):
			return
		if course == "breaching":
			breachers += 1
		st.hold[uid] = [fid, "course"]
		if (e.pos as Vector2).distance_to(bp) <= _reach(b) and _train(w, st, fid, uid, course):
			me.crs[uid] = [course, w.tick, "on", int(b.id)]
		else:
			var dir := (Vector2(ai.get("rally", bp)) - bp)
			dir = dir.normalized() if dir.length() > 0.1 else Vector2(1, 0)
			var side := Vector2(-dir.y, dir.x) * float((me.crs.size() % 3) - 1) * 1.2
			var spot := L.clamp_map(w, bp + dir * (float(b.size) * 0.5 + 1.5) + side, 1.0)
			if not L.order(w, st, fid, {"type": "move", "unit_ids": [uid], "target": spot}):
				st.hold.erase(uid)
				continue
			me.crs[uid] = [course, w.tick, "go", int(b.id)]
		sent += 1


## Sappers, medics, drone teams and fire controllers: other parts of the computer player give these their own
## jobs (sweeping mines, treating the wounded, flying drones) and would walk them off a course.
static func has_own_job(e: Dictionary) -> bool:
	var ud: Dictionary = Content.unit(String(e.def))
	for k in OWN_JOB_KEYS:
		var v = ud.get(k)
		if v == null:
			continue
		if v is bool:
			if v:
				return true
		elif v is int or v is float:
			if float(v) != 0.0:
				return true
		else:
			return true
	return false


static func _train(w: SimWorld, st: Dictionary, fid: int, uid: int, course: String) -> bool:
	if not L.order(w, st, fid, {"type": "train12", "unit_ids": [uid], "course": course}):
		return false
	# (ai12d) no "hold" order after it any more: depth12 now holds the soldier itself (order "course12") and drops the
	# course when he is given a move, stop or hold order ("ordered away"). The old hold order cancelled every course the
	# moment it was paid for: 297 started, 297 cancelled, 3 learned in three depth matches.
	L.bump(st, fid, "courses")
	return true


static func _course_progress(w: SimWorld, st: Dictionary, fid: int, me: Dictionary) -> void:
	var ids: Array = (me.crs as Dictionary).keys()
	ids.sort()
	for uid in ids:
		var rec: Array = me.crs[uid]
		var e = U.own(w, fid, int(uid))
		if e == null:
			me.crs.erase(uid)
			st.hold.erase(uid)
			continue
		var course := String(rec[0])
		if String(rec[2]) == "go":
			var b = U.own(w, fid, int(rec[3]))
			if b != null and (e.pos as Vector2).distance_to(b.pos) <= _reach(b) and _train(w, st, fid, int(uid), course):
				rec[2] = "on"
				rec[1] = w.tick
			elif b == null or w.tick - int(rec[1]) > COURSE_GIVE_UP * SimWorld.TICK_RATE:
				_release(w, st, fid, me, int(uid), e)
			continue
		if w.tick - int(rec[1]) < SimWorld.TICK_RATE or not Depth12.busy(w, int(uid)).is_empty():
			continue
		L.bump(st, fid, "courses_done" if Depth12.has_course(w, int(uid), course) else "courses_lost")
		_release(w, st, fid, me, int(uid), e)


static func _release(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, uid: int, e: Dictionary) -> void:
	me.crs.erase(uid)
	st.hold.erase(uid)
	if L.order_type(e) == "hold":   # this layer's hold beside the barracks; any other order is someone else's
		L.order(w, st, fid, {"type": "stop", "unit_ids": [uid]})


# ---------------------------------------------------------------- teams and kits
static func _teams(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, soldiers: Array) -> void:
	var live: Array = []
	for t in me.teams:
		if U.own(w, fid, int(t[0])) != null and U.own(w, fid, int(t[1])) != null and Depth12.partner(w, int(t[0])) == int(t[1]):
			live.append(t)
	me.teams = live
	var want := mini(3, soldiers.size() / 6)
	if live.size() >= want:
		return
	var free: Array = []
	for e in soldiers:
		var uid := int(e.id)
		if Depth12.partner(w, uid) < 0 and not st.hold.has(uid) and Ops12.mission_of(w, uid).is_empty() and Depth12.busy(w, uid).is_empty():
			free.append(e)
	# shooters: trained or kitted marksmen first
	free.sort_custom(func(a, b):
		var ma := _marks(w, int(a.id))
		var mb := _marks(w, int(b.id))
		return ma > mb if ma != mb else int(a.id) < int(b.id))
	var rng := float(Depth12.rules().get("teams", {}).get("range", 3.0)) - 0.4
	for sh in free:
		var spot = null
		var sd := rng
		for o in free:
			if int(o.id) == int(sh.id):
				continue
			var d := (o.pos as Vector2).distance_to(sh.pos)
			if d <= sd and Depth12.partner(w, int(o.id)) < 0:
				sd = d
				spot = o
		if spot == null or Depth12.partner(w, int(sh.id)) >= 0:
			continue
		if L.order(w, st, fid, {"type": "team12", "unit_ids": [int(sh.id), int(spot.id)]}):
			me.teams.append([int(sh.id), int(spot.id)])
			L.bump(st, fid, "teams")
			return


static func _marks(w: SimWorld, uid: int) -> int:
	return int(Depth12.has_course(w, uid, "marksmanship")) + int(Depth12.kit_of(w, uid) == "marksman")


static func _kits(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, soldiers: Array) -> void:
	var K: Dictionary = Depth12.rules().get("kits", {})
	var n := soldiers.size()
	var sig := 0
	for e in soldiers:
		if Depth12.kit_of(w, int(e.id)) == "signaller":
			sig += 1
	var want: Array = []   # [kit, uid]
	# a marksman kit for each team shooter that has none
	for t in me.teams:
		if Depth12.kit_of(w, int(t[0])) == "" and U.own(w, fid, int(t[0])) != null:
			want.append(["marksman", int(t[0])])
	var bare: Array = []
	for e in soldiers:
		var uid := int(e.id)
		if Depth12.kit_of(w, uid) == "" and Ops12.mission_of(w, uid).is_empty() and Depth12.partner(w, uid) < 0:
			bare.append(uid)
	if _breach_capable(w, me, soldiers) < 2 and n >= 6 and not bare.is_empty():
		want.append(["breacher", int(bare[0])])
		bare.remove_at(0)
	if sig < (2 if n >= 12 else (1 if n >= 5 else 0)) and not bare.is_empty():
		want.append(["signaller", int(bare[bare.size() - 1])])
	for k in want:
		var cost := int((K.get(String(k[0]), {}) as Dictionary).get("cost", 0))
		if _cash(w, fid) < cost + _reserve(w):
			return
		if L.order(w, st, fid, {"type": "kit12", "unit_ids": [int(k[1])], "kit": String(k[0])}):
			L.bump(st, fid, "kits")
			return


static func _upgrades(w: SimWorld, st: Dictionary, fid: int, soldiers: Array) -> void:
	if soldiers.size() < 5:
		return
	var have := Depth12.upgrades_of(w, fid)
	for u in ["optics", "armour", "radios"]:
		if have.has(u):
			continue
		var cost := int((Depth12.rules().get("upgrades", {}).get(u, {}) as Dictionary).get("cost", 0))
		if _cash(w, fid) >= cost + _reserve(w) and L.order(w, st, fid, {"type": "upgrade12", "upgrade": u}):
			L.bump(st, fid, "upgrades")
		return


# ---------------------------------------------------------------- breaching and hardening
static func occupied(b: Dictionary) -> bool:
	var bd: Dictionary = Content.building(String(b.def))
	return String(b.def) == Houses12.DEF or String(bd.get("weapon", "")) != "" or int(bd.get("garrison_slots", 0)) > 0


static func _breach(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, soldiers: Array) -> void:
	var targets: Array = []
	for t in w.visible_enemies(fid):
		if String(t.kind) == "building" and float(t.hp) > 0.0 and occupied(t):
			targets.append(t)
	if targets.is_empty():
		return
	var reach := float(Depth12.rules().get("breach", {}).get("reach", 2.5)) - 0.2
	var done := {}
	for e in soldiers:
		var uid := int(e.id)
		if not (Depth12.has_course(w, uid, "breaching") or Depth12.kit_of(w, uid) == "breacher"):
			continue
		if st.hold.has(uid) or not Ops12.mission_of(w, uid).is_empty():
			continue
		var best = null
		var bd := 1.0e9
		for t in targets:
			var d := (t.pos as Vector2).distance_to(e.pos) - float(t.size) * 0.5
			if d < bd and not done.has(int(t.id)):
				bd = d
				best = t
		if best == null or bd > BREACH_SEEK:
			continue
		if bd <= reach:
			if L.order(w, st, fid, {"type": "breach12", "unit_ids": [uid], "target": int(best.id)}):
				done[int(best.id)] = true
				L.bump(st, fid, "breaches")
			continue
		if w.tick - int(me.brgo.get(uid, -100000)) < BREACH_MOVE_GAP * SimWorld.TICK_RATE:
			continue
		var bp := best.pos as Vector2
		var dir := (e.pos as Vector2) - bp
		dir = dir.normalized() if dir.length() > 0.1 else Vector2(1, 0)
		if L.order(w, st, fid, {"type": "move", "unit_ids": [uid], "target": L.clamp_map(w, bp + dir * (float(best.size) * 0.5 + 1.2), 1.0)}):
			me.brgo[uid] = w.tick
			L.bump(st, fid, "breach_walks")
	for uid in (me.brgo as Dictionary).keys():
		if w.tick - int(me.brgo[uid]) > 60 * SimWorld.TICK_RATE:
			me.brgo.erase(uid)


static func _harden(w: SimWorld, st: Dictionary, fid: int, me: Dictionary) -> void:
	var lvl := Depth12.threat(w, fid)
	if lvl <= 0 or w.tick - int(me.hard_t) < HARDEN_GAP * SimWorld.TICK_RATE:
		return
	var cost := int((Depth12.rules().get("security", {}).get("harden", {}) as Dictionary).get("cost", 60))
	if _cash(w, fid) < cost + HARDEN_RESERVE:
		return
	var foes: Array = []
	for t in w.visible_enemies(fid):
		if String(t.kind) == "unit":
			foes.append(t.pos as Vector2)
	var recent := w.tick - HIT_SECS * SimWorld.TICK_RATE
	var inner := float(Depth12.rules().get("security", {}).get("inner", 7.0))
	var best = null
	var best_hit := false
	var bs := -1.0e9
	for b in w.buildings_of(fid):
		if not bool(b.get("built", false)) or b.has("hard12"):
			continue
		var near := 1.0e9
		for p in foes:
			near = minf(near, (p as Vector2).distance_to(b.pos) - float(b.size) * 0.5)
		var hit := int(b.get("last_hit_tick", -1000000)) >= recent
		# only a building under fire, or with the enemy at its door while the base is at red
		if not hit and not (lvl >= 2 and near <= inner):
			continue
		var s := -minf(near, 40.0) + (20.0 if hit else 0.0)
		if U.is_hq_def(String(b.def)):
			s += 3.0
		elif Depth12.is_facility(b) or Content.building(String(b.def)).has("produces"):
			s += 1.5
		if s > bs or (s == bs and int(b.id) < int(best.id)):
			bs = s
			best = b
			best_hit = hit
	if best == null:
		return
	if not best_hit and _cash(w, fid) < cost + _reserve(w):
		return   # in the opening minutes only a building under fire is worth the starting money (not a scout passing by)
	if L.order(w, st, fid, {"type": "harden12", "building_id": int(best.id)}):
		me.hard_t = w.tick
		L.bump(st, fid, "hardened")


# ---------------------------------------------------------------- rest
static func _rest(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, soldiers: Array) -> void:
	var ai: Dictionary = w.ai_state[fid]
	var rally := Vector2(ai.get("rally", U.base_pos(w, fid)))
	var bunks: Array = []
	for b in w.buildings_of(fid):
		if Depth12.is_bunk(b) and (b.pos as Vector2).distance_to(rally) <= 14.0:
			bunks.append(b)
	if bunks.is_empty():
		return
	var br := float(Depth12.rules().get("readiness", {}).get("bunk_range", 4.0))
	var n := 0
	for e in _spare(w, st, fid, soldiers, 0.0):
		var uid := int(e.id)
		if n >= 4 or Depth12.readiness(w, uid) >= TIRED or w.tick - int(me.rest.get(uid, -100000)) < 30 * SimWorld.TICK_RATE:
			continue
		var best = null
		var bd := 1.0e9
		for b in bunks:
			var d := (b.pos as Vector2).distance_to(e.pos) - float(b.size) * 0.5
			if d < bd:
				bd = d
				best = b
		if best == null or bd <= br - 0.5:
			continue   # already at a bunk
		var bp := best.pos as Vector2
		var dir := rally - bp
		dir = dir.normalized() if dir.length() > 0.1 else Vector2(1, 0)
		var spot := bp + dir * (float(best.size) * 0.5 + br - 1.5)
		if spot.distance_to(rally) > 5.5:
			continue   # the army module would walk them back to the rally point
		if L.order(w, st, fid, {"type": "move", "unit_ids": [uid], "target": L.clamp_map(w, spot, 1.0)}):
			me.rest[uid] = w.tick
			n += 1
			L.bump(st, fid, "rests")
	for uid in (me.rest as Dictionary).keys():
		if U.own(w, fid, int(uid)) == null:
			me.rest.erase(uid)
