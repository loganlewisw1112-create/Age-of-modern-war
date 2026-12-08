extends "res://tests/test_base.gd"
## G12 last fixes (wave12): computer mission parties do not walk blind into the enemy base.
## Side 1 is the computer, side 0 the player. Special operations on.

const Tac = preload("res://sim/ai/tactical12.gd")
const OpsAI = preload("res://sim/ai/ops_ai12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const T := 20


func _match() -> SimWorld:
	var c := SimWorld.default_config()
	c.ops = true
	return SimWorld.new_match(c)


## The side saw this building a minute ago (its intel memory), and has not looked since.
func _remember(w: SimWorld, fid: int, id: int) -> void:
	var b: Dictionary = w.entities[id]
	w.memory[fid][id] = {"def": String(b.def), "kind": "building", "owner": int(b.owner), "pos": b.pos, "tick": w.tick - 60 * T}


## The side knows where the enemy barracks is (seen once) but is not looking at it now: no party goes. Once a scout
## watches it and finds it clear, the sabotage party goes. In real matches the blind party (73-83 s, 85 tiles into
## the enemy base) died every time.
func test_no_building_job_without_a_fresh_look() -> void:
	var w := _match()
	w.factions[1].credits = 8000
	var hq0: Dictionary = w.buildings_of(0)[0]
	var plant := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(int(hq0.size) + 3, 0), true)
	_remember(w, 1, plant)
	for id in w.entities.keys():
		if int(w.entities[id].owner) == 1 and String(w.entities[id].kind) == "unit":
			w.entities.erase(id)   # no eyes of its own: the side's start scout would look at the base
	var rally := Vector2(w.ai_state[1].rally)
	for i in 12:
		w.spawn_unit("rifleman", 1, rally + Vector2(float(i % 4) * 1.1, float(i / 4) * 1.1))
	var blind := 0
	for i in 20 * T:
		w.step()
		for ev in w.events:
			if String(ev.type) == "OpsStarted" and int(ev.owner) == 1 and String(ev.kind) != "recon":
				blind += 1
	check_eq(blind, 0, "no sabotage or raid party to a place it is not looking at")
	var post: Vector2 = (w.entities[plant].pos as Vector2) + Vector2(5, 3)
	var scout := w.spawn_unit("recon", 1, post)
	w.entities[scout].max_hp = 1.0e6
	w.entities[scout].hp = 1.0e6
	var sab := 0
	for i in 90 * T:
		w.entities[scout].pos = post   # the scout keeps watch on the barracks
		w.entities[scout].order = {"type": "idle"}
		w.step()
		for ev in w.events:
			if String(ev.type) == "OpsStarted" and int(ev.owner) == 1 and String(ev.kind) == "sabotage":
				sab += 1
		if sab > 0:
			break
	check(sab >= 1, "with the barracks in sight and clear, the sabotage party goes")


## A watched target with enemy troops round it is not clear.
func test_guarded_target_is_not_clear() -> void:
	var w := _match()
	var hq0: Dictionary = w.buildings_of(0)[0]
	var plant := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(int(hq0.size) + 3, 0), true)
	var p: Vector2 = w.entities[plant].pos
	var scout := w.spawn_unit("recon", 1, p + Vector2(5, 3))
	w.entities[scout].max_hp = 1.0e6
	w.entities[scout].hp = 1.0e6
	SimWorld.Fog.recompute(w, 0)   # the scout looks (no AI step: nothing moves it off)
	SimWorld.Fog.recompute(w, 1)
	var st: Dictionary = w.sys_state.tac12
	var cmd := {"type": "ops12_start", "kind": "sabotage", "target_id": plant}
	var before := OpsAI._clear(w, st, 1, cmd)
	for i in 4:
		w.spawn_unit("rifleman", 0, p + Vector2(2.0 + float(i), -2.0))
	SimWorld.Fog.recompute(w, 0)
	SimWorld.Fog.recompute(w, 1)
	check(before, "watched and empty: clear")
	check(not OpsAI._clear(w, st, 1, cmd), "four enemy riflemen by it: not clear")


## The reconnaissance point is moved back until the walk there keeps out of reach of every gun the side knows,
## the guns by the point itself included (recon parties died to wall towers next to their point).
func test_recon_point_keeps_out_of_gun_reach() -> void:
	var w := _match()
	var hq0: Dictionary = w.buildings_of(0)[0]
	var tower := w.spawn_building("guard_tower", 0, Vector2i(hq0.cell) + Vector2i(0, int(hq0.size) + 3), true)
	_remember(w, 1, tower)
	var home: Vector2 = Vector2(w.factions[1].spawn)
	var tp: Vector2 = w.entities[tower].pos
	var aim := tp + (home - tp).normalized() * 3.0
	var p := OpsAI._safe_point(w, 1, home, aim)
	check(p.x >= 0.0, "a point is found")
	var ab := p - home
	var t := clampf((tp - home).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	var d := tp.distance_to(home + ab * t)
	check(d > OpsAI.GUN_R, "the walk keeps %.1f tiles from the tower (more than %.0f)" % [d, OpsAI.GUN_R])
	check(p.distance_to(aim) < 20.0, "and still looks at the place (%.1f tiles off)" % p.distance_to(aim))


## With a wave, a building job goes for a building by the fight the wave is in, not one across the enemy base.
func test_escort_job_picks_a_building_by_the_wave() -> void:
	var w := _match()
	var hq0: Dictionary = w.buildings_of(0)[0]
	var near_b := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(int(hq0.size) + 3, 0), true)
	var far_b := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(-int(hq0.size) - 12, -14), true)
	_remember(w, 1, near_b)
	_remember(w, 1, far_b)
	var wave_c: Vector2 = (w.entities[near_b].pos as Vector2) + Vector2(4, 4)
	var from := wave_c + Vector2(6, 6)
	var t := OpsAI._target_from(w, 1, "sabotage", from, true, wave_c)
	check_eq(t, near_b, "the barracks by the wave")
	var far_c: Vector2 = (w.entities[far_b].pos as Vector2) + Vector2(3, 0)
	check_eq(OpsAI._target_from(w, 1, "sabotage", far_c + Vector2(5, 5), true, far_c), far_b, "and the other when the wave is there")


# ---------------------------------------------------------------- wavefix12: escort life cycle, recon point, walk

const Movement = preload("res://sim/systems/movement.gd")


## A match where side 1 has no soldiers at home and a wave of n riflemen out at mid-map, attacking side 0's start.
func _wave_match(n: int) -> Array:
	var w := _match()
	w.factions[1].credits = 8000
	for id in w.entities.keys():
		if int(w.entities[id].owner) == 1 and String(w.entities[id].kind) == "unit":
			w.entities.erase(id)
	var ai: Dictionary = w.ai_state[1]
	var tgt := Vector2(w.factions[0].spawn)
	var mid := (Vector2(w.factions[1].spawn) + tgt) * 0.5
	ai.objective = "attack"
	ai.attack_target = tgt
	var wave: Array = []
	for i in n:
		wave.append(w.spawn_unit("rifleman", 1, mid + Vector2(float(i % 4) * 1.1, float(i / 4) * 1.1)))
	ai.attack_group = wave
	ai.launch_size = n
	return [w, wave]


## A remembered enemy building that has no entity behind it (only the side's memory of it counts here).
func _fake_seen(w: SimWorld, fid: int, id: int, def: String, pos: Vector2) -> void:
	w.memory[fid][id] = {"def": def, "kind": "building", "owner": 0, "pos": pos, "tick": w.tick}


## A command of this type for this unit is waiting to be applied (the computer's orders go through w.submit).
func _sent(w: SimWorld, type: String, id: int) -> bool:
	for c in w.pending:
		if String(c.get("type", "")) == type and (c.get("unit_ids", []) as Array).has(id):
			return true
	return false


func _hold_of(st: Dictionary, id: int) -> String:
	var h = st.hold.get(int(id))
	return String(h[1]) if h is Array else ""


## At a launch the escort is told off from the rear of a wave of 10 or more and held as "escort"; the wave is that
## much smaller. A wave under 10 gives nobody, and with nobody at home no escort forms.
func test_escort_forms_from_a_big_wave_only() -> void:
	var r := _wave_match(12)
	var w: SimWorld = r[0]
	var st: Dictionary = w.sys_state.tac12
	var ai: Dictionary = w.ai_state[1]
	var me := OpsAI._side(st, 1)
	OpsAI._form_escort(w, st, 1, me, ai, w.units_of(1))
	if not check(me.has("esc"), "an escort forms from a wave of 12"):
		return
	var ids: Array = me.esc.ids
	check_eq(ids.size(), int(OpsAI.PARTY[String(me.esc.kind)]), "a full party (%s)" % String(me.esc.kind))
	var held := 0
	for id in ids:
		if _hold_of(st, int(id)) == "escort":
			held += 1
		check(not (ai.attack_group as Array).has(int(id)), "member %d left the wave" % int(id))
	check_eq(held, ids.size(), "every member is held as escort")
	check_eq((ai.attack_group as Array).size(), 12 - ids.size(), "the wave is that much smaller")
	check_eq(int(ai.launch_size), 12 - ids.size(), "and so is its launch size")
	var r2 := _wave_match(6)
	var w2: SimWorld = r2[0]
	var st2: Dictionary = w2.sys_state.tac12
	var me2 := OpsAI._side(st2, 1)
	OpsAI._form_escort(w2, st2, 1, me2, w2.ai_state[1], w2.units_of(1))
	check(not me2.has("esc"), "a wave of 6 gives no one, so no escort")
	check_eq((w2.ai_state[1].attack_group as Array).size(), 6, "the small wave keeps all its soldiers")


## A wave called home takes the escort home: every hold is let go. The same after ESC_MAX_SECS out.
func test_escort_goes_home_and_lets_go() -> void:
	for why in ["recall", "timeout"]:
		var r := _wave_match(12)
		var w: SimWorld = r[0]
		var st: Dictionary = w.sys_state.tac12
		var ai: Dictionary = w.ai_state[1]
		var me := OpsAI._side(st, 1)
		OpsAI._form_escort(w, st, 1, me, ai, w.units_of(1))
		if not check(me.has("esc"), "%s: an escort forms" % why):
			continue
		var ids: Array = (me.esc.ids as Array).duplicate()
		if why == "recall":
			ai.objective = "defend"
		else:
			me.esc.t0 = w.tick - (OpsAI.ESC_MAX_SECS + 1) * T
		OpsAI._escort(w, st, 1, me, ai)
		check(not me.has("esc"), "%s: the escort is over" % why)
		for id in ids:
			check_eq(_hold_of(st, int(id)), "", "%s: member %d is let go" % [why, int(id)])
			check(_sent(w, "move", int(id)), "%s: member %d is sent home" % [why, int(id)])
		check(not _sent(w, "ops12_start", int(ids[0])), "%s: no mission started" % why)


## The review's leak: the escort starts its job while one member lies wounded. The fit two go on the mission; the
## wounded one is let go (it used to keep its "escort" hold for good, and the army module skips held soldiers).
func test_mission_start_lets_go_of_a_wounded_member() -> void:
	var w := _match()
	for i in 3:
		w.step()
	var st: Dictionary = w.sys_state.tac12
	w.factions[1].credits = 8000
	var tgt := Vector2(w.factions[0].spawn)
	var ai: Dictionary = w.ai_state[1]
	ai.objective = "attack"
	ai.attack_target = tgt
	var wave: Array = []
	for i in 6:
		wave.append(w.spawn_unit("rifleman", 1, tgt + Vector2(10 + i, 6)))
	ai.attack_group = wave
	var esc: Array = []
	for i in 3:
		esc.append(w.spawn_unit("rifleman", 1, tgt + Vector2(14 + i, 10)))
	w.entities[esc[2]].wounded = true
	var me := OpsAI._side(st, 1)
	me.seen = int(ai.get("launches", 0))
	me.esc = {"ids": esc.duplicate(), "kind": OpsAI.LOOK, "t0": w.tick, "next": 0}
	for id in esc:
		st.hold[int(id)] = [1, "escort"]
	OpsAI._escort(w, st, 1, me, ai)
	check(not me.has("esc"), "the escort's job started")
	check(_sent(w, "ops12_start", esc[0]) and _sent(w, "ops12_start", esc[1]), "the fit two are sent on the mission")
	check(not _sent(w, "ops12_start", esc[2]), "the wounded one is not")
	check_eq(_hold_of(st, esc[0]), "mission", "fit member 1 is on the mission")
	check_eq(_hold_of(st, esc[1]), "mission", "fit member 2 is on the mission")
	check_eq(_hold_of(st, esc[2]), "", "the wounded member is let go")
	var left := 0
	for id in st.hold:
		if st.hold[id] is Array and String(st.hold[id][1]) == "escort":
			left += 1
	check_eq(left, 0, "no escort hold is left anywhere")


## A sabotage target whose walk from home passes a tower the side remembers is left out; without the tower it is
## the one chosen.
func test_target_behind_a_known_tower_is_skipped() -> void:
	var w := _match()
	var home := Vector2(w.factions[1].spawn)
	var bp := Vector2(w.factions[0].spawn)
	_fake_seen(w, 1, 900001, "barracks", bp)
	_fake_seen(w, 1, 900002, "guard_tower", (home + bp) * 0.5)
	check_eq(OpsAI._target_from(w, 1, "sabotage", home, false), -1, "the barracks behind the tower is left out")
	w.memory[1].erase(900002)
	check_eq(OpsAI._target_from(w, 1, "sabotage", home, false), 900001, "with no tower on the way it is chosen")


## The recon point is never backed off to beside the party: at least half the way and at least twice the recon
## reach from where it starts, else no point at all.
func test_recon_point_keeps_a_minimum_distance() -> void:
	var w := _match()
	var a := Vector2(float(int(w.map.w) / 2) + 0.5, float(int(w.map.h) / 2) + 0.5)
	var reach := float(Ops12.rules().get(OpsAI.LOOK, {}).get("reach", 7.0))
	check_eq(OpsAI._safe_point(w, 1, a, a + Vector2(5, 0)), Vector2(-1, -1), "aim 5 tiles off: no point")
	var p := OpsAI._safe_point(w, 1, a, a + Vector2(18, 0))
	check(p.distance_to(a + Vector2(18, 0)) < 0.01, "aim 18 tiles off, no guns: the aim itself")
	# a remembered tower 2 tiles off the line, 20 tiles out: every point the walk to which keeps out of its reach
	# is under 15 tiles (half of 30) from the start
	_fake_seen(w, 1, 900003, "guard_tower", a + Vector2(20, 2))
	check_eq(OpsAI._safe_point(w, 1, a, a + Vector2(30, 0)), Vector2(-1, -1), "only points too near the start are safe: no point")
	w.memory[1].erase(900003)
	_fake_seen(w, 1, 900004, "guard_tower", a + Vector2(26, 6))
	var q := OpsAI._safe_point(w, 1, a, a + Vector2(30, 0))
	check(q.x >= 0.0, "with the tower farther off a point is found")
	check(q.distance_to(a) >= maxf(2.0 * reach, 15.0) - 0.01, "and it is %.1f tiles out (at least %.0f)" % [q.distance_to(a), maxf(2.0 * reach, 15.0)])


## The gun check follows the walk a soldier plans, not the straight line: a chasm across the straight line sends
## the walk round its end, past a remembered tower 24 tiles off the line.
func test_known_guns_checked_along_the_planned_walk() -> void:
	var w := _match()
	var mw := int(w.map.w)
	var mh := int(w.map.h)
	var cx := mw / 2
	var cy := mh / 2
	var t: PackedByteArray = w.map.terrain
	for y in range(0, cy + 21):
		for dx in 3:
			t[y * mw + cx - 1 + dx] = Terrain.CHASM
	w.map.terrain = t
	Movement.on_terrain_changed(w)
	var a := Vector2(cx - 15, cy) + Vector2(0.5, 0.5)
	var b := Vector2(cx + 15, cy) + Vector2(0.5, 0.5)
	_fake_seen(w, 1, 900005, "guard_tower", Vector2(cx, cy + 24) + Vector2(0.5, 0.5))
	var guns := OpsAI._guns(w, 1)
	var walk := OpsAI._walk(w, 1, a, b, "rifleman")
	var low := 0.0
	for q in walk:
		low = maxf(low, (q as Vector2).y)
	check(walk.size() > 2 and low > float(cy + 20), "the walk goes round the chasm's end (%d points, lowest y %.1f)" % [walk.size(), low])
	check(not OpsAI._under_guns(guns, a, b), "the straight line keeps clear of the tower")
	check(OpsAI._walk_under_guns(w, 1, guns, a, b, "rifleman"), "the planned walk passes it")
