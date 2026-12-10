extends RefCounted
## G12 close-out (ai12): the computer player runs special operations (sim/systems/ops12.gd) when the match has
## `ops: true`. It plans missions with the ops12_start order a player gives:
##   sabotage  an enemy production building it has seen (its intel memory)       party 3
##   raid      a guard tower or bunker it has seen near where its waves attack, else the enemy HQ, else the
##             dearest building it has seen                                       party 4
##   recon     where its next wave is going, or the enemy start when it has seen nothing yet   party 2
## At most MAX_RUNNING run at once, GAP_SECS apart. It takes turns between the kinds it can do, so one kind does not crowd out the others. One soldier at home is
## always kept back, and nothing is sent while the army module is defending the base.
## Party: idle, healthy foot soldiers at home that are not in the attack wave, the scout, a course or a mission.
## The party is held (tactical12.holds) until the mission ends so the army module does not call it back.
## State (w.sys_state.tac12.ops): {fid: {next: tick, last: kind, cool: {kind: tick}}}.

const L = preload("res://sim/ai/ai12_lib.gd")
const U = preload("res://sim/ai/ai_util.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Depth12 = preload("res://sim/systems/depth12.gd")
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Movement = preload("res://sim/systems/movement.gd")

## Mission kinds in the order it tries them (ops12 names them; KINDS there is raid, sabotage, recon).
const KINDS: Array = [Ops12.KINDS[1], Ops12.KINDS[0], Ops12.KINDS[2]]
const LOOK: String = Ops12.KINDS[2]   # (wave12b) the reconnaissance kind
const SCOUT_ROLES := ["recon"]        # (wave12b) enemy units in these roles pass through; they guard nothing
const PARTY := {"sabotage": 3, "raid": 4, "recon": 2}
## (ai12c) the cooldowns, RESERVE and ARMY_FRAC were raised: with 150/150/90 s, 150 credits and no army check a
## side sent 9 to 11 missions a match, its army sat at 5 of its 11 to 14 launch pop, and it launched 0 or 1 waves
const COOL_SECS := {"sabotage": 240, "raid": 240, "recon": 180}
const MAX_RUNNING := 2        # missions of this side running at once
const GAP_SECS := 45          # after one mission is sent, the next is planned no sooner than this
const RETRY_SECS := 10        # nothing could be sent: look again after this
const RECON_FIRST_SECS := 90  # no reconnaissance in the first minute and a half (the scout is out then)
const RESERVE := 500          # credits kept back for the army
const ARMY_FRAC := 0.5        # no party while the army at home is below this share of its launch size
const RICH := 2000            # (ai12e) ...unless this many credits are free beyond the stage bank
const HOME_R := 16.0          # "at home": this close to the rally point or to an own building
const GUARD_R := 14.0         # (wave12) enemy fighting units seen this close to a target guard it
const WATCH_R := 12.0         # (wave12) a place counts as looked at with an enemy building in sight this close to it
const GUN_R := 10.0           # (wave12) a party does not walk this close to a known enemy gun (tower, bunker)...
const TARGET_R := 12.0        # (wave12) ...except the guns this close to its target
const GUARD_SECS := 150       # (wave12) ...for this long after they were last seen
const ESC_RESERVE := 100      # (wave12) credits kept back when a party goes with a wave (was RESERVE: at launch a
                              # side had 390 to 600 credits on average, so no party ever went)
const ESC_WAVE_MIN := 10      # (wave12) the wave gives up soldiers for the party only when it has this many foot soldiers
const ESC_BACK := 7.0         # (wave12) the party follows this far behind the wave
const ESC_GO := 26.0          # (wave12) with no form-up or flank phase under way, the escort's job may start once the
                              # wave's centre is this close to its target (or at once when the wave strikes); sabotage
                              # and raid also wait for ESC_AT
const ESC_MAX_SECS := 420     # (wave12) an escort out longer than this goes home
const ESC_AT := 12.0          # (wave12b) sabotage and raid start only once the wave's front is this close to its target
const FRESH_SECS := 10        # (wave12b) a look at a place is fresh this long: an enemy barracks seen empty at 30-39 s
                              # had 4 troops by it at 48 s, 8 at 69 s and 10 at 93 s (river_crossing_s seed 1)
const BASE_R := 24.0          # (wave12b) a reconnaissance point this close to an enemy base needs a fresh clear look too
const ROAD_FRAC := 0.6         # (aiwave12) a look at the road: this share of the way from home to the wave's target
const ESC_NEAR := 16.0       # (wave12b) ...and go for a building this close to the wave: the fight it is in covers them


static func _side(st: Dictionary, fid: int) -> Dictionary:
	if not st.has("ops"):
		st["ops"] = {}
	if not st.ops.has(fid):
		st.ops[fid] = {"next": 0, "last": "", "cool": {}}
	return st.ops[fid]


## Once a second for each computer side (tactical12.on_tick), only when the match has special operations.
static func tick(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	var me := _side(st, fid)
	_hold_parties(w, st, fid)
	_note_guards(w, st, fid)
	var ai: Dictionary = w.ai_state[fid]
	# (wave12) a party goes out with the side's wave and starts its job when the wave hits the enemy
	var launches := int(ai.get("launches", 0))
	if not me.has("seen"):
		me["seen"] = launches
	if me.has("esc"):
		_escort(w, st, fid, me, ai)
		return
	if launches > int(me.seen):
		me.seen = launches
		if String(ai.get("objective", "")) == "attack" and Ops12.missions(w, fid).size() < MAX_RUNNING:
			_form_escort(w, st, fid, me, ai, units)
			if me.has("esc"):
				return
	if w.tick < int(me.next) or Ops12.missions(w, fid).size() >= MAX_RUNNING:
		return
	if String(ai.get("objective", "")) == "defend":
		return   # every soldier is wanted at home
	# (ai12e) unless the side has the credits to rebuild the party at once: RICH free credits, the stage bank left out
	var spare := int(w.factions[fid].credits) - int(ai.get("g4", {}).get("reserve", {}).get("credits", 0))
	if String(ai.get("objective", "")) != "attack" and float(ai.get("army_pop_eff", 0)) < ARMY_FRAC * float(ai.get("thr_eff", 0)) \
			and spare < RICH:
		me.next = w.tick + RETRY_SECS * SimWorld.TICK_RATE
		return   # (ai12c) the army at home is short of its next wave: the soldiers are wanted for it
	var pool := _pool(w, st, fid, units)
	# take turns: start after the kind sent last
	var order: Array = []
	var k0 := KINDS.find(String(me.last))
	for i in KINDS.size():
		order.append(KINDS[(k0 + 1 + i) % KINDS.size()])
	for kind in order:
		if w.tick < int(me.cool.get(kind, 0)) or (kind == Ops12.KINDS[2] and w.tick < RECON_FIRST_SECS * SimWorld.TICK_RATE):
			continue
		var cmd := _plan(w, fid, String(kind), pool)
		if cmd.is_empty():
			continue
		if not _clear(w, st, fid, cmd):
			continue   # (wave12) from home only to a place where it has lately seen at most one enemy fighting unit
		var cost := int(Ops12.rules().get(kind, {}).get("cost", 0))
		if int(w.factions[fid].credits) < cost + RESERVE:
			continue
		if not L.order(w, st, fid, cmd):
			continue
		me.last = kind
		me.cool[kind] = w.tick + int(COOL_SECS[kind]) * SimWorld.TICK_RATE
		me.next = w.tick + GAP_SECS * SimWorld.TICK_RATE
		for id in cmd.unit_ids:
			st.hold[int(id)] = [fid, "mission"]
		L.bump(st, fid, "missions")
		L.bump(st, fid, "m_" + String(kind))
		return
	me.next = w.tick + RETRY_SECS * SimWorld.TICK_RATE


## (wave12) A party sent from home walks across the map alone. In the measured matches (river_crossing_s, seeds 1-3,
## ops and all options) every one of 16 was sent at 68-140 s, before any wave, to a building in the enemy base and
## died 6 to 17 tiles short of it among 10 to 20 enemy troops. So a party leaves home only for a place where the
## side has seen at most one enemy fighting unit (armed, not a work crew) within GUARD_R in the last GUARD_SECS.
static func _clear(w: SimWorld, st: Dictionary, fid: int, cmd: Dictionary) -> bool:
	var q := Vector2(-1, -1)
	if cmd.has("target_id"):
		q = Vector2((w.memory[fid].get(int(cmd.target_id), {}) as Dictionary).get("pos", q))
	else:
		q = Vector2(float(cmd.target[0]) + 0.5, float(cmd.target[1]) + 0.5)
	var me := _side(st, fid)
	var guards: Dictionary = me.get("guards", {})
	# (wave12b) a building job goes only after a fresh look at the place that found it clear. wave12a's version let
	# a party go blind while the side had never seen an enemy fighter: in every ops and all-options match side 1
	# then sent its party at 73-83 s into the enemy barracks (85 tiles, 16-17 troops there), and all of them died.
	# Reconnaissance is for places it has not looked at; its point is kept out of reach of the guns it knows.
	if cmd.has("target_id") or _by_base(w, fid, q):
		if not _fresh(w, fid, q):
			return false
		if _armed_near(w, fid, q, GUARD_R) > 1:
			return false
	var n := 0
	for uid in guards:
		var g: Array = guards[uid]
		if Vector2(float(g[0]), float(g[1])).distance_to(q) <= GUARD_R:
			n += 1
	return n <= 1


## (wave12b) The side has looked at the place in the last FRESH_SECS: an enemy building within WATCH_R of it was in
## sight then (its intel memory keeps when each enemy building was last seen).
static func _fresh(w: SimWorld, fid: int, q: Vector2) -> bool:
	var mem: Dictionary = w.memory[fid]
	for id in mem:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) == "building" and w.tick - int(m.get("tick", -100000)) <= FRESH_SECS * SimWorld.TICK_RATE \
				and Vector2(m.get("pos", Vector2.ZERO)).distance_to(q) <= WATCH_R:
			return true
	return false


## (wave12b) True when q is within BASE_R of the enemy's start or of an enemy HQ or production building it has seen:
## the enemy army stands there unless the side has just looked and found it clear.
static func _by_base(w: SimWorld, fid: int, q: Vector2) -> bool:
	if U.enemy_spawn(w, fid).distance_to(q) <= BASE_R:
		return true
	var mem: Dictionary = w.memory[fid]
	for id in mem:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) != "building" or not w.is_enemy(fid, int(m.get("owner", -1))):
			continue
		var bd: Dictionary = Content.building(String(m.get("def", "")))
		if (bd.has("produces") or U.is_hq_def(String(m.get("def", "")))) and Vector2(m.get("pos", Vector2.ZERO)).distance_to(q) <= BASE_R:
			return true
	return false


## (wave12) An enemy unit that guards a place: armed, not a work crew and not a scout passing through.
static func _fighter(ud: Dictionary) -> bool:
	return String(ud.get("weapon", "")) != "" and not bool(ud.get("can_build", false)) \
			and not bool(ud.get("can_gather", false)) and not SCOUT_ROLES.has(String(ud.get("role", "")))


## (wave12) Enemy gun buildings (towers, bunkers) this side has seen: its intel memory.
static func _guns(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	var mem: Dictionary = w.memory[fid]
	var ids: Array = mem.keys()
	ids.sort()
	for id in ids:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) == "building" and w.is_enemy(fid, int(m.get("owner", -1))) \
				and String(Content.building(String(m.get("def", ""))).get("weapon", "")) != "":
			out.append([int(id), Vector2(m.get("pos", Vector2.ZERO))])
	return out


## (wave12) True when the straight walk from a to b passes within GUN_R of a known gun. Guns within `spare` of b
## are the target's own close defence and are left out: the job is done there while the wave keeps them busy (and a
## raid's target is a gun). In the measured matches the parties that got past the start died to the guns on the
## enemy walls, 17 to 24 tiles short of their target.
static func _under_guns(guns: Array, a: Vector2, b: Vector2, spare := TARGET_R) -> bool:
	return _path_under_guns(guns, [a, b], b, spare)


## (wavefix12) The same test along a walk of several legs (pts[0] is the start); `b` is the target the spare is
## measured from.
static func _path_under_guns(guns: Array, pts: Array, b: Vector2, spare := TARGET_R) -> bool:
	for g in guns:
		var p := Vector2(g[1])
		if p.distance_to(b) <= spare:
			continue
		for i in range(1, pts.size()):
			var a := Vector2(pts[i - 1])
			var ab := Vector2(pts[i]) - a
			var t := 0.0 if ab.length_squared() < 1e-6 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * t) <= GUN_R:
				return true
	return false


## (wavefix12) The walk a foot soldier of this side (unit def `foot`) takes from a to b. ops12 moves the party with
## Movement.order_move: a straight line when it is clear and short, else a planned path round water and walls. This
## is that plan (the straight line, or the A* path; a group's shared flow field takes the same way round). Without a
## `foot` def it is the straight line. The path is planned on the same map the side's own move orders use.
static func _walk(w: SimWorld, fid: int, a: Vector2, b: Vector2, foot: String) -> Array:
	if foot == "":
		return [a, b]
	var e := {"def": foot, "owner": fid, "pos": a}
	var r := Movement._resolve(w, e, b)
	if not bool(r.get("ok", false)):
		return [a, b]
	var mc := Movement.move_class(e)
	var tm := Movement._qteam(w, e)
	if r.cell == r.start or Movement._line_clear(w, mc, a, r.pos, tm):
		return [a, r.pos]
	var out: Array = [a]
	out.append_array(Movement._compute(w, mc, r.start, r.cell, r.pos, tm))
	return out


## (wavefix12) True when the walk a foot soldier plans from a to b passes within GUN_R of a known gun.
static func _walk_under_guns(w: SimWorld, fid: int, guns: Array, a: Vector2, b: Vector2, foot: String, spare := TARGET_R) -> bool:
	if guns.is_empty():
		return false
	return _path_under_guns(guns, _walk(w, fid, a, b, foot), b, spare)


## (wave12) A reconnaissance point on the line from a toward the aim, as close to the aim as it can be while the
## walk there stays out of reach of the guns it knows.
## (wavefix12) The point stays at least half the way from a and at least twice the recon reach (2 x 7 tiles) from a:
## backed off any closer, a party already near its aim "reached" a point beside itself in 5 s and looked at nothing
## new. No such point: -1 (the job is not sent).
static func _safe_point(w: SimWorld, fid: int, a: Vector2, aim: Vector2, foot := "") -> Vector2:
	var guns := _guns(w, fid)
	var d := a.distance_to(aim)
	var dir := (aim - a).normalized() if d > 1.0 else Vector2.ZERO
	var k := 0.0
	while k <= d - _recon_min(d):
		var p := aim - dir * k
		# (wave12b) a look needs no gun spared: recons died to wall towers by the point
		if not _walk_under_guns(w, fid, guns, a, p, foot, 0.0):
			return L.clamp_map(w, p)
		k += 3.0
	return Vector2(-1, -1)


## (wavefix12) How close to its start a reconnaissance point may be: half the way, and never under twice the reach
## at which ops12 counts the point reached.
static func _recon_min(d: float) -> float:
	return maxf(2.0 * float(Ops12.rules().get(LOOK, {}).get("reach", 7.0)), d * 0.5)


## (wave12) What the side has seen of the enemy's fighting troops: {unit id: [x, y, tick]} for the last GUARD_SECS,
## from what it sees now (its own eyes, like a player remembering where the enemy stood).
static func _note_guards(w: SimWorld, st: Dictionary, fid: int) -> void:
	var me := _side(st, fid)
	if not me.has("guards"):
		me["guards"] = {}
	var g: Dictionary = me.guards
	for t in w.visible_enemies(fid):
		if String(t.kind) != "unit":
			continue
		var ud: Dictionary = Content.unit(String(t.def))
		if _fighter(ud):
			g[int(t.id)] = [float(t.pos.x), float(t.pos.y), w.tick]
	var ids: Array = g.keys()
	ids.sort()
	for uid in ids:
		if w.tick - int(g[uid][2]) > GUARD_SECS * SimWorld.TICK_RATE:
			g.erase(uid)


## Armed enemy fighting units this side sees now within r of p (work crews with a pistol do not count).
static func _armed_near(w: SimWorld, fid: int, p: Vector2, r: float) -> int:
	var n := 0
	for t in w.visible_enemies(fid):
		if String(t.kind) != "unit" or (t.pos as Vector2).distance_to(p) > r:
			continue
		var ud: Dictionary = Content.unit(String(t.def))
		if _fighter(ud):
			n += 1
	return n


## (wave12) When the army launches a wave, a party is told off to go with it: soldiers at home first, then the
## rear of the wave itself when the wave has ESC_WAVE_MIN foot soldiers or more (the wave is that much smaller, so
## the army module's recall line moves with it). The party is held by this layer and follows ESC_BACK tiles behind
## the wave.
static func _form_escort(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, ai: Dictionary, units: Array) -> void:
	var order: Array = []
	var k0 := KINDS.find(String(me.last))
	for i in KINDS.size():
		order.append(KINDS[(k0 + 1 + i) % KINDS.size()])
	var kind := ""
	for k in order:
		if w.tick < int(me.cool.get(k, 0)):
			continue
		if String(k) != LOOK and _target(w, fid, String(k), _foot(units)) < 0:
			continue
		if int(w.factions[fid].credits) < int(Ops12.rules().get(k, {}).get("cost", 0)) + ESC_RESERVE:
			continue
		kind = String(k)
		break
	if kind == "":
		return
	var want := int(PARTY[kind])
	var party: Array = []
	var pool := _pool(w, st, fid, units)
	for i in mini(want, pool.size() - 1):   # one soldier always stays at home
		party.append(int(pool[i].id))
	var from_wave: Array = []
	if party.size() < want:
		var wave: Array = []
		for id in ai.get("attack_group", []):
			var e = U.own(w, fid, int(id))
			if e != null and Soldiers12.is_soldier(e) and L.hp_frac(e) > 0.7 and not st.hold.has(int(id)) \
					and Depth12.busy(w, int(id)).is_empty() and Ops12.mission_of(w, int(id)).is_empty():
				wave.append(e)
		if wave.size() >= ESC_WAVE_MIN:
			var home := U.base_pos(w, fid)
			wave.sort_custom(func(a, b):
				var da := (a.pos as Vector2).distance_to(home)
				var db := (b.pos as Vector2).distance_to(home)
				return da < db if da != db else int(a.id) < int(b.id))
			for e in wave:
				if party.size() >= want:
					break
				party.append(int(e.id))
				from_wave.append(int(e.id))
	if party.size() < int(Ops12.rules().get("party_min", 2)):
		return
	if not from_wave.is_empty():
		var ag: Array = []
		for id in ai.get("attack_group", []):
			if not from_wave.has(int(id)):
				ag.append(int(id))
		ai.attack_group = ag
		ai.launch_size = maxi(1, int(ai.get("launch_size", 0)) - from_wave.size())
	for id in party:
		st.hold[int(id)] = [fid, "escort"]
	me.esc = {"ids": party, "kind": kind, "t0": w.tick, "next": 0}
	L.bump(st, fid, "escorts")
	L.bump(st, fid, "escort_from_wave", from_wave.size())


## (wave12) The escort follows the wave and starts its mission when the wave hits the target: when the wave strikes
## (tactical_ai) or is within ESC_GO tiles of its target. Reconnaissance looks at the wave's flank point or its
## target, backed off out of reach of the guns it knows.
## A wave called home, gone, or out longer than ESC_MAX_SECS takes the escort home with it.
static func _escort(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, ai: Dictionary) -> void:
	var esc: Dictionary = me.esc
	var party: Array = []
	for e in L.own_list(w, fid, esc.ids):
		if not bool(e.get("wounded", false)) and Ops12.mission_of(w, int(e.id)).is_empty():
			party.append(e)
	var wave: Array = []
	for e in L.own_list(w, fid, ai.get("attack_group", [])):
		if not st.hold.has(int(e.id)):
			wave.append(e)
	if party.size() < int(Ops12.rules().get("party_min", 2)) or String(ai.get("objective", "")) != "attack" or wave.is_empty() \
			or w.tick - int(esc.t0) > ESC_MAX_SECS * SimWorld.TICK_RATE:
		_end_escort(w, st, fid, me, ai, party, "escort_home")
		return
	var tgt := Vector2(ai.get("attack_target", Vector2.ZERO))
	var wc := L.centroid(wave)
	var ph := ""
	var wv = (st.get("wave", {}) as Dictionary).get(fid)
	if wv != null:
		ph = String(wv.phase)
	var kind := String(esc.kind)
	var go := ph == "strike" or (ph != "form" and ph != "flank" and wc.distance_to(tgt) <= ESC_GO)
	# (wave12b) a building job waits until the wave itself is at the target and fighting there: started at the
	# strike (17 tiles out) or at 26 tiles, the party walked in ahead of the wave and died to the guns by the target
	if kind != LOOK:
		var front := 1.0e9
		for e in wave:
			front = minf(front, (e.pos as Vector2).distance_to(tgt))
		if front > ESC_AT:
			go = false
	if go:
		var ids := L.ids_of(party)
		var cmd := {}
		if kind == LOOK:
			var p := tgt
			if wv != null and ph == "flank" and not (wv.get("legs", []) as Array).is_empty():
				p = Vector2(wv.legs[(wv.legs as Array).size() - 1])
			p = _safe_point(w, fid, L.centroid(party), p, _foot(party))
			if p.x >= 0.0:
				var c := L.cell(w, p)
				cmd = {"type": "ops12_start", "unit_ids": ids, "kind": kind, "target": [c.x, c.y]}
		else:
			var t := _target_from(w, fid, kind, L.centroid(party), true, wc, _foot(party))
			if t >= 0:
				cmd = {"type": "ops12_start", "unit_ids": ids, "kind": kind, "target_id": t}
		var cost := int(Ops12.rules().get(kind, {}).get("cost", 0))
		if cmd.is_empty() or int(w.factions[fid].credits) < cost or not L.order(w, st, fid, cmd):
			_end_escort(w, st, fid, me, ai, party, "escort_dropped")
			return
		for id in ids:
			st.hold[int(id)] = [fid, "mission"]
		# (wavefix12) members left out of the party (wounded at this moment) are let go: nothing else ever clears an
		# "escort" hold, and a held soldier is skipped by the army module, so a healed one stood idle for the match
		_release(st, esc.ids)
		me.erase("esc")
		me.last = kind
		me.cool[kind] = w.tick + int(COOL_SECS[kind]) * SimWorld.TICK_RATE
		me.next = w.tick + GAP_SECS * SimWorld.TICK_RATE
		L.bump(st, fid, "missions")
		L.bump(st, fid, "m_" + kind)
		L.bump(st, fid, "m_with_wave")
		return
	if w.tick < int(esc.next):
		return
	esc.next = w.tick + 3 * SimWorld.TICK_RATE
	var home := U.base_pos(w, fid)
	var back := (home - wc).normalized() if home.distance_to(wc) > 1.0 else Vector2.ZERO
	var p2 := L.clamp_map(w, wc + back * ESC_BACK)
	var late: Array = []
	for e in party:
		if (e.pos as Vector2).distance_to(p2) > 4.0 and (L.idle(e) or (e.pos as Vector2).distance_to(p2) > 10.0):
			late.append(int(e.id))
	if not late.is_empty():
		L.order(w, st, fid, {"type": "move", "unit_ids": late, "target": p2})


static func _end_escort(w: SimWorld, st: Dictionary, fid: int, me: Dictionary, ai: Dictionary, party: Array, why: String) -> void:
	_release(st, me.esc.ids)
	if not party.is_empty():
		L.order(w, st, fid, {"type": "move", "unit_ids": L.ids_of(party), "target": Vector2(ai.get("rally", U.base_pos(w, fid)))})
	me.erase("esc")
	L.bump(st, fid, why)


## (wavefix12) Lets go every one of these soldiers that still has an "escort" hold (the army module takes them back).
static func _release(st: Dictionary, ids: Array) -> void:
	for id in ids:
		var h = st.hold.get(int(id))
		if h is Array and String(h[1]) == "escort":
			st.hold.erase(int(id))


## Party members stay held while their mission runs; a soldier taken off it (or a finished mission) is let go.
static func _hold_parties(w: SimWorld, st: Dictionary, fid: int) -> void:
	var on := {}
	for m in Ops12.missions(w, fid):
		for id in m.units:
			on[int(id)] = true
	var ids: Array = (st.hold as Dictionary).keys()
	ids.sort()
	for id in ids:
		var h = st.hold[id]
		if h is Array and int(h[0]) == fid and String(h[1]) == "mission" and not on.has(int(id)):
			st.hold.erase(id)


## Soldiers this side may send: idle (or standing in cover where this layer put them), healthy, at home, not in
## the wave, not the scout, not on a course, not held.
static func _pool(w: SimWorld, st: Dictionary, fid: int, units: Array) -> Array:
	var ai: Dictionary = w.ai_state[fid]
	var wave := L.wave_set(w, fid)
	var rally := Vector2(ai.get("rally", Vector2.ZERO))
	var scout := int(ai.get("scout_id", -1))
	var home := U.base_pos(w, fid)
	var out: Array = []
	for e in units:
		var uid := int(e.id)
		if not Soldiers12.is_soldier(e) or wave.has(uid) or uid == scout or st.hold.has(uid):
			continue
		if L.hp_frac(e) <= 0.7 or not Depth12.busy(w, uid).is_empty() or not Ops12.mission_of(w, uid).is_empty():
			continue
		var ot := L.order_type(e)
		if ot != "idle" and not (ot == "move" and (st.get("cov", {}) as Dictionary).has(uid)):
			continue
		var p := e.pos as Vector2
		if p.distance_to(rally) > HOME_R and p.distance_to(home) > HOME_R:
			continue
		out.append(e)
	out.sort_custom(func(a, b):
		var da := (a.pos as Vector2).distance_to(home)
		var db := (b.pos as Vector2).distance_to(home)
		return da < db if da != db else int(a.id) < int(b.id))
	return out


static func _plan(w: SimWorld, fid: int, kind: String, pool: Array) -> Dictionary:
	var n := mini(int(PARTY[kind]), pool.size() - 1)   # one soldier always stays at home
	var party: Array = []
	for i in maxi(0, n):
		party.append(int(pool[i].id))
	if party.size() < 2:
		return {}
	match kind:
		"sabotage", "raid":
			var t := _target(w, fid, kind, _foot(pool))
			if t < 0:
				return {}
			return {"type": "ops12_start", "unit_ids": party, "kind": kind, "target_id": t}
		"recon":
			# (aiwave12) the look at the enemy base needs a fresh clear look first (wave12b), so it was rarely sent: 3
			# missions in 12 side-matches. When it cannot go, the party looks at the road the next wave takes instead,
			# ROAD_FRAC of the way there, where the enemy wave and its outposts meet ours.
			var home := U.base_pos(w, fid)
			var aim := _recon_point(w, fid)
			var p := _safe_point(w, fid, home, aim, _foot(pool))
			if p.x < 0.0 or (_by_base(w, fid, p) and not _fresh(w, fid, p)):
				# (aiwave12r) the road look is tactical_ai only: special operations alone keep the old rule (no mission)
				if not bool(w.cfg.get("tactical_ai", false)):
					return {}
				p = _safe_point(w, fid, home, L.clamp_map(w, home + (aim - home) * ROAD_FRAC), _foot(pool))
				if p.x < 0.0 or _by_base(w, fid, p):
					return {}
			var c := L.cell(w, p)
			return {"type": "ops12_start", "unit_ids": party, "kind": kind, "target": [c.x, c.y]}
	return {}


## The building to hit, from this side's own intel memory (what it has seen): -1 when nothing fits.
static func _target(w: SimWorld, fid: int, kind: String, foot := "") -> int:
	return _target_from(w, fid, kind, U.base_pos(w, fid), false, Vector2(-1, -1), foot)


## (wavefix12) The unit def of this side's first foot soldier among `units` (lowest id): whose walk is planned.
static func _foot(units: Array) -> String:
	var best := -1
	var out := ""
	for e in units:
		if Soldiers12.is_soldier(e) and (best < 0 or int(e.id) < best):
			best = int(e.id)
			out = String(e.def)
	return out


## (wave12) The same choice seen from where the party stands; with `guarded`, every armed enemy unit it sees within
## GUARD_R of a building counts against it.
## (wavefix12) With a `foot` def, the known guns are tested against the walk a soldier would plan to each building
## (round water and walls), best-scored building first, until one is clear of them.
static func _target_from(w: SimWorld, fid: int, kind: String, home: Vector2, guarded := true, near := Vector2(-1, -1), foot := "") -> int:
	var ai: Dictionary = w.ai_state[fid]
	var aim := Vector2(ai.get("attack_target", Vector2.ZERO))
	if aim == Vector2.ZERO:
		aim = U.enemy_spawn(w, fid)
	var mem: Dictionary = w.memory[fid]
	var ids: Array = mem.keys()
	ids.sort()
	var cands: Array = []   # [score, id, pos]
	var guns := _guns(w, fid)
	for id in ids:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) != "building" or not w.is_enemy(fid, int(m.get("owner", -1))):
			continue
		var def := String(m.get("def", ""))
		var bd: Dictionary = Content.building(def)
		var p := Vector2(m.get("pos", Vector2.ZERO))
		if near.x >= 0.0 and p.distance_to(near) > ESC_NEAR:
			continue   # (wave12b) with a wave: only a building by the fight the wave is in
		var s := 0.0
		if kind == "sabotage":
			if not bd.has("produces"):
				continue
			s = 10.0
		else:
			if String(bd.get("weapon", "")) != "" and p.distance_to(aim) <= 24.0:
				s = 30.0   # a gun covering where the next wave goes
			elif U.is_hq_def(def):
				s = 20.0
			else:
				s = 5.0 + float(int((bd.get("cost", {}) as Dictionary).get("credits", 0))) / 100.0
		s -= p.distance_to(home) * 0.05
		if guarded:
			s -= 6.0 * float(_armed_near(w, fid, p, GUARD_R))
		cands.append([s, int(id), p])
	# best score first, the lower id on a tie (the order the single pass used to keep)
	cands.sort_custom(func(x, y): return float(x[0]) > float(y[0]) if float(x[0]) != float(y[0]) else int(x[1]) < int(y[1]))
	for c in cands:
		if not _walk_under_guns(w, fid, guns, home, Vector2(c[2]), foot):
			return int(c[1])   # (wave12) a walk past the enemy's guns is left out
	return -1


## Where to look: the next wave's target if one is set, else the nearest enemy start (public map knowledge).
static func _recon_point(w: SimWorld, fid: int) -> Vector2:
	var ai: Dictionary = w.ai_state[fid]
	var aim := Vector2(ai.get("attack_target", Vector2.ZERO))
	if aim == Vector2.ZERO:
		aim = U.enemy_spawn(w, fid)
	return L.clamp_map(w, aim)
