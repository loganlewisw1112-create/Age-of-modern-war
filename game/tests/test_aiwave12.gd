extends "res://tests/test_base.gd"
## G12 "Still not done" round (aiwave12): the computer player's waves, missions, research and catalog units, all with
## tactical_ai on (special operations for the missions). Code: sim/ai/strike12.gd (hold_launch), sim/ai/ai_army.gd
## (the launch asks it), sim/ai/tactical12.gd (holds_launch), sim/ai/ai_stage.gd (_catalog), sim/ai/ops_ai12.gd,
## content/g12/roles_g12_catalog.json. Write-up: docs/g12/close12/aiwave12.md.

const Stage = preload("res://sim/ai/ai_stage.gd")
const Strike = preload("res://sim/ai/strike12.gd")
const Tac12 = preload("res://sim/ai/tactical12.gd")
const Ctl = preload("res://sim/ai/ai_controller.gd")
const AiU = preload("res://sim/ai/ai_util.gd")
const AiConstruction = preload("res://sim/systems/construction.gd")
const T := 20


func _match(fa: String, fb: String, tac: bool, seed_value := 1) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = seed_value
	c.map = "river_crossing_s"
	c.sides[0].faction = fa
	c.sides[0].ai = true
	c.sides[1].faction = fb
	c.sides[1].ai = true
	if tac:
		c.tactical_ai = true
	return SimWorld.new_match(c)


func _wave(w: SimWorld, fid: int) -> Dictionary:
	var st: Dictionary = w.sys_state.tac12
	return Strike._wv(st, fid, int(w.ai_state[fid].get("launches", 0)))


## The rule itself: a ready wave waits while an enemy army of 1.5 times its size was seen lately, for at most 180 s.
func test_hold_launch_rule() -> void:
	var w := _match("human_a", "human_b", true)
	w.run_ticks(T)
	var wv := _wave(w, 0)
	wv.seen_n = 20
	wv.seen_t = w.tick
	check(Tac12.holds_launch(w, 0, 10), "20 enemies seen, 10 ready: held")
	check(not Tac12.holds_launch(w, 0, 14), "20 enemies seen, 14 ready: not 1.5 times, goes")
	check(Tac12.holds_launch(w, 0, 10), "held again")
	wv.hold_t = w.tick - Strike.HOLD_MAX_SECS * SimWorld.TICK_RATE
	check(not Tac12.holds_launch(w, 0, 10), "waited the longest wait: goes")
	Tac12.launched(w, 0)
	check(not wv.has("hold_t"), "a launch starts the next wait afresh")
	wv.seen_t = w.tick - (Strike.SEEN_SECS + 1) * SimWorld.TICK_RATE
	check(not Tac12.holds_launch(w, 0, 10), "seen too long ago: goes")
	wv.seen_n = Strike.SEEN_MIN - 1
	wv.seen_t = w.tick
	check(not Tac12.holds_launch(w, 0, 2), "a handful of enemies is not an army")
	# defending the base: the army it saw has come, what it remembers is spent
	wv.seen_n = 20
	Strike._note_seen(w, 0, wv, "defend")
	check(not wv.has("seen_n"), "forgotten while defending")
	var off := _match("human_a", "human_b", false)
	off.run_ticks(T)
	check(not Tac12.holds_launch(off, 0, 1), "tactical_ai off: never held")


## In a match: Human A's first wave is ready at 421 s. Told it has just seen a big enemy army, it stays home while
## Human B's wave goes; without that it goes at the same time (seed 1, before aiwave12 both left at 421 s).
func test_ready_wave_waits_for_a_bigger_enemy_army() -> void:
	var w := _match("human_a", "human_b", true)
	w.run_ticks(8200)
	check_eq(int(w.ai_state[0].get("launches", 0)), 0, "no wave before the grace time")
	var wv := _wave(w, 0)
	wv.seen_n = 60
	wv.seen_t = w.tick
	w.run_ticks(9200 - 8200)
	check_eq(int(w.ai_state[0].get("launches", 0)), 0, "Human A held its wave")
	check(int(w.ai_state[1].get("launches", 0)) >= 1, "Human B launched (%d)" % int(w.ai_state[1].get("launches", 0)))
	check(int(Tac12.stats(w, 0).get("launch_held", 0)) >= 1, "counted as held")


## (aiwave12r) What feeds the hold in a real match: Strike.tick counts the armed enemy units the side sees itself
## (_note_seen). Nothing is set by hand: ten enemy riflemen stand in sight of Human A's base.
func test_strike_tick_notes_the_enemy_army_it_sees() -> void:
	var w := _match("human_a", "human_b", true)
	w.run_ticks(T)
	var at := Vector2(w.factions[0].spawn) + Vector2(4, 4)
	for i in 10:
		w.spawn_unit("rifleman", 1, at + Vector2(float(i % 5) * 1.1, float(i / 5) * 1.1))
	w.run_ticks(T)
	var st: Dictionary = w.sys_state.tac12
	var wv := _wave(w, 0)
	wv.erase("seen_n")
	wv.erase("seen_t")
	w.ai_state[0].objective = "attack"
	var units := []
	for e in w.units_of(0):
		if String(e.kind) == "unit":
			units.append(e)
	Strike.tick(w, st, 0, units)
	check(int(wv.get("seen_n", 0)) >= 10, "it counted the riflemen it sees (%d)" % int(wv.get("seen_n", 0)))
	check_eq(int(wv.get("seen_t", -1)), w.tick, "seen now")
	check(Tac12.holds_launch(w, 0, 4), "a wave of 4 now waits for them")


## Human B and Shadow have catalog roles now: their own stage 8-10 units the computer otherwise never builds, each a
## production item of that faction, allowed at that stage, made in a building the faction has.
func test_human_b_and_shadow_catalog_roles() -> void:
	for fac in ["human_b", "shadow_coalition"]:
		var n8 := 0
		for stg in [8, 9, 10]:
			for r in Stage.CAT_ROLES:
				var it := Stage.catalog_role(fac, String(r), stg)
				if it == "":
					continue
				if stg == 8:
					n8 += 1
				var p := Content.production(it)
				check(not p.is_empty(), "%s %s@%d -> %s is a production item" % [fac, r, stg, it])
				check(int(p.get("stage_min", 1)) <= stg, "%s allowed at stage %d" % [it, stg])
				check_eq(String(p.get("faction", "")), fac, "%s faction" % it)
				check(not Content.building(String(p.get("facility", ""))).is_empty(), "%s is made in %s" % [it, p.get("facility", "")])
		check(n8 >= 2, "%s has catalog units at its start stage 8 (%d)" % [fac, n8])
	var w := _match("human_b", "shadow_coalition", true)
	check(not Stage.catalog_items(w, 0).is_empty(), "Human B finds its catalog items %s" % str(Stage.catalog_items(w, 0)))
	check(not Stage.catalog_items(w, 1).is_empty(), "Shadow finds its catalog items %s" % str(Stage.catalog_items(w, 1)))


func _cat_setup(fa: String, fid: int) -> Array:
	var w := _match(fa, "human_a" if fa != "human_a" else "machine", true)
	w.run_ticks(T)
	var f: Dictionary = w.factions[fid]
	f.credits = 5000
	f.stock.salvage = 2000
	f.stock.ore = 2000
	var st: Dictionary = w.ai_state[fid]
	st.launches = 1
	st.saving_for = ""
	for k in ["pre", "next_buy", "cat_n", "cat_i"]:
		st.g4.erase(k)
	st.g4.reserve = {}
	# a finished production building for every catalog item (at 1 s a side has only its start buildings)
	for it in Stage.catalog_items(w, fid):
		var fac := String(Content.production(String(it)).get("facility", ""))
		var have := false
		for bb in w.buildings_of(fid):
			if String(bb.def) == fac and bool(bb.built):
				have = true
		if not have and fac != "":
			var o := _free_site(w, Vector2i(w.factions[fid].spawn), int(Content.building(fac).size))
			if o.x >= 0:
				w.spawn_building(fac, fid, o, true)
	f.pop_cap = maxi(int(f.pop_cap), int(f.pop) + 20)
	var ctx: Dictionary = Ctl._context(w, fid, st)
	return [w, st, ctx]


func _free_site(w: SimWorld, s: Vector2i, size: int) -> Vector2i:
	for r in range(5, 24):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var o := s + Vector2i(dx, dy)
				var ok := true
				for yy in range(-1, size + 1):
					for xx in range(-1, size + 1):
						var c := o + Vector2i(xx, yy)
						if not w.in_bounds(c) or not Terrain.buildable(w.terrain_at(c)) or AiConstruction.building_at_cell(w, c):
							ok = false
				if not ok:
					continue
				for id in w.entities:
					var e: Dictionary = w.entities[id]
					if e.kind == "resource" or e.kind == "unit":
						var rc := w.cell_of(e.pos)
						if rc.x >= o.x - 1 and rc.x <= o.x + size and rc.y >= o.y - 1 and rc.y <= o.y + size:
							ok = false
				if ok:
					return o
	return Vector2i(-1, -1)


func _queued_cat(w: SimWorld, fid: int) -> int:
	var items := Stage.catalog_items(w, fid)
	var n := 0
	for c in w.pending:  # an order is applied on the next tick
		if String(c.get("type", "")) == "queue_unit" and int(c.get("issuer", -1)) == fid and items.has(String(c.get("item", ""))):
			n += 1
	for b in w.buildings_of(fid):
		for q in b.get("queue", []):
			if items.has(String(q.item)):
				n += 1
	return n


## The first catalog unit goes once the first wave is out, even while the plan's buildings are still being saved
## for; later ones still wait for them. Before aiwave12 the first one waited too and came after 15 minutes or never.
func test_first_catalog_unit_does_not_wait_for_the_plan() -> void:
	var a := _cat_setup("human_b", 0)
	var w: SimWorld = a[0]
	var st: Dictionary = a[1]
	st.g4.pre = {"credits": 300}
	Stage._catalog(w, 0, st, a[2])
	check_eq(int(st.g4.get("cat_n", 0)), 1, "first catalog unit queued while the plan saves (%s)" % str(Stage.catalog_items(w, 0)))
	check_eq(_queued_cat(w, 0), 1, "one in a queue")
	var b := _cat_setup("human_b", 0)
	var st2: Dictionary = b[1]
	st2.g4.pre = {"credits": 300}
	st2.g4.cat_n = 1
	Stage._catalog(b[0], 0, st2, b[2])
	check_eq(_queued_cat(b[0], 0), 0, "the second one waits for the plan's buildings")
	var c := _cat_setup("human_b", 0)
	var st3: Dictionary = c[1]
	st3.launches = 0
	st3.army_pop_eff = 0
	st3.thr_eff = 10
	Stage._catalog(c[0], 0, st3, c[2])
	check_eq(_queued_cat(c[0], 0), 0, "none before the first wave while the launch army is short")


## Research first: while a research project waits for its credits no catalog unit is queued (after the first one).
func test_catalog_waits_for_research() -> void:
	var a := _cat_setup("human_b", 0)
	var wa: SimWorld = a[0]
	var st: Dictionary = a[1]
	st.g4.cat_n = 1
	# (aiwave12r) the research building stands, so only the waiting project (next_buy) can stop the catalog unit
	var lab_a := AiU.role(wa, 0, "research")
	wa.spawn_building(lab_a, 0, _free_site(wa, Vector2i(wa.factions[0].spawn), int(Content.building(lab_a).size)), true)
	st.g4.next_buy = {"credits": 1200}
	Stage._catalog(wa, 0, st, Ctl._context(wa, 0, st))
	check_eq(_queued_cat(wa, 0), 0, "a project waits: no catalog unit")
	var b := _cat_setup("human_b", 0)
	var wb: SimWorld = b[0]
	var st2: Dictionary = b[1]
	st2.g4.cat_n = 1
	var lab := AiU.role(wb, 0, "research")  # later catalog units also wait for the research building
	wb.spawn_building(lab, 0, _free_site(wb, Vector2i(wb.factions[0].spawn), int(Content.building(lab).size)), true)
	Stage._catalog(wb, 0, st2, Ctl._context(wb, 0, st2))
	check_eq(_queued_cat(wb, 0), 1, "no project waiting: the catalog unit is queued")


## The first catalog unit may go from CAT_FIRST_TICK (9 minutes) even before the first wave, and it is paid from the
## bank: before aiwave12b it waited for the first wave (7-10 minutes on river_crossing_s) and then for credits the
## bank did not hold, and came at 10-19 minutes or not at all.
func test_first_catalog_unit_from_nine_minutes_out_of_the_bank() -> void:
	var a := _cat_setup("human_a", 0)
	var w: SimWorld = a[0]
	var st: Dictionary = a[1]
	st.launches = 0
	st.army_pop_eff = 0
	st.thr_eff = 10
	st.g4.reserve = {"credits": 5000, "salvage": 2000}
	w.tick = Stage.CAT_FIRST_TICK
	Stage._catalog(w, 0, st, a[2])
	check_eq(int(st.g4.get("cat_n", 0)), 1, "first catalog unit at 9 minutes, no wave yet, bank full (%s)" % str(Stage.catalog_items(w, 0)))
	check_eq(_queued_cat(w, 0), 1, "it is in a queue")
	var b := _cat_setup("human_a", 0)
	var st2: Dictionary = b[1]
	st2.g4.cat_n = 1
	st2.g4.reserve = {"credits": 5000, "salvage": 2000}
	Stage._catalog(b[0], 0, st2, b[2])
	check_eq(_queued_cat(b[0], 0), 0, "a later one respects the bank")


## Reconnaissance with no fresh look at the enemy base looks at the road instead (ROAD_FRAC of the way to the wave's
## target), outside the base. Before aiwave12 such a party was not sent at all: 3 missions in 12 side-matches.
func test_recon_looks_at_the_road_without_a_fresh_look() -> void:
	var c := SimWorld.default_config()
	c.ops = true
	c.tactical_ai = true
	var w := SimWorld.new_match(c)
	w.run_ticks(T)
	var OpsAI = load("res://sim/ai/ops_ai12.gd")
	# (aiwave12r) special operations without tactical_ai keep the old rule: no fresh look, no party
	var co := SimWorld.default_config()
	co.ops = true
	var wo := SimWorld.new_match(co)
	wo.run_ticks(T)
	wo.ai_state[1].attack_target = Vector2(wo.factions[0].spawn)
	var pool_o := []
	for e in wo.units_of(1):
		if String(e.kind) == "unit":
			pool_o.append(e)
	check(OpsAI._plan(wo, 1, "recon", pool_o).is_empty(), "tactical_ai off: no road look (ops-only matches unchanged)")
	var enemy := Vector2(w.factions[0].spawn)
	w.ai_state[1].attack_target = enemy
	var pool := []
	for e in w.units_of(1):
		if String(e.kind) == "unit":
			pool.append(e)
	if not check(pool.size() >= 3, "side 1 has a few units (%d)" % pool.size()):
		return
	var cmd: Dictionary = OpsAI._plan(w, 1, "recon", pool)
	if not check(not cmd.is_empty(), "a reconnaissance party is planned"):
		return
	var tgt := Vector2(float(cmd.target[0]) + 0.5, float(cmd.target[1]) + 0.5)
	check(tgt.distance_to(enemy) > OpsAI.BASE_R, "it looks %.1f tiles from the enemy start, outside the base (%.0f)" % [tgt.distance_to(enemy), OpsAI.BASE_R])


## Research first (tactical_ai): the flow never opens a waiting research project, also when the credits are far
## from it. Before aiwave12 it was kept shut only within 700 credits of its cost; Human A v Machine, seeds 1-6,
## 1200 s, researched 9 projects then and 12 with this rule.
func test_flow_keeps_a_far_research_project() -> void:
	var w := _match("human_a", "human_b", true)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	var st: Dictionary = w.ai_state[0]
	st.attack_pop = 10
	st.attack_group = []
	for k in ["pre", "next_buy", "fac_bank", "flow", "adv_keep"]:
		st.g4.erase(k)
	f.credits = 500
	st.g4.next_buy = {"credits": 1500}
	st.g4.pre = {"credits": 400}
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, {"army": [], "units": [], "buildings": []})
	check_eq(int(st.g4.reserve.credits), 1900, "far from the project: project 1500 + buildings 400 kept")
