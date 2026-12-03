extends RefCounted
## G12 slice 10 (Phase III): tactical AI (docs/g12/LAND_AND_TACTICAL_AI.md).
## Off unless the match config has `tactical_ai: true`; a match without it creates no state and hashes as before.
##
## A layer on top of the existing computer player, for its own sides only. Once a second it does four things, all
## with the same orders and the same information a player has (it sees only what its side sees; it pays for what
## it orders; nothing is given to it):
##   pull back    a unit under 30% health that is not already pulling back walks to the nearest own building
##   focus fire   idle or fighting units near a visible enemy that is already hurt all shoot that one
##   missions     when special operations are on, a spare party of foot soldiers is sent to sabotage the nearest
##                enemy production building it has seen (one mission at a time, with a pause between)
##   land         when land use is on, it turns its first depot into a farmstead once it can afford to
##
## State (w.sys_state.tac12): {back: {unit id: tick until}, next_mission: {fid: tick}, farm_tried: {fid: bool},
##   stats: {fid: {pulled_back, focus, missions, farms}}}. Numbers: content/g12/rules_g12_tactical.json.

const Movement = preload("res://sim/systems/movement.gd")
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Land12 = preload("res://sim/systems/land12.gd")

const KEY := "tac12"


static func rules() -> Dictionary:
	return Content.rules().get("g12_tactical", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("tactical_ai", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	if enabled(w) and not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"back": {}, "next_mission": {}, "farm_tried": {}, "stats": {}}


static func stats(w: SimWorld, fid: int) -> Dictionary:
	if not on(w):
		return {}
	return w.sys_state[KEY].stats.get(fid, {"pulled_back": 0, "focus": 0, "missions": 0, "farms": 0})


static func _bump(st: Dictionary, fid: int, what: String, n := 1) -> void:
	if not st.stats.has(fid):
		st.stats[fid] = {"pulled_back": 0, "focus": 0, "missions": 0, "farms": 0}
	st.stats[fid][what] = int(st.stats[fid][what]) + n


## Called once a second (Morale's realism pass, tick % 20 == 5).
static func on_tick(w: SimWorld) -> void:
	if w.tick % SimWorld.TICK_RATE != 5:
		return
	var st: Dictionary = w.sys_state[KEY]
	var fids: Array = w.ai_state.keys()
	fids.sort()
	for fid in fids:
		if not w.factions.has(fid) or not bool(w.factions[fid].alive):
			continue
		var units: Array = w.units_of(fid)
		units.sort_custom(func(a, b): return int(a.id) < int(b.id))
		_pull_back(w, st, fid, units)
		_focus(w, st, fid, units)
		if w.sys_state.has("ops12"):
			_mission(w, st, fid, units)
		if w.sys_state.has("land12"):
			_farm(w, st, fid)
	# forget units that are gone or healed
	for uid in (st.back as Dictionary).keys():
		var e = w.entities.get(int(uid))  # AI-FAIR: own unit ids this layer ordered back itself
		if e == null or w.tick >= int(st.back[uid]):
			st.back.erase(uid)


static func _pull_back(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	var R := rules()
	var below := float(R.get("pull_back_below", 0.3))
	var blds: Array = w.buildings_of(fid)
	if blds.is_empty():
		return
	for e in units:
		if st.back.has(int(e.id)) or float(e.hp) <= 0.0 or float(e.hp) / maxf(1.0, float(e.max_hp)) >= below:
			continue
		if String(Content.unit(String(e.def)).get("move_class", "foot")) == "air" or not Ops12.mission_of(w, int(e.id)).is_empty():
			continue
		var best: Dictionary = blds[0]
		var bd := 1.0e9
		for b in blds:
			var d := (b.pos as Vector2).distance_to(e.pos)
			if d < bd or (d == bd and int(b.id) < int(best.id)):
				bd = d
				best = b
		if bd <= float(R.get("pull_back_near", 6.0)):
			continue   # already home
		Movement.order_move(w, e, (best.pos as Vector2) + Vector2(float(best.get("size", 1)) * 0.5 + 1.5, 0.0))
		st.back[int(e.id)] = w.tick + int(float(R.get("pull_back_secs", 25)) * SimWorld.TICK_RATE)
		_bump(st, fid, "pulled_back")
		w.emit("TacPullBack", {"owner": fid, "id": int(e.id)})


static func _focus(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	var R := rules()
	var seen: Array = w.visible_enemies(fid)
	if seen.is_empty():
		return
	var reach := float(R.get("focus_range", 7.0))
	var hurt := float(R.get("focus_hurt_below", 0.7))
	# the most hurt visible enemy unit that at least two of ours are near
	var best = null
	var bf := 2.0
	for t in seen:
		if String(t.kind) != "unit" or float(t.hp) <= 0.0:
			continue
		var f := float(t.hp) / maxf(1.0, float(t.max_hp))
		if f >= hurt or f > bf or (f == bf and best != null and int(t.id) > int(best.id)):
			continue
		var near := 0
		for e in units:
			if (e.pos as Vector2).distance_to(t.pos) <= reach:
				near += 1
		if near >= 2:
			best = t
			bf = f
	if best == null:
		return
	var n := 0
	for e in units:
		if st.back.has(int(e.id)) or (e.pos as Vector2).distance_to(best.pos) > reach:
			continue
		var ot := String((e.get("order", {}) as Dictionary).get("type", "idle"))
		if ot != "idle" and ot != "attack":
			continue   # moving somewhere on the commander's orders: leave it
		if ot == "attack" and int(e.order.get("target_id", -1)) == int(best.id):
			continue
		if not Ops12.mission_of(w, int(e.id)).is_empty():
			continue
		e.order = {"type": "attack", "target_id": int(best.id), "last_pos": Vector2(best.pos), "lost": false}
		n += 1
	if n > 0:
		_bump(st, fid, "focus", n)


static func _mission(w: SimWorld, st: Dictionary, fid: int, units: Array) -> void:
	if w.tick < int(st.next_mission.get(fid, 0)) or not Ops12.missions(w, fid).is_empty():
		return
	var R := rules()
	st.next_mission[fid] = w.tick + int(float(R.get("mission_gap_secs", 120)) * SimWorld.TICK_RATE)
	# a production building of an enemy this side has seen (its intel memory), nearest to its own start
	var home := Vector2(w.factions[fid].spawn)
	var target := -1
	var td := 1.0e9
	var mem: Dictionary = w.memory[fid]
	var mids: Array = mem.keys()
	mids.sort()
	for id in mids:
		var b = w.entities.get(int(id))  # AI-FAIR: ids from this side's own intel memory (what it has seen)
		if b == null or String(b.kind) != "building" or not w.is_enemy(fid, int(b.owner)) or not Content.building(String(b.def)).has("produces"):
			continue
		var d := (b.pos as Vector2).distance_to(home)
		if d < td:
			td = d
			target = int(id)
	if target < 0:
		return
	var party: Array = []
	var want := int(R.get("mission_party", 3))
	for e in units:
		if party.size() >= want:
			break
		if Soldiers12.is_soldier(e) and String((e.get("order", {}) as Dictionary).get("type", "idle")) == "idle" and not st.back.has(int(e.id)) \
				and float(e.hp) / maxf(1.0, float(e.max_hp)) > 0.7:
			party.append(int(e.id))
	var cmd := {"type": "ops12_start", "issuer": fid, "unit_ids": party, "kind": "sabotage", "target_id": target}
	if w.preview_command(cmd) != "":
		return
	w.submit(cmd)
	_bump(st, fid, "missions")


static func _farm(w: SimWorld, st: Dictionary, fid: int) -> void:
	if bool(st.farm_tried.get(fid, false)):
		return
	for b in w.buildings_of(fid):
		var cmd := {"type": "farm12", "issuer": fid, "building_id": int(b.id)}
		if w.preview_command(cmd) == "":
			w.submit(cmd)
			st.farm_tried[fid] = true
			_bump(st, fid, "farms")
			return
