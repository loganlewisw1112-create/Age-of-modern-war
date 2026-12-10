extends RefCounted
## G12 slice 10 and close-out (ai12): the computer player's G12 layer (docs/g12/LAND_AND_TACTICAL_AI.md,
## docs/g12/close12/ai12.md). For computer sides only. Its state exists only when the match config has
## `tactical_ai: true`, or has soldier depth (`depth`) or special operations (`ops`) with a computer side; a match
## with none of them creates no state and hashes as before.
##
## Once a second, with the same orders and the same information a player has (it sees only what its side sees; it
## pays for what it orders; nothing is given to it):
##   tactical_ai   pull back    a unit under 30% health that is not already pulling back walks to its nearest building
##                 focus fire   idle or fighting units near a visible enemy that is already hurt all shoot that one
##                 farms        with land use on, it turns its first depot into a farmstead once it can
##                 waves        form up short of the target, come in from a flank, strike together (strike12.gd)
##                 cover        soldiers waiting at the rally, form-up or flank point stand in cover (strike12.gd)
##   ops           missions     raid, sabotage and reconnaissance, one at a time (ops_ai12.gd)
##   depth         soldiers     courses, kits, upgrades, teams, breaching, hardening, rest (depth_ai12.gd)
##   land use      food         any computer side, tactical AI or not (food12): sells surplus food; short of food,
##                              it turns a depot into a farmstead (food_choices, called by Food12 after each meal)
##
## The army module asks two things (both false at once without this state):
##   holds(w, e)          the unit is on a mission or a course this layer runs: the army module leaves it alone
##   drives_wave(w, fid)  this layer is forming the side's wave up or taking it round a flank
##
## State (w.sys_state.tac12): {back: {unit id: tick until}, farm_tried: {fid: bool}, hold: {unit id: [fid, why]},
##   stats: {fid: {...counts}}, and per module: ops, dep, wave, cov}. Numbers: content/g12/rules_g12_tactical.json
##   for the slice 10 rules, constants in each module for the rest.

const Movement = preload("res://sim/systems/movement.gd")
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Land12 = preload("res://sim/systems/land12.gd")
const L = preload("res://sim/ai/ai12_lib.gd")
const U = preload("res://sim/ai/ai_util.gd")
const OpsAI = preload("res://sim/ai/ops_ai12.gd")
const DepthAI = preload("res://sim/ai/depth_ai12.gd")
const Strike = preload("res://sim/ai/strike12.gd")

const KEY := "tac12"


static func rules() -> Dictionary:
	return Content.rules().get("g12_tactical", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("tactical_ai", false))


## True when the match needs this layer: tactical AI on, or soldier depth / special operations with a computer side.
static func wanted(w: SimWorld) -> bool:
	if enabled(w):
		return true
	if not (bool(w.cfg.get("depth", false)) or bool(w.cfg.get("ops", false))):
		return false
	for s in w.cfg.get("sides", []):
		if s is Dictionary and bool(s.get("ai", false)):
			return true
	return false


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	if wanted(w) and not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"back": {}, "next_mission": {}, "farm_tried": {}, "stats": {}, "hold": {}}


static func stats(w: SimWorld, fid: int) -> Dictionary:
	if not on(w):
		return {}
	return w.sys_state[KEY].stats.get(fid, {"pulled_back": 0, "focus": 0, "missions": 0, "farms": 0})


## The army module leaves this unit alone: it is on a mission or a course this layer runs.
static func holds(w: SimWorld, e: Dictionary) -> bool:
	if not w.sys_state.has(KEY):
		return false
	return (w.sys_state[KEY].get("hold", {}) as Dictionary).has(int(e.id))


## The army module leaves the side's wave to this layer while it forms up and goes round a flank.
static func drives_wave(w: SimWorld, fid: int) -> bool:
	if not w.sys_state.has(KEY) or not enabled(w):
		return false
	var wv = (w.sys_state[KEY].get("wave", {}) as Dictionary).get(fid)
	return wv != null and (String(wv.phase) == "form" or String(wv.phase) == "flank")


## (aiwave12) The army module keeps a ready wave of `ready` units at home: the side has lately seen a much bigger
## enemy army (strike12.hold_launch). False without tactical_ai.
static func holds_launch(w: SimWorld, fid: int, ready: int) -> bool:
	if not w.sys_state.has(KEY) or not enabled(w):
		return false
	return Strike.hold_launch(w, w.sys_state[KEY], fid, ready)


static func launched(w: SimWorld, fid: int) -> void:
	if w.sys_state.has(KEY) and enabled(w):
		Strike.launched(w.sys_state[KEY], fid)


static func _bump(st: Dictionary, fid: int, what: String, n := 1) -> void:
	L.bump(st, fid, what, n)


## Called once a second (Morale's realism pass, tick % 20 == 5).
static func on_tick(w: SimWorld) -> void:
	if w.tick % SimWorld.TICK_RATE != 5:
		return
	var st: Dictionary = w.sys_state[KEY]
	if not st.has("hold"):
		st["hold"] = {}
	var tac := enabled(w)
	var fids: Array = w.ai_state.keys()
	fids.sort()
	for fid in fids:
		if not w.factions.has(fid) or not bool(w.factions[fid].alive):
			continue
		var units: Array = w.units_of(fid)
		units.sort_custom(func(a, b): return int(a.id) < int(b.id))
		if tac:
			_pull_back(w, st, fid, units)
			_focus(w, st, fid, units)
		if w.sys_state.has("ops12"):
			OpsAI.tick(w, st, fid, units)
		if tac and w.sys_state.has("land12"):
			_farm(w, st, fid)
		if w.sys_state.has("depth12"):
			DepthAI.tick(w, st, fid, units)
		if tac:
			Strike.tick(w, st, fid, units)
		_forget_held(w, st, fid)
	# forget units that are gone or healed
	for uid in (st.back as Dictionary).keys():
		var e = w.entities.get(int(uid))  # AI-FAIR: own unit ids this layer ordered back itself
		if e == null or w.tick >= int(st.back[uid]):
			st.back.erase(uid)


## Held units of this side that are gone.
static func _forget_held(w: SimWorld, st: Dictionary, fid: int) -> void:
	var ids: Array = (st.hold as Dictionary).keys()
	ids.sort()
	for uid in ids:
		var h = st.hold[uid]
		if h is Array and int(h[0]) == int(fid) and U.own(w, int(fid), int(uid)) == null:
			st.hold.erase(uid)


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
		if st.hold.has(int(e.id)):
			continue   # on a course or a mission this layer runs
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


## G12 close-out (food12): the computer player's food choices, once every 10 s right after its meal (Food12.on_tick).
## It reads only its own stock. Short of food (hungry or under a minute of meals): it turns a supply building into a
## farmstead, at most one try every 30 s. Farm12.ai_step (farm12s) builds and staffs the farm buildings. Otherwise it sells everything
## above 3 minutes of meals (sell_food12), 50 at least.
static func food_choices(w: SimWorld, fid: int) -> void:
	var F = SimWorld.Land12.Food12
	if not F.has_food(w, fid):
		return
	# farm12s: build Field Farms or Greenhouses and send idle Work Crews to them when food runs short (Human A only;
	# rate-limited inside). Loaded here, not preloaded, so this file never depends on farm12.gd parsing.
	var Farm12 = load("res://sim/systems/farm12.gd")
	if Farm12 != null:
		Farm12.ai_step(w, fid)
	var ai: Dictionary = w.sys_state[F.KEY].ai
	if F.short(w, fid):
		if w.tick < int(ai.get(fid, 0)):
			return
		ai[fid] = w.tick + 30 * SimWorld.TICK_RATE
		var blds: Array = w.buildings_of(fid)
		blds.sort_custom(func(a, b): return int(a.id) < int(b.id))
		for b in blds:
			var cmd := {"type": "farm12", "issuer": fid, "building_id": int(b.id)}
			if w.preview_command(cmd) == "":
				w.submit(cmd)
				return
		return
	var n: int = F.surplus(w, fid)
	if n >= 50:
		var sell := {"type": "sell_food12", "issuer": fid, "amount": n}
		if w.preview_command(sell) == "":
			w.submit(sell)
