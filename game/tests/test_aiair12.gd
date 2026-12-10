extends "res://tests/test_base.gd"
## G12 "Still not done" round (aiair12): with tactical_ai on, the computer player uses the QRF Insert VTOL as a carrier
## (land, load, fly to the wave's flank point, fast-rope down with the player's unload order, fly home) and books
## Medevac Hook lifts for its wounded with the player's hosp_medevac order. Code: sim/ai/air12_ai.gd (called from
## sim/ai/ai_controller.gd), the saving hold in sim/ai/ai_util.gd _bank_ok. Write-up: docs/g12/close12/aiair12.md.
## The side under test is driven here by hand (its AI state is kept outside w.ai_state), so only this module acts.

const Ctl = preload("res://sim/ai/ai_controller.gd")
const Air12 = preload("res://sim/ai/air12_ai.gd")
const AiU = preload("res://sim/ai/ai_util.gd")
const Air = preload("res://sim/systems/air.gd")
const H = preload("res://sim/systems/hospital71.gd")
const LastProtocol = preload("res://sim/systems/last_protocol.gd")
const Helper = preload("res://tests/test_air.gd")

var ha = Helper.new()
static var _lp_base: Dictionary = {}


func _world(tac: bool) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 3
	c.map = "river_crossing_s"
	c.sides[0].ai = false
	c.sides[0].stage = 10
	c.sides[1].ai = false
	if tac:
		c.tactical_ai = true
	var w := SimWorld.new_match(c)
	w.step()
	return w


## Steps n ticks; once a second the hand-driven side thinks (both turns of this module). Returns the fast-rope
## unloads of side 0 seen, each with the craft's landed state at that tick.
func _drive(w: SimWorld, st: Dictionary, n: int, stop: Callable = func() -> bool: return false) -> Array:
	var ropes := []
	for i in n:
		w.step()
		for ev in w.events:
			if String(ev.type) == "UnitUnloaded" and String(ev.get("cause", "")) == "fast_rope" and int(ev.owner) == 0:
				var c = w.entities.get(int(ev.carrier))
				ropes.append({"id": int(ev.id), "landed": c != null and Air.is_landed(c), "pos": Vector2(ev.pos)})
		if w.tick % 20 == 0:
			var ctx := Ctl._context(w, 0, st)
			Air12.build(w, 0, st, ctx)
			Air12.manage(w, 0, st, ctx)
		if stop.call():
			break
	return ropes


## A VTOL beside six idle riflemen at home, and the side's wave on its way to a target with a flank point.
func _carry_world(tac: bool) -> Dictionary:
	var w := _world(tac)
	var st: Dictionary = Ctl.new_state(w, 0)
	var cell: Vector2i = ha._open_cell(w, Vector2i(8, 6))
	var vid := w.spawn_unit(Air12.defs().vtol, 0, Vector2(cell) + Vector2(0.5, 0.5))
	var men := []
	for i in 6:
		var mc := SimWorld.Movement.nearest_free_cell(w, cell + Vector2i(3 + i % 3, 2 + i / 3), "foot")
		men.append(w.spawn_unit("rifleman", 0, Vector2(mc) + Vector2(0.5, 0.5)))
	var flank: Vector2i = ha._open_cell(w, Vector2i(40, 20))
	var tgt := Vector2(flank) + Vector2(10.5, 0.5)
	st.objective = "attack"
	if w.sys_state.has("tac12"):
		w.sys_state.tac12["wave"] = {0: {"phase": "flank", "tgt": tgt, "legs": [Vector2(flank) + Vector2(0.5, 0.5)], "ids": [], "seen": 0}}
	return {"w": w, "st": st, "vid": vid, "men": men, "flank": Vector2(flank) + Vector2(0.5, 0.5), "tgt": tgt}


# ---------------------------------------------------------------- 1. the VTOL as a carrier
func test_vtol_lifts_a_squad_and_fast_ropes_it_at_the_flank_point() -> void:
	var d := _carry_world(true)
	var w: SimWorld = d.w
	var st: Dictionary = d.st
	var vid := int(d.vid)
	var ropes := _drive(w, st, 3600, func() -> bool: return int(_n(st).get("roped", 0)) > 0)

	var n: Dictionary = _n(st)
	check_eq(int(n.get("lifts", 0)), 1, "one lift flown (%s)" % str(n))
	check(int(n.get("riders", 0)) >= 3, "at least three men aboard when it took off (%s)" % str(n))
	check_eq(ropes.size(), int(n.get("riders", 0)), "every man aboard came down the rope")
	var landed := 0
	var far := 0.0
	for r in ropes:
		if bool(r.landed):
			landed += 1
		far = maxf(far, Vector2(r.pos).distance_to(Vector2(d.flank)))
	check_eq(landed, 0, "the craft never landed to put them down (fast-rope from the hover)")
	check(far <= 8.0, "they came down at the flank point (farthest %.1f tiles)" % far)
	check_eq(int(n.get("roped", 0)), ropes.size(), "the module counted them")
	for i in 20:
		w.step()   # the orders given on that think apply on the next tick
	# then the men attack the target and the craft heads home
	var c: Dictionary = w.entities[vid]
	check_eq(String(c.order.get("type", "")), "move", "the VTOL flies home after the drop")
	var attacking := 0
	for id in d.men:
		var u = w.entities.get(int(id))
		if u != null and String(u.order.get("type", "")) == "attack_move":
			attacking += 1
	check(attacking >= 3, "the men roped down attack-move on the target (%d)" % attacking)


func test_no_wave_no_lift() -> void:
	var d := _carry_world(true)
	var w: SimWorld = d.w
	w.sys_state.tac12.erase("wave")
	_drive(w, d.st, 600)
	check_eq(int(_n(d.st).get("lifts", 0)), 0, "no wave on its way: the VTOL stays home")
	check_eq((w.entities[int(d.vid)].get("cargo", []) as Array).size(), 0, "nobody boarded")


func test_without_tactical_ai_the_module_does_nothing() -> void:
	var d := _carry_world(false)
	var w: SimWorld = d.w
	var st: Dictionary = d.st
	_drive(w, st, 600)
	check(not st.has("air12"), "no state without tactical_ai")
	check(not st.has("air12_hold"), "no saving hold without tactical_ai")
	check_eq((w.entities[int(d.vid)].get("cargo", []) as Array).size(), 0, "nobody boarded")


# ---------------------------------------------------------------- 2. building and saving
func test_builds_garage_then_pad_then_queues_the_vtol() -> void:
	var w := _world(true)
	var st: Dictionary = Ctl.new_state(w, 0)
	w.tick = Air12.FROM_TICK
	var f: Dictionary = w.factions[0]
	f.credits = 20000
	f.stock["salvage"] = 5000
	f.stock["ore"] = 5000
	var hq: Dictionary = w.entities[ha.h._hq(w, 0).id]
	var o := Vector2i(hq.cell) + Vector2i(-10, 8)
	w.spawn_building("motor_pool", 0, o, true)
	for i in 4:
		w.spawn_unit(AiU.role(w, 0, "builder"), 0, Vector2(hq.cell) + Vector2(4.5, 4.5 + i))
	var ctx := Ctl._context(w, 0, st)
	Air12.build(w, 0, st, ctx)
	check_eq(int(_n(st).get("built", 0)), 1, "a build order went out")
	var g_found := false
	for id in st.pending:
		if String(st.pending[id].get("key", "")) == "air12:build:" + Air12.defs().garage:
			g_found = true
	check(g_found, "the first step is the Counter-Ghost Garage")
	# with the garage and the pad standing, it queues one VTOL
	w.spawn_building(Air12.defs().garage, 0, o + Vector2i(0, -6), true)
	var pid := w.spawn_building(Air12.defs().vpad, 0, o + Vector2i(6, -6), true)
	ctx = Ctl._context(w, 0, st)
	Air12.build(w, 0, st, ctx)
	w.step()
	var q: Array = w.entities[pid].get("queue", [])
	check_eq(q.size(), 1, "one item queued at the pad (%s)" % _why(st))
	check(not q.is_empty() and String(q[0].get("item", "")) == Air12.defs().vtol, "it is the QRF VTOL")


func test_defs_found_from_content() -> void:
	var D := Air12.defs()
	check_eq(String(D.vtol), "a_cg_qrf_vtol", "the fast-rope carrier is the QRF VTOL")
	check_eq(String(D.hook), "a_cg_medevac_hook", "the medevac helicopter is the Medevac Hook")
	check_eq(String(D.vpad), "a_cg_insert_vtol_pad", "its pad")
	check_eq(String(D.hpad), "a_cg_medevac_helipad", "the Hook's helipad")
	check_eq(String(D.garage), "a_cg_garage", "the pad needs the Counter-Ghost Garage")
	check(Array(D.garage_req).has("motor_pool"), "which needs a Motor Pool")


func test_saving_hold_blocks_other_purchases_only() -> void:
	var w := _world(true)
	var st: Dictionary = Ctl.new_state(w, 0)
	w.factions[0].credits = 1000
	st.air12_hold = {"credits": 1000, "salvage": 0, "ore": 0}
	var item := AiU.role(w, 0, "infantry")
	var cmd := {"type": "queue_unit", "item": item, "building_id": 0}
	check(not AiU._bank_ok(w, 0, st, cmd, "mil:q:" + item), "another purchase that would dip under the hold waits")
	check(AiU._bank_ok(w, 0, st, cmd, "air12:q:" + item), "this module's own purchase goes ahead")
	st.erase("air12_hold")
	check(AiU._bank_ok(w, 0, st, cmd, "mil:q:" + item), "no hold, no wait")


# ---------------------------------------------------------------- 3. medevac bookings (Last Protocol hospital)
## The LP world with its base hospital registered, the fleet helis taken off the hospital fleet, one Medevac Hook at
## the roof pad and one badly hurt soldier 30 tiles out. {} when the LP map is missing.
func _lp(tac: bool) -> Dictionary:
	if not preload("res://sim/map_gen.gd").has_map("last_protocol"):
		return {}
	if _lp_base.is_empty():
		var w0 := SimWorld.new_match(LastProtocol.make_config(77, "last_protocol"))
		while w0.tick < 120:
			w0.step()
		if H.home(w0, int(w0.sys_state.lp.fid)) < 0:
			return {}
		_lp_base = w0.to_dict().duplicate(true)
	var w := SimWorld.from_dict(_lp_base.duplicate(true))
	var fid := int(w.sys_state.lp.fid)
	w.cfg.tactical_ai = tac
	for hid in H._helis(w, fid):
		w.entities[hid].erase("h71fl")
	var hb := H.home(w, fid)
	var hk := w.spawn_unit(Air12.defs().hook, fid, Vector2(w.entities[hb].pos) + Vector2(3.0, 0.0))
	var def := ""
	var ks: Array = w.entities.keys()
	ks.sort()
	for k in ks:
		var e: Dictionary = w.entities[k]
		if int(e.get("owner", -1)) == fid and String(e.kind) == "unit" and SimWorld.Garrison.can_enter(String(e.def)) \
				and float(Content.unit(String(e.def)).get("hp", 0)) >= 80.0:
			def = String(e.def)
			break
	var e: Dictionary = w.entities[w.spawn_unit(def, fid, Vector2(w.map.lp.base.center) + Vector2(0, 30))]
	e.hp = 0.3 * float(e.max_hp)
	e.order = {"type": "hold", "target": e.pos}
	return {"w": w, "fid": fid, "hk": hk, "id": int(e.id)}


func _n(st: Dictionary) -> Dictionary:
	return st.air12.n if st.has("air12") else {}


func _why(st: Dictionary) -> String:
	var lg: Array = st.get("log", [])
	return "%s | %s" % [String(st.get("last_result", "")), str(lg.slice(maxi(0, lg.size() - 3)))]


func _think(w: SimWorld, fid: int, st: Dictionary) -> void:
	var ctx := Ctl._context(w, fid, st)
	Air12.manage(w, fid, st, ctx)


func test_wounded_soldier_is_booked_a_hook_lift() -> void:
	var d := _lp(true)
	if d.is_empty():
		check(true, "no LP map: skipped")
		return
	var w: SimWorld = d.w
	var fid := int(d.fid)
	var st: Dictionary = Ctl.new_state(w, fid)
	_think(w, fid, st)
	w.step()   # the order applies on the next tick
	var e: Dictionary = w.entities[int(d.id)]
	check(H.ward_of(e) != "", "the hurt soldier is in the hospital's care (ward %s; %s)" % [H.ward_of(e), _why(st)])
	var hook_sent := false
	for ev in w.events:
		if String(ev.type) == "HospitalMedevac" and int(ev.id) == int(d.id):
			hook_sent = int(ev.get("heli", -1)) == int(d.hk)
	check(hook_sent, "the booking went to the Medevac Hook")
	check(int(_n(st).get("booked", 0)) >= 1, "the module counted it")
	# the Hook really flies: it leaves the pad toward him
	var p0 := Vector2(w.entities[int(d.hk)].pos)
	for i in 200:
		w.step()
	check(Vector2(w.entities[int(d.hk)].pos).distance_to(p0) > 3.0, "the Hook took off on the lift")


func test_no_booking_without_tactical_ai() -> void:
	var d := _lp(false)
	if d.is_empty():
		check(true, "no LP map: skipped")
		return
	var w: SimWorld = d.w
	var st: Dictionary = Ctl.new_state(w, int(d.fid))
	_think(w, int(d.fid), st)
	w.step()
	check_eq(H.ward_of(w.entities[int(d.id)]), "", "not booked")
	check(not st.has("air12"), "no state")


# ---------------------------------------------------------------- 4. review fixes (aiair12r)
## A computer side (ai on, stage 10) driven by the real controller: one think runs both turns of this module.
func _ai_world() -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 3
	c.map = "river_crossing_s"
	c.sides[0].ai = true
	c.sides[0].stage = 10
	c.sides[1].ai = false
	c.tactical_ai = true
	var w := SimWorld.new_match(c)
	w.step()
	w.tick = Air12.FROM_TICK
	w.factions[0].credits = 20000
	w.factions[0].stock["salvage"] = 5000
	w.factions[0].stock["ore"] = 5000
	w.ai_state[0].next_think_tick = 0
	return w


func test_controller_builds_the_garage() -> void:
	var w := _ai_world()
	var hq: Dictionary = w.entities[ha.h._hq(w, 0).id]
	w.spawn_building("motor_pool", 0, Vector2i(hq.cell) + Vector2i(-10, 8), true)
	Ctl.think(w, 0)
	var st: Dictionary = w.ai_state[0]
	check(int(_n(st).get("built", 0)) >= 1, "the controller's think sent this module's build order (%s)" % str(_n(st)))


func test_controller_hands_the_vtol_to_this_module() -> void:
	var w := _ai_world()
	var cell: Vector2i = ha._open_cell(w, Vector2i(8, 6))
	var vid := w.spawn_unit(Air12.defs().vtol, 0, Vector2(cell) + Vector2(0.5, 0.5))
	Ctl.think(w, 0)   # no Motor Pool: the build step stops before it stores anything
	check(w.ai_state[0].has("air12"), "the controller's think ran this module's VTOL turn")
	w.step()
	check_eq(String(w.entities[vid].order.get("type", "idle")), "idle", "no other module ordered the VTOL (no wave: it waits)")


func test_saving_hold_lets_bank_exempt_purchases_through() -> void:
	var w := _world(true)
	var st: Dictionary = Ctl.new_state(w, 0)
	w.factions[0].credits = 1000
	st.air12_hold = {"credits": 1000, "salvage": 0, "ore": 0}
	var pw := AiU.role(w, 0, "power")
	check(AiU._bank_ok(w, 0, st, {"type": "build", "def": pw, "cell": [0, 0]}, "econ:build:" + pw), "a power plant is not held back")


func test_saving_hold_does_not_rest() -> void:
	# A rest period was tried (60 s on, 60 s or 20 s off): the side spent what it had saved and never built the
	# garage in 6 of 6 matches, so the hold must stay on for as long as the side is saving.
	var w := _world(true)
	var st: Dictionary = Ctl.new_state(w, 0)
	st.objective = "attack"
	var ctx := {"army_pop": 10}
	check_eq(Air12.REST_SECS, 0, "no rest period")
	for dt in [0, Air12.HOLD_SECS * SimWorld.TICK_RATE + 20, 3 * Air12.HOLD_SECS * SimWorld.TICK_RATE + 20]:
		st.erase("air12_hold")
		w.tick = 1000 + dt
		Air12._save(w, st, ctx, {"credits": 500})
		check(st.has("air12_hold"), "it is still saving %d ticks in" % dt)


func test_only_the_men_who_boarded_attack_after_the_drop() -> void:
	var d := _carry_world(true)
	var w: SimWorld = d.w
	var st: Dictionary = d.st
	var g := Air12.S(st)
	var rode := int(d.men[0])
	var home := int(d.men[1])
	g.jobs[str(int(d.vid))] = {"ph": "fly", "t": w.tick, "riders": [rode, home], "ab": [rode], "at": [10.0, 10.0],
		"tgt": [Vector2(d.tgt).x, Vector2(d.tgt).y], "n": 1}
	var ctx := Ctl._context(w, 0, st)
	Air12.manage(w, 0, st, ctx)
	w.step()
	check_eq(String(w.entities[rode].order.get("type", "")), "attack_move", "the man who rode attacks the target")
	check(String(w.entities[home].order.get("type", "")) != "attack_move", "the man who never boarded is not sent across the map alone")
