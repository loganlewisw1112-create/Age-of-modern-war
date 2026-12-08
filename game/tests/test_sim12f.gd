extends "res://tests/test_base.gd"
## G12 close-out sim fixes (lane sim12f), all with Land use on:
##   a destroyed farm sends FarmWorkerOut (cause "destroyed") for each worker inside or on the way;
##   the Human A computer player counts the food its farms will make before it builds another farm;
##   bridge repair also costs timber, the building share of its salvage. With Land use off it costs what it did.

const F12 = preload("res://sim/systems/farm12.gd")
const L = preload("res://sim/systems/land12.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Repair = preload("res://sim/systems/repair.gd")
const T := 20


func _match(land := true) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = "human_a"
	c.sides[0].credits = 20000
	c.sides[1].ai = false
	c.land = land
	return SimWorld.new_match(c)


func _steps(w: SimWorld, n: int, log: Array = []) -> void:
	for i in n:
		w.step()
		for ev in w.events:
			log.append(ev)


func _site(w: SimWorld, n: int) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var c0 := Vector2i(hq.cell) + Vector2i(int(hq.size) / 2, int(hq.size) / 2)
	for r in range(5, 24):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if L.ground_free(w, o - Vector2i(1, 1), n + 2):
					return o
	return Vector2i(-1, -1)


func _farm(w: SimWorld, def: String, built := true) -> int:
	var bid := w.spawn_building(def, 0, _site(w, int(Content.building(def).size)), built)
	_steps(w, T + 2)
	return bid


func _crews(w: SimWorld, bid: int, n: int, off := Vector2(-1.5, 0.5)) -> Array:
	var b: Dictionary = w.entities[bid]
	var out: Array = []
	for i in n:
		out.append(w.spawn_unit("engineer", 0, Vector2(b.cell) + off + Vector2(0, float(i % 4))))
	out.sort()
	return out


func _assign(w: SimWorld, bid: int, ids: Array) -> void:
	var cmd := {"type": "assign12", "issuer": 0, "unit_ids": ids, "building_id": bid}
	check_eq(w.preview_command(cmd), "", "assign accepted")
	w.submit(cmd)
	w.step()


func _outs(log: Array, bid: int, cause: String) -> Array:
	var out: Array = []
	for ev in log:
		if String(ev.type) == "FarmWorkerOut" and int(ev.building) == bid and String(ev.cause) == cause:
			out.append(ev)
	return out


# ---------------------------------------------------------------- 1. a destroyed farm says who came out
func test_destroyed_farm_sends_worker_out() -> void:
	var w := _match()
	_steps(w, 2)
	var bid := _farm(w, "a_greenhouse")
	var ids := _crews(w, bid, 3)
	_assign(w, bid, ids)
	_steps(w, T * 8)
	if not check_eq(F12.farm(w, bid).workers, 3, "three workers inside"):
		return
	# a fourth on its way from far off when the farm falls
	var far := _crews(w, bid, 1, Vector2(-14.5, 0.5))
	_assign(w, bid, far)
	check_eq(F12.farm(w, bid).walking, far, "the fourth is walking there")
	var log: Array = []
	w.destroy(bid, "test")
	_steps(w, T + 2, log)
	var outs := _outs(log, bid, "destroyed")
	check_eq(outs.size(), 4, "one FarmWorkerOut per worker, the walker too")
	var seen := {}
	for ev in outs:
		seen[int(ev.unit)] = int(ev.slot)
		check(ev.has("unit") and ev.has("building") and ev.has("slot") and ev.has("cause"), "same fields as the normal event")
	for i in ids.size():
		check_eq(seen.get(int(ids[i]), -1), i, "worker %d out of slot %d" % [int(ids[i]), i])
	check_eq(seen.get(int(far[0]), -1), 3, "the walker's slot")
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null:
			check(not e.has("garrisoned_in"), "worker %d is outside" % int(id))
			check_eq(String(e.order.type), "idle", "worker %d is idle" % int(id))
	check(F12.worker_of(w, int(far[0])).is_empty(), "the walker no longer works there")
	_steps(w, T * 2, log)
	check_eq(_outs(log, bid, "destroyed").size(), 4, "sent once only")


# ---------------------------------------------------------------- 2. the computer player counts planned food
func test_planned_rate_counts_crewed_and_going_up() -> void:
	var w := _match()
	_steps(w, 2)
	check_eq(F12.planned_rate(w, 0), 0.0, "no farms, nothing planned")
	var up := _farm(w, "a_greenhouse", false)
	var want_up := F12.food_rate("a_greenhouse") * 6.0 * 0.62
	check(absf(F12.planned_rate(w, 0) - want_up) < 0.01, "a greenhouse going up counts as 2 crews (%.1f a minute)" % want_up)
	w.destroy(up, "test")
	var gh := _farm(w, "a_greenhouse")
	check_eq(F12.planned_rate(w, 0), 0.0, "a built farm with nobody in it counts nothing")
	_assign(w, gh, _crews(w, gh, 3))
	_steps(w, T * 8)
	var want := F12.food_rate("a_greenhouse") * 6.0 * 0.83
	check(absf(F12.planned_rate(w, 0) - want) < 0.01, "three crews in a greenhouse: %.1f a minute" % want)
	var off := _match(false)
	check_eq(F12.planned_rate(off, 0), 0.0, "land use off: nothing")


func _farm_count(w: SimWorld) -> int:
	var n := 0
	for b in w.buildings_of(0):
		if F12.is_farm_building(String(b.def)):
			n += 1
	return n


func test_ai_waits_for_its_crewed_farm() -> void:
	var w := _match()
	_steps(w, 2)
	var gh := _farm(w, "a_greenhouse")
	_assign(w, gh, _crews(w, gh, 2))
	_steps(w, T * 8)
	check_eq(F12.farm(w, gh).made, 0, "no harvest yet")
	var s = Food12._side(w, 0)
	s.food = 100
	s.made = [0, 0, 0, 0, 0, 0]
	s.eaten = [3, 3, 3, 3, 3, 3]
	check(F12._short(w, 0), "food is short by the old count (stock under 150, nothing made yet)")
	w.sys_state.farm12.ai.erase(0)
	F12.ai_step(w, 0)
	_steps(w, T * 3)
	check_eq(_farm_count(w), 1, "the crewed greenhouse covers the meals: no second farm")
	# the side now eats more than the greenhouse will make
	s = Food12._side(w, 0)
	s.food = 100
	s.made = [0, 0, 0, 0, 0, 0]
	s.eaten = [40, 40, 40, 40, 40, 40]
	w.sys_state.farm12.ai.erase(0)
	F12.ai_step(w, 0)
	_steps(w, T * 3)
	check_eq(_farm_count(w), 2, "still short with the greenhouse counted: a second farm")


# ---------------------------------------------------------------- 3. bridge repair costs timber with land use on
func _bridge(w: SimWorld) -> Dictionary:
	for id in w.entities:
		if String(w.entities[id].def) == "bridge_span":
			return w.entities[id]
	return {}


func _journal_sum(w: SimWorld, key: String) -> int:
	var s := 0
	for entry in w.factions[0].journal:
		if String(entry.cause) == "repair":
			s += int(entry.get(key, 0))
	return s


## Ruins the bridge, puts two engineers on it and repairs; returns the RepairBlocked events.
func _repair_bridge(w: SimWorld) -> Array:
	var br := _bridge(w)
	br.state = "ruined"
	var engs := []
	for e in w.units_of(0):
		if e.def == "engineer" and engs.size() < 2:
			e.pos = Vector2(br.pos)
			preload("res://sim/hot_state.gd").touch(w, int(e.id))
			engs.append(int(e.id))
	_steps(w, 8)
	var log: Array = do_cmd(w, 0, {"type": "repair", "unit_ids": engs, "target_id": int(br.id)}).duplicate()
	for i in 700:
		_steps(w, 1, log)
		if String(w.entities[engs[0]].order.type) != "repair":
			break
	var out: Array = []
	for ev in log:
		if String(ev.type) == "RepairBlocked":
			out.append(ev)
	return out


func test_bridge_repair_costs_timber_with_land_use() -> void:
	var w := _match()
	if not check(not _bridge(w).is_empty(), "bridge exists"):
		return
	var salvage := int(Content.building("bridge_span").repair_salvage)
	var frac := float((Content.rules().g12_land.timber as Dictionary).get("building_frac", 0.25))
	var timber := int(round(float(salvage) * frac))
	check_eq(Repair.bridge_cost(w, 0), {"salvage": salvage, "timber": timber}, "the cost: salvage plus the building share in timber")
	w.factions[0].stock.salvage = 5000
	w.factions[0].stock.timber = 5000
	check_eq(_repair_bridge(w).size(), 0, "not blocked")
	check_eq(_journal_sum(w, "salvage"), -salvage, "salvage as before")
	check_eq(_journal_sum(w, "timber"), -timber, "timber: %d" % timber)


func test_bridge_repair_without_timber_is_blocked() -> void:
	var w := _match()
	w.factions[0].stock.salvage = 5000
	w.factions[0].stock.timber = 0
	var blocked := _repair_bridge(w)
	check_eq(blocked.size(), 2, "the repair stops for both engineers")
	for ev in blocked:
		check_eq(String(ev.reason), "Not enough timber to continue repairs.", "the reason names timber")
	check_eq(_journal_sum(w, "salvage"), 0, "nothing paid: salvage and timber go together")
	check_eq(String(_bridge(w).state), "ruined", "still ruined")


func test_bridge_repair_land_off_unchanged() -> void:
	var w := _match(false)
	var salvage := int(Content.building("bridge_span").repair_salvage)
	check_eq(Repair.bridge_cost(w, 0), {"salvage": salvage}, "salvage only")
	w.factions[0].stock.salvage = 5000
	_repair_bridge(w)
	check_eq(_journal_sum(w, "salvage"), -salvage, "the same salvage")
	check_eq(_journal_sum(w, "timber"), 0, "no timber")


# ---------------------------------------------------------------- 4. fix round (rt12a)
const Tac = preload("res://sim/ai/ai_tactics.gd")
const AiCtl = preload("res://sim/ai/ai_controller.gd")
const Bridges = preload("res://sim/systems/bridges.gd")


func _speed(def_id: String, n: int) -> float:
	var sp: Array = F12.brule(def_id).get("speed", [1.0])
	return float(sp[mini(n, sp.size()) - 1])


## Steps until the farm's copy of who is inside (rec.ws) has just been refreshed, so the next refresh is a second away.
func _just_refreshed(w: SimWorld, bid: int) -> bool:
	var old = w.sys_state.farm12.farms[bid].ws
	for i in T + 2:
		w.step()
		if not is_same(w.sys_state.farm12.farms[bid].ws, old):
			return true
	return false


func test_destroyed_farm_walker_stops() -> void:
	var w := _match()
	_steps(w, 2)
	var bid := _farm(w, "a_greenhouse")
	var far := _crews(w, bid, 1, Vector2(-14.5, 0.5))
	_assign(w, bid, far)
	_steps(w, 4)
	var u: Dictionary = w.entities[int(far[0])]
	check_eq(F12.farm(w, bid).walking, far, "the worker is walking to the farm")
	check_eq(String(u.order.type), "move", "the worker has a move order to the farm")
	w.destroy(bid, "test")
	_steps(w, 2)
	check_eq(String(u.order.type), "idle", "the walker's order is idle once the farm is gone")
	var at := Vector2(u.pos)
	_steps(w, 60)
	check(Vector2(u.pos).distance_to(at) < 0.001, "the walker stands still for 60 ticks (moved %.2f tiles)" % Vector2(u.pos).distance_to(at))
	check_eq(String(u.order.type), "idle", "still idle after 60 ticks")


func test_destroyed_farm_causes() -> void:
	var w := _match()
	_steps(w, 2)
	var bid := _farm(w, "a_greenhouse")
	var ids := _crews(w, bid, 3)
	_assign(w, bid, ids)
	_steps(w, T * 8)
	if not check_eq(F12.farm(w, bid).workers, 3, "three workers inside"):
		return
	if not check(_just_refreshed(w, bid), "the farm refreshes who is inside once a second"):
		return
	var leaver := int(ids[0])
	var dead := int(ids[1])
	var stay := int(ids[2])
	var log: Array = []
	# the first walks out on his own move order, the second dies, both before the next refresh
	var e0: Dictionary = w.entities[leaver]
	var to := Vector2(e0.pos) + Vector2(-6, 0)
	var ev0 := do_cmd(w, 0, {"type": "move", "unit_ids": [leaver], "target": to})
	log.append_array(ev0)
	check(not e0.has("garrisoned_in"), "the first worker is out on his own order")
	w.destroy(dead, "test")
	check(not w.entities.has(dead), "the second worker is dead")
	w.destroy(bid, "test")
	_steps(w, 3, log)
	var all_out: Array = []
	for ev in log:
		if String(ev.type) == "FarmWorkerOut" and int(ev.building) == bid:
			all_out.append(ev)
	var by_unit := {}
	for ev in all_out:
		if not by_unit.has(int(ev.unit)):
			by_unit[int(ev.unit)] = []
		by_unit[int(ev.unit)].append(String(ev.cause))
	check_eq(by_unit.get(leaver, []), ["left"], "the worker who walked out on his own order: one event, cause left")
	check_eq(by_unit.get(dead, []), [], "the worker who died: no event")
	check_eq(by_unit.get(stay, []), ["destroyed"], "the worker the garrison put out: one event, cause destroyed")
	_steps(w, T * 2, log)
	check_eq(_outs(log, bid, "destroyed").size(), 1, "destroyed sent once only")


func test_planned_rate_counts_walking_and_sent() -> void:
	var w := _match()
	_steps(w, 2)
	var gh := _farm(w, "a_greenhouse")
	check_eq(F12.planned_rate(w, 0), 0.0, "an empty greenhouse plans nothing")
	var per := F12.food_rate("a_greenhouse") * 6.0
	# sent this step: the sent argument
	check(absf(F12.planned_rate(w, 0, {gh: 2}) - per * _speed("a_greenhouse", 2)) < 0.01, "two crews sent this step count as two")
	check(absf(F12.planned_rate(w, 0, {gh: 1}) - per * _speed("a_greenhouse", 1)) < 0.01, "one crew sent this step counts as one")
	# walking: right after an assign12 order, from far off
	var far := _crews(w, gh, 2, Vector2(-14.5, 0.5))
	_assign(w, gh, far)
	if not check_eq(F12.farm(w, gh).walking, far, "two crews walking there"):
		return
	check_eq(F12.farm(w, gh).workers, 0, "nobody inside yet")
	check(absf(F12.planned_rate(w, 0) - per * _speed("a_greenhouse", 2)) < 0.01, "two crews walking there count as two (%.2f)" % F12.planned_rate(w, 0))
	check(absf(F12.planned_rate(w, 0, {gh: 1}) - per * _speed("a_greenhouse", 3)) < 0.01, "two walking plus one sent count as three")


func _match_env(season: String) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = "human_a"
	c.sides[0].credits = 20000
	c.sides[1].ai = false
	c.land = true
	c.env = {"season": season}
	return SimWorld.new_match(c)


## planned_rate of one crewed farm of def_id (two crews inside) in a match of that season.
func _crewed_rate(season: String, def_id: String) -> float:
	var w := _match_env(season)
	check_eq(String(w.sys_state.get("env12", {}).get("season", "")), season, "%s match: the season is set" % season)
	_steps(w, 2)
	var bid := _farm(w, def_id)
	_assign(w, bid, _crews(w, bid, 2))
	_steps(w, T * 8)
	check_eq(F12.farm(w, bid).workers, 2, "%s %s: two crews inside" % [season, def_id])
	return F12.planned_rate(w, 0)


func test_planned_rate_season() -> void:
	var ff_summer := _crewed_rate("summer", "a_field_farm")
	var ff_winter := _crewed_rate("winter", "a_field_farm")
	check(ff_summer > 0.0, "summer: a crewed Field Farm plans food (%.2f)" % ff_summer)
	check_eq(ff_winter, 0.0, "winter: a crewed Field Farm plans nothing")
	var gh_summer := _crewed_rate("summer", "a_greenhouse")
	var gh_winter := _crewed_rate("winter", "a_greenhouse")
	check(gh_summer > 0.0, "summer: a crewed Greenhouse plans food (%.2f)" % gh_summer)
	check(absf(gh_winter - gh_summer * 0.8) < 0.01, "winter: the Greenhouse plans 0.8 of summer (%.2f vs %.2f)" % [gh_winter, gh_summer])


## A short Human A side runs the farm AI once; returns the farm defs it now has (built or ordered).
func _ai_farm_defs(season: String) -> Array:
	var w := _match_env(season)
	_steps(w, 2)
	w.factions[0].stock.timber = 5000
	var s = Food12._side(w, 0)
	s.food = 100
	s.made = [0, 0, 0, 0, 0, 0]
	s.eaten = [3, 3, 3, 3, 3, 3]
	check(F12._short(w, 0), "%s: food is short" % season)
	w.sys_state.farm12.ai.erase(0)
	F12.ai_step(w, 0)
	_steps(w, T * 3)
	var out: Array = []
	for b in w.buildings_of(0):
		if F12.is_farm_building(String(b.def)):
			out.append(String(b.def))
	return out


func test_ai_farm_season() -> void:
	check_eq(_ai_farm_defs("summer"), ["a_field_farm"], "summer: the computer player orders a Field Farm first")
	check_eq(_ai_farm_defs("winter"), ["a_greenhouse"], "winter: no Field Farm, a Greenhouse instead")


# ---------------------------------------------------------------- 5. the computer player's bridge crew waits for timber
func _ai_bridge_world(faction: String, land: bool) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 1
	c.ai_difficulty = "normal"
	c.sides[0].ai = true
	c.sides[0].faction = faction
	c.sides[1].ai = false
	c.land = land
	var w := SimWorld.new_match(c)
	for id in w.entities:
		if String(w.entities[id].kind) == "structure":
			Bridges.on_destroyed(w, w.entities[id], -1)
			break
	var st: Dictionary = w.ai_state[0]
	st.route = 0
	# what the computer player knows once its scout has seen the ruin (test_ai.gd test_g2_ruined_bridge_reroute_and_repair)
	st.g2.bridge_ruined = true
	st.g2.reroute = 1
	if String(st.get("objective", "")) == "defend":
		st.objective = "attack"
	# enough builders: at least 5 workers, all idle
	var ctx: Dictionary = AiCtl._context(w, 0, st)
	if not (ctx.builders as Array).is_empty():
		var def_id := String(ctx.builders[0].def)
		var hq: Dictionary = w.buildings_of(0)[0]
		for i in 5:
			w.spawn_unit(def_id, 0, Vector2(hq.cell) + Vector2(-1.5, 0.5 + float(i)))
	w.factions[0].stock.salvage = 3000
	return w


## Runs the bridge part of one think with timber t; true when the repair crew was sent.
func _bridge_sent(w: SimWorld, t: int) -> bool:
	var st: Dictionary = w.ai_state[0]
	w.factions[0].stock.timber = t
	st.g2.bridge_crew = []
	st.last_command = ""
	var ctx: Dictionary = AiCtl._context(w, 0, st)
	check((ctx.engineers as Array).size() >= 5, "at least 5 workers (%d)" % (ctx.engineers as Array).size())
	Tac.manage_bridge(w, 0, st, ctx)
	check(bool(st.g2.bridge_ruined), "the computer player knows the bridge is ruined")
	var sent := not (st.g2.bridge_crew as Array).is_empty()
	if sent:
		check(String(st.last_command).contains("[bridge_"), "an order went to the crew (%s)" % String(st.last_command))
	else:
		check(not String(st.last_command).contains("[bridge_"), "no order went out")
	return sent


func test_ai_bridge_crew_waits_for_timber() -> void:
	var w := _ai_bridge_world("human_a", true)
	var need := int(Repair.bridge_cost(w, 0).get("timber", 0))
	check_eq(need, 75, "the bridge needs 75 timber with land use on")
	check(not _bridge_sent(w, 0), "no timber: no repair crew")
	check(not _bridge_sent(w, need - 1), "%d timber: no repair crew" % (need - 1))
	check(_bridge_sent(w, need), "%d timber: the repair crew goes" % need)


func test_ai_bridge_crew_no_timber_needed() -> void:
	var m := _ai_bridge_world("machine", true)
	check(not Repair.bridge_cost(m, 0).has("timber"), "Machine: no timber in the bridge cost")
	check(_bridge_sent(m, 0), "Machine with land use on: the crew goes with no timber")
	var off := _ai_bridge_world("human_a", false)
	check(not Repair.bridge_cost(off, 0).has("timber"), "land use off: no timber in the bridge cost")
	check(_bridge_sent(off, 0), "Human A with land use off: the crew goes with no timber")
