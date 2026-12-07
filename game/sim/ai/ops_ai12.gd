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

## Mission kinds in the order it tries them (ops12 names them; KINDS there is raid, sabotage, recon).
const KINDS: Array = [Ops12.KINDS[1], Ops12.KINDS[0], Ops12.KINDS[2]]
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
	if w.tick < int(me.next) or Ops12.missions(w, fid).size() >= MAX_RUNNING:
		return
	var ai: Dictionary = w.ai_state[fid]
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
			var t := _target(w, fid, kind)
			if t < 0:
				return {}
			return {"type": "ops12_start", "unit_ids": party, "kind": kind, "target_id": t}
		"recon":
			var p := _recon_point(w, fid)
			var c := L.cell(w, p)
			return {"type": "ops12_start", "unit_ids": party, "kind": kind, "target": [c.x, c.y]}
	return {}


## The building to hit, from this side's own intel memory (what it has seen): -1 when nothing fits.
static func _target(w: SimWorld, fid: int, kind: String) -> int:
	var home := U.base_pos(w, fid)
	var ai: Dictionary = w.ai_state[fid]
	var aim := Vector2(ai.get("attack_target", Vector2.ZERO))
	if aim == Vector2.ZERO:
		aim = U.enemy_spawn(w, fid)
	var mem: Dictionary = w.memory[fid]
	var ids: Array = mem.keys()
	ids.sort()
	var best := -1
	var bs := -1.0e9
	for id in ids:
		var m: Dictionary = mem[id]
		if String(m.get("kind", "")) != "building" or not w.is_enemy(fid, int(m.get("owner", -1))):
			continue
		var def := String(m.get("def", ""))
		var bd: Dictionary = Content.building(def)
		var p := Vector2(m.get("pos", Vector2.ZERO))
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
		if s > bs:
			bs = s
			best = int(id)
	return best


## Where to look: the next wave's target if one is set, else the nearest enemy start (public map knowledge).
static func _recon_point(w: SimWorld, fid: int) -> Vector2:
	var ai: Dictionary = w.ai_state[fid]
	var aim := Vector2(ai.get("attack_target", Vector2.ZERO))
	if aim == Vector2.ZERO:
		aim = U.enemy_spawn(w, fid)
	return L.clamp_map(w, aim)
