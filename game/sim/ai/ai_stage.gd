extends RefCounted
## G3b (agent AI4): stage-aware plan. Research + Stage 7->8->9 advancement, Stage 9 unit roles
## (EW behind the front, guided artillery behind the line via ai_g3_units, AA when air is seen),
## recon for the 8->9 people gate, and big-map crossing routes. State in st.g4 (serializable).
## Every gate fact comes from Progression.gate_report(w, fid) (the single source, CONTRACTS_G3b 3.2).
## Fairness: see the convention in ai_util.gd (own side, public map, own fog only).

const U = preload("res://sim/ai/ai_util.gd")
const Progression = preload("res://sim/systems/progression.gd")
const PData = preload("res://sim/systems/progression_data.gd")
const TimberAI = preload("res://sim/ai/timber_ai12.gd")  # econ12: land use on (the first factory's bank)

## Research building goes up once the factory stands, or by this tick anyway (early-mid game).
const RESEARCH_BY_TICK := 7200
## Credits kept back for defence when starting research / advancing (never bank the last ones).
const DEFENCE_FLOOR := 250
## Spare power wanted while working on the stable-power gate (a shortfall resets the 60 s clock).
const POWER_HEADROOM := 15
const EW_BEHIND := 3.0


## AI5-4: from this tick an all-in side banks only with twice the launch-size army at home.
const LATE_BANK_TICK := 48000


static func new_g4(w: SimWorld, fid: int) -> Dictionary:
	return {"crossings": U.crossings(w), "advanced": [], "researched": 0, "adv_orders": 0,
		"reserve": {}, "plan": "", "bridge_seen": {}, "recon_wp": {}, "probe": "", "enemy_air_seen": 0}


## Building the stage plan wants next ("" = none). Called at the end of Econ.next_build.
static func want_building(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> String:
	if not plan_open(w, fid, st):
		return ""  # the opening (first waves, first officer wave) comes first
	var gates := gates_of(w, fid, st)
	if gates.is_empty():
		return ""  # top playable stage: nothing left to unlock
	var have: Dictionary = ctx.have
	var built: Dictionary = ctx.built
	var rs := U.role(w, fid, "research")
	var fac_built := int(built.get(U.role(w, fid, "factory"), 0)) > 0
	if rs != "" and int(have.get(rs, 0)) == 0 and _reqs_built(rs, built) and (fac_built or w.tick >= RESEARCH_BY_TICK):
		return rs
	for g in gates:
		if String(g.key) == "comms" and not bool(g.ok):
			var cm := U.role(w, fid, "comms")
			if cm != "" and int(have.get(cm, 0)) < int(g.need) and _reqs_built(cm, built):
				return cm
		elif String(g.key) == "power" and not bool(g.ok) and rs != "" and int(have.get(rs, 0)) > 0:
			var pw := U.role(w, fid, "power")
			if pw != "" and int(ctx.power_planned) < POWER_HEADROOM and int(ctx.unfinished.get(pw, 0)) == 0:
				return pw
	return ""


## The stage plan (lab, comms, power headroom) opens once the first attack wave went out, or a
## while after the difficulty's first-attack tick anyway (a side that never attacks still advances).
static func plan_open(w: SimWorld, fid: int, st: Dictionary) -> bool:
	if int(st.get("launches", 0)) >= 1:
		return true
	var grace := int(U.diff(w, fid).get("first_attack_tick", 0))
	return w.tick >= (grace + 1200 if grace > 0 else RESEARCH_BY_TICK)


## Progression.gate_report cached in st.g4 (serialized with the state, so save/load replays the
## same decisions) for GATE_CACHE_TICKS: it walks every own unit, and the plan only needs a fresh
## view a few times a minute. Refreshed at once on a stage / advancement / active-research change.
const GATE_CACHE_TICKS := 100


static func gates_of(w: SimWorld, fid: int, st: Dictionary) -> Array:
	var g4: Dictionary = st.g4
	var f: Dictionary = w.factions[fid]
	var stamp := "%d|%d|%s|%d" % [int(f.stage), int(int(f.advancing.ticks_left) > 0), String(f.research.active),
		(f.research.done as Array).size()]
	var t := int(g4.get("gates_tick", -100000))
	if g4.has("gates") and String(g4.get("gates_stamp", "")) == stamp and w.tick >= t and w.tick - t < GATE_CACHE_TICKS:
		return g4.gates
	g4.gates = Progression.gate_report(w, fid)
	g4.gates_tick = w.tick
	g4.gates_stamp = stamp
	return g4.gates


static func _reqs_built(def_id: String, built: Dictionary) -> bool:
	for r in Content.building(def_id).get("requires", []):
		if int(built.get(String(r), 0)) == 0:
			return false
	return true


## Research, recon, officers, advancement. Sets st.g4.reserve: what the side banks for next (credits
## only come from the HQ stipend, so without banking research and the jump never happen). U.submit
## holds it back from every queue_unit / build except power and the stage-plan buildings. Banking
## waits for the first attack wave (G1/G2 openings intact), then
## starts only while a defensive core stands (army pop >= a third of the attack threshold) and never
## while defending (the bank is released at once), so defence is never starved. Once the research
## building stands the bank is everything still to pay for the next stage: the remaining projects
## plus the advancement cost (research purchases themselves are not held back).
static func manage(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, army_pop: int) -> void:
	var g4: Dictionary = st.g4
	g4.reserve = {}
	if g4.has("fac_bank"):
		g4.erase("fac_bank")
	if g4.has("next_buy"):
		g4.erase("next_buy")
	if g4.has("adv_keep"):
		g4.erase("adv_keep")
	if g4.has("pre_co"):
		g4.erase("pre_co")
	if g4.has("pre"):
		g4.erase("pre")
	var gates := gates_of(w, fid, st)
	var f: Dictionary = w.factions[fid]
	if gates.is_empty() or int(f.advancing.ticks_left) > 0:
		g4.plan = "top" if gates.is_empty() else "advancing"
		var g6w := g6_wants(st)  # AI7-USE-4: Company HQ / first companies / Commander
		if not g6w.is_empty() and String(st.objective) != "defend" and army_pop * 3 >= int(st.attack_pop):
			g4.reserve = g6w
			g4.pre = g6w.duplicate()
			_note_pre_co(st)
			g4.plan += " pre:" + PData.cost_label(g6w)
		_scarce_hold(w, fid, g4)
		_factory_bank(w, fid, st, ctx)
		_econ12(w, fid, st, ctx)
		_probe(w, fid, st, gates)
		return
	var defending := String(st.objective) == "defend"
	var core_ok := army_pop * 3 >= int(st.attack_pop) and not defending
	# AI5-3: once all-in, the bank waits for a full launch-size army (river s2 / valley s1+s2 drew at
	# max_ticks: every side banked 6000-9600 cr for 30k+ ticks with pop 9-29 of 50-80, so each wave
	# was a 5-25 pop trickle into towers and no side ever won). Same big-map scaling as ai_army.
	if bool(st.get("all_in", false)):
		var thr := float(int(st.attack_pop))
		if U.map_scale(w) > 1.2:
			thr *= minf(2.5, U.map_scale(w))
		# AI5-4: judge the bank by the launch army of manage_army (resupply/ferry-held units left out);
		# with ctx.army_pop valley f1 banked 6000-9600 cr for 20-46k ticks at pop 50-55/80 while its
		# launch army stayed just under the threshold, so it neither launched nor built. Late game
		# (lever a) the bank waits for twice the launch size.
		var eff := mini(army_pop, int(st.get("army_pop_eff", army_pop)))
		var thr_l := maxf(thr, float(int(st.get("thr_eff", 0))))
		if w.tick >= LATE_BANK_TICK:
			thr_l *= 2.0
		core_ok = core_ok and float(eff) >= thr_l
	var lab = _research_building(w, fid, ctx)
	var unmet := []
	var rest_ok := true
	var cost_e := {}
	for g in gates:
		if not bool(g.ok):
			unmet.append(String(g.key))
		if String(g.key) == "cost":
			cost_e = g
		elif not bool(g.ok) and String(g.key) != "research":
			rest_ok = false
	var want := {}
	var r: Dictionary = f.research
	# 1. research the next stage's projects, one at a time
	for g in gates:
		if String(g.key) != "research" or bool(g.ok):
			continue
		var missing: Array = g.missing
		if String(r.active) == "":
			if lab == null:
				break
			var pid := String(missing[0])
			var cost: Dictionary = PData.project(pid).get("cost", {})
			var floor_cr := 0 if core_ok else DEFENCE_FLOOR
			var bought := false
			if w.can_afford(fid, cost) == "" and int(f.credits) - int(cost.get("credits", 0)) >= floor_cr and not defending:
				if U.submit(w, fid, st, {"type": "research", "project": pid}, "research"):
					g4.researched = int(g4.researched) + 1
					bought = true
					U.log_line(st, w, "research %s" % PData.project_name(pid, U.fac(w, fid)))
			if not bought and econ12_on(w):
				g4.next_buy = _add(cost, {"credits": floor_cr})  # econ12: the flow never opens this part
		for pid in missing:
			if String(pid) != String(r.active):
				want = _add(want, PData.project(String(pid)).get("cost", {}))
	# 2. people gates: recon pickets (8->9) and an officer (7->8) once the lab stands
	if unmet.has("people"):
		_queue_role(w, fid, st, ctx, "recon", "infantry", "stage:recon")
	if unmet.has("officers") and lab != null:
		_queue_role(w, fid, st, ctx, "officer", "", "stage:officer")
	if unmet.has("line") and lab != null:
		_queue_role(w, fid, st, ctx, "infantry", "antitank", "stage:line")
	# 3. advance once every other gate is met: bank the cost, then pay it when it is safe
	g4.plan = "gates:" + ",".join(unmet)
	if rest_ok and not unmet.has("research") and not cost_e.is_empty():
		var safe := not defending or army_pop >= int(st.attack_pop)
		if bool(cost_e.ok) and safe and Progression.can_advance(w, fid) == "":
			if U.submit(w, fid, st, {"type": "advance_stage"}, "advance"):
				g4.adv_orders = int(g4.adv_orders) + 1
				U.log_line(st, w, "advancing to stage %d" % (int(f.stage) + 1))
	if not cost_e.is_empty() and not bool(cost_e.ok):
		want = _add(want, cost_e.cost)
		if econ12_on(w) and not unmet.has("research"):
			g4.adv_keep = (cost_e.cost as Dictionary).duplicate()  # econ12: research done, the flow never opens this
	# bank only after the first wave went out (G1/G2 openings and the first officer wave stay intact)
	if core_ok and lab != null and not want.is_empty() and int(st.launches) >= 1:
		# AI4-3: never bank for a jump the side cannot finish: no ore left that we know of while the
		# bank still needs ore (the credits would sit idle for the rest of the match). A timed bank
		# release was tried and dropped: heartland soak2 Human A released 6200 cr + 597 ore at
		# t=72000, 200 ore short of 8->9, and never advanced.
		var ore_short := int(want.get("ore", 0)) > int(f.stock.get("ore", 0))
		var ore_left := int(st.get("gather_plan", {}).get("ore_left", 1))
		if ore_short and ore_left <= 0:
			g4.plan += " no-ore"
		else:
			g4.reserve = (want as Dictionary).duplicate()
			g4.plan += " saving:" + PData.cost_label(want)
	# AI7-USE-4: the plan's buildings (lab, comms) and the Company HQ are banked first, with only a
	# defensive core at home (not the all-in launch army the stage bank waits for)
	var pre := plan_buildings_cost(w, fid, st, ctx, gates, lab, (g4.reserve as Dictionary).is_empty())  # the stage bank already holds the project
	if not pre.is_empty() and not defending and army_pop * 3 >= int(st.attack_pop):
		g4.reserve = _add(g4.reserve, pre)
		g4.pre = pre
		_note_pre_co(st)
		g4.plan += " pre:" + PData.cost_label(pre)
	_scarce_hold(w, fid, g4)
	_factory_bank(w, fid, st, ctx)
	_econ12(w, fid, st, ctx)
	_probe(w, fid, st, gates)


# ================================================================ econ12 (G12 close-out, tactical_ai only)
## Two computer-player rules that belong to the G12 computer player (match option `tactical_ai`). With the option
## off neither runs and nothing new is written to the state, so a normal match plays exactly as before.
##  1. Units while it saves. The stage bank above holds every credit until the next stage is paid for, and while it
##     does the army builds nothing unless the base is attacked: a side sat for minutes with a half army at home.
##     Now, while the bank saves and the army at home is short of its launch size, the bank opens for one think at
##     a time, by at most FLOW_ALLOW. What is spent then sets the wait before the next opening, so units get about
##     FLOW_SHARE of the HQ income and the bank still gets the rest.
##  2. Catalog units. The G12 catalog units are named in the build list by stage (content/g12/roles_g12_catalog.json,
##     roles cat_*: the same stage lookup and research rules as every other unit, through U.role). One is queued at
##     a time, at its own production building, while catalog units are under CAT_SHARE of the army; the bank and
##     every other purchase rule apply as for any unit.
const FLOW_SHARE := 0.5
const FLOW_MIN_GAP := 100  # ticks between two openings when nothing was bought
const FLOW_ALLOW := {"credits": 700, "salvage": 260, "ore": 200}
const RESEARCH_FIRST := true  # (aiwave12) the flow never opens a waiting research project
const CAT_FIRST_TICK := 540 * 20  # (aiwave12) the first catalog unit may go from 9 minutes even before the first wave
const CAT_ROLES := ["cat_raider", "cat_light", "cat_air", "cat_line", "cat_melee", "cat_heavy"]
const CAT_SHARE := 0.3
const CAT_MIN := 2  # catalog pop wanted on top of the share (a small army still gets one)


## econ12, land use on: while the side saves for its first factory (ai_econ sets saving_for), the factory's credits
## go into this bank too, so every purchase through U.submit (officers, a new scout, support units) leaves them
## alone; ai_econ takes them out again for the factory's own build. River seed 2: officers, soldiers and a scout
## took the credits each time they came in, and the losing side had no factory by 600 s.
static func _factory_bank(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if not TimberAI.on(w, fid) or not ctx.has("built"):
		return
	var fac := U.role(w, fid, "factory")
	if fac == "" or String(st.get("saving_for", "")) != fac or int(ctx.have.get(fac, 0)) > 0:
		return
	var c := int(w.cost_of(fid, fac).get("credits", 0))
	if c <= 0:
		return
	st.g4.reserve = _add(st.g4.reserve, {"credits": c})
	st.g4.fac_bank = c
	st.g4.plan = String(st.g4.plan) + " factory"


static func econ12_on(w: SimWorld) -> bool:
	return bool(w.cfg.get("tactical_ai", false))


static func _econ12(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if not econ12_on(w):
		return
	_flow(w, fid, st, ctx)
	_catalog(w, fid, st, ctx)


## Army pop at home: army units not out with the attack wave.
static func home_pop(st: Dictionary, ctx: Dictionary) -> int:
	var out_ids := {}
	for id in st.get("attack_group", []):
		out_ids[int(id)] = true
	var n := 0
	for e in ctx.get("army", []):
		if not out_ids.has(int(e.id)):
			n += U.pop_of(String(e.def))
	return n


static func launch_pop(st: Dictionary) -> int:
	return maxi(int(st.get("attack_pop", 0)), int(st.get("thr_eff", 0)))


static func _flow(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var g4: Dictionary = st.g4
	var res: Dictionary = g4.reserve
	var f: Dictionary = w.factions[fid]
	var held := false
	for k in res:
		if int(res[k]) > 0:
			held = true
	if not g4.has("flow"):
		g4.flow = {"next": w.tick, "open": 0, "c": 0, "t": 0, "n": 0}
	var fl: Dictionary = g4.flow
	var rate := FLOW_SHARE * float(Content.rules().get("hq_stipend_credits_per_second", 6)) / float(SimWorld.TICK_RATE)
	if int(fl.open) == 1:
		# what the last opening bought: credits then, plus the stipend since, minus credits now
		var dt := w.tick - int(fl.t)
		var spent := maxi(0, int(fl.c) + int(float(dt) * rate / FLOW_SHARE) - int(f.credits))
		fl.next = int(fl.t) + maxi(FLOW_MIN_GAP, int(float(spent) / maxf(0.01, rate)))
		fl.open = 0
	# Nothing saved, or the army at home is ready: the bank keeps everything. The wait set by the last spend stays
	# (fl.next), so a wave leaving home does not open a fresh window at once.
	if not held or home_pop(st, ctx) >= launch_pop(st):
		return
	if w.tick < int(fl.next):
		return
	# Kept shut: the plan's buildings (lab, comms, Company HQ: g4.pre), the first factory's bank, and the next
	# research project the side can start now (with its defence floor) once its credits are within FLOW_ALLOW of
	# it. In econ12a's first version the flow opened all of it and research fell from 1-3 projects to 0 in 1200 s;
	# keeping the project shut all the time closed the flow for good on human_a v machine (no more units than before).
	# Once the research is done, the stage-advance cost stays shut too (g4.adv_keep): the flow takes nothing from the
	# jump itself.
	var keep := _add(g4.get("pre", {}), {"credits": int(g4.get("fac_bank", 0))})
	keep = _add(keep, g4.get("adv_keep", {}))
	var nb: Dictionary = g4.get("next_buy", {})
	# (aiwave12) Always, not only once the credits are within FLOW_ALLOW of it: with the 700 rule research fell from
	# 18 projects to 9-12 (Human A v Machine, seeds 1-6, 1200 s); see docs/g12/close12/aiwave12.md.
	if not nb.is_empty() and (RESEARCH_FIRST or int(f.credits) + int(FLOW_ALLOW.credits) >= int(nb.get("credits", 0))):
		keep = _add(keep, nb)
	var r2 := res.duplicate()
	var opened := false
	for k in r2:
		var have := int(f.credits) if String(k) == "credits" else int(f.stock.get(String(k), 0))
		var lo := mini(int(r2[k]), int(keep.get(String(k), 0)))
		var v := maxi(lo, mini(int(r2[k]), have) - int(FLOW_ALLOW.get(String(k), 0)))
		if v < int(r2[k]):
			opened = true
		r2[k] = v
	if not opened:
		return
	g4.reserve = r2
	fl.open = 1
	fl.c = int(f.credits)
	fl.t = w.tick
	fl.n = int(fl.n) + 1
	g4.plan = String(g4.plan) + " flow"


## The computer player's catalog build list (content/g12/roles_g12_catalog.json, key _ai_catalog_roles:
## {faction: {stage: {role: item}}}). Its own key, not faction_stage_roles: the research panel lists every unit in
## stage_roles["10"] as a "Stage 10 unlock", and catalog units unlock at stage 8 or 9. Content skips "_" keys when
## it merges the fragment, so only this lookup reads it.
const CAT_FILE := "res://content/g12/roles_g12_catalog.json"
static var _cat_roles = null


static func catalog_roles() -> Dictionary:
	if _cat_roles == null:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CAT_FILE))
		_cat_roles = {}
		if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("_ai_catalog_roles")) == TYPE_DICTIONARY:
			_cat_roles = parsed._ai_catalog_roles
		else:
			push_error("ai_stage: %s has no _ai_catalog_roles" % CAT_FILE)
	return _cat_roles


## The catalog item for role r of this faction at this stage ("" = none).
static func catalog_role(faction_id: String, r: String, stage: int) -> String:
	return String(catalog_roles().get(faction_id, {}).get(str(stage), {}).get(r, ""))


## Catalog items this side may build now, from the cat_* roles (stage window and research: U.available, as U.role).
static func catalog_items(w: SimWorld, fid: int) -> Array:
	var out := []
	for r in CAT_ROLES:
		var it := catalog_role(U.fac(w, fid), String(r), U.stage(w, fid))
		if it != "" and U.available(w, fid, it) and not out.has(it):
			out.append(it)
	return out


static func _catalog(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	# Before the first wave only once the launch army stands: human_a v machine seed 1, Outriders bought from 106 s
	# on took the credits of the first wave's units and it went out at 916 s instead of 420 s (econ12b probe
	# .plan/s12/tmp/econ12b/lg.gd). Waiting for the first launch itself left some sides with none at all.
	if int(st.get("launches", 0)) < 1 and int(st.get("army_pop_eff", 0)) < maxi(1, int(st.get("thr_eff", 0))) 			and (int(st.g4.get("cat_n", 0)) > 0 or w.tick < CAT_FIRST_TICK):
		return
	# Never ahead of the plan's own buildings: the lab, comms and Company HQ (g4.pre), a building ai_econ saves for,
	# or the research building itself. Same probe: with Outriders bought after the first wave the research station
	# went up at 1160 s instead of 553 s.
	# (aiwave12) ...except the side's first catalog unit, once its first wave has gone: with these two waits the first
	# one came after 15 minutes or never (econ12: Human A v Human B, none in 1200 s).
	# From CAT_FIRST_TICK it may go before the first wave too, and it is paid from the bank (key cat12:first,
	# U.bank_exempt): on river_crossing_s the first wave leaves at 7-10 minutes and the bank then holds every credit,
	# so the first one still came at 10-19 minutes or not at all (Human A v Machine seeds 4 and 6).
	var first := int(st.g4.get("cat_n", 0)) == 0 and (int(st.get("launches", 0)) >= 1 or w.tick >= CAT_FIRST_TICK)
	if not first and (not (st.g4.get("pre", {}) as Dictionary).is_empty() or String(st.get("saving_for", "")) != ""):
		return
	if not first and _research_building(w, fid, ctx) == null and not gates_of(w, fid, st).is_empty():
		return
	# (aiwave12) Research first: no catalog unit while a research project waits for its credits (g4.next_buy). A
	# catalog unit costs 280-360 credits, about a quarter of a project; econ12 measured research falling from 18 to 12
	# projects (Human A v Machine, six seeds) and units while saving falling with the catalog rule on.
	if not first and not (st.g4.get("next_buy", {}) as Dictionary).is_empty():
		return
	var items := catalog_items(w, fid)
	if items.is_empty():
		return
	var spawn_defs := {}
	for it in items:
		for u in Content.production(String(it)).get("spawns", []):
			spawn_defs[String(u)] = true
	for b in ctx.buildings:
		for q in b.queue:
			if items.has(String(q.item)):
				return  # one catalog unit in the queues at a time
	var cat_pop := 0
	for e in ctx.units:
		if spawn_defs.has(String(e.def)):
			cat_pop += U.pop_of(String(e.def))
	if cat_pop >= CAT_MIN + int(CAT_SHARE * float(int(ctx.get("army_pop", 0)))):
		return
	var f: Dictionary = w.factions[fid]
	var g4: Dictionary = st.g4
	var n := items.size()
	for j in n:
		var i := (int(g4.get("cat_i", 0)) + j) % n
		var item := String(items[i])
		var p := Content.production(item)
		var pop := 0
		for u in p.get("spawns", []):
			pop += U.pop_of(String(u))
		if int(f.pop) + int(ctx.queued_pop) + pop > int(f.pop_cap):
			continue
		if w.can_afford(fid, p.cost) != "":
			continue
		var best = null
		for b in ctx.buildings:
			if String(b.def) != String(p.get("facility", "")) or not b.built or b.queue.size() >= 2:
				continue
			if best == null or b.queue.size() < best.queue.size():
				best = b
		if best == null:
			continue
		if U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(best.id), "item": item}, "cat12:first" if first else "cat12"):
			g4.cat_i = i + 1
			g4.cat_n = int(g4.get("cat_n", 0)) + 1
			U.log_line(st, w, "catalog: queued %s" % item)
		return


static func _add(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = int(out.get(k, 0)) + int(b[k])
	return out


## AI7-USE-4: price of the stage plan's own buildings still missing (research building, comms
## buildings for the comms gate) plus the Company HQ AiG6 wants (st.g6.use.hq_want, set by
## ai_g6_co). Credits went to units the moment they arrived, so a side that started at Stage 8/9
## never had the 300-320 credits of its lab at once: d4 soaks, res=0 on every such side for 120k
## ticks while 2000-3800 salvage sat idle. These builds are bank-exempt (U.bank_exempt), so
## banking their price only holds it back from units and other buildings.
static func plan_buildings_cost(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, gates: Array, lab, with_research: bool = true) -> Dictionary:
	var out := {}
	if not plan_open(w, fid, st) or not ctx.has("have"):
		return out
	var have: Dictionary = ctx.have
	var built: Dictionary = ctx.built
	var rs := U.role(w, fid, "research")
	if lab == null and rs != "" and int(have.get(rs, 0)) == 0 and _reqs_built(rs, built):
		out = _add(out, Content.building(rs).get("cost", {}))
	for g in gates:
		if String(g.key) == "comms" and not bool(g.ok):
			var cm := U.role(w, fid, "comms")
			if cm != "" and _reqs_built(cm, built) and int(have.get(cm, 0)) < int(g.need):
				out = _add(out, Content.building(cm).get("cost", {}))
		# the next gate project too (one at a time; the advancement price keeps the stage bank's rules):
		# a valley Machine with its lab never launched a wave, so its stage bank never opened (res=0)
		elif with_research and String(g.key) == "research" and not bool(g.ok) and lab != null and String(w.factions[fid].research.active) == "":
			var miss: Array = g.get("missing", [])
			if not miss.is_empty():  # + DEFENCE_FLOOR: manage starts research only above that floor
				out = _add(out, _add(PData.project(String(miss[0])).get("cost", {}), {"credits": DEFENCE_FLOOR}))
	return _add(out, g6_wants(st))


## AI7-USE-4: what AiG6 asks the bank for (st.g6.use.hq_want: Company HQ; co_want: the first two
## companies, then the Commander), {} when nothing.
static func g6_wants(st: Dictionary) -> Dictionary:
	var u: Dictionary = st.get("g6", {}).get("use", {})
	return _add(u.get("hq_want", {}), u.get("co_want", {}))


## AI7-USE-5: credits banked against a want whose salvage / ore the side does not have only sit idle
## (heart s1 d5: Human A held 2843 cr for 3160 cr + 920 salvage with 99 salvage in stock, its army
## stuck at 26 of a 37-pop wave for the last 60k ticks). While a scarce part is short, only the scarce
## parts are banked: the credits keep buying units and ai_g6_sea._market buys the missing salvage / ore.
static func _scarce_hold(w: SimWorld, fid: int, g4: Dictionary) -> void:
	var res: Dictionary = g4.reserve
	if int(res.get("credits", 0)) <= 0:
		return
	var f: Dictionary = w.factions[fid]
	var short := false
	for k in ["salvage", "ore"]:
		if int(res.get(k, 0)) > int(f.stock.get(k, 0)):
			short = true
	if not short:
		return
	var r2 := res.duplicate()
	r2.erase("credits")
	g4.reserve = r2
	if g4.has("pre"):
		var p2: Dictionary = (g4.pre as Dictionary).duplicate()
		p2.erase("credits")
		g4.pre = p2
	if g4.has("pre_co"):
		g4.erase("pre_co")
	g4.plan = String(g4.plan) + " short"


## The company / Commander credits now inside the bank (ai_g6_co._free_credits does not count
## its own banked share against itself).
static func _note_pre_co(st: Dictionary) -> void:
	var c := int(st.get("g6", {}).get("use", {}).get("co_want", {}).get("credits", 0))
	if c > 0:
		st.g4.pre_co = c


static func _probe(w: SimWorld, fid: int, st: Dictionary, gates: Array) -> void:
	var g4: Dictionary = st.g4
	var ok := 0
	for g in gates:
		if bool(g.ok):
			ok += 1
	g4.probe = "stage=%d plan=%s gates=%d/%d res=%d adv=%s" % [U.stage(w, fid), String(g4.plan), ok, gates.size(),
		int(g4.researched), str(g4.advanced)]


static func _research_building(w: SimWorld, fid: int, ctx: Dictionary):
	for b in ctx.buildings:
		if b.built and U.bflag(String(b.def), "research"):
			return b
	return null


## Queues one unit of `role_name` (else `fallback`) at its least-loaded facility (one in queue max).
static func _queue_role(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, role_name: String, fallback: String, key: String) -> void:
	var item := U.role(w, fid, role_name)
	if item == "" and fallback != "":
		item = U.role(w, fid, fallback)
	if item == "":
		return
	var fac_def := String(Content.production(item).get("facility", ""))
	var best = null
	for b in ctx.buildings:
		if String(b.def) != fac_def or not b.built:
			continue
		for q in b.queue:
			if String(q.item) == item:
				return
		if best == null or b.queue.size() < best.queue.size():
			best = b
	if best == null or best.queue.size() >= 2:
		return
	if w.can_afford(fid, Content.production(item).cost) != "":
		return
	U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(best.id), "item": item}, key)


## Resources Mil.manage_production keeps back this think ({} = none).
static func reserve(st: Dictionary) -> Dictionary:
	return st.get("g4", {}).get("reserve", {})


## Recon units (not the scout): explore a grid of waypoints around our half (explored share +
## a living recon picket for the 8->9 gate). Kept out of the main army by ai_controller._context.
static func manage_recon(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var wps: Dictionary = st.g4.recon_wp
	if not st.g4.has("explore_pts"):
		st.g4.explore_pts = _explore_points(w, fid)
	var pts: Array = st.g4.explore_pts
	if pts.is_empty():
		return
	for e in ctx.recon:
		var id := int(e.id)
		var i := int(wps.get(id, id % pts.size()))
		var wp: Vector2 = pts[i % pts.size()]
		if Vector2(e.pos).distance_to(wp) < 3.0 or (String(e.order.type) == "idle" and not e.moving):
			i = (i + 1) % pts.size()
			wps[id] = i
			U.submit(w, fid, st, {"type": "move", "unit_ids": [id], "target": Vector2(pts[i])}, "recon:%d" % id)
	if w.tick % 600 == 0:
		var drop := []
		for id in wps:
			if U.own(w, fid, int(id)) == null:
				drop.append(id)
		for id in drop:
			wps.erase(id)


## Waypoints every ~24 cells, nearer our start than any enemy start, nearest first.
static func _explore_points(w: SimWorld, fid: int) -> Array:
	var mine := U.spawn_of(w, fid)
	var step := 24
	var out := []
	for y in range(step / 2, int(w.map.h), step):
		for x in range(step / 2, int(w.map.w), step):
			var p := Vector2(x, y) + Vector2(0.5, 0.5)
			var ours := true
			for s in U.enemy_side_ids(w, fid):
				if p.distance_to(U.spawn_of(w, s)) < p.distance_to(mine):
					ours = false
					break
			if ours:
				out.append([p.distance_to(mine), p])
	out.sort()
	var pts := []
	for o in out:
		pts.append(o[1])
	return pts


# ================================================================ Stage 9 roles
## Production shares for the Stage 9 roles on top of Mil._shares (relative weights): guided
## artillery behind the line, EW near the front, AA once enemy air is seen, air for factions that
## gain it at Stage 9. Roles a faction lacks resolve to "" and are skipped by Mil.
static func stage_shares(w: SimWorld, fid: int, st: Dictionary, shares: Dictionary, has_factory: bool) -> Dictionary:
	if U.stage(w, fid) < 9 or not has_factory:
		return shares
	var out := shares.duplicate()
	var air_seen := int(st.g4.get("enemy_air_seen", 0)) >= 1
	out["precision"] = 0.12
	out["ew"] = 0.06
	out["anti_air"] = 0.15 if air_seen else 0.04
	if not out.has("air"):
		out["air"] = 0.08
	return out


## EW units (ew_radius, no weapon): hold EW_BEHIND cells behind the attack group's centroid (their
## jamming radius reaches the front), else stay at the rally point.
static func manage_ew(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if ctx.ew.is_empty():
		return
	var group := []
	for id in st.attack_group:
		var e = U.own(w, fid, int(id))
		if e != null:
			group.append(e)
	var tgt := Vector2(st.rally)
	if not group.is_empty() and String(st.objective) == "attack":
		var c := Vector2.ZERO
		for e in group:
			c += Vector2(e.pos)
		c /= float(group.size())
		var back := (U.base_pos(w, fid) - c)
		tgt = c + (back.normalized() * EW_BEHIND if back.length() > 0.1 else Vector2.ZERO)
	var send := []
	for e in ctx.ew:
		if Vector2(e.pos).distance_to(tgt) > 4.0 and (String(e.order.type) != "move" or Vector2(e.order.get("target", e.pos)).distance_to(tgt) > 4.0):
			send.append(int(e.id))
	if not send.is_empty():
		tgt = tgt.clamp(Vector2(1, 1), Vector2(float(w.map.w) - 2.0, float(w.map.h) - 2.0))
		U.submit(w, fid, st, {"type": "move", "unit_ids": send, "target": tgt}, "ew")


# ================================================================ big-map routing
## True on maps with more than one bridge (G3b maps): crossing-aware patrols and attack routes.
## River Crossing keeps its G2 bridge/ford personality routes (tests rely on them).
static func multi_crossing(w: SimWorld) -> bool:
	return (w.map.get("bridges", []) as Array).size() > 1


## Scout patrol for multi-crossing maps: the crossings nearest our start (up to 4), nearest first.
static func patrol_points(w: SimWorld, fid: int) -> Array:
	var mine := U.spawn_of(w, fid)
	var arr := []
	for c in U.crossings(w):
		arr.append([Vector2(c.pos).distance_to(mine), Vector2(c.pos)])
	arr.sort()
	var out := []
	for i in mini(4, arr.size()):
		out.append(arr[i][1])
	return out


## Notes bridge states this side can see now (a ruined span seen once is avoided until seen intact).
static func note_bridges(w: SimWorld, fid: int, st: Dictionary) -> void:
	var seen: Dictionary = st.g4.bridge_seen
	var brs: Array = w.map.get("bridges", [])
	for c in st.g4.crossings:
		var bi := int(c.bridge)
		if bi < 0 or bi >= brs.size() or not w.is_visible(fid, Vector2(c.pos)):
			continue
		seen[bi] = String(brs[bi].get("state", "intact"))  # public map state of a span we can see


## Via-point for an attack from `from` to `tgt` on multi-crossing maps, Vector2(-1, -1) for direct.
## Candidates: crossings not seen ruined, ranked by detour from + to; the side's route personality
## picks the best or a near-equal second. Same-bank targets (no crossing within 1.3x direct) go direct.
static func route_via(w: SimWorld, fid: int, st: Dictionary, from: Vector2, tgt: Vector2) -> Vector2:
	var seen: Dictionary = st.g4.bridge_seen
	var direct := from.distance_to(tgt)
	var cands := []
	for c in st.g4.crossings:
		var bi := int(c.bridge)
		if bi >= 0 and String(seen.get(bi, "intact")) == "ruined":
			continue
		var p := Vector2(c.pos)
		cands.append([from.distance_to(p) + p.distance_to(tgt), p])
	if cands.is_empty():
		return Vector2(-1, -1)
	cands.sort()
	var best: float = cands[0][0]
	if best > direct * 1.3:
		return Vector2(-1, -1)
	var near := 1
	while near < mini(3, cands.size()) and float(cands[near][0]) <= best * 1.2:
		near += 1
	return Vector2(cands[int(st.route) % near][1])
