extends "res://tests/test_base.gd"
## G12 close-out (econ12): computer economy gaps. Code in sim/ai/ai_stage.gd (_flow, _catalog, _factory_bank) and
## sim/ai/ai_econ.gd (_sell_salvage price band, first factory hold, crew floor); catalog build list in
## content/g12/roles_g12_catalog.json.

const Stage = preload("res://sim/ai/ai_stage.gd")
const Econ = preload("res://sim/ai/ai_econ.gd")
const Market = preload("res://sim/systems/market.gd")
const Ctl = preload("res://sim/ai/ai_controller.gd")
const T := 20


func _match(fa: String, fb: String, tac: bool, land: bool, seed_value := 1) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = seed_value
	c.map = "river_crossing_s"
	c.sides[0].faction = fa
	c.sides[0].ai = true
	c.sides[1].faction = fb
	c.sides[1].ai = true
	if tac:
		c.tactical_ai = true
	if land:
		c.land = true
	return SimWorld.new_match(c)


func _sell_pct(w: SimWorld) -> float:
	return 100.0 * float(Market.price_milli(w, "salvage", "sell")) / float(Market._sell_milli_at("salvage", 0))


## The catalog units are in the computer player's build list by stage, for the two factions that have them, and
## each one is a real production item that its stage allows.
func test_catalog_roles_by_stage() -> void:
	check_eq(Stage.catalog_role("machine", "cat_raider", 8), "m_jackal", "Machine stage 8 raider")
	check_eq(Stage.catalog_role("machine", "cat_air", 8), "m_stinger", "Machine stage 8 air")
	check_eq(Stage.catalog_role("machine", "cat_heavy", 9), "", "no heavy catalog unit before stage 10")
	check_eq(Stage.catalog_role("machine", "cat_heavy", 10), "m_juggernaut", "Machine stage 10 heavy")
	check_eq(Stage.catalog_role("human_a", "cat_air", 8), "a_outrider", "Human A stage 8 air")
	check_eq(Stage.catalog_role("human_a", "cat_line", 10), "a_vanguard", "Human A stage 10 line")
	check_eq(Stage.catalog_role("machine", "cat_air", 7), "", "no catalog unit at stage 7")
	for fac in ["human_b", "shadow_coalition"]:
		for r in Stage.CAT_ROLES:
			var it9 := Stage.catalog_role(fac, String(r), 9)
			if it9 == "":
				continue
			var p9 := Content.production(it9)
			check(not p9.is_empty() and String(p9.get("faction", "")) == fac and int(p9.get("stage_min", 7)) <= 9, "%s %s@9 -> %s is a production item of that faction allowed at that stage" % [fac, r, it9])
	for fac in ["machine", "human_a"]:
		for stg in [8, 9, 10]:
			for r in Stage.CAT_ROLES:
				var it := Stage.catalog_role(fac, String(r), stg)
				if it == "":
					continue
				var p := Content.production(it)
				check(not p.is_empty() and bool(p.get("g12", false)), "%s %s@%d -> %s is a catalog production item" % [fac, r, stg, it])
				check(int(p.get("stage_min", 7)) <= stg, "%s %s@%d -> %s allowed at that stage" % [fac, r, stg, it])
				check_eq(String(p.get("faction", "")), fac, "%s %s faction" % [it, r])


## With tactical_ai on the computer queues catalog units through its normal production buildings, and they fight.
func test_catalog_units_built_and_used() -> void:
	var w := _match("human_a", "machine", true, false, 3)  # seed 3: the Machine's Stingers fight before 1200 s
	var cat := {}
	for k in ["a_outrider", "m_jackal", "m_stinger"]:
		cat[k] = true
	var shooters := {}
	var fired := 0
	while w.tick < 1200 * T and fired == 0:
		w.step()
		for ev in w.events:
			if String(ev.type) == "ShotFired" and shooters.has(int(ev.get("shooter", -1))):
				fired += 1
		if w.tick % T == 0:
			for fid in [0, 1]:
				for u in w.units_of(fid):
					if cat.has(String(u.def)):
						shooters[int(u.id)] = true
	check(not shooters.is_empty(), "a catalog unit was built by 1200 s (%d seen)" % shooters.size())
	check(fired > 0, "a catalog unit fired at the enemy")
	var n := int(w.ai_state[0].g4.get("cat_n", 0)) + int(w.ai_state[1].g4.get("cat_n", 0))
	check(n >= 1, "catalog queue orders counted (%d)" % n)


## With tactical_ai off neither econ12 rule runs: no catalog orders and no flow state.
func test_rules_off_without_tactical_ai() -> void:
	var w := _match("human_a", "machine", false, false)
	w.run_ticks(300 * T)
	for fid in [0, 1]:
		var g4: Dictionary = w.ai_state[fid].g4
		check(not g4.has("flow"), "side %d: no flow state with tactical_ai off" % fid)
		check(not g4.has("cat_n"), "side %d: no catalog orders with tactical_ai off" % fid)
	var any := false
	for fid in [0, 1]:
		for u in w.units_of(fid):
			if bool(Content.unit(String(u.def)).get("g12", false)) and Content.production(String(u.def)).get("g12", false):
				any = true
	check(not any, "no catalog unit with tactical_ai off")


## While the stage bank saves and the army at home is short, the bank opens for one think by at most FLOW_ALLOW;
## the next opening waits for what was spent at half the stipend. A full army at home: the bank keeps everything.
func test_flow_opens_the_bank_a_little() -> void:
	var w := _match("human_a", "human_b", true, false)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 3000
	var st: Dictionary = w.ai_state[0]
	st.attack_pop = 10
	st.attack_group = []
	var ctx := {"army": [], "units": [], "buildings": []}
	for k in ["pre", "next_buy", "fac_bank", "flow"]:
		st.g4.erase(k)
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 3000 - int(Stage.FLOW_ALLOW.credits), "opened: everything held but FLOW_ALLOW")
	check_eq(int(st.g4.flow.open), 1, "window open")
	# the side spent 600 in that think (20 ticks ago, 6 credits of stipend since): the next opening waits 600 credits
	# at half the stipend
	st.g4.flow.t = w.tick - T
	f.credits = 3000 + 6 - 600
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 9000, "closed: the bank holds everything again")
	var rate := Stage.FLOW_SHARE * float(Content.rules().get("hq_stipend_credits_per_second", 6))
	var wait_s := float(int(st.g4.flow.next) - int(st.g4.flow.t)) / float(T)
	check(absf(wait_s - 600.0 / rate) < 2.0, "next opening after spent / rate (got %.1f s, want %.1f)" % [wait_s, 600.0 / rate])
	# army at home at launch size: no flow at all
	var army: Array = w.units_of(0)
	st.attack_pop = 1
	st.thr_eff = 0
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, {"army": army})
	check(not st.g4.has("flow") or int(st.g4.flow.open) == 0, "full army at home: no window")
	check_eq(int(st.g4.reserve.credits), 9000, "full army at home: bank untouched")


## Shadow sells salvage only while the shared price is at least SELL_MIN_PCT of base, and never below SELL_LOW_PCT.
func test_sell_keeps_the_price_in_its_band() -> void:
	var w := _match("shadow_coalition", "machine", false, true)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 100
	f.stock.salvage = 1500
	var st: Dictionary = w.ai_state[0]
	var cost: Dictionary = w.cost_of(0, "x_underground_factory")
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check(int(f.credits) > 100, "first sale paid (credits %d)" % int(f.credits))
	var sold := 1500 - int(f.stock.salvage)
	check(sold > 0 and sold <= 100 - Econ.SELL_LOW_PCT, "sold %d, no more than down to %d%%" % [sold, Econ.SELL_LOW_PCT])
	check(_sell_pct(w) >= float(Econ.SELL_LOW_PCT) - 0.5, "price after the sale %.1f%%" % _sell_pct(w))
	# after the 20 s gap the price is still under SELL_MIN_PCT: no sale
	w.run_ticks(Econ.SELL_GAP + T)
	var sal := int(f.stock.salvage)
	f.credits = 100
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check_eq(int(f.stock.salvage), sal, "no sale while the price is %.1f%% (< %d%%)" % [_sell_pct(w), Econ.SELL_MIN_PCT])
	# once it is back over SELL_MIN_PCT it sells again
	var guard := 0
	while _sell_pct(w) < float(Econ.SELL_MIN_PCT) and guard < 400:
		w.run_ticks(T)
		guard += 1
	f.credits = 100
	f.stock.salvage = 1500
	var p0 := _sell_pct(w)
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	# the side keeps gathering (and its own computer player keeps spending), so judge the sale by the shared price
	check(_sell_pct(w) < p0, "sold again once the price came back (after %d s: %.1f%% -> %.1f%%)" % [guard, p0, _sell_pct(w)])
	check(_sell_pct(w) >= float(Econ.SELL_LOW_PCT) - 0.5, "and stopped at the low mark (%.1f%%)" % _sell_pct(w))


## Land use on, river_crossing_s seed 2: the losing Shadow side has its factory by 600 s (before: none).
func test_shadow_land_seed2_factory() -> void:
	var w := _match("shadow_coalition", "machine", false, true, 2)
	var placed := -1
	var done := -1
	for s in range(10, 601, 10):
		w.run_ticks(10 * T)
		for b in w.buildings_of(0):
			if String(b.def) == "x_underground_factory":
				if placed < 0:
					placed = s
				if bool(b.built) and done < 0:
					done = s
		if done > 0:
			break
	check(placed > 0, "land on, seed 2: factory placed by 600 s (got %d)" % placed)
	check(done > 0, "land on, seed 2: factory finished by 600 s (placed %d, done %d)" % [placed, done])


## The first factory's hold is land use only: with land use off a side's bank never carries it.
func test_factory_bank_land_only() -> void:
	var w := _match("shadow_coalition", "machine", false, false, 2)
	var seen := false
	for s in range(10, 301, 10):
		w.run_ticks(10 * T)
		if w.ai_state[0].g4.has("fac_bank"):
			seen = true
	check(not seen, "land use off: no factory bank")


## The flow keeps the plan's buildings and the first factory's bank shut, and the next research project once the
## credits are within FLOW_ALLOW of it (econ12a's first version let units take them; research fell to 0 in 1200 s).
func test_flow_keeps_research_and_buildings() -> void:
	var w := _match("human_a", "human_b", true, false)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	var st: Dictionary = w.ai_state[0]
	st.attack_pop = 10
	st.attack_group = []
	var ctx := {"army": [], "units": [], "buildings": []}
	for k in ["pre", "next_buy", "fac_bank", "flow"]:
		st.g4.erase(k)
	f.credits = 3000
	st.g4.next_buy = {"credits": 1500}
	st.g4.pre = {"credits": 400}
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 2300, "opened down to credits - FLOW_ALLOW (2300 > 1900 kept)")
	st.g4.erase("flow")
	f.credits = 2000
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 1900, "never below research 1500 + buildings 400")
	st.g4.erase("flow")
	f.credits = 1000
	st.g4.reserve = {"credits": 1900}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 1900, "nothing but kept parts saved: the bank stays shut")
	check(not st.g4.has("flow") or int(st.g4.flow.open) == 0, "no window opened")
	# far from the project (credits + FLOW_ALLOW < its cost): only the buildings stay shut
	st.g4.erase("flow")
	f.credits = 500
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, ctx)
	check_eq(int(st.g4.reserve.credits), 1900, "far from the project: research 1500 + buildings 400 still kept (aiwave12, owner 2026-12-09)")


## econfix12 (review rw12e): the catalog list is not in the factions' stage_roles. The research panel lists every
## unit in stage_roles["10"] as a "Stage 10 unlock", and catalog units unlock at stage 8 or 9.
func test_catalog_not_in_stage_roles() -> void:
	for fac in ["machine", "human_a", "human_b", "shadow_coalition"]:
		var sr: Dictionary = Content.faction(fac).get("stage_roles", {})
		for stg in sr:
			for role in sr[stg]:
				check(not String(role).begins_with("cat_"), "%s stage_roles[%s] has no catalog role (%s)" % [fac, stg, role])
		for r in Stage.CAT_ROLES:
			check_eq(Content.role(fac, String(r), 10), "", "%s %s is not a Content role" % [fac, r])
	var sr10: Dictionary = Content.faction("human_a").get("stage_roles", {}).get("10", {})
	for it in ["a_outrider", "a_rampart", "a_panthera"]:
		check(not sr10.values().has(it), "%s not listed as a Stage 10 unlock" % it)
	# the computer player still finds them (Machine at its start stage 8)
	var w := _match("human_a", "machine", true, false)
	check(Stage.catalog_items(w, 1).has("m_jackal"), "Machine stage 8 catalog items %s" % str(Stage.catalog_items(w, 1)))


func _held_short_setup(tac: bool) -> Array:
	var w := _match("human_a", "machine", tac, false)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 3000
	var st: Dictionary = w.ai_state[0]
	st.attack_pop = 10
	st.attack_group = []
	st.launches = 1
	st.saving_for = ""
	for k in ["pre", "next_buy", "fac_bank", "flow", "adv_keep", "cat_n"]:
		st.g4.erase(k)
	st.g4.reserve = {"credits": 9000}
	return [w, st, {"army": [], "units": [], "buildings": [], "army_pop": 0, "queued_pop": 0}]


## econfix12 (review rw12e): the option gate. Same saving side, same short army at home: with tactical_ai off the
## econ12 rules write nothing and leave the bank as it is; with it on the same call opens the bank.
func test_option_gate() -> void:
	var a := _held_short_setup(false)
	var w: SimWorld = a[0]
	var st: Dictionary = a[1]
	Stage._econ12(w, 0, st, a[2])
	check(not st.g4.has("flow"), "tactical_ai off: no flow state")
	check(not st.g4.has("cat_n") and not st.g4.has("cat_i"), "tactical_ai off: no catalog state")
	check_eq(int(st.g4.reserve.credits), 9000, "tactical_ai off: bank untouched")
	var b := _held_short_setup(true)
	Stage._econ12(b[0], 0, b[1], b[2])
	check((b[1] as Dictionary).g4.has("flow"), "tactical_ai on: the same setup opens the flow")
	check(int((b[1] as Dictionary).g4.reserve.credits) < 9000, "tactical_ai on: bank opened")


## econfix12 (review rw12e): a window that closes because the army at home is full keeps its wait. A wave then
## leaves home: no fresh window before the wait set by the last spend is over.
func test_flow_keeps_wait_across_full_army() -> void:
	var a := _held_short_setup(true)
	var w: SimWorld = a[0]
	var st: Dictionary = a[1]
	var f: Dictionary = w.factions[0]
	Stage._flow(w, 0, st, a[2])
	check_eq(int(st.g4.flow.open), 1, "window open")
	# that think bought 600 of units, which filled the army at home
	st.g4.flow.t = w.tick - T
	f.credits = 3000 + 6 - 600
	st.attack_pop = 1
	st.thr_eff = 0
	st.g4.reserve = {"credits": 9000}
	Stage._flow(w, 0, st, {"army": w.units_of(0)})
	if not check(st.g4.has("flow"), "full army: the flow state (its wait) is kept"):
		return
	check_eq(int(st.g4.flow.open), 0, "full army: window closed")
	check_eq(int(st.g4.reserve.credits), 9000, "full army: bank untouched")
	var nxt := int(st.g4.flow.next)
	check(nxt > w.tick, "wait still running (next %d, now %d)" % [nxt, w.tick])
	# the wave leaves: short again, but the wait is not over yet
	st.attack_pop = 10
	Stage._flow(w, 0, st, a[2])
	check_eq(int(st.g4.reserve.credits), 9000, "army short again before the wait ends: bank stays shut")
	check_eq(int(st.g4.flow.open), 0, "no fresh window")
	w.tick = nxt
	Stage._flow(w, 0, st, a[2])
	check(int(st.g4.reserve.credits) < 9000, "after the wait the bank opens again")


## econfix12 (review rw12e): once the research is done the stage-advance cost stays shut (g4.adv_keep).
func test_flow_keeps_the_advance_cost() -> void:
	var a := _held_short_setup(true)
	var w: SimWorld = a[0]
	var st: Dictionary = a[1]
	w.factions[0].credits = 8000
	st.g4.reserve = {"credits": 8400}
	st.g4.adv_keep = {"credits": 8400}
	Stage._flow(w, 0, st, a[2])
	check_eq(int(st.g4.reserve.credits), 8400, "research done: the advance cost stays in the bank")
	check(int(st.g4.flow.open) == 0, "no window")
	st.g4.erase("adv_keep")
	st.g4.erase("flow")
	Stage._flow(w, 0, st, a[2])
	check(int(st.g4.reserve.credits) < 8400, "without adv_keep (research not done) the flow may open it")


## econfix12, seed-2 factory part 1 (review rw12e): short of timber only, the side keeps saving for its first
## factory and for nothing else.
func test_first_factory_keeps_saving() -> void:
	var w := _match("shadow_coalition", "machine", false, true, 2)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 5000
	f.stock.salvage = 5000
	f.stock.ore = 5000
	f.stock.timber = 0
	var fac := U_role(w, "factory")
	var cost: Dictionary = w.cost_of(0, fac)
	check(int(cost.get("timber", 0)) > 0, "land on: the factory costs timber (%s)" % str(cost))
	check(Econ.keeps_saving(w, 0, fac, cost, {"built": {}}), "first factory, short of timber only: keeps saving")
	check(not Econ.keeps_saving(w, 0, fac, cost, {"built": {fac: 1}}), "a second factory: units keep coming")
	check(not Econ.keeps_saving(w, 0, "x_other", cost, {"built": {}}), "another building short of timber only: no hold")
	f.credits = 0
	check(Econ.keeps_saving(w, 0, "x_other", cost, {"built": {}}), "short of credits: every building keeps saving")


## econfix12, seed-2 factory part 2: the crew floor is 3 only while saving for the first factory with land use on.
func test_first_factory_crew_floor() -> void:
	var w := _match("shadow_coalition", "machine", false, true, 2)
	w.run_ticks(T)
	var fac := U_role(w, "factory")
	check_eq(Econ.crew_floor(w, 0, {"saving_for": fac}, {"built": {}}), 3, "land on, saving for the first factory")
	check_eq(Econ.crew_floor(w, 0, {"saving_for": fac}, {"built": {fac: 1}}), 4, "a second factory")
	check_eq(Econ.crew_floor(w, 0, {"saving_for": ""}, {"built": {}}), 4, "not saving")
	var w2 := _match("shadow_coalition", "machine", false, false, 2)
	w2.run_ticks(T)
	check_eq(Econ.crew_floor(w2, 0, {"saving_for": fac}, {"built": {}}), 4, "land use off: always 4")


## econfix12, seed-2 factory part 3: the stage plan holds the first factory's credits in the bank, and the build
## takes them out again.
func test_first_factory_bank_held_and_released() -> void:
	var w := _match("shadow_coalition", "machine", false, true, 2)
	w.run_ticks(2 * T)
	var st: Dictionary = w.ai_state[0]
	var fac := U_role(w, "factory")
	var c := int(w.cost_of(0, fac).get("credits", 0))
	var ctx: Dictionary = Ctl._context(w, 0, st)
	check_eq(int(ctx.have.get(fac, 0)), 0, "no factory yet")
	st.saving_for = fac
	Stage.manage(w, 0, st, ctx, int(ctx.get("army_pop", 0)))
	check_eq(int(st.g4.get("fac_bank", 0)), c, "factory credits held")
	var r := int(st.g4.reserve.get("credits", 0))
	check(r >= c, "bank holds at least the factory (%d >= %d)" % [r, c])
	Econ.release_fac_bank(w, 0, st, fac)
	check(not st.g4.has("fac_bank"), "released for the build")
	check_eq(int(st.g4.reserve.get("credits", 0)), r - c, "bank down by the factory's credits")
	st.saving_for = "x_other"
	Stage.manage(w, 0, st, ctx, int(ctx.get("army_pop", 0)))
	check(not st.g4.has("fac_bank"), "saving for something else: no factory bank")


## econfix12 (review rw12e): the salvage price band is land use only. Options off, Shadow sells as before this
## round: SELL_BATCH at a time, whatever the price.
func test_sell_options_off_unchanged() -> void:
	var w := _match("shadow_coalition", "machine", false, false)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 100
	f.stock.salvage = 1500
	var st: Dictionary = w.ai_state[0]
	var cost: Dictionary = w.cost_of(0, "x_underground_factory")
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check_eq(1500 - int(f.stock.salvage), Econ.SELL_BATCH, "options off: a full batch sold")
	w.run_ticks(Econ.SELL_GAP + T)
	f.credits = 100
	f.stock.salvage = 1500
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check_eq(1500 - int(f.stock.salvage), Econ.SELL_BATCH, "options off: sells again with the price at %.1f%%" % _sell_pct(w))


func U_role(w: SimWorld, r: String) -> String:
	return Content.role(String(w.factions[0].get("faction_def", "")), r, int(w.factions[0].get("stage", 8)))


func _fake_gates(w: SimWorld, st: Dictionary, research_ok: bool) -> void:
	var f: Dictionary = w.factions[0]
	st.g4.gates = [{"key": "research", "ok": research_ok, "missing": [] if research_ok else ["x_project"]},
		{"key": "cost", "ok": false, "cost": {"credits": 8400}}]
	st.g4.gates_tick = w.tick
	st.g4.gates_stamp = "%d|%d|%s|%d" % [int(f.stage), int(int(f.advancing.ticks_left) > 0), String(f.research.active),
		(f.research.done as Array).size()]


## econfix12 (review rw12e): the stage plan marks the advance cost as kept (g4.adv_keep) once the research is done,
## with tactical_ai on only.
func test_stage_plan_marks_the_advance_cost() -> void:
	for tac in [true, false]:
		var w := _match("human_a", "machine", tac, false)
		w.run_ticks(2 * T)
		var st: Dictionary = w.ai_state[0]
		var ctx: Dictionary = Ctl._context(w, 0, st)
		_fake_gates(w, st, true)
		Stage.manage(w, 0, st, ctx, int(ctx.get("army_pop", 0)))
		if tac:
			check_eq(int(st.g4.get("adv_keep", {}).get("credits", 0)), 8400, "research done: advance cost kept")
		else:
			check(not st.g4.has("adv_keep"), "tactical_ai off: no adv_keep")
		if tac:
			_fake_gates(w, st, false)
			Stage.manage(w, 0, st, ctx, int(ctx.get("army_pop", 0)))
			check(not st.g4.has("adv_keep"), "research not done: no adv_keep")
