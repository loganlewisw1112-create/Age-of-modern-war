extends "res://tests/test_base.gd"
## hookhoist12 (owner 2026-12-09: "fix the medevac hook the same way"): the Medevac Hook (a_cg_medevac_hook) flies
## real hospital lifts (hosp_medevac) and picks the casualty up by hoist from the hover, never landing:
## lower 3 s, strap 2 s, up 3 s, stow 1 s (sim/systems/hospital71.gd HOIST12). Doc: docs/g12/close12/hookhoist12.md.
## Every other unit and the abstract lift behave as on HEAD 181af109 (test_fleet_heli_as_head).

const LastProtocol = preload("res://sim/systems/last_protocol.gd")
const H = preload("res://sim/systems/hospital71.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const HOOK := "a_cg_medevac_hook"
const LOWER := 60
const STRAP := 40
const UP := 60
const STOW := 20

static var _base: Dictionary = {}


## The LP world with its base hospital registered (built if the base placed none), cached once.
func _lp() -> SimWorld:
	if not preload("res://sim/map_gen.gd").has_map("last_protocol"):
		return null
	if _base.is_empty():
		var w0 := SimWorld.new_match(LastProtocol.make_config(77, "last_protocol"))
		if w0 == null:
			return null
		while w0.tick < 120:
			w0.step()
		if H.home(w0, _fid(w0)) < 0:
			var LpSetup = preload("res://sim/systems/lp_setup.gd")
			var occ: Dictionary = LpSetup._occ(w0)
			var c := Vector2i(Vector2(w0.map.lp.base.center))
			var best := Vector2i(-1, -1)
			var bd := INF
			for oy in range(-50, 45):
				for ox in range(-50, 45):
					var o := c + Vector2i(ox, oy)
					if Vector2(ox, oy).length() < bd and LpSetup._free(w0, occ, o, 6):
						bd = Vector2(ox, oy).length()
						best = o
			if best.x >= 0:
				w0.spawn_building("a_g71_hospital", _fid(w0), best, true)
			for i in 1200:
				if H.home(w0, _fid(w0)) >= 0:
					break
				w0.step()
		_base = w0.to_dict().duplicate(true)
	return SimWorld.from_dict(_base.duplicate(true))


func _fid(w: SimWorld) -> int:
	return int(w.sys_state.lp.fid)


func _foot_def(w: SimWorld) -> String:
	var ks: Array = w.entities.keys()
	ks.sort()
	for k in ks:
		var e: Dictionary = w.entities[k]
		if int(e.get("owner", -1)) == _fid(w) and String(e.kind) == "unit" and SimWorld.Garrison.can_enter(String(e.def)) \
				and float(Content.unit(String(e.def)).get("hp", 0)) >= 80.0:
			return String(e.def)
	return ""


## {w, e, hk}: the LP side's fleet helis leave the hospital fleet (h71fl erased), one Medevac Hook beside the roof pad,
## one wounded soldier 30 tiles south of the base centre, holding. {} when the LP map is missing.
func _hook_world() -> Dictionary:
	var w := _lp()
	if w == null:
		return {}
	var fid := _fid(w)
	for hid in H._helis(w, fid):
		w.entities[hid].erase("h71fl")
	var hb := H.home(w, fid)
	var pad: Vector2 = Vector2(w.entities[hb].pos)
	var hk := w.spawn_unit(HOOK, fid, pad + Vector2(3.0, 0.0))
	var e: Dictionary = w.entities[w.spawn_unit(_foot_def(w), fid, Vector2(w.map.lp.base.center) + Vector2(0, 30))]
	e.hp = 0.3 * float(e.max_hp)
	e.order = {"type": "hold", "target": e.pos}
	w.step()
	return {"w": w, "e": e, "hk": hk}


func _book(S: Dictionary) -> Dictionary:
	var w: SimWorld = S.w
	H.apply_command(w, {"type": "hosp_medevac", "issuer": _fid(w), "ids": [int(S.e.id)]})
	return w.sys_state[H.KEY].mq.get(str(int(S.e.id)), {})


## Steps until the Hook starts its hoist (at most 120 s); returns the start tick or -1.
func _to_hoist(w: SimWorld, hk: int) -> int:
	for i in 120 * SimWorld.TICK_RATE:
		w.step()
		if w.entities.has(hk) and w.entities[hk].has("hk12"):
			return int(w.entities[hk].hk12.t0)
	return -1


## 1. The Hook's medevac flag is read: it is one of the side's lift helicopters and gets the booking.
func test_hook_takes_the_lift() -> void:
	var S := _hook_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	check(H.hoist12(w.entities[S.hk]), "the Hook is a hoist medevac helicopter")
	check(not H.hoist12({"def": "a_g71_medevac_heli"}), "the fleet heli is not")
	check(H._helis(w, _fid(w)).has(S.hk), "the Hook is one of the side's lift helicopters")
	var q := _book(S)
	check_eq(int(q.get("heli", -1)), int(S.hk), "the booking goes to the Hook (a real lift, not the abstract one)")
	check(not q.has("eta"), "no abstract eta")


## 2. It flies out, holds still in the air (never lands) and runs the four phases on exact ticks; the casualty stays on
## the ground at the hoist foot until he is strapped in, is in the litter from then, and is admitted at the hospital.
func test_hoist_phases_from_the_hover() -> void:
	var S := _hook_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	var hk: int = S.hk
	_book(S)
	var t0 := _to_hoist(w, hk)
	if not check(t0 >= 0, "the Hook started a hoist"):
		return
	var h: Dictionary = w.entities[hk]
	var st: Dictionary = h.hk12
	check(Vector2(st.foot).distance_to(Vector2(e.pos)) < 0.01, "the hoist foot is on the casualty")
	check_eq([int(st.ts.lower), int(st.ts.strap), int(st.ts.up), int(st.ts.stow), int(st.ts.end)],
		[t0, t0 + LOWER, t0 + LOWER + STRAP, t0 + LOWER + STRAP + UP, t0 + LOWER + STRAP + UP + STOW], "phase ticks 3 s, 2 s, 3 s, 1 s")
	var at: Vector2 = st.at
	var foot: Vector2 = st.foot
	var bad := []
	while w.tick < t0 + LOWER + STRAP + UP + STOW - 1:
		w.step()
		var t := w.tick
		var want := "lower" if t < t0 + LOWER else ("strap" if t < t0 + LOWER + STRAP else ("up" if t < t0 + LOWER + STRAP + UP else "stow"))
		if not h.has("hk12") or String(h.hk12.ph) != want:
			bad.append("t%d phase %s want %s" % [t - t0, String(h.get("hk12", {}).get("ph", "-")), want])
		if bool(h.get("air_landed", false)):
			bad.append("t%d landed" % (t - t0))
		if Vector2(h.pos) != at:
			bad.append("t%d hook moved" % (t - t0))
		var inl := t >= t0 + LOWER
		if (int(e.get("evac_by", -1)) == hk) != inl:
			bad.append("t%d evac_by %d" % [t - t0, int(e.get("evac_by", -1))])
		if t < t0 + LOWER + STRAP + UP and Vector2(e.pos).distance_to(foot) > 0.01:
			bad.append("t%d casualty off the foot" % (t - t0))
	check_eq(bad.slice(0, 6), [], "every tick of the hoist: phase, hover, casualty")
	w.step()
	check(not h.has("hk12"), "hoist over after the stow")
	check_eq(String(w.sys_state[H.KEY].mq[str(int(e.id))].ph), "back", "then the lift flies him back")
	var t1 := w.tick
	while H.ward_of(e) in ["pad", "air"] and w.tick - t1 < 120 * SimWorld.TICK_RATE:
		w.step()
	check_eq(H.ward_of(e), "triage", "admitted to triage at the hospital")
	check(not w.entities[hk].has("h71mv"), "the Hook is free again")


## 3. The hoist foot is the right-door hoist arm end, turned with the facing, for 3 facings; the hover point puts it on
## the casualty.
func test_foot_turns_with_the_facing() -> void:
	var p := Vector2(40.0, 40.0)
	var r0: Vector2 = H.hoist_foot(p, 0.0) - p
	check(absf(r0.length() - Vector2(0.2375, -0.475).length()) < 0.001, "foot 0.53 tile from the centre")
	for f in [PI / 2.0, PI, -PI / 4.0]:
		var r: Vector2 = H.hoist_foot(p, f) - p
		check(r.distance_to(r0.rotated(f)) < 0.001, "facing %.2f: foot turned with the craft" % f)
	var e := {"pos": Vector2(30.0, 20.0)}
	var h := {"def": HOOK, "pos": Vector2(10.0, 20.0), "facing": 0.0}
	var q := {}
	q["gf"] = H._goal_f(h, e)
	var g: Vector2 = H._goal(h, e, q)
	check((g + H.hoist_foot(Vector2.ZERO, float(q.gf))).distance_to(Vector2(e.pos)) < 0.001, "hover point puts the foot on him")


## 4. A move order cancels the pickup cleanly in lower and in strap: he is on the ground at the foot, booking gone,
## nobody lost, the Hook free and flying.
func test_move_order_cancels_cleanly() -> void:
	for at in [20, LOWER + 10]:
		var S := _hook_world()
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		var hk: int = S.hk
		_book(S)
		var t0 := _to_hoist(w, hk)
		if not check(t0 >= 0, "hoist started"):
			return
		var foot: Vector2 = w.entities[hk].hk12.foot
		while w.tick < t0 + at:
			w.step()
		var away := Vector2(w.entities[hk].pos) + Vector2(8.0, 0.0)
		check(w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [hk], "target": away}).ok, "move order accepted (t+%d)" % at)
		for i in 30:
			w.step()
		check(not w.entities[hk].has("hk12"), "t+%d: hoist cancelled" % at)
		check(not e.has("evac_by"), "t+%d: not in the litter" % at)
		check(Vector2(e.pos).distance_to(foot) < 0.01, "t+%d: on the ground at the foot" % at)
		check_eq(H.ward_of(e), "", "t+%d: booking cancelled" % at)
		check(not (w.sys_state[H.KEY].mq as Dictionary).has(str(int(e.id))), "t+%d: no booking left" % at)
		check(not w.entities[hk].has("h71mv"), "t+%d: Hook free" % at)
		check(Vector2(w.entities[hk].pos).distance_to(away) < Vector2(foot).distance_to(away), "t+%d: Hook flies the order" % at)
		check(not (w.sys_state[H.KEY].get("hk", []) as Array).has(hk), "t+%d: off the hoist list" % at)


## 5. A Hook lost mid-hoist (litter going up): the existing lost-lift rule, he is on the ground waiting for the next.
func test_hook_lost_mid_hoist() -> void:
	var S := _hook_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	var hk: int = S.hk
	_book(S)
	var t0 := _to_hoist(w, hk)
	if not check(t0 >= 0, "hoist started"):
		return
	while w.tick < t0 + LOWER + STRAP + 20:
		w.step()
	check_eq(int(e.get("evac_by", -1)), hk, "in the litter going up")
	w.entities[hk].hp = 0.0
	for i in 30:
		w.step()
	check(not e.has("evac_by"), "off the lost Hook")
	check(float(e.hp) > 0.0 and w.entities.has(int(e.id)), "the casualty is not lost")
	check_eq(H.ward_of(e), "pad", "waiting for the next lift")
	var q: Dictionary = w.sys_state[H.KEY].mq.get(str(int(e.id)), {})
	check(int(q.get("heli", -2)) != hk, "booking no longer on the lost Hook")


## 6. Save and load in each phase gives the same future (same hospital state, same positions, same final hash).
func test_save_load_every_phase() -> void:
	for at in [10, LOWER + 5, LOWER + STRAP + 30, LOWER + STRAP + UP + 5]:
		var S := _hook_world()
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		var hk: int = S.hk
		_book(S)
		var t0 := _to_hoist(w, hk)
		if not check(t0 >= 0, "hoist started"):
			return
		while w.tick < t0 + at:
			w.step()
		var w2 := SimWorld.from_dict(w.to_dict().duplicate(true))
		while w.tick < t0 + 400:
			w.step()
		while w2.tick < w.tick:
			w2.step()
		check_eq(var_to_str(w2.sys_state[H.KEY]), var_to_str(w.sys_state[H.KEY]), "t+%d save / load: same hospital state" % at)
		check_eq(str(w2.entities[int(e.id)].pos), str(e.pos), "t+%d: same casualty position" % at)
		check_eq(str(w2.entities[hk].pos), str(w.entities[hk].pos), "t+%d: same Hook position" % at)
		check_eq(w2.state_hash(), w.state_hash(), "t+%d: same state hash" % at)


## 7. The render snapshot carries the hoist for the view: phase, phase ticks, foot, facing, casualty.
func test_snapshot_fields() -> void:
	var S := _hook_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var hk: int = S.hk
	_book(S)
	var t0 := _to_hoist(w, hk)
	if not check(t0 >= 0, "hoist started"):
		return
	RenderSnap.build(w)
	var r = ((RenderSnap.latest(w).get("g7u", {}) as Dictionary).get(hk, {}) as Dictionary).get("hoist12")
	if not check(r is Dictionary, "g7u[hook].hoist12 present"):
		return
	check_eq(String(r.ph), "lower", "phase lower")
	check_eq(int(r.ts.strap) - int(r.ts.lower), LOWER, "lower ticks")
	check_eq(int(r.end) - int(r.t0), LOWER + STRAP + UP + STOW, "whole hoist ticks")
	check_eq(int(r.cas), int(S.e.id), "casualty id")
	check(Vector2(r.foot).distance_to(Vector2(S.e.pos)) < 0.01, "foot")
	while w.tick < t0 + LOWER + STRAP + UP + STOW + 1:
		w.step()
	RenderSnap.build(w)
	check(not ((RenderSnap.latest(w).get("g7u", {}) as Dictionary).get(hk, {}) as Dictionary).has("hoist12"), "gone after the stow")


## 8. Every other unit as on HEAD: a fleet medevac heli's lift (no Hook on the side) gives the same ticks and positions
## as HEAD 181af109's hospital71.gd (measured with .plan/s12/tmp/hookhoist12/head_probe.gd, which loads the HEAD copy).
func test_fleet_heli_as_head() -> void:
	var r := fleet_trace(_lp())
	if r.is_empty():
		return
	check_eq(r, FLEET_HEAD, "fleet heli lift: same as HEAD")


## The fleet-heli lift trace: booking tick offsets of aboard and admission, heli and casualty positions every 40 ticks.
static func fleet_trace(w: SimWorld) -> Dictionary:
	if w == null:
		return {}
	var fid := int(w.sys_state.lp.fid)
	var ks: Array = w.entities.keys()
	ks.sort()
	var fd := ""
	for k in ks:
		var u: Dictionary = w.entities[k]
		if int(u.get("owner", -1)) == fid and String(u.kind) == "unit" and SimWorld.Garrison.can_enter(String(u.def)) \
				and float(Content.unit(String(u.def)).get("hp", 0)) >= 80.0:
			fd = String(u.def)
			break
	var e: Dictionary = w.entities[w.spawn_unit(fd, fid, Vector2(w.map.lp.base.center) + Vector2(0, 30))]
	e.hp = 0.3 * float(e.max_hp)
	e.order = {"type": "hold", "target": e.pos}
	H.apply_command(w, {"type": "hosp_medevac", "issuer": fid, "ids": [int(e.id)]})
	var hid := int(w.sys_state[H.KEY].mq[str(int(e.id))].get("heli", -1))
	var t0 := w.tick
	var aboard := -1
	var pos := []
	while H.ward_of(e) in ["pad", "air"] and w.tick - t0 < 120 * SimWorld.TICK_RATE:
		w.step()
		if aboard < 0 and int(e.get("evac_by", -1)) == hid:
			aboard = w.tick - t0
		if (w.tick - t0) % 40 == 0:
			pos.append("%.3f,%.3f" % [float(w.entities[hid].pos.x), float(w.entities[hid].pos.y)])
	return {"heli": String(w.entities[hid].def), "aboard": aboard, "done": w.tick - t0, "ward": H.ward_of(e), "pos": pos}


const FLEET_HEAD := {"aboard": 140, "done": 270, "heli": "a_g71_medevac_heli", "pos": ["78.203,73.875", "78.907,88.250",
	"79.630,102.625", "79.365,102.645", "78.115,88.309", "76.865,73.973"], "ward": "triage"}   # HEAD 181af109 (probe above)


# ================================================================ hookhoist12r (second review rv6s): more of the sim
const Med = preload("res://sim/systems/medical.gd")
const HS = preload("res://sim/hot_state.gd")


## _hook_world with the casualty a G5 downed soldier (Medical.wound): the case the hospital card books.
func _wounded_world() -> Dictionary:
	var S := _hook_world()
	if S.is_empty():
		return S
	Med.wound(S.w, S.e)
	S.w.step()
	return S


## Books the lift and runs to the hoist start; adds t0 and foot. {} when no hoist started.
func _hoisting(S: Dictionary) -> Dictionary:
	if S.is_empty():
		return {}
	_book(S)
	var t0 := _to_hoist(S.w, S.hk)
	if not check(t0 >= 0, "hoist started"):
		return {}
	S["t0"] = t0
	S["foot"] = Vector2(S.w.entities[S.hk].hk12.foot)
	return S


func _step_to(w: SimWorld, t: int) -> void:
	while w.tick < t:
		w.step()


## 9. A downed (G5 wounded) casualty: on the foot at every tick of strap and up (G5 Medical moves an evac_by rider to
## his carrier; the hoist puts him back), his wnd_pos too, then flown in and admitted.
func test_wounded_casualty_stays_on_the_foot() -> void:
	var S := _hoisting(_wounded_world())
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	check(bool(e.get("wounded", false)), "a downed soldier")
	var foot: Vector2 = S.foot
	var bad := []
	while w.tick < int(S.t0) + LOWER + STRAP + UP - 1:
		w.step()
		if w.tick >= int(S.t0) + LOWER and (Vector2(e.pos).distance_to(foot) > 0.01 or Vector2(e.wnd_pos).distance_to(foot) > 0.01):
			bad.append("t%d pos %s wnd %s" % [w.tick - int(S.t0), str(e.pos), str(e.wnd_pos)])
	check_eq(bad.slice(0, 4), [], "strap and up: on the foot every tick")
	var t1 := w.tick
	while H.ward_of(e) in ["pad", "air"] and w.tick - t1 < 120 * SimWorld.TICK_RATE:
		w.step()
	check_eq(H.ward_of(e), "triage", "flown in and admitted")


## 10. A downed casualty, Hook ordered away in strap and in up: he stays at the foot (pos and wnd_pos), booking gone.
func test_wounded_cancel_leaves_him_at_the_foot() -> void:
	for at in [LOWER + 10, LOWER + STRAP + 20]:
		var S := _hoisting(_wounded_world())
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		_step_to(w, int(S.t0) + at)
		w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": Vector2(w.entities[S.hk].pos) + Vector2(10, 0)})
		for i in 40:
			w.step()
		check(not e.has("evac_by"), "t+%d: off the litter" % at)
		check(Vector2(e.pos).distance_to(S.foot) < 0.01, "t+%d: on the ground at the foot (%s)" % [at, str(e.pos)])
		check(Vector2(e.wnd_pos).distance_to(S.foot) < 0.01, "t+%d: pinned at the foot (wnd_pos %s)" % [at, str(e.wnd_pos)])
		check_eq(H.ward_of(e), "", "t+%d: booking cancelled" % at)


## 11. A move order in up and in the stow: up cancels (he is at the foot, booking gone); in the stow he is aboard, so
## the lift goes on and he is admitted.
func test_cancel_in_up_and_stow() -> void:
	for at in [LOWER + STRAP + 20, LOWER + STRAP + UP + 5]:
		var S := _hoisting(_hook_world())
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		_step_to(w, int(S.t0) + at)
		w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": Vector2(w.entities[S.hk].pos) + Vector2(8, 0)})
		for i in 30:
			w.step()
		check(not w.entities[S.hk].has("hk12"), "t+%d: hoist over" % at)
		check(not (w.sys_state[H.KEY].get("hk", []) as Array).has(S.hk), "t+%d: off the hoist list" % at)
		if at < LOWER + STRAP + UP:
			check(not e.has("evac_by") and Vector2(e.pos).distance_to(S.foot) < 0.01, "up: back on the ground at the foot")
			check_eq(H.ward_of(e), "", "up: booking cancelled")
		else:
			var t1 := w.tick
			while H.ward_of(e) in ["pad", "air"] and w.tick - t1 < 120 * SimWorld.TICK_RATE:
				w.step()
			check_eq(H.ward_of(e), "triage", "stow: the lift goes on, admitted")


## 12. The Hook lost in each phase: off the hoist list at once, no hoist state left on it; in lower he never left the
## ground, in strap and up he falls at the foot (a downed soldier too), in the stow he is where the Hook fell; he waits
## for the next lift (ward pad) and nobody is lost.
func test_hook_lost_in_every_phase() -> void:
	var cases := [[10, false], [LOWER + 10, false], [LOWER + STRAP + 20, true], [LOWER + STRAP + UP + 5, false]]
	for c in cases:
		var at: int = c[0]
		var S := _hoisting(_wounded_world() if c[1] else _hook_world())
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		var hk: int = S.hk
		_step_to(w, int(S.t0) + at)
		var spot: Vector2 = Vector2(e.pos) if at < LOWER else (S.foot if at < LOWER + STRAP + UP else Vector2(w.entities[hk].pos))
		w.entities[hk].hp = 0.0
		w.step()
		check(not (w.sys_state[H.KEY].get("hk", []) as Array).has(hk), "t+%d: off the hoist list at once" % at)
		check(not w.entities.has(hk) or not w.entities[hk].has("hk12"), "t+%d: no hoist state on the lost Hook" % at)
		for i in 30:
			w.step()
		check(not e.has("evac_by"), "t+%d: not aboard the lost Hook" % at)
		check(Vector2(e.pos).distance_to(spot) < 0.01, "t+%d: on the ground at %s (is %s)" % [at, str(spot), str(e.pos)])
		check(w.entities.has(int(e.id)) and float(e.hp) > 0.0, "t+%d: not lost" % at)
		check_eq(H.ward_of(e), "pad", "t+%d: waiting for the next lift" % at)


## 13. The hover pin: a Hook pushed off its hover point (or turned) mid-hoist is put back on the next tick.
func test_hover_pin() -> void:
	var S := _hoisting(_hook_world())
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var h: Dictionary = w.entities[S.hk]
	_step_to(w, int(S.t0) + LOWER + 10)
	var at: Vector2 = h.hk12.at
	var f := float(h.hk12.f)
	HS.set_pos(w, int(S.hk), at + Vector2(0.4, -0.3))
	h.facing = f + 0.5
	w.step()
	check(Vector2(h.pos) == at, "back on the hover point")
	check(float(h.facing) == f, "back on the hover facing")


## 14. Strapped in on the foot: a casualty a little off the foot at the hoist start (within walk_r) is on the foot on the
## tick the strap begins (not a tick later).
func test_strap_puts_him_on_the_foot() -> void:
	var S := _hoisting(_hook_world())
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	var p: Vector2 = Vector2(e.pos) + Vector2(0.25, 0.15)
	HS.set_pos(w, int(e.id), p)
	e.order = {"type": "hold", "target": p}
	_step_to(w, int(S.t0) + LOWER - 1)
	check(Vector2(e.pos).distance_to(p) < 0.01, "still where he lies at the end of lower")
	w.step()
	check_eq(String(w.entities[S.hk].hk12.ph), "strap", "strap began")
	check(Vector2(e.pos).distance_to(S.foot) < 0.01, "on the foot on the strap's first tick")


## 15. The foot is the right-door hoist arm end of the model (HOOK12_FOOT, metres, 4 m a tile; model +y = sim -v side).
func test_foot_is_the_model_hoist_arm() -> void:
	var mf: Vector2 = load("res://tools/art/g12_roster_models_veh.gd").HOOK12_FOOT
	var r: Vector2 = H.hoist_foot(Vector2(40.0, 40.0), 0.0) - Vector2(40.0, 40.0)
	check(r.distance_to(Vector2(mf.x, mf.y) / 4.0) < 0.001, "facing 0: foot %s = model %s / 4" % [str(r), str(mf)])


## 16. He walks off during lower: the hoist stops at once, he is never pulled back (no jump), the booking stays and the
## Hook hovers over him again and lifts him.
func test_walk_off_in_lower_rehovers() -> void:
	var S := _hoisting(_hook_world())
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	_step_to(w, int(S.t0) + 2)
	check(w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [int(e.id)], "target": Vector2(e.pos) + Vector2(-6.0, 0.0)}).ok, "move order to him")
	var prev: Vector2 = e.pos
	var jump := 0.0
	var stopped := -1
	for i in 60 * SimWorld.TICK_RATE:
		var ground := not e.has("evac_by")   # on his own feet before this tick (the ride and the admission are not jumps)
		w.step()
		if ground:
			jump = maxf(jump, Vector2(e.pos).distance_to(prev))
		prev = e.pos
		if stopped < 0 and not w.entities[S.hk].has("hk12"):
			stopped = w.tick - int(S.t0)
		if not (H.ward_of(e) in ["pad", "air"]):
			break
	check(stopped >= 0 and stopped < LOWER, "the hoist stopped in lower (t+%d)" % stopped)
	check(jump < 0.6, "never pulled back: largest step on the ground or into the litter %.2f tiles" % jump)
	check_eq(H.ward_of(e), "triage", "lifted from where he went and admitted")


## 17. Admitted another way during the lift (a G5 delivery into the hospital): the Hook's booking ends, the Hook is
## free, he is never flagged aboard the Hook while a patient.
func test_admitted_during_the_lift_ends_the_booking() -> void:
	var S := _hoisting(_hook_world())
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	_step_to(w, int(S.t0) + 10)
	check(H.admit(w, e), "admitted by another route")
	var bad := []
	for i in 200:
		w.step()
		if int(e.get("evac_by", -1)) == int(S.hk):
			bad.append(w.tick)
	check_eq(bad.slice(0, 3), [], "never aboard the Hook while a patient")
	check(not (w.sys_state[H.KEY].mq as Dictionary).has(str(int(e.id))), "booking gone")
	check(not w.entities[S.hk].has("hk12") and not w.entities[S.hk].has("h71mv"), "Hook free")
	check(not (H.ward_of(e) in ["", "pad", "air"]), "still a patient (%s)" % H.ward_of(e))
