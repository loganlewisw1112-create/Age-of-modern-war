extends RefCounted
## G12 close-out (ai12): how the computer player's waves move in, with `tactical_ai: true`.
##   form up   when the army module launches a wave, the wave first marches to a form-up point FORM_DIST tiles
##             short of its target (or the river crossing the army module chose) and waits there until most of
##             it has arrived, so it does not arrive in a string with the fast vehicles first (once half of it is
##             there, the rest get FORM_GRACE seconds more)
##   flank     from there it does not go straight in. It works out which way the target faces: the side where the
##             enemy guns and troops it has seen stand (its intel memory and what it sees now); with nothing
##             seen, the side the wave comes from. It then walks round to a flank point FLANK_DIST tiles from the
##             target on a side at least 60 degrees off that facing (a reachable one, with the fewest known guns
##             and the most cover), going wide first when the straight walk would pass close to the target
##   meeting   when it meets the enemy on the way (two armed enemies within CONTACT_R) short of the target, the whole
##             wave turns on them; when the fight is over it carries on with its plan. Within STRIKE_NEAR of the
##             target it strikes at once
##   strike    the whole wave attack-moves onto the target at once, kept to its slowest member's pace (the
##             group pace order) until it meets the enemy, then the army module fights it as before
##   cover     soldiers waiting at the rally point, the form-up point or the flank point stand in cover the sim
##             models: woods (less damage from small arms and hidden from sight), next to a building (less
##             damage), hills (less damage, see further). Moving soldiers are not put into cover.
## The army module hands a wave over while tactical12.drives_wave is true (forming up and flanking); a recall or
## regroup by the army module ends it at once. Fairness: own units and own AI state, the public map,
## w.visible_enemies(fid), w.memory[fid]. State: w.sys_state.tac12.wave = {fid: {...}}, tac12.cov = {uid: tick}.

const L = preload("res://sim/ai/ai12_lib.gd")
const U = preload("res://sim/ai/ai_util.gd")

const MIN_WAVE := 6             # (ai12c) smaller waves go straight in: a few units cannot afford the walk round
const FORM_DIST := 30.0         # (ai12c) was 24: out of reach of the defenders standing round the enemy base
const FORM_MIN := 40.0          # a wave launched closer than this to its target goes straight in
const DEFER_SECS := 60          # (ai12c) how long a wave launched mid-fight may wait for its plan
const FORM_SWING := 40.0        # (ai12c) degrees the form-up point swings off the straight line, toward the flank side
const FORM_R := 7.0             # "at the point"
const FORM_FRAC := 0.8          # share of the wave that must be at the form-up point
const FORM_HALF := 0.5          # (ai12d) once this share is there, the rest get FORM_GRACE seconds more
const FORM_GRACE := 15
const FLANK_FRAC := 0.7
const FLANK_DIST := 17.0        # (ai12c) was 13: the jump-off point just outside the enemy's defence ring (14)
const WIDE := 26.0              # the wide point on the way round, this far from the target
const CLEAR := 16.0             # a walk to the flank point must stay this far from the target, else it goes wide
const DEF_R := 22.0             # enemy guns and troops this close to the target show which way it faces
const CONTACT_R := 9.0
const STRIKE_NEAR := 24.0       # (ai12c) was 18: met this close to the target, the wave is at the enemy door: it strikes
const CLEAR_SECS := 4           # a fight short of the target is over when no contact for this long
const HIT_SECS := 3
const PACE_SECS := 45
const HOLD_R := 5.0             # cover within this of the rally point (the army module walks idle units back from 6)
const COVER_PASS_SECS := 6
const SPEED := 0.9              # tiles a second used to allow time for a march (slowest foot soldier, rounded down)
const FLANK_ANGLES := [90.0, -90.0, 120.0, -120.0]
## (aiwave12) Do not walk into a bigger enemy army. In the measured matches (river_crossing_s, human_a v human_b,
## seeds 1-3) Human A's first wave (13-18 units) and Human B's (27-34) both left at 421 s, met mid-map on the way
## to the form-up point and Human A's was cut down every time. A side that has lately seen an enemy army much
## bigger than its own ready wave keeps it at home (where its towers fight too) until that army has come to its
## base, or for at most HOLD_MAX_SECS.
const SEEN_SECS := 150          # an enemy army seen this long ago still counts
const SEEN_MULT := 1.5          # ...when it has this many times the units of the wave ready to go
const SEEN_MIN := 8             # ...and at least this many armed units
const HOLD_MAX_SECS := 180      # the longest a ready wave waits at home for it


static func _wv(st: Dictionary, fid: int, launches: int) -> Dictionary:
	if not st.has("wave"):
		st["wave"] = {}
	if not st.wave.has(fid):
		st.wave[fid] = {"seen": launches, "phase": ""}
	return st.wave[fid]


static func tick(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	var ai: Dictionary = w.ai_state[fid]
	var launches := int(ai.get("launches", 0))
	var wv := _wv(st, fid, launches)
	var obj := String(ai.get("objective", ""))
	if launches > int(wv.seen):
		wv.seen = launches
		wv.erase("defer")
		if String(wv.phase) != "":
			_end(w, st, fid, wv, "")
		if obj == "attack":
			_plan(w, st, fid, ai, wv)
	elif wv.has("defer") and String(wv.phase) == "":
		# (ai12c) a wave launched in the middle of a fight is planned once that fight is over
		if obj != "attack" or w.tick > int(wv.defer):
			wv.erase("defer")
			L.bump(st, fid, "defer_dropped")
		else:
			_plan(w, st, fid, ai, wv)
	_note_seen(w, fid, wv, obj)
	var ph := String(wv.phase)
	if (ph == "form" or ph == "flank") and obj != "attack":
		_end(w, st, fid, wv, "recalled")
	elif ph == "form":
		_form(w, st, fid, ai, wv)
	elif ph == "flank":
		_flank(w, st, fid, ai, wv)
	elif ph == "strike":
		_striking(w, st, fid, wv)
	if (w.tick / SimWorld.TICK_RATE + fid) % COVER_PASS_SECS == 0:
		_cover_home(w, st, fid, units, ai)
	if st.has("cov"):
		for uid in (st.cov as Dictionary).keys():
			if w.tick - int(st.cov[uid]) > 30 * SimWorld.TICK_RATE:
				st.cov.erase(uid)


# ---------------------------------------------------------------- holding a launch (aiwave12)
## The biggest body of armed enemy units this side sees at once (its own sight only), kept SEEN_SECS. When the side
## is defending its base, the army it saw has come: what it remembers is spent.
static func _note_seen(w: SimWorld, fid: int, wv: Dictionary, obj: String) -> void:
	if obj == "defend":
		wv.erase("seen_n")
		wv.erase("seen_t")
		return
	var n := 0
	for t in w.visible_enemies(fid):
		if String(t.kind) == "unit" and String(Content.unit(String(t.def)).get("weapon", "")) != "":
			n += 1
	if n >= int(wv.get("seen_n", 0)) or w.tick - int(wv.get("seen_t", -1000000)) > SEEN_SECS * SimWorld.TICK_RATE:
		wv.seen_n = n
		wv.seen_t = w.tick


## True while the army module should keep a ready wave of `ready` units at home: an enemy army of SEEN_MULT times
## its size was seen in the last SEEN_SECS, and the wave has waited less than HOLD_MAX_SECS for it.
static func hold_launch(w: SimWorld, st: Dictionary, fid: int, ready: int) -> bool:
	var wv := _wv(st, fid, int(w.ai_state[fid].get("launches", 0)))
	var n := int(wv.get("seen_n", 0))
	var recent := w.tick - int(wv.get("seen_t", -1000000)) <= SEEN_SECS * SimWorld.TICK_RATE
	if not recent or n < SEEN_MIN or float(n) < SEEN_MULT * float(ready):
		wv.erase("hold_t")
		return false
	if not wv.has("hold_t"):
		wv.hold_t = w.tick
		L.bump(st, fid, "launch_held")
	if w.tick - int(wv.hold_t) >= HOLD_MAX_SECS * SimWorld.TICK_RATE:
		return false
	return true


## The army module launched: the next ready wave gets its own full wait.
static func launched(st: Dictionary, fid: int) -> void:
	if st.has("wave") and st.wave.has(fid):
		st.wave[fid].erase("hold_t")


# ---------------------------------------------------------------- planning
static func _plan(w: SimWorld, st: Dictionary, fid: int, ai: Dictionary, wv: Dictionary) -> void:
	var group := L.own_list(w, fid, ai.get("attack_group", []))
	# (ai12c) a fight from the last wave must not carry over into this one
	wv.erase("fight")
	wv.erase("fight_last")
	wv.erase("fight_order")
	wv.erase("half")
	if group.size() < MIN_WAVE:
		wv.erase("defer")
		L.bump(st, fid, "waves_small")
		return
	if _contact(w, fid, group):
		# (ai12c) launched in the middle of a fight: the army module fights it out, the plan waits until it is over
		if not wv.has("defer"):
			wv.defer = w.tick + DEFER_SECS * SimWorld.TICK_RATE
			L.bump(st, fid, "plan_deferred")
		return
	wv.erase("defer")
	var tgt := Vector2(ai.get("attack_target", Vector2.ZERO))
	var c := L.centroid(group)
	if c.distance_to(tgt) < FORM_MIN:
		L.bump(st, fid, "waves_close")
		return
	var ids := L.ids_of(group)
	var via := Vector2(ai.get("attack_via", Vector2(-1, -1)))
	var approach := (c - tgt).normalized()
	var form := tgt + approach * FORM_DIST
	if via.x >= 0.0 and via.distance_to(tgt) > c.distance_to(tgt) - 4.0:
		via = Vector2(-1, -1)   # (ai12d) the crossing is behind the wave already
	if via.x >= 0.0:
		form = via
		approach = (via - tgt).normalized() if via.distance_to(tgt) > 1.0 else approach
	form = _spot(w, fid, ids, L.clamp_map(w, form), 4.0)
	if form.x < 0.0:
		return
	var front := _front(w, fid, tgt, approach)
	var legs := _flank_legs(w, fid, ids, tgt, front, form, approach)
	if via.x < 0.0 and not legs.is_empty():
		# (ai12c) form up off the straight line between the bases, swung toward the side it will come in from: the
		# march does not run down the road the enemy's own wave comes up, and the walk round is shorter
		var fp := Vector2(legs[(legs as Array).size() - 1])
		var turn := approach.angle_to(fp - tgt)
		var swing := signf(turn) * minf(deg_to_rad(FORM_SWING), absf(turn) * 0.5)
		var f2 := _spot(w, fid, ids, L.clamp_map(w, tgt + approach.rotated(swing) * FORM_DIST), 4.0)
		if f2.x >= 0.0 and absf(f2.distance_to(tgt) - FORM_DIST) <= 5.0:
			var legs2 := _flank_legs(w, fid, ids, tgt, front, f2, (f2 - tgt).normalized())
			if not legs2.is_empty():
				form = f2
				legs = legs2
				L.bump(st, fid, "form_swung")
	wv.phase = "form"
	wv.ids = ids
	wv.tgt = tgt
	wv.form = form
	wv.front = front
	wv.legs = legs
	wv.leg = 0
	wv.t0 = w.tick
	wv.tmax = int((c.distance_to(form) / SPEED + 20.0) * SimWorld.TICK_RATE)
	wv.paced = false
	# (ai12c) the wave marches out at its slowest member's pace, so it meets the enemy as one body, not in a string
	_pace(w, st, fid, wv, ids, true)
	L.order(w, st, fid, {"type": "attack_move", "unit_ids": ids, "target": form})
	L.bump(st, fid, "waves")


## Which way the target faces: toward the enemy guns and troops seen near it, else toward the wave.
static func _front(w: SimWorld, fid: int, tgt: Vector2, approach: Vector2) -> Vector2:
	var v := Vector2.ZERO
	var n := 0
	var mem: Dictionary = w.memory[fid]
	var mids: Array = mem.keys()
	mids.sort()
	for id in mids:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) != "building" or not w.is_enemy(fid, int(m.get("owner", -1))):
			continue
		if String(Content.building(String(m.get("def", ""))).get("weapon", "")) == "":
			continue
		var p := Vector2(m.get("pos", tgt))
		if p.distance_to(tgt) <= DEF_R and p.distance_to(tgt) > 1.0:
			v += (p - tgt).normalized()
			n += 1
	for t in w.visible_enemies(fid):
		if String(t.kind) != "unit" or String(Content.unit(String(t.def)).get("weapon", "")) == "":
			continue
		var p := t.pos as Vector2
		if p.distance_to(tgt) <= DEF_R and p.distance_to(tgt) > 1.0:
			v += (p - tgt).normalized()
			n += 1
	if n == 0 or v.length() < 0.35 * float(n):
		return approach
	return v.normalized()


## The way in from the side: [wide point (optional), flank point]; [] when no side is reachable.
static func _flank_legs(w: SimWorld, fid: int, ids: Array, tgt: Vector2, front: Vector2, form: Vector2, approach: Vector2) -> Array:
	var guns: Array = []
	var mem: Dictionary = w.memory[fid]
	var mids: Array = mem.keys()
	mids.sort()
	for id in mids:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) == "building" and w.is_enemy(fid, int(m.get("owner", -1))) \
				and String(Content.building(String(m.get("def", ""))).get("weapon", "")) != "":
			guns.append(Vector2(m.get("pos", tgt)))
	var best: Array = []
	var bs := -1.0e9
	for a in FLANK_ANGLES:
		var dir := front.rotated(deg_to_rad(float(a)))
		# (ai12c) a target in a map corner leaves little room on its sides: come in closer there (17, 15, 13)
		var p := Vector2(-1, -1)
		for k in 3:
			var q := tgt + dir * (FLANK_DIST - 2.0 * float(k))
			if q.x >= 3.0 and q.y >= 3.0 and q.x <= float(w.map.w) - 3.0 and q.y <= float(w.map.h) - 3.0:
				p = q
				break
		if p.x < 0.0:
			continue
		var s := 0.0
		for g in guns:
			if (g as Vector2).distance_to(p) <= 10.0:
				s -= 10.0
		var cov := L.cover_cells(w, fid, p, 3.0)
		if not cov.is_empty():
			s += float(cov[0][1])
		s -= form.distance_to(p) * 0.1
		if s <= bs:
			continue
		var fp := _spot(w, fid, ids, p, 3.0)
		if fp.x < 0.0:
			continue
		var legs: Array = []
		if _seg_dist(tgt, form, fp) < CLEAR:
			# go wide first: the side of the target the flank point is on, square to the way in
			var side := Vector2(-approach.y, approach.x)
			if side.dot(fp - tgt) < 0.0:
				side = -side
			var wide := _spot(w, fid, ids, L.clamp_map(w, tgt + side * WIDE + approach * (WIDE * 0.5)), 3.0)
			if wide.x < 0.0:
				continue
			legs.append(wide)
		legs.append(fp)
		bs = s
		best = legs
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 1e-6 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## A reachable point near p, in cover when there is any within r; Vector2(-1, -1) when the wave cannot get there.
static func _spot(w: SimWorld, fid: int, ids: Array, p: Vector2, r: float) -> Vector2:
	var tries: Array = []
	var cov := L.cover_cells(w, fid, p, r)
	for i in mini(4, cov.size()):
		tries.append(cov[i][0])
	tries.append(p)
	for q in tries:
		if L.walkable(w, w.cell_of(q)) and w.preview_command({"type": "attack_move", "issuer": fid, "unit_ids": ids, "target": q}) == "":
			return q
	return Vector2(-1, -1)


# ---------------------------------------------------------------- running the wave
## A real fight, not a passing scout: two or more armed enemy units within CONTACT_R of the wave, or two or more of
## its own members hit in the last HIT_SECS seconds.
static func _contact(w: SimWorld, fid: int, group: Array) -> bool:
	var n := 0
	for t in w.visible_enemies(fid):
		if String(t.kind) != "unit" or String(Content.unit(String(t.def)).get("weapon", "")) == "":
			continue
		for e in group:
			if (e.pos as Vector2).distance_to(t.pos) <= CONTACT_R:
				n += 1
				break
		if n >= 2:
			return true
	var hit := 0
	for e in group:
		if w.tick - int(e.get("last_hit_tick", -100000)) <= HIT_SECS * SimWorld.TICK_RATE:
			hit += 1
	return hit >= 2


## The wave now: the planned members still alive, and any the army module has sent after it since.
static func _group(w: SimWorld, fid: int, ai: Dictionary, wv: Dictionary) -> Array:
	var ids: Array = (wv.ids as Array).duplicate()
	var have := {}
	for id in ids:
		have[int(id)] = true
	for id in ai.get("attack_group", []):
		if not have.has(int(id)):
			have[int(id)] = true
			ids.append(int(id))
	return L.own_list(w, fid, ids)


static func _form(w: SimWorld, st: Dictionary, fid: int, ai: Dictionary, wv: Dictionary) -> void:
	var group := _group(w, fid, ai, wv)
	if group.size() < 2:
		_end(w, st, fid, wv, "lost")
		return
	if _met(w, st, fid, wv, group, "form"):
		return
	var form := Vector2(wv.form)
	var near := 0
	var mob := _mobile(group)   # (ai12c) the wounded cannot walk: the wave does not wait for them
	for e in mob:
		if (e.pos as Vector2).distance_to(form) <= FORM_R:
			near += 1
	# (ai12d) once half the wave is there, the rest get FORM_GRACE seconds: the wave does not sit 30 tiles out
	if not wv.has("half") and float(near) >= FORM_HALF * float(mob.size()):
		wv.half = w.tick
	var full := float(near) >= FORM_FRAC * float(mob.size())
	var grace := wv.has("half") and w.tick - int(wv.half) > FORM_GRACE * SimWorld.TICK_RATE
	if full or grace or w.tick - int(wv.t0) > int(wv.tmax):
		L.bump(st, fid, "formed" if full else ("form_grace" if grace else "form_late"))
		wv.gathered = [near, mob.size()]
		if (wv.legs as Array).is_empty():
			L.bump(st, fid, "no_flank")
			_strike(w, st, fid, wv, group)
			return
		var ids := L.ids_of(group)
		wv.paced = false   # (ai12c) pace again with everyone who is with the wave now (reinforcements too)
		_pace(w, st, fid, wv, ids, true)
		L.order(w, st, fid, {"type": "attack_move", "unit_ids": ids, "target": Vector2(wv.legs[0])})
		wv.phase = "flank"
		wv.leg = 0
		wv.t1 = w.tick
		wv.tmax = int((form.distance_to(Vector2(wv.legs[0])) / SPEED + 15.0) * SimWorld.TICK_RATE)
		L.bump(st, fid, "flanks")
		return
	if (w.tick / SimWorld.TICK_RATE) % 3 == 0:
		_walk_on(w, st, fid, group, form)
		_cover_at(w, st, fid, group, form)


static func _flank(w: SimWorld, st: Dictionary, fid: int, ai: Dictionary, wv: Dictionary) -> void:
	var group := _group(w, fid, ai, wv)
	if group.size() < 2:
		_end(w, st, fid, wv, "lost")
		return
	if _met(w, st, fid, wv, group, "flank"):
		return
	var p := Vector2(wv.legs[int(wv.leg)])
	var near := 0
	var mob := _mobile(group)
	for e in mob:
		if (e.pos as Vector2).distance_to(p) <= FORM_R:
			near += 1
	if float(near) >= FLANK_FRAC * float(mob.size()) or w.tick - int(wv.t1) > int(wv.tmax):
		if int(wv.leg) + 1 < (wv.legs as Array).size():
			wv.leg = int(wv.leg) + 1
			var q := Vector2(wv.legs[int(wv.leg)])
			L.order(w, st, fid, {"type": "attack_move", "unit_ids": L.ids_of(group), "target": q})
			wv.t1 = w.tick
			wv.tmax = int((p.distance_to(q) / SPEED + 15.0) * SimWorld.TICK_RATE)
			return
		L.bump(st, fid, "flank_reached")
		_strike(w, st, fid, wv, group)
		return
	if (w.tick / SimWorld.TICK_RATE) % 3 == 0:
		_walk_on(w, st, fid, group, p)


## The wave meets the enemy before it is in place. At the enemy door (STRIKE_NEAR of the target) it strikes at once.
## Short of that (a patrol, the enemy wave coming the other way) the whole wave turns on the enemy it sees, and once
## that fight is over (CLEAR_SECS without contact) it carries on to its form-up or flank point; the time the fight
## took is added to the time allowed to get there. Hits from enemies it cannot see do not stop the march.
## True while it is fighting (the caller then gives no other order).
static func _met(w: SimWorld, st: Dictionary, fid: int, wv: Dictionary, group: Array, ph: String) -> bool:
	var foes: Array = []
	for t in w.visible_enemies(fid):
		if String(t.kind) != "unit" or String(Content.unit(String(t.def)).get("weapon", "")) == "":
			continue
		for e in group:
			if (e.pos as Vector2).distance_to(t.pos) <= CONTACT_R:
				foes.append(t)
				break
	if foes.size() >= 2 or (foes.size() == 1 and _hits(w, group) >= 2):
		# (ai12c) on the way round the flank the wave is already at the enemy door: met there, it goes in from where
		# it stands instead of fighting the defenders off and walking on along their front
		if ph == "flank" or L.centroid(group).distance_to(Vector2(wv.tgt)) <= STRIKE_NEAR:
			L.bump(st, fid, ph + "_contact")
			_strike(w, st, fid, wv, group)
			return true
		if not wv.has("fight"):
			wv.fight = w.tick
			wv.fight_order = -100000
			L.bump(st, fid, ph + "_fights")
			_pace(w, st, fid, wv, L.ids_of(group), false)   # (ai12c) each fights at its own speed
		wv.fight_last = w.tick
		if ph == "form":
			wv.t0 = int(wv.t0) + SimWorld.TICK_RATE
		else:
			wv.t1 = int(wv.t1) + SimWorld.TICK_RATE
		if w.tick - int(wv.fight_order) >= 3 * SimWorld.TICK_RATE:
			wv.fight_order = w.tick
			L.order(w, st, fid, {"type": "attack_move", "unit_ids": L.ids_of(group), "target": L.centroid(foes)})
		return true
	if wv.has("fight"):
		if w.tick - int(wv.fight_last) < CLEAR_SECS * SimWorld.TICK_RATE:
			return true
		wv.erase("fight")
		L.bump(st, fid, ph + "_fights_over")
		_pace(w, st, fid, wv, L.ids_of(group), true)
		L.order(w, st, fid, {"type": "attack_move", "unit_ids": L.ids_of(group), "target": Vector2(wv.form) if ph == "form" else Vector2(wv.legs[int(wv.leg)])})
	return false


## Members that can walk (not lying wounded).
static func _mobile(group: Array) -> Array:
	var out: Array = []
	for e in group:
		if not bool(e.get("wounded", false)):
			out.append(e)
	return out


static func _hits(w: SimWorld, group: Array) -> int:
	var hit := 0
	for e in group:
		if w.tick - int(e.get("last_hit_tick", -100000)) <= HIT_SECS * SimWorld.TICK_RATE:
			hit += 1
	return hit


## Idle members that stopped short (blocked, pushed, done fighting) walk on to the point.
static func _walk_on(w: SimWorld, st: Dictionary, fid: int, group: Array, p: Vector2) -> void:
	var late: Array = []
	for e in group:
		if L.idle(e) and (e.pos as Vector2).distance_to(p) > FORM_R:
			late.append(int(e.id))
	if not late.is_empty():
		L.order(w, st, fid, {"type": "attack_move", "unit_ids": late, "target": p})


static func _strike(w: SimWorld, st: Dictionary, fid: int, wv: Dictionary, group: Array) -> void:
	var ids := L.ids_of(group)
	_pace(w, st, fid, wv, ids, true)
	L.order(w, st, fid, {"type": "attack_move", "unit_ids": ids, "target": Vector2(wv.tgt)})
	wv.phase = "strike"
	wv.ts = w.tick
	wv.ids = ids
	L.bump(st, fid, "strikes")


static func _striking(w: SimWorld, st: Dictionary, fid: int, wv: Dictionary) -> void:
	var group := L.own_list(w, fid, wv.ids)
	if group.is_empty() or w.tick - int(wv.ts) > PACE_SECS * SimWorld.TICK_RATE or _contact(w, fid, group) \
			or L.centroid(group).distance_to(Vector2(wv.tgt)) <= 10.0:
		_end(w, st, fid, wv, "")


static func _pace(w: SimWorld, st: Dictionary, fid: int, wv: Dictionary, ids: Array, on: bool) -> void:
	if ids.size() < 2 or bool(wv.get("paced", false)) == on:
		return
	if L.order(w, st, fid, {"type": "set_formation", "unit_ids": ids, "pace": on}):
		wv.paced = on


static func _end(w: SimWorld, st: Dictionary, fid: int, wv: Dictionary, why: String) -> void:
	if bool(wv.get("paced", false)):
		var live := L.ids_of(L.own_list(w, fid, wv.get("ids", [])))
		if live.size() >= 2:
			L.order(w, st, fid, {"type": "set_formation", "unit_ids": live, "pace": false})
		wv.paced = false
	wv.phase = ""
	if why != "":
		L.bump(st, fid, "wave_" + why)


# ---------------------------------------------------------------- cover
## Waiting foot soldiers near the point step into the nearest free cover cell (one soldier a cell).
static func _cover_at(w: SimWorld, st: Dictionary, fid: int, group: Array, p: Vector2) -> void:
	var cand: Array = []
	for e in group:
		if e.has("morale") and L.is_foot(e) and L.idle(e) and (e.pos as Vector2).distance_to(p) <= FORM_R and not L.in_cover(w, e):
			cand.append(e)
	if not cand.is_empty():
		_to_cover(w, st, fid, cand, L.cover_cells(w, fid, p, 5.0), group, "cover_advance")


static func _cover_home(w: SimWorld, st: Dictionary, fid: int, units: Array, ai: Dictionary) -> void:
	var obj := String(ai.get("objective", ""))
	if obj == "defend":
		return
	var rally := Vector2(ai.get("rally", Vector2.ZERO))
	var wave := L.wave_set(w, fid)
	var scout := int(ai.get("scout_id", -1))
	var cand: Array = []
	for e in units:
		var uid := int(e.id)
		if not e.has("morale") or not L.is_foot(e) or wave.has(uid) or uid == scout or st.hold.has(uid):
			continue
		if not L.idle(e) or (e.pos as Vector2).distance_to(rally) > 6.0 or L.in_cover(w, e):
			continue
		cand.append(e)
	if cand.is_empty():
		return
	_to_cover(w, st, fid, cand, L.cover_cells(w, fid, rally, HOLD_R), units, "cover_home")


static func _to_cover(w: SimWorld, st: Dictionary, fid: int, cand: Array, cells: Array, others: Array, stat: String) -> void:
	if cells.is_empty():
		return
	if not st.has("cov"):
		st["cov"] = {}
	var taken := {}
	for o in others:
		taken[w.cell_of(o.pos)] = true
	var n := 0
	for e in cand:
		if n >= 8:
			return
		var bi := -1
		var bs := -1.0e9
		for i in cells.size():
			var q := Vector2(cells[i][0])
			if taken.has(w.cell_of(q)):
				continue
			var s := float(cells[i][1]) - (e.pos as Vector2).distance_to(q) * 0.15
			if s > bs:
				bs = s
				bi = i
		if bi < 0:
			return
		var q := Vector2(cells[bi][0])
		taken[w.cell_of(q)] = true
		if L.order(w, st, fid, {"type": "move", "unit_ids": [int(e.id)], "target": q}):
			st.cov[int(e.id)] = w.tick
			n += 1
			L.bump(st, fid, stat)
